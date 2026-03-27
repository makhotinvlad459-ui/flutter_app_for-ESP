import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'screens/scan_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/control_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Permission.storage.request();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DriveBot',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        primaryColor: const Color(0xFFFF4444),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const ScanScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/menu') {
          final args = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (context) => MenuScreen(
              deviceId: args['deviceId'],
              deviceName: args['deviceName'],
            ),
          );
        }
        if (settings.name == '/control') {
          final args = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (context) => ControlScreen(
              deviceId: args['deviceId'],
              deviceName: args['deviceName'],
            ),
          );
        }
        return null;
      },
    );
  }
}
