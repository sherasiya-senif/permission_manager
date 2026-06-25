import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'permission_manager.dart'; // adjust path

/// Visual copy for the denied view.
class PermissionDisplay {
  final String title;
  final String message;
  final IconData icon;

  const PermissionDisplay({
    required this.title,
    required this.message,
    required this.icon,
  });
}

class PermissionDeniedView extends StatelessWidget {
  final Permission permission;

  /// Fired when the user taps Grant.
  final VoidCallback onGrantPressed;
  final VoidCallback? onGoBack;

  /// Optional override. If provided, this is used instead of the registry.
  final PermissionDisplay? display;

  const PermissionDeniedView({
    super.key,
    required this.permission,
    required this.onGrantPressed,
    this.onGoBack,
    this.display,
  });

  // ---- Per-permission display registry -------------------------------------

  static final Map<Permission, PermissionDisplay> _displays = {
    Permission.camera: PermissionDisplay(
      title: 'Camera access needed',
      message: 'Allow camera access to take photos.',
      icon: Icons.camera_alt_outlined,
    ),
    Permission.microphone: PermissionDisplay(
      title: 'Microphone access needed',
      message: 'Allow microphone access to record audio.',
      icon: Icons.mic_none,
    ),
    Permission.locationAlways: PermissionDisplay(
      title: 'Location access needed',
      message: 'Allow background location to receive alerts.',
      icon: Icons.location_on_outlined,
    ),
    Permission.bluetoothConnect: PermissionDisplay(
      title: 'Bluetooth access needed',
      message: 'Allow Bluetooth to connect to your device.',
      icon: Icons.bluetooth,
    ),
    Permission.scheduleExactAlarm: PermissionDisplay(
      title: 'Alarm access needed',
      message: 'Allow exact alarms to remind you on time.',
      icon: Icons.alarm,
    ),
    Permission.activityRecognition: PermissionDisplay(
      title: 'Activity access needed',
      message: 'Allow physical activity access to track your steps.',
      icon: Icons.directions_run,
    ),
  };

  static const PermissionDisplay _fallback = PermissionDisplay(
    title: 'Permission required',
    message: 'This feature needs permission to continue.',
    icon: Icons.lock_outline,
  );

  /// Resolution order: explicit param → registry → fallback.
  PermissionDisplay get _resolved =>
      display ?? _displays[permission] ?? _fallback;

  // ---- UI -------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = _resolved;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(d.icon, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 20),
            Text(
              d.title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              d.message,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => (onGoBack ?? () => Navigator.of(context).maybePop())(),
                  child: const Text('Go Back'),
                ),
                const SizedBox(width: 16),
                FilledButton(
                  onPressed: onGrantPressed,
                  child: const Text('Grant'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}