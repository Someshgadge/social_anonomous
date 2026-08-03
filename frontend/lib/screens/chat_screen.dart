import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:somio/services/chat_service.dart';
import 'package:somio/services/auth_service.dart';
import 'package:somio/models/chat_message.dart';
import 'package:provider/provider.dart';

class ChatScreen extends StatefulWidget {
  final int chatId;
  final String title;

  const ChatScreen({super.key, required this.chatId, required this.title});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _loading = false;
  bool _sending = false;

  Future<void> _loadMessages() async {
    final token = Provider.of<AuthService>(context, listen: false).token;
    if (token == null) return;
    final service = ChatService(token);
    setState(() => _loading = true);

    final response = await service.fetchMessages(widget.chatId);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      _messages
        ..clear()
        ..addAll(data
            .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>)));
    }

    setState(() => _loading = false);
  }

  Future<void> _sendMessage() async {
    final token = Provider.of<AuthService>(context, listen: false).token;
    if (token == null) return;
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    setState(() => _sending = true);
    final service = ChatService(token);
    final response = await service.sendMessage(widget.chatId, content);

    if (response.statusCode == 200) {
      _messageController.clear();
      await _loadMessages();
    }
    setState(() => _sending = false);
  }

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Widget _buildBubble(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.content,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 10),
          Text(
            '${message.senderId != null ? 'Sender ${message.senderId}' : 'Unknown sender'} • ${message.createdAt.toLocal()}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(
                        child: Text(
                          'No messages yet. Start the conversation.',
                          style: Theme.of(context).textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        itemCount: _messages.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          return _buildBubble(message);
                        },
                      ),
          ),
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _sending
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Icon(Icons.send_rounded),
                  onPressed: _sending ? null : _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
