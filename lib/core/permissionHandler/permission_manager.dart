import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Describes how ONE permission should behave — only the parts that differ.
class PermissionSpec {
  final String rationale; // shown before the OS prompt
  final String settingsMessage; // shown when blocked (must use Settings)
  final bool settingsOnly; // draw-over-apps, exact-alarm, etc.
  final List<Permission> prerequisites; // e.g. foreground loc before background
  final List<Permission> group; // e.g. bluetooth scan + connect together

  const PermissionSpec({
    required this.rationale,
    required this.settingsMessage,
    this.settingsOnly = false,
    this.prerequisites = const [],
    this.group = const [],
  });
}

class PermissionManager {
  PermissionManager._();

  /// Single source of truth. Add a new permission = add one entry here.
  static final Map<Permission, PermissionSpec> _specs = {
    Permission.camera: PermissionSpec(
      rationale: 'We need camera access so you can take photos.',
      settingsMessage: 'Camera is off. Enable it in Settings to take photos.',
    ),
    Permission.microphone: PermissionSpec(
      rationale: 'We need the microphone to record audio.',
      settingsMessage: 'Microphone is off. Enable it in Settings to record.',
    ),
    Permission.locationAlways: PermissionSpec(
      rationale: 'We use your location in the background to send alerts.',
      settingsMessage:
          'Background location is off. Set it to "Always" in Settings.',
      prerequisites: [Permission.locationWhenInUse],
    ),
    Permission.bluetoothConnect: PermissionSpec(
      rationale: 'We need Bluetooth to connect to your device.',
      settingsMessage: 'Bluetooth permission is off. Enable it in Settings.',
      group: [Permission.bluetoothScan, Permission.bluetoothConnect],
    ),
    Permission.scheduleExactAlarm: PermissionSpec(
      rationale: 'We need exact alarms to remind you on time.',
      settingsMessage: 'Enable exact alarms for this app in Settings.',
      settingsOnly: true,
    ),
    Permission.activityRecognition: PermissionSpec(
      rationale: 'We use physical activity data to track your steps and movement.',
      settingsMessage: 'Physical activity access is off. Enable it in Settings to track movement.',
    ),
  };

  /// Fallback so a missing entry never crashes — it just uses generic copy.
  static const PermissionSpec _fallback = PermissionSpec(
    rationale: 'This feature needs a permission to continue.',
    settingsMessage: 'Please enable this permission in Settings.',
  );

  static PermissionSpec _specOf(Permission p) => _specs[p] ?? _fallback;

  /// True if the OS indicates we've already asked once and should now
  /// explain before the (final) prompt. Android-only signal; iOS returns false.
  static Future<bool> _shouldPrime(List<Permission> perms) async {
    for (final p in perms) {
      if (await p.shouldShowRequestRationale) return true;
    }
    return false;
  }

  /// The one-liner. Handles request, re-ask, prerequisites, groups,
  /// settings-only permissions, and the blocked → Settings flow.
  /// Returns true only when the permission is usable (granted or limited).
  /// for Physical Activity Permission => Platform.isIOS ? Permission.sensors : Permission.activityRecognition
  static Future<bool> ensure(
    BuildContext context,
    Permission permission, {
    bool showRationale = true,
  }) async {
    final spec = _specOf(permission);
    // final rationaleEnabled = showRationale ?? spec.showRationale;

    // 1. Prerequisites first (e.g. foreground location before background).
    for (final pre in spec.prerequisites) {
      if (!await ensure(context, pre)) return false;
      if (!context.mounted) return false;
    }

    // 2. Settings-only permissions never show a runtime dialog.
    if (spec.settingsOnly) {
      if (await permission.status.isGranted) return true;
      return _settingsFlow(context, permission, spec);
    }

    // 3. One unified path for both single and grouped permissions.
    final targets = spec.group.isNotEmpty
        ? spec.group
        : <Permission>[permission];

    if (await _allSatisfied(targets)) return true;

    // Already blocked → straight to Settings, no point prompting.
    if (await _anyBlocked(targets)) {
      return _settingsFlow(context, permission, spec);
    }

    // 4. Prime ONLY on the second+ attempt (the last chance before Settings),
    //    and only if rationale is enabled at all.
    final shouldPrime = showRationale && await _shouldPrime(targets);
    if (shouldPrime) {
      if (!await _confirm(
        context,
        spec.rationale,
        confirm: 'Continue',
        cancel: 'Not now',
      )) {
        return false;
      }
      if (!context.mounted) return false;
    }

    await targets.request();

    if (await _allSatisfied(targets)) return true;

    // Turned into a blocked state during the prompt.
    if (context.mounted && await _anyBlocked(targets)) {
      return _settingsFlow(context, permission, spec);
    }
    return false; // plain denied — caller can simply do nothing / retry later
  }

  // ---- status helpers -------------------------------------------------------

  static Future<bool> _allSatisfied(List<Permission> perms) async {
    for (final p in perms) {
      final s = await p.status;
      if (!(s.isGranted || s.isLimited)) return false;
    }
    return true;
  }

  static Future<bool> _anyBlocked(List<Permission> perms) async {
    for (final p in perms) {
      final s = await p.status;
      if (s.isPermanentlyDenied || s.isRestricted) return true;
    }
    return false;
  }

  // ---- UI -------------------------------------------------------------------

  static Future<bool> _settingsFlow(
    BuildContext context,
    Permission permission,
    PermissionSpec spec,
  ) async {
    if (!context.mounted) return false;
    final go = await _confirm(
      context,
      spec.settingsMessage,
      confirm: 'Open Settings',
      cancel: 'Cancel',
    );
    if (!go) return false;

    await openAppSettings();
    // The OS may not report the new status immediately after returning,
    // so we re-check once; callers needing certainty can re-call ensure().
    return _allSatisfied(spec.group.isNotEmpty ? spec.group : [permission]);
  }

  /// Single dialog used for both rationale and settings prompts.
  static Future<bool> _confirm(
    BuildContext context,
    String message, {
    required String confirm,
    required String cancel,
  }) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(confirm),
              ),
            ],
          ),
        ) ??
        false;
  }
}
