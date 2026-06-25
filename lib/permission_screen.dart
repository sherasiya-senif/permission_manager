import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:permission_manager/core/permissionHandler/permission_denied_view.dart';
import 'package:permission_manager/core/permissionHandler/permission_manager.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  bool _granted = false;
  bool _resolving = true;

  @override
  void initState() {
    super.initState();
    _gate();
  }

  Future<void> _gate() async {
    final ok = await PermissionManager.ensure(context, Permission.camera);
    if (!mounted) return;
    setState(() {
      _granted = ok;
      _resolving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_resolving) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_granted) {
      return Scaffold(
        body: PermissionDeniedView(
          permission: Permission.camera,
          onGrantPressed: () async {
            _gate();
          }
          // display: PermissionDisplay(title: title, message: message, icon: icon),
        ),
      );
    }
    return const Scaffold(
      body: Center(child: Text("Camera Working...", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),),),
    );
  }
}