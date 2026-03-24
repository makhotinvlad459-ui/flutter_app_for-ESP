import 'dart:io';
import 'dart:typed_data';

class UdpService {
  static const int UDP_PORT = 8080;
  static const String ROBOT_IP = '192.168.4.1';

  RawDatagramSocket? _socket;
  bool _isRunning = false;

  Future<void> start() async {
    if (_isRunning) return;
    try {
      _socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      _isRunning = true;
      print("🚀 UDP сервис запущен на порту $UDP_PORT");
    } catch (e) {
      print("❌ Ошибка запуска UDP: $e");
    }
  }

  // Отправка строковой команды (как ждет ESP32)
  void sendCommand(String command) {
    if (_socket != null && _isRunning) {
      final data = Uint8List.fromList(command.codeUnits);
      _socket!.send(data, InternetAddress(ROBOT_IP), UDP_PORT);
      print("📤 Отправлена UDP команда: $command");
    }
  }

  void stop() {
    _isRunning = false;
    _socket?.close();
    _socket = null;
  }

  void dispose() => stop();
}
