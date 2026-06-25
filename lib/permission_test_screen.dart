import 'dart:io';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:permission_manager/core/permissionHandler/permission_manager.dart';
import 'package:permission_manager/permission_screen.dart';

class PermissionTestScreen extends StatefulWidget {
  const PermissionTestScreen({super.key});

  @override
  State<PermissionTestScreen> createState() => _PermissionTestScreenState();
}

class _PermissionTestScreenState extends State<PermissionTestScreen> {
  // The permissions we want test buttons for.
  final List<({String label, Permission permission})> _items = [
    (label: 'Camera', permission: Permission.camera),
    (label: 'Microphone', permission: Permission.microphone),
    (label: 'Background Location', permission: Permission.locationAlways),
    (label: 'Bluetooth', permission: Permission.bluetoothConnect),
    (label: 'Exact Alarm', permission: Permission.scheduleExactAlarm),
    (label: 'Location', permission: Permission.location),
    (label: 'Physical Activity', permission: Platform.isIOS ? Permission.sensors : Permission.activityRecognition),
  ];

  // Last result + current raw status, keyed by permission, for display.
  final Map<Permission, String> _lastResult = {};
  final Map<Permission, String> _currentStatus = {};

  Future<void> _trigger(Permission permission) async {
    final granted = await PermissionManager.ensure(context, permission);
    if (!mounted) return;
    setState(() {
      _lastResult[permission] = granted ? '✅ granted/usable' : '❌ not granted';
    });
    await _refreshStatus(permission);
  }

  Future<void> _refreshStatus(Permission permission) async {
    final status = await permission.status;
    if (!mounted) return;
    setState(() {
      _currentStatus[permission] = status.toString().split('.').last;
    });
  }

  Future<void> _refreshAll() async {
    for (final item in _items) {
      await _refreshStatus(item.permission);
    }
  }

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Permission Tester'),
        actions: [
          IconButton(
            onPressed: _refreshAll,
            icon: const Icon(Icons.refresh),
            tooltip: 'Re-check all statuses',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            ElevatedButton(onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CameraScreen()));
            }, child: Text("Camera")),
            ListView.separated(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = _items[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.label,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text('Current status: '
                            '${_currentStatus[item.permission] ?? '...'}'),
                        if (_lastResult[item.permission] != null)
                          Text('Last result: ${_lastResult[item.permission]}'),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: () => _trigger(item.permission),
                            child: const Text('Request'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}