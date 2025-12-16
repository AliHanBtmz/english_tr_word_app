import 'package:flutter/material.dart';
// ignore_for_file: deprecated_member_use
import '../../services/settings_service.dart';
import '../../services/gemini_service.dart';
import '../../data/db_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _modelController = TextEditingController();
  final _newKeyNameController = TextEditingController();
  final _newKeyController = TextEditingController();

  Map<String, String?> _namedKeys = {};
  String? _activeKeyName;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    try {
      final names = await DBService.instance.getNamedApiKeys();
      final active = await DBService.instance.getActiveApiKeyName();
      final model = await SettingsService.instance.getModel();
      
      setState(() {
        _namedKeys = names;
        _activeKeyName = active;
        _modelController.text = model;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveModel() async {
    final model = _modelController.text.trim();
    if (model.isEmpty) return;
    await SettingsService.instance.saveModel(model);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Model saved')));
  }

  Future<void> _addNamedKey() async {
    final name = _newKeyNameController.text.trim();
    final key = _newKeyController.text.trim();
    if (name.isEmpty || key.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Provide both name and key')));
      return;
    }
    await DBService.instance.saveNamedApiKey(name, key);
    await DBService.instance.setActiveApiKeyName(name);
    await _loadSettings();
    _newKeyNameController.clear();
    _newKeyController.clear();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('API key saved and set active')));
  }

  Future<void> _deleteNamedKey(String name) async {
    final ok = await showDialog<bool>(
      context: context, 
      builder: (_) => AlertDialog(
        title: const Text('Confirm'), 
        content: Text('Delete API key "$name"?'), 
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), 
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete'))
        ]
      )
    );
    if (ok != true) return;
    await DBService.instance.deleteNamedApiKey(name);
    await _loadSettings();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('API key deleted')));
  }

  Future<void> _setActiveKey(String name) async {
    await DBService.instance.setActiveApiKeyName(name);
    await _loadSettings();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Active key set: $name')));
  }

  Future<void> _testKey({String? name, String? key}) async {
    setState(() => _isLoading = true);
    try {
      if (name != null && key != null) {
        await DBService.instance.saveNamedApiKey(name, key);
        await DBService.instance.setActiveApiKeyName(name);
      }
      final model = _modelController.text.trim();
      final res = await GeminiService.instance.translateWord('test', model: model);
      if (res.containsKey('translation') || res.containsKey('raw')) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('API key looks valid (response received)')));
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('API responded but format unexpected')));
      }
      await _loadSettings();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('API test failed: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _modelController.dispose();
    _newKeyNameController.dispose();
    _newKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              
              _buildSectionHeader('AI Configuration'),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Gemini Model Name', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _modelController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. gemini-2.5-flash',
                        helperText: 'Default: gemini-2.5-flash',
                        prefixIcon: Icon(Icons.psychology),
                      ),
                      onEditingComplete: _saveModel,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _saveModel,
                        icon: const Icon(Icons.save),
                        label: const Text('Save Model Configuration'),
                      ),
                    ),
                  ],
                ),
              ),

              _buildSectionHeader('API Keys'),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    if (_namedKeys.isEmpty) 
                      const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(child: Text('No saved API keys yet')),
                      ),
                    for (final entry in _namedKeys.entries)
                      Column(
                        children: [
                          RadioListTile<String?>(
                            title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(entry.value == null ? 'No value stored' : '••••••••••••••••'),
                            value: entry.key,
                            groupValue: _activeKeyName,
                            onChanged: (v) => _setActiveKey(v!),
                            activeColor: Theme.of(context).colorScheme.primary,
                            secondary: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red), 
                              onPressed: () => _deleteNamedKey(entry.key)
                            ),
                          ),
                          if (entry.key != _namedKeys.keys.last)
                            Divider(height: 1, indent: 16, endIndent: 16, color: Colors.grey.shade100),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              
              _buildSectionHeader('Add New API Key'),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _newKeyNameController, 
                      decoration: const InputDecoration(
                        labelText: 'Key Name (e.g. Personal)', 
                        prefixIcon: Icon(Icons.label_outline)
                      )
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _newKeyController, 
                      decoration: const InputDecoration(
                        labelText: 'API Key', 
                        prefixIcon: Icon(Icons.vpn_key_outlined)
                      )
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _testKey(
                              name: _newKeyNameController.text.trim().isEmpty ? null : _newKeyNameController.text.trim(), 
                              key: _newKeyController.text.trim().isEmpty ? null : _newKeyController.text.trim()
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Test Connection'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _addNamedKey, 
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Add Key')
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      child: Text(
        title, 
        style: TextStyle(
          fontSize: 18, 
          fontWeight: FontWeight.bold, 
          color: Theme.of(context).colorScheme.primary
        )
      ),
    );
  }
}
