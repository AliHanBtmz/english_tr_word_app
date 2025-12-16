import 'package:flutter/material.dart';
import 'dart:convert';
import 'word_detail_screen.dart';
import '../widgets/word_card.dart';
import '../../core/constants/app_colors.dart';
import 'word_detail_screen.dart';
import '../../services/settings_service.dart';
import 'settings_screen.dart';
import '../../core/theme/theme_manager.dart';
import '../../services/gemini_service.dart';
import '../../data/db_service.dart';

class WordListScreen extends StatefulWidget {
  const WordListScreen({super.key});

  @override
  State<WordListScreen> createState() => _WordListScreenState();
}

class _WordListScreenState extends State<WordListScreen> {
  List<Map<String, dynamic>> words = [];
  bool selectionMode = false;
  final Set<int> selectedIds = {}; // word ids

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  Future<void> _loadWords() async {
    final list = await DBService.instance.getWords();
    setState(() => words = list);
  }

  Future<void> _addWordDialog() async {
    final controller = TextEditingController();
    final res = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add new English word'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. house'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.pop(context, text);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (res != null && res.isNotEmpty) {
      // capture Navigator and ScaffoldMessenger early to avoid using BuildContext across async gaps
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);

      int id;
      try {
        id = await DBService.instance.insertWord(res);
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('DB insert failed: $e')));
        return;
      }
      // show loading
      if (!mounted) return;
      navigator.push(PageRouteBuilder(pageBuilder: (_, __, ___) => const Center(child: CircularProgressIndicator()), opaque: false));
      try {
        final model = await SettingsService.instance.getModel();
        final result = await GeminiService.instance.translateWord(res, model: model);
        String translation = '';
        String examplesJson = '';
        if (result.containsKey('translation')) translation = result['translation'] ?? '';
        if (result.containsKey('examples')) examplesJson = json.encode(result['examples']);
        if (translation.isNotEmpty || examplesJson.isNotEmpty) {
          await DBService.instance.updateTranslationAndExamples(id, translation, examplesJson);
        }
      } catch (e) {
        // show snack using captured messenger
        messenger.showSnackBar(SnackBar(content: Text('Gemini error: $e')));
      } finally {
        // pop loading
        navigator.pop();
        await _loadWords();
      }
    }
  }

  Future<void> _moveToStart(int index) async {
    final item = words[index];
    final id = item['id'] as int;
    final minTs = await DBService.instance.getMinCreatedAt() ?? DateTime.now().millisecondsSinceEpoch;
    final newTs = (minTs - 1);
    await DBService.instance.updateCreatedAt(id, newTs);
    await _loadWords();
  }

  Future<void> _moveToEnd(int index) async {
    final item = words[index];
    final id = item['id'] as int;
    final now = DateTime.now().millisecondsSinceEpoch;
    await DBService.instance.updateCreatedAt(id, now);
    await _loadWords();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Words'),
        actions: [
          IconButton(
            icon: Icon(selectionMode ? Icons.close : Icons.delete),
            tooltip: selectionMode ? 'Cancel Selection' : 'Select Words',
            onPressed: () {
              setState(() {
                selectionMode = !selectionMode;
                if (!selectionMode) selectedIds.clear();
              });
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'theme') {
                ThemeManager.instance.toggleTheme();
              } else if (value == 'settings') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'theme',
                child: ValueListenableBuilder<ThemeMode>(
                  valueListenable: ThemeManager.instance,
                  builder: (context, mode, child) {
                    final isDark = mode == ThemeMode.dark;
                    return ListTile(
                      leading: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                      title: Text(isDark ? 'Light Mode' : 'Dark Mode'),
                      contentPadding: EdgeInsets.zero,
                    );
                  },
                ),
              ),
              const PopupMenuItem<String>(
                value: 'settings',
                child: ListTile(
                  leading: Icon(Icons.settings_outlined),
                  title: Text('Settings'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: words.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.library_books_outlined, size: 64, color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
                  const SizedBox(height: 16),
                  Text(
                    'No words yet',
                    style: TextStyle(fontSize: 18, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _addWordDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Add your first word'),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.6,
                ),
          itemCount: words.length,
          itemBuilder: (context, index) {
            final item = words[index];
            final id = item['id'] as int;
            final isSelected = selectedIds.contains(id);
            return WordCard(
              word: item,
              selectionMode: selectionMode,
              isSelected: isSelected,
              onSelected: (v) {
                setState(() {
                  if (v == true) {
                    selectedIds.add(id);
                  } else {
                    selectedIds.remove(id);
                  }
                });
              },
              onLongPress: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WordDetailScreen(word: item))),
              onMovedToStart: () => _moveToStart(index),
              onMovedToEnd: () => _moveToEnd(index),
            );
          },
        ),
      ),
      floatingActionButton: selectionMode
          ? FloatingActionButton.extended(
              onPressed: selectedIds.isEmpty
                  ? null
                  : () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Confirm deletion'),
                          content: Text('Delete ${selectedIds.length} selected cards?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                          ],
                        ),
                      );
                      if (ok == true) {
                        for (final id in List<int>.from(selectedIds)) {
                          await DBService.instance.deleteWord(id);
                        }
                        setState(() {
                          selectionMode = false;
                          selectedIds.clear();
                        });
                        await _loadWords();
                      }
                    },
              icon: const Icon(Icons.delete_forever),
              label: Text('Delete (${selectedIds.length})'),
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red,
              elevation: 0,
            )
          : FloatingActionButton.extended(
              onPressed: _addWordDialog,
              icon: const Icon(Icons.add),
              label: const Text('New Word'),
              elevation: 2,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
            ),
    );
  }
}
