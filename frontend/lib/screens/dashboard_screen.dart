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

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final colorScheme = Theme.of(context).colorScheme;
    final titles = ['Discover', 'Chats', 'Profile'];

    final pages = [
      const DiscoverTab(),
      ChatsTab(onCreateGroup: _openGroupChat),
      ProfileTab(
        userHandle: authService.handle ?? 'Anonymous',
        onShareLocation: _openLocation,
        onCreateGroupChat: _openGroupChat,
        onLogout: () {
          authService.logout();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        elevation: 0,
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () {
                final discoverState = DiscoverTab.of(context);
                discoverState?.fetchNearby();
              },
              tooltip: 'Refresh nearby users',
            ),
        ],
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
      backgroundColor: colorScheme.surface,
    );
  }

  void _openGroupChat() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const GroupChatScreen()),
    );
  }

  void _openLocation() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LocationScreen()),
    );
  }
}

class DiscoverTab extends StatefulWidget {
  const DiscoverTab({super.key});

  static DiscoverTabState? of(BuildContext context) {
    return context.findAncestorStateOfType<DiscoverTabState>();
  }

  @override
  State<DiscoverTab> createState() => DiscoverTabState();
}

class DiscoverTabState extends State<DiscoverTab>
    with AutomaticKeepAliveClientMixin {
  final List<NearbyUser> _nearbyUsers = [];
  bool _loading = false;
  String? _error;

  Future<void> fetchNearby() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final url = Uri.parse('${dotenv.env['API_BASE_URL']}/api/users/nearby');

    setState(() {
      _loading = true;
      _error = null;
    });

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
    } else {
      _error = 'Unable to load nearby users. Please try again later.';
    }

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
        const SnackBar(content: Text('Unable to start chat.')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    fetchNearby();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: fetchNearby,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Discover nearby people',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Browse anonymous users near you and start a private conversation with one tap.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_loading)
            const SizedBox(
              height: 150,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            )
          else if (_nearbyUsers.isEmpty)
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      'No nearby users found',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Try sharing your location or refresh the list to find people near you.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          else
            ..._nearbyUsers.map((user) {
              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 18,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    child: Text(user.anonymousHandle.isNotEmpty
                        ? user.anonymousHandle[0].toUpperCase()
                        : '?'),
                  ),
                  title: Text(
                    user.anonymousHandle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),
                      Text('${user.distanceKm.toStringAsFixed(1)} km away'),
                      if (user.interests != null && user.interests!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Chip(
                            label: Text(user.interests!),
                            backgroundColor: theme.colorScheme.primaryContainer,
                          ),
                        ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.chat_bubble_rounded),
                    onPressed: () => _openChat(user),
                  ),
                  onTap: () => _openChat(user),
                ),
              );
            }),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

class ChatsTab extends StatelessWidget {
  final VoidCallback onCreateGroup;

  const ChatsTab({super.key, required this.onCreateGroup});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your conversations',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Active chats will appear here once you start a conversation.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 72,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'No chats yet',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Start a conversation with someone nearby or create a group chat.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onCreateGroup,
                    child: const Text('Create group chat'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileTab extends StatelessWidget {
  final String userHandle;
  final VoidCallback onShareLocation;
  final VoidCallback onCreateGroupChat;
  final VoidCallback onLogout;

  const ProfileTab({
    super.key,
    required this.userHandle,
    required this.onShareLocation,
    required this.onCreateGroupChat,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          elevation: 6,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profile',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Anonymous handle',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  userHandle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your account stays anonymous while you discover nearby users and join group chats.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        ListTile(
          leading:
              Icon(Icons.location_on_rounded, color: theme.colorScheme.primary),
          title: const Text('Share location'),
          subtitle:
              const Text('Update nearby visibility and discover more people.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: onShareLocation,
        ),
        ListTile(
          leading:
              Icon(Icons.group_add_rounded, color: theme.colorScheme.primary),
          title: const Text('Create group chat'),
          subtitle:
              const Text('Start a shared conversation with multiple people.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: onCreateGroupChat,
        ),
        const SizedBox(height: 20),
        FilledButton.tonalIcon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Logout'),
        ),
      ],
    );
  }
}
