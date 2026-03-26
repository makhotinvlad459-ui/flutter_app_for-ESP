import 'package:flutter/material.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class MenuScreen extends StatefulWidget {
  final String deviceId;
  final String deviceName;

  const MenuScreen({
    super.key,
    required this.deviceId,
    required this.deviceName,
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  Future<void> _openFolder() async {
    final directory = await getApplicationDocumentsDirectory();
    final driveBotDir = Directory('${directory.path}/DriveBot');
    if (!await driveBotDir.exists()) {
      await driveBotDir.create(recursive: true);
    }
    _showSnackBar('📁 Папка: ${driveBotDir.path}');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF8B0000),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 30),
                child: Column(
                  children: [
                    const Text(
                      '🚗 DriveBot',
                      style: TextStyle(
                        color: Color(0xFF8B0000),
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Управление машинкой',
                      style: TextStyle(color: Colors.grey[400], fontSize: 14),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A2A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: const Color(0xFF8B0000).withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.bluetooth_connected,
                        color: Color(0xFF8B0000), size: 48),
                    const SizedBox(height: 10),
                    Text(
                      widget.deviceName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.deviceId,
                      style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 12,
                          fontFamily: 'Courier New'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 15,
                  crossAxisSpacing: 15,
                  childAspectRatio: 1.1,
                  children: [
                    _buildMenuItem(
                      icon: '🎮',
                      title: 'Ручное\nуправление',
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          '/control',
                          arguments: {
                            'deviceId': widget.deviceId,
                            'deviceName': widget.deviceName,
                          },
                        );
                      },
                    ),
                    _buildMenuItem(
                      icon: '🤖',
                      title: 'Автономный\nрежим',
                      onTap: () => _showComingSoon(context),
                    ),
                    _buildMenuItem(
                      icon: '⚙️',
                      title: 'Настройки',
                      onTap: () => _showComingSoon(context),
                    ),
                    _buildMenuItem(
                      icon: '🖼️',
                      title: 'Фото',
                      onTap: _openFolder,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B0000),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.power_settings_new),
                      SizedBox(width: 12),
                      Text('ОТКЛЮЧИТЬСЯ',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required String icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4A1C2C), Color(0xFF2D0F1A)],
          ),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
              color: const Color(0xFF8B0000).withOpacity(0.5), width: 1),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF8B0000).withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(icon, style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                shadows: [
                  Shadow(
                      blurRadius: 4,
                      color: Colors.black26,
                      offset: Offset(1, 1))
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('В разработке'),
        backgroundColor: const Color(0xFF8B0000),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
