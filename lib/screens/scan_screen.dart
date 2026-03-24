import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final flutterReactiveBle = FlutterReactiveBle();
  List<DiscoveredDevice> devices = [];
  bool isScanning = false;
  bool isBluetoothOn = true;
  String? errorMessage;

  StreamSubscription? _scanSubscription;

  @override
  void initState() {
    super.initState();
    checkPermissionsAndBluetooth();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }

  Future<void> checkPermissionsAndBluetooth() async {
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    await Permission.location.request();

    flutterReactiveBle.statusStream.listen((status) {
      setState(() {
        isBluetoothOn = status == BleStatus.ready;
      });

      if (status == BleStatus.ready) {
        startScan();
      }
    });
  }

  void startScan() {
    if (!isBluetoothOn) {
      setState(() {
        errorMessage = 'Включите Bluetooth';
      });
      return;
    }

    setState(() {
      isScanning = true;
      devices.clear();
      errorMessage = null;
    });

    _scanSubscription = flutterReactiveBle.scanForDevices(
      withServices: [],
      scanMode: ScanMode.balanced,
    ).listen((device) {
      if (device.name.toLowerCase().contains('drivebot')) {
        setState(() {
          final exists = devices.any((d) => d.id == device.id);
          if (!exists) {
            devices.add(device);
          }
        });
      }
    }, onError: (error) {
      setState(() {
        errorMessage = 'Ошибка сканирования: $error';
        isScanning = false;
      });
    });

    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        stopScan();
      }
    });
  }

  void stopScan() {
    _scanSubscription?.cancel();
    _scanSubscription = null;
    setState(() {
      isScanning = false;
    });
  }

  void connectToDevice(DiscoveredDevice device) async {
    setState(() {
      errorMessage = 'Подключение к ${device.name}...';
    });

    try {
      final connection = await flutterReactiveBle.connectToDevice(
        id: device.id,
        connectionTimeout: const Duration(seconds: 3),
      );

      if (!mounted) return;

      Navigator.pushNamed(
        context,
        '/menu',
        arguments: {
          'deviceId': device.id,
          'deviceName': device.name,
        },
      );
    } catch (e) {
      setState(() {
        errorMessage = 'Ошибка подключения: $e';
      });
    }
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
              // Заголовок
              Container(
                margin: const EdgeInsets.only(bottom: 25),
                child: Column(
                  children: [
                    const Text(
                      '🚗 DriveBot',
                      style: TextStyle(
                        color: Color(0xFFFF4444),
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Управление машинкой через Bluetooth BLE',
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // Статус Bluetooth
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A2A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[800]!),
                ),
                child: Column(
                  children: [
                    Icon(
                      isBluetoothOn
                          ? Icons.bluetooth
                          : Icons.bluetooth_disabled,
                      color: isBluetoothOn
                          ? const Color(0xFF00FF88)
                          : const Color(0xFFFF4444),
                      size: 48,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isBluetoothOn
                          ? 'Bluetooth включен'
                          : 'Bluetooth выключен',
                      style: TextStyle(
                        color: isBluetoothOn
                            ? const Color(0xFF00FF88)
                            : const Color(0xFFFF4444),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // Заголовок списка устройств
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'НАЙДЕННЫЕ УСТРОЙСТВА',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0x33FF4444),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${devices.length}',
                      style: const TextStyle(
                        color: Color(0xFFFF4444),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              // Список устройств
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A2A2A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[800]!),
                  ),
                  child: devices.isEmpty && !isScanning
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.search_off,
                                color: Color(0xFF666666),
                                size: 48,
                              ),
                              const SizedBox(height: 15),
                              Text(
                                'Нажмите "НАЙТИ УСТРОЙСТВА" для поиска',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(15),
                          itemCount: devices.length,
                          itemBuilder: (context, index) {
                            final device = devices[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: const Color(0xFF333333),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey[700]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.bluetooth_drive,
                                        color: Color(0xFFFF4444),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          device.name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF00CC66),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'DriveBot ✅',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        device.id,
                                        style: TextStyle(
                                          color: Colors.grey[400],
                                          fontSize: 12,
                                          fontFamily: 'Courier New',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: isScanning
                                              ? null
                                              : () => connectToDevice(device),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFFFF4444),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 12),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          child: const Text('ПОДКЛЮЧИТЬ'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ),

              const SizedBox(height: 20),

              // Кнопка сканирования
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isBluetoothOn
                      ? (isScanning ? stopScan : startScan)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isScanning
                        ? const Color(0xFFFFAA00)
                        : const Color(0xFFFF4444),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    disabledBackgroundColor: Colors.grey[600],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(isScanning ? Icons.stop : Icons.search),
                      const SizedBox(width: 12),
                      Text(
                        isScanning ? 'ОСТАНОВИТЬ' : 'НАЙТИ УСТРОЙСТВА',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 15),
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(color: Color(0xFFFF4444)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
