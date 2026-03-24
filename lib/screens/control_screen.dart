import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../services/udp_service.dart';

class ControlScreen extends StatefulWidget {
  final String deviceId;
  final String deviceName;

  const ControlScreen({
    super.key,
    required this.deviceId,
    required this.deviceName,
  });

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen>
    with WidgetsBindingObserver {
  WebViewController? _webViewController;
  final UdpService _udpService = UdpService();
  bool _isLoading = true;
  bool _isMenuOpen = false;
  bool _wifiConnected = false;

  // Состояния кнопок
  bool isHornActive = false;
  bool isLightsActive = false;
  bool isRadioActive = false;
  bool isRecording = false;

  // Движение
  bool forwardPressed = false;
  bool backwardPressed = false;
  bool leftPressed = false;
  bool rightPressed = false;

  final String _streamUrl = 'http://192.168.4.1:81/stream';
  final String _captureUrl = 'http://192.168.4.1:81/capture';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _udpService.start();
    _checkWifiAndInit();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    });
  }

  Future<void> _checkWifiAndInit() async {
    for (int i = 0; i < 10; i++) {
      try {
        final info = NetworkInfo();
        final wifiName = await info.getWifiName();
        if (wifiName != null && wifiName.contains('DriveBot_CAM')) {
          _wifiConnected = true;
          break;
        }
      } catch (e) {}
      await Future.delayed(const Duration(milliseconds: 500));
    }
    _initWebView();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && _webViewController != null) {
      Future.delayed(const Duration(milliseconds: 500), () {
        _webViewController?.reload();
      });
    }
  }

  void _initWebView() {
    final String htmlContent = '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no, viewport-fit=cover">
        <style>
            * { margin: 0; padding: 0; box-sizing: border-box; }
            body { background: black; overflow: hidden; }
            .container {
                position: fixed;
                top: 0;
                left: 0;
                width: 100%;
                height: 100%;
                display: flex;
                justify-content: center;
                align-items: center;
                background: black;
            }
            img { width: 100%; height: 100%; object-fit: cover; }
        </style>
    </head>
    <body>
        <div class="container">
            <img id="videoImg" src="$_streamUrl" />
        </div>
        <script>
            var img = document.getElementById('videoImg');
            img.onerror = function() {
                setTimeout(function() {
                    img.src = "$_streamUrl?t=" + new Date().getTime();
                }, 1000);
            };
        </script>
    </body>
    </html>
    ''';

    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setUserAgent('Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36')
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() => _isLoading = true);
          },
          onPageFinished: (String url) {
            setState(() => _isLoading = false);
          },
          onWebResourceError: (WebResourceError error) {
            setState(() => _isLoading = false);
          },
        ),
      )
      ..loadHtmlString(htmlContent);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _udpService.dispose();
    super.dispose();
  }

  void _sendCommand(String command) {
    _udpService.sendCommand(command);
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF8B0000), // темно-красный
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Функция для фото
  Future<void> _takePhoto() async {
    if (!_wifiConnected) {
      _showSnackBar('❌ Нет подключения к WiFi');
      return;
    }

    try {
      _showSnackBar('📸 Делаем фото...');

      final response = await http
          .get(
            Uri.parse(_captureUrl),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final fileName = 'drivebot_$timestamp.jpg';

        // Сохраняем в папку DriveBot
        final directory = await getApplicationDocumentsDirectory();
        final driveBotDir = Directory('${directory.path}/DriveBot');
        if (!await driveBotDir.exists()) {
          await driveBotDir.create(recursive: true);
        }
        final filePath = '${driveBotDir.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        _showSnackBar('📸 Фото сохранено в папку DriveBot');
      } else {
        _showSnackBar('❌ Ошибка: ${response.statusCode}');
      }
    } catch (e) {
      print('Ошибка фото: $e');
      _showSnackBar('❌ Ошибка: $e');
    }
  }

  void _handleMovement(String direction, bool isPressed) {
    setState(() {
      switch (direction) {
        case 'forward':
          forwardPressed = isPressed;
          break;
        case 'backward':
          backwardPressed = isPressed;
          break;
        case 'left':
          leftPressed = isPressed;
          break;
        case 'right':
          rightPressed = isPressed;
          break;
      }
    });

    String command = 'STOP';
    if (forwardPressed && leftPressed)
      command = 'FORWARD_LEFT';
    else if (forwardPressed && rightPressed)
      command = 'FORWARD_RIGHT';
    else if (backwardPressed && leftPressed)
      command = 'BACKWARD_LEFT';
    else if (backwardPressed && rightPressed)
      command = 'BACKWARD_RIGHT';
    else if (forwardPressed)
      command = 'FORWARD';
    else if (backwardPressed)
      command = 'BACKWARD';
    else if (leftPressed)
      command = 'LEFT';
    else if (rightPressed) command = 'RIGHT';

    _sendCommand(command);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (_webViewController != null)
            Positioned.fill(
              child: WebViewWidget(controller: _webViewController!),
            ),

          if (_isLoading && _webViewController != null)
            Container(
              color: Colors.black.withOpacity(0.7),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF8B0000)),
              ),
            ),

          if (!_wifiConnected)
            Container(
              color: Colors.black.withOpacity(0.8),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off, color: Colors.white54, size: 50),
                    const SizedBox(height: 16),
                    const Text(
                      'Подключитесь к WiFi DriveBot_CAM',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        _checkWifiAndInit();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B0000),
                      ),
                      child: const Text('ПРОВЕРИТЬ'),
                    ),
                  ],
                ),
              ),
            ),

          // Верхняя панель
          Positioned(
            top: 40,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Text(
                  widget.deviceName.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    letterSpacing: 1.2,
                    shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),

          // Кнопка меню внизу
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: () => setState(() => _isMenuOpen = !_isMenuOpen),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                        color: const Color(0xFF8B0000).withOpacity(0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isMenuOpen
                            ? Icons.keyboard_arrow_down
                            : Icons.keyboard_arrow_up,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'УПРАВЛЕНИЕ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        _isMenuOpen ? Icons.close : Icons.menu,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Выпадающее меню
          if (_isMenuOpen)
            Positioned(
              bottom: 70,
              left: 0,
              right: 0,
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildMenuItem(
                      icon: Icons.volume_up,
                      isActive: isHornActive,
                      onTap: () {
                        setState(() => isHornActive = !isHornActive);
                        _sendCommand(isHornActive ? 'HORN_ON' : 'HORN_OFF');
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildMenuItem(
                      icon: Icons.lightbulb,
                      isActive: isLightsActive,
                      onTap: () {
                        _sendCommand('LIGHTS_BLINK');
                      },
                      onLongPress: () {
                        setState(() => isLightsActive = !isLightsActive);
                        _sendCommand(
                            isLightsActive ? 'LIGHTS_ON' : 'LIGHTS_OFF');
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildMenuItem(
                      icon: Icons.radio,
                      isActive: isRadioActive,
                      onTap: () {
                        setState(() => isRadioActive = !isRadioActive);
                        _sendCommand(isRadioActive ? 'RADIO_ON' : 'RADIO_OFF');
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildMenuItem(
                      icon: Icons.fiber_manual_record,
                      isActive: isRecording,
                      isRed: true,
                      onTap: () {
                        setState(() => isRecording = !isRecording);
                        _showSnackBar('⏺ Запись в разработке');
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildMenuItem(
                      icon: Icons.camera_alt,
                      isActive: false,
                      onTap: _takePhoto,
                    ),
                  ],
                ),
              ),
            ),

          // Кнопки движения
          Positioned(
            left: 16,
            bottom: 100,
            child: Column(
              children: [
                _buildMovementButton(
                  Icons.keyboard_arrow_up,
                  onDown: () => _handleMovement('forward', true),
                  onUp: () => _handleMovement('forward', false),
                  isPressed: forwardPressed,
                ),
                const SizedBox(height: 16),
                _buildMovementButton(
                  Icons.keyboard_arrow_down,
                  onDown: () => _handleMovement('backward', true),
                  onUp: () => _handleMovement('backward', false),
                  isPressed: backwardPressed,
                ),
              ],
            ),
          ),

          Positioned(
            right: 16,
            bottom: 100,
            child: Row(
              children: [
                _buildMovementButton(
                  Icons.keyboard_arrow_left,
                  onDown: () => _handleMovement('left', true),
                  onUp: () => _handleMovement('left', false),
                  isPressed: leftPressed,
                ),
                const SizedBox(width: 16),
                _buildMovementButton(
                  Icons.keyboard_arrow_right,
                  onDown: () => _handleMovement('right', true),
                  onUp: () => _handleMovement('right', false),
                  isPressed: rightPressed,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
    bool isRed = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isActive
              ? (isRed ? Colors.red : const Color(0xFF8B0000))
              : Colors.transparent,
          shape: BoxShape.circle,
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: (isRed ? Colors.red : const Color(0xFF8B0000))
                        .withOpacity(0.5),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          color: isActive ? Colors.white : Colors.white54,
          size: 28,
        ),
      ),
    );
  }

  Widget _buildMovementButton(IconData icon,
      {VoidCallback? onDown, VoidCallback? onUp, bool isPressed = false}) {
    return GestureDetector(
      onTapDown: (_) => onDown?.call(),
      onTapUp: (_) => onUp?.call(),
      onTapCancel: () => onUp?.call(),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: isPressed
              ? const Color(0xFF8B0000)
              : Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
          boxShadow: isPressed
              ? [
                  BoxShadow(
                    color: const Color(0xFF8B0000).withOpacity(0.5),
                    blurRadius: 15,
                  ),
                ]
              : null,
        ),
        child: Icon(icon, color: Colors.white, size: 32),
      ),
    );
  }
}
