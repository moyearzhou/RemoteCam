import 'package:flutter/material.dart';
import 'screens/camera_remote_screen.dart';

void main() => runApp(const CameraRemoteApp());

class CameraRemoteApp extends StatelessWidget {
  const CameraRemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Camera Remote Control',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.black,
        useMaterial3: true,
      ),
      home: const CameraRemoteScreen(),
    );
  }
}
