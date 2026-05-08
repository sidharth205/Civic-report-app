import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:camera/camera.dart';

import 'home_screen.dart';
import 'citizen_dashboard.dart';
import 'camera_screen.dart';
import 'image_processing_screen.dart';
import 'my_issues_screen.dart'; // New import

late CameraDescription firstCamera;

final _router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
      routes: [
        GoRoute(
          path: 'citizen',
          builder: (context, state) => const CitizenDashboardScreen(),
          routes: [
            GoRoute(
              path: 'report-issue',
              builder: (context, state) => CameraScreen(camera: firstCamera),
            ),
            GoRoute(
              path: 'process-image',
              builder: (context, state) {
                final imagePath = state.extra as String?;
                if (imagePath == null) {
                  return const Text('Error: No image provided.');
                }
                return ImageProcessingScreen(imagePath: imagePath);
              },
            ),
            GoRoute(
              path: 'my-issues',
              builder: (context, state) => const MyIssuesScreen(),
            ),
          ],
        ),
        GoRoute(
          path: 'supervisor',
          builder: (context, state) => const Center(child: Text("Supervisor Dashboard (Coming Soon)")),
        ),
      ],
    ),
  ],
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cameras = await availableCameras();
  firstCamera = cameras.first;

  runApp(
    MaterialApp.router(
      routerConfig: _router,
      title: 'Civic Report App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
    ),
  );
}