import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:somio/services/auth_service.dart';
import 'package:somio/services/chat_service.dart';
import 'package:somio/screens/chat_screen.dart';
import 'package:somio/screens/location_screen.dart';
import 'package:somio/screens/group_chat_screen.dart';
import 'package:somio/models/nearby_user.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<NearbyUser> _nearbyUsers = [];
  bool _loading = false;
  String? _error;

  Future<void> _fetchNearby() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final url = Uri.parse('${dotenv.env['API_BASE_URL']}/api/users/nearby');

    setState(() {
      _loading = true;
      _error = null;
    });

    if (authService.token == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Authentication token is missing. Please log in again.';
      });
      return;
    }

    final response = await http.get(
      url.replace(queryParameters: {'radius': '5.0'}),
      headers: {
        'Authorization': 'Bearer ${authService.token}',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      _nearbyUsers
        ..clear()
        ..addAll(data.map((item) {
          return NearbyUser(
            id: item['id'],
            anonymousHandle: item['anonymous_handle'],
            distanceKm: (item['distance_km'] as num).toDouble(),
            interests: item['interests'] as String?,
          );
        }));
    } else if (mounted) {
      setState(() {
        _error = 'Unable to load nearby users right now.';
      });
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
    });
  }

  Future<void> _openChat(NearbyUser user) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    if (authService.token == null) return;

    final response = await ChatService(authService.token!).startChat(user.id);

    if (response.statusCode == 200) {
      final chatData = jsonDecode(response.body);
      final chatId = chatData['id'] as int;
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              ChatScreen(chatId: chatId, title: user.anonymousHandle),
        ),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to start chat.')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchNearby();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final theme = Theme.of(context);
    final handle = authService.handle ?? 'Explorer';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby'),
        actions: [
          IconButton(
            icon: const Icon(Icons.location_on_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LocationScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GroupChatScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            onPressed: () {
              authService.logout();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchNearby,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, $handle',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Find nearby anonymous friends and start private chats instantly.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                'Nearby users',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (_loading) ...[
              const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator())),
            ] else if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ] else if (_nearbyUsers.isEmpty) ...[
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text('No nearby users found yet',
                        style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 10),
                    Text(
                      'Tap refresh or share your location to discover people nearby.',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ] else ...[
              ..._nearbyUsers.map((user) {
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 18,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      child: Text(
                          user.anonymousHandle.substring(0, 1).toUpperCase()),
                    ),
                    title: Text(user.anonymousHandle,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 6),
                        Text('${user.distanceKm.toStringAsFixed(1)} km away'),
                        if (user.interests != null &&
                            user.interests!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6.0),
                            child: Chip(
                              label: Text(user.interests!),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.chat_bubble_outline),
                      onPressed: () => _openChat(user),
                    ),
                    onTap: () => _openChat(user),
                  ),
                );
              }),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchNearby,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh nearby users'),
            ),
          ],
        ),
      ),
    );
  }
}
