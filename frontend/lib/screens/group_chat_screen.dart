import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:somio/services/auth_service.dart';
import 'package:somio/services/api_service.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({super.key});

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _titleController = TextEditingController();
  final _idsController = TextEditingController();
  bool _loading = false;
  String? _status;

  Future<void> _createGroupChat() async {
    final token = Provider.of<AuthService>(context, listen: false).token;
    if (token == null) return;

    final ids = _idsController.text
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .toList();

    setState(() {
      _loading = true;
      _status = null;
    });

    final response = await http.post(
      ApiService.endpoint('/api/chat/group/create'),
      headers: ApiService.authHeaders(token),
      body: jsonEncode({
        'title': _titleController.text,
        'participant_ids': ids,
      }),
    );

    if (!mounted) return;

    setState(() {
      _loading = false;
      _status = response.statusCode == 200
          ? 'Group chat created successfully.'
          : 'Unable to create group chat. Check the IDs and try again.';
    });

    if (response.statusCode == 200) {
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Group Chat')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Start a new group conversation',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Add participant IDs separated by commas, then create a title for your group.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Group title',
                hintText: 'e.g. Local hangout',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _idsController,
              decoration: const InputDecoration(
                labelText: 'Participant IDs',
                hintText: '1, 2, 3',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _createGroupChat,
              child: _loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Create group chat'),
            ),
            if (_status != null) ...[
              const SizedBox(height: 18),
              Text(
                _status!,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
