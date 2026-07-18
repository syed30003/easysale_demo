

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:app_settings/app_settings.dart';
import 'package:pos/config/language_provider.dart';


class BluetoothScannerService extends ChangeNotifier {
  bool _bluetoothEnabled = false;
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _connectedDevice;

  bool get bluetoothEnabled => _bluetoothEnabled;
  List<BluetoothDevice> get devices => _devices;
  BluetoothDevice? get connectedDevice => _connectedDevice;

  Future<void> checkBluetoothStatus() async {
    final state = await FlutterBluePlus.state.first;
    _bluetoothEnabled = state == BluetoothState.on;

    if (_bluetoothEnabled) {
      await scanDevices();
    } else {
      _devices.clear();
      _connectedDevice = null;
    }

    notifyListeners();
  }

  Future<void> openBluetoothSettings() async {
    AppSettings.openAppSettings(type: AppSettingsType.bluetooth);
    await Future.delayed(Duration(seconds: 2));
    await checkBluetoothStatus();
  }

  Future<void> scanDevices() async {
    _devices.clear();
    notifyListeners();

    await FlutterBluePlus.startScan(timeout: Duration(seconds: 4));
    FlutterBluePlus.scanResults.listen((results) {
      _devices = results.map((r) => r.device).toList();
      notifyListeners();
    });
  }

  Future<void> connectToScanner(BluetoothDevice device) async {
    try {
      await device.connect(autoConnect: true);
      _connectedDevice = device;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print("Failed to connect to scanner: $e");
      }
    }
  }

  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      await _connectedDevice!.disconnect();
      _connectedDevice = null;
      notifyListeners();
    }
  }
}

// Extracted reusable widget with a const constructor.
class ScannerOptionTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData? icon;
  final String selectedValue;
  final ValueChanged<String> onSelect;

  const ScannerOptionTile({
    super.key,
    required this.title,
    required this.value,
    this.icon,
    required this.selectedValue,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSelected = selectedValue == value;
    return Card(
      elevation: 0, // Removed shadow for a flatter, faster design.
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: icon != null ? Icon(icon, color: isSelected ? AppColors.primaryDarkColor : Colors.grey) : null,
        title: Text(title),
        trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.green) : null,
        onTap: () => onSelect(value),
      ),
    );
  }
}

class ScannerSettingsScreen extends StatefulWidget {
  const ScannerSettingsScreen({super.key});

  @override
  State<ScannerSettingsScreen> createState() => _ScannerSettingsScreenState();
}

class _ScannerSettingsScreenState extends State<ScannerSettingsScreen> {
  // Use ValueNotifier instead of setState for better performance.
  late final ValueNotifier<String> _selectedScannerNotifier;

  @override
  void initState() {
    super.initState();
    final box = Hive.box('settingsBox');
    final initialScanner = box.get('scanner_type', defaultValue: 'camera');
    _selectedScannerNotifier = ValueNotifier<String>(initialScanner);
  }

  void _saveScannerType(String type) {
    _selectedScannerNotifier.value = type;
    Hive.box('settingsBox').put('scanner_type', type);
  }

  @override
  void dispose() {
    _selectedScannerNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: 'scanner_settings'.tr,
      body: ValueListenableBuilder<String>(
        valueListenable: _selectedScannerNotifier,
        builder: (context, selectedScanner, child) {
          // Using ListView.builder for scalability, even with a few items.
          return ListView(
            children: [
              ScannerOptionTile(
                title: 'bluetooth_scanner'.tr,
                value: 'bluetooth',
                icon: Icons.bluetooth,
                selectedValue: selectedScanner,
                onSelect: _saveScannerType,
              ),
              if (selectedScanner == 'bluetooth') const _BluetoothSettingsLink(),
              ScannerOptionTile(
                title: 'camera_scanner'.tr,
                value: 'camera',
                icon: Icons.qr_code_scanner,
                selectedValue: selectedScanner,
                onSelect: _saveScannerType,
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

// A const, reusable widget for the settings link.
class _BluetoothSettingsLink extends StatelessWidget {
  const _BluetoothSettingsLink();

  @override
  Widget build(BuildContext context) {
    // Using a simple Row with minimal padding, avoiding deep trees.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: InkWell(
        onTap: () async {
          await AppSettings.openAppSettings(type: AppSettingsType.bluetooth);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.settings, color: AppColors.primaryDarkColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'open_bluetooth_settings'.tr,
                style: TextStyle(
                  color: AppColors.primaryDarkColor,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ... (rest of commented-out code remains the same)

// class BluetoothDeviceList extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     final scannerService = context.watch<BluetoothScannerService>();
//     scannerService.checkBluetoothStatus();
//     return Container(
//       height: 300,
//       child: Column(
//         children: [
//           ListTile(
//             title: Text("Available Devices"),
//             trailing: IconButton(
//               icon: const Icon(Icons.settings),
//               onPressed: () => scannerService.openBluetoothSettings(),
//             ),
//           ),
//           Expanded(
//             child: ListView.builder(
//               itemCount: scannerService.devices.length,
//               itemBuilder: (context, index) {
//                 final device = scannerService.devices[index];
//                 return ListTile(
//                   title: Text(device.name.isNotEmpty ? device.name : device.id.toString()),
//                   subtitle: Text(device.id.toString()),
//                   onTap: () async {
//                     await scannerService.connectToScanner(device);
//                     Navigator.pop(context);
//                   },
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});
  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  String scannerType = 'camera';
  final TextEditingController _bluetoothController = TextEditingController();
  bool isScanned = false;

  @override
  void initState() {
    super.initState();
    scannerType = Hive.box('settingsBox').get('scanner_type', defaultValue: 'camera');
    if (scannerType == 'wifi') {
      _startWifiListener();
    }
  }

  // Disposing controllers is crucial for performance.
  @override
  void dispose() {
    _bluetoothController.dispose();
    super.dispose();
  }

  Future<void> _startWifiListener() async {
    RawDatagramSocket.bind(InternetAddress.anyIPv4, 4210).then((socket) {
      socket.listen((event) {
        final datagram = socket.receive();
        if (datagram != null) {
          final barcode = String.fromCharCodes(datagram.data).trim();
          _handleScannedBarcode(barcode);
        }
      });
    });
  }

  void _handleScannedBarcode(String barcodeValue) async {
    if (isScanned) return;
    isScanned = true;
    if (kDebugMode) {
      print("Scanned Barcode: $barcodeValue");
    }
    // Play sound without awaiting it to avoid blocking the UI thread.
    AudioPlayer().play(AssetSource('scan_success.mp3'));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Scanned: $barcodeValue")),
      );
    }
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) isScanned = false;
    });
  }

  Widget _buildScannerByType() {
    switch (scannerType) {
      case 'camera':
        return MobileScanner(
          onDetect: (capture) {
            final barcode = capture.barcodes.firstOrNull;
            if (barcode != null && barcode.rawValue != null) {
              _handleScannedBarcode(barcode.rawValue!);
            }
          },
        );
      case 'bluetooth':
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _bluetoothController,
            autofocus: true,
            onSubmitted: (value) {
              _bluetoothController.clear();
              _handleScannedBarcode(value);
            },
            decoration:  InputDecoration(
              labelText: 'scan_using_bluetooth'.tr,
              border: OutlineInputBorder(),
            ),
          ),
        );
      case 'wifi':
        return  Center(child: Text('wifi_scanner_listening'.tr));
      default:
        return  Center(child: Text('invalid_scanner'.tr));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use const for static widgets.
      appBar: AppBar(title:  Text('scanner'.tr)),
      body: _buildScannerByType(),
    );
  }
}
