import 'package:flutter/material.dart';
import 'dart:convert';
import 'chat_screen.dart';
import '../../core/constants/app_colors.dart';

class WordDetailScreen extends StatelessWidget {
  final Map<String, dynamic> word;
  const WordDetailScreen({super.key, required this.word});

  @override
  Widget build(BuildContext context) {
    final text = word['text'] ?? '';
    final translation = word['translation'] ?? '';
    final examplesJson = word['examples_json'] as String?;
    
    Map<String, dynamic> examples = {};
    if (examplesJson != null && examplesJson.isNotEmpty) {
      try {
        examples = json.decode(examplesJson);
      } catch (_) {}
    }

    return Scaffold(
      appBar: AppBar(title: Text(text)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Column(
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                      letterSpacing: -0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      translation,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Examples', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  if (examples.containsKey('A1')) _buildLevelSection(context, 'A1 - Beginner', examples['A1'], text),
                  if (examples.containsKey('A2')) _buildLevelSection(context, 'A2 - Elementary', examples['A2'], text),
                  if (examples.containsKey('B1')) _buildLevelSection(context, 'B1 - Intermediate', examples['B1'], text),
                  if (examples.containsKey('B2')) _buildLevelSection(context, 'B2 - Upper Intermediate', examples['B2'], text),
                  if (examples.containsKey('C1')) _buildLevelSection(context, 'C1 - Advanced', examples['C1'], text),
                  if (examples.containsKey('C2')) _buildLevelSection(context, 'C2 - Proficiency', examples['C2'], text),
                  if (examples.isEmpty) const Text('No examples available.'),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(word: word))),
        icon: const Icon(Icons.chat_bubble_outline),
        label: const Text('Practice with AI'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 4,
      ),
    );
  }

  Widget _buildLevelSection(BuildContext context, String title, dynamic content, String targetWord) {
    // Handle old format (List of strings)
    if (content is List) {
      final sentences = content.map((e) => e.toString()).toList();
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ExpansionTile(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          initiallyExpanded: true,
          children: sentences.map((s) => ListTile(
            leading: const Icon(Icons.circle, size: 8),
            title: Text(s),
            dense: true,
          )).toList(),
        ),
      );
    }

    // Handle new format (Map with 'en' and 'tr')
    if (content is Map) {
      final en = content['en']?.toString() ?? '';
      final tr = content['tr']?.toString() ?? '';
      
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ExpansionTile(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          initiallyExpanded: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHighlightedText(context, en, targetWord),
                  const SizedBox(height: 8),
                  _HiddenTranslation(text: tr),
                ],
              ),
            ),
          ],
        ),
      );
    }
    
    return const SizedBox.shrink();
  }

  Widget _buildHighlightedText(BuildContext context, String sentence, String target) {
    if (target.isEmpty) return Text(sentence, style: const TextStyle(fontSize: 16));

    final lowerSentence = sentence.toLowerCase();
    final lowerTarget = target.toLowerCase();
    final spans = <TextSpan>[];
    
    int start = 0;
    int index = lowerSentence.indexOf(lowerTarget, start);
    
    while (index != -1) {
      if (index > start) {
        spans.add(TextSpan(text: sentence.substring(start, index)));
      }
      spans.add(TextSpan(
        text: sentence.substring(index, index + target.length),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: AppColors.highlight,
          backgroundColor: AppColors.highlight.withOpacity(0.1),
        ),
      ));
      start = index + target.length;
      index = lowerSentence.indexOf(lowerTarget, start);
    }
    
    if (start < sentence.length) {
      spans.add(TextSpan(text: sentence.substring(start)));
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.bodyLarge?.color),
        children: spans,
      ),
    );
  }
}

class _HiddenTranslation extends StatefulWidget {
  final String text;
  const _HiddenTranslation({required this.text});

  @override
  State<_HiddenTranslation> createState() => _HiddenTranslationState();
}

class _HiddenTranslationState extends State<_HiddenTranslation> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => setState(() => _visible = !_visible),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _visible ? null : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: _visible ? Border.all(color: Theme.of(context).dividerColor) : null,
        ),
        child: Row(
          children: [
            Icon(
              _visible ? Icons.translate : Icons.visibility_off_outlined,
              size: 16,
              color: Colors.grey.shade600,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _visible ? widget.text : 'Tap to see translation',
                style: TextStyle(
                  color: _visible ? null : Colors.grey.shade600,
                  fontStyle: _visible ? FontStyle.normal : FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

