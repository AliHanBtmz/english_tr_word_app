import 'package:flutter/material.dart';
import '../../data/db_service.dart';
import '../../services/gemini_service.dart';
import '../widgets/message_bubble.dart';
import '../../core/constants/app_colors.dart';

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> word;
  const ChatScreen({super.key, required this.word});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    final wordId = widget.word['id'] as int;
    final msgs = await DBService.instance.getMessages(wordId);
    setState(() {
      _messages.clear();
      _messages.addAll(msgs);
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();
    final wordId = widget.word['id'] as int;
    final wordText = widget.word['text'] as String;

    // Optimistic update
    setState(() {
      _messages.add({
        'role': 'user',
        'content': text,
        'timestamp': DateTime.now().millisecondsSinceEpoch
      });
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      // Save user message
      await DBService.instance.insertMessage(wordId, 'user', text);

      // Prepare history for API
      final history = _messages
          .where((m) => m['role'] != null && m['content'] != null)
          .map((m) => {
                'role': m['role'] as String,
                'content': m['content'] as String,
              })
          .toList();

      // Get response
      final response = await GeminiService.instance.chatWithWord(wordText, history, text);

      // Save model response
      await DBService.instance.insertMessage(wordId, 'model', response);

      if (mounted) {
        setState(() {
          _messages.add({
            'role': 'model',
            'content': response,
            'timestamp': DateTime.now().millisecondsSinceEpoch
          });
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Chat: ${widget.word['text']}'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                return MessageBubble(
                  content: msg['content'] ?? '',
                  isUser: isUser,
                );
              },
            ),
          ),
          if (_isLoading) const LinearProgressIndicator(),
          Container(
            padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  )
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FloatingActionButton(
                    onPressed: _isLoading ? null : _sendMessage,
                    elevation: 0,
                    mini: true,
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    child: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
