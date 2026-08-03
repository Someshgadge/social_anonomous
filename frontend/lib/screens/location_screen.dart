import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:somio/services/api_service.dart';
import 'package:somio/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  bool _sharing = false;
  String? _status;

  Future<void> _updateLocation() async {
    setState(() {
      _sharing = true;
      _status = 'Requesting location…';
    });

    final authService = Provider.of<AuthService>(context, listen: false);
    final token = authService.token;

    final permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      setState(() {
        _status = 'Location permission denied';
        _sharing = false;
      });
      return;
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    if (token == null) {
      if (!mounted) return;
      setState(() {
        _sharing = false;
        _status = 'Authentication token is missing.';
      });
      return;
    }

    final response = await http.put(
      ApiService.endpoint('/api/users/location'),
      headers: ApiService.authHeaders(token),
      body: jsonEncode({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy.toInt(),
      }),
    );

    if (!mounted) return;
    setState(() {
      _sharing = false;
      _status = response.statusCode == 200
          ? 'Location successfully updated'
          : 'Unable to update location. Please try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Location Sharing')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: 6,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded,
                            color: theme.colorScheme.primary, size: 28),
                        const SizedBox(width: 12),
                        Text(
                          'Keep your nearby state updated',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Sharing your current position helps Somio surface active people close to you. Your privacy is still protected by anonymous handles.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _sharing ? null : _updateLocation,
              icon: _sharing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.my_location_rounded),
              label:
                  Text(_sharing ? 'Updating location…' : 'Share my location'),
            ),
            const SizedBox(height: 18),
            if (_status != null)
              Text(
                _status!,
                style: theme.textTheme.bodyLarge,
              ),
          ],
        ),
      ),
    );
  }
}
