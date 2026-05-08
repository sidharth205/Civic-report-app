import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class CameraScreen extends StatefulWidget {
  final CameraDescription camera;

  const CameraScreen({
    super.key,
    required this.camera,
  });

  @override
  CameraScreenState createState() => CameraScreenState();
}

class CameraScreenState extends State<CameraScreen> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  bool _isProcessing = false;
  String? _statusMessage;
  bool _permissionsGranted = false;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    // Request location permissions
    var locationPermission = await Geolocator.checkPermission();
    if (locationPermission == LocationPermission.denied) {
      locationPermission = await Geolocator.requestPermission();
    }

    // Check camera permissions
    if (locationPermission != LocationPermission.deniedForever &&
        locationPermission != LocationPermission.denied) {
      // All permissions granted, proceed with camera initialization
      _controller = CameraController(
        widget.camera,
        ResolutionPreset.high,
      );
      try {
        _initializeControllerFuture = _controller.initialize();
        setState(() {
          _permissionsGranted = true;
          _statusMessage = "Permissions granted. Camera is ready.";
        });
      } on CameraException catch (e) {
        debugPrint('Camera permission denied: ${e.description}');
        setState(() {
          _permissionsGranted = false;
          _statusMessage = "Camera permission denied. Please grant access in app settings.";
        });
      }
    } else {
      setState(() {
        _permissionsGranted = false;
        _statusMessage = "Location permission denied. Please grant access in app settings.";
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _captureAndPrepare() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
    });

    try {
      await _initializeControllerFuture;
      final image = await _controller.takePicture();

      final Directory extDir = await getApplicationDocumentsDirectory();
      final String dirPath = '${extDir.path}/images';
      await Directory(dirPath).create(recursive: true);
      final String filePath = p.join(dirPath, '${DateTime.now().millisecondsSinceEpoch}.jpg');
      
      final File savedImage = await File(image.path).copy(filePath);
      
      if (context.mounted) {
        context.go('/citizen/process-image', extra: savedImage.path);
      }
    } catch (e) {
      debugPrint('Error capturing photo: $e');
      setState(() {
        _statusMessage = "Error capturing photo: $e";
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_permissionsGranted) {
      return Scaffold(
        appBar: AppBar(title: const Text("Permissions Required")),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _statusMessage ?? "Grant camera and location permissions to continue.",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _requestPermissions,
                child: const Text("Grant Permissions"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Stack(
              children: [
                CameraPreview(_controller),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: const BoxDecoration(color: Colors.black54),
                    child: _isProcessing
                        ? const CircularProgressIndicator(color: Colors.white)
                        : FloatingActionButton.extended(
                            onPressed: _captureAndPrepare,
                            label: const Text("Capture Image"),
                            icon: const Icon(Icons.camera),
                          ),
                  ),
                ),
              ],
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }
}
