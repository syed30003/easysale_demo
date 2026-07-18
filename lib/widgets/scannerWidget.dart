import 'dart:io';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:hive/hive.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pos/config/language_provider.dart';
import '../config/AppColors.dart';

class CommonMultipleBarcodeScannerDialog extends StatefulWidget {
  final String scannerType;
   CommonMultipleBarcodeScannerDialog({super.key, required this.scannerType});

  @override
  State<CommonMultipleBarcodeScannerDialog> createState() =>
      _CommonMultipleBarcodeScannerDialogState();
}

class _CommonMultipleBarcodeScannerDialogState
    extends State<CommonMultipleBarcodeScannerDialog> {
  final TextEditingController _bluetoothController = TextEditingController();
  final FocusNode _bluetoothFocusNode = FocusNode();
  // Use ValueNotifier instead of setState for list updates
  final ValueNotifier<List<String>> _scannedBarcodes = ValueNotifier([]);
  RawDatagramSocket? udpSocket;
  final ValueNotifier<bool> _hasShownMessage = ValueNotifier(false);
  // Use ValueNotifier to control camera state without rebuilding the whole widget
  final ValueNotifier<bool> _isCameraPaused = ValueNotifier(true);
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    if (widget.scannerType == 'wifi') _startWifiListener();
    if (widget.scannerType == 'bluetooth') {
      Future.delayed( Duration(milliseconds: 300), () {
        _bluetoothFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    udpSocket?.close();
    _bluetoothFocusNode.dispose();
    _bluetoothController.dispose();
    _scannedBarcodes.dispose();
    _hasShownMessage.dispose();
    _isCameraPaused.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _addBarcode(String barcode) {
    final trimmedBarcode = barcode.trim();
    if (trimmedBarcode.isEmpty) {
      _isCameraPaused.value = true;
      return;
    }
    _scannedBarcodes.value = [..._scannedBarcodes.value, trimmedBarcode];
    if (widget.scannerType == 'bluetooth') {
      _bluetoothController.clear();
      _bluetoothFocusNode.requestFocus();
    } else if (widget.scannerType == 'camera') {
      _isCameraPaused.value = true;
    }
    _audioPlayer.play(AssetSource('scan_success.mp3'));
  }


  void _returnScannedData() {
    Navigator.pop(context, _scannedBarcodes.value);
  }

  void _startWifiListener() async {
    udpSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 4210);
    udpSocket!.listen((event) {
      final datagram = udpSocket!.receive();
      if (datagram != null) {
        final barcode = String.fromCharCodes(datagram.data).trim();
        _addBarcode(barcode);
      }
    });
  }

  Widget _buildScannerWidget() {
    switch (widget.scannerType) {
      case 'camera':
        return Column(
          children: <Widget>[
            Expanded(
              child: MobileScanner(
                controller: MobileScannerController(
                  detectionSpeed: DetectionSpeed.normal,
                  facing: CameraFacing.back,
                ),
                onDetect: (capture) async {
                   if (_isCameraPaused.value) return;
                   final barcode = capture.barcodes.firstOrNull;
                   if (barcode?.rawValue == null) return;

                   if (barcode!.format == BarcodeFormat.qrCode) {
                     if (!_hasShownMessage.value) {
                       _hasShownMessage.value = true;
                       ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                           content: Text("QR codes are not supported."),
                           backgroundColor: Colors.red,
                         ),
                       );
                       await Future.delayed( Duration(seconds: 2));
                       _hasShownMessage.value = false;
                     }
                     return;
                   }
                   _addBarcode(barcode.rawValue!);
                },
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _isCameraPaused,
              builder: (context, isPaused, child) {
                if (!isPaused) return  SizedBox.shrink();
                return Padding(
                  padding:  EdgeInsets.only(top: 20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      ReusableButton(
                        label: "Scan",
                        backgroundColor: AppColors.primaryDarkColor,
                        onPressed: () => _isCameraPaused.value = false,
                      ),
                      ReusableButton(
                        label: "OK",
                        icon: Icons.check_circle_outline,
                        backgroundColor: AppColors.successColor,
                        onPressed: _returnScannedData,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        );

      case 'bluetooth':
        return Column(
          children: [
            TextField(
              controller: _bluetoothController,
              focusNode: _bluetoothFocusNode,
              autofocus: true,
              onSubmitted: (value) {
                _addBarcode(value);
              },
              decoration:  InputDecoration(
                labelText: 'scan_using_bluetooth'.tr,
                border: OutlineInputBorder(),
              ),
            ),
             SizedBox(height: 16),
            ElevatedButton(
              onPressed: _returnScannedData,
              child:  Text("OK"),
            ),
          ],
        );

      case 'wifi':
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
             Text("Listening for Wi-Fi scanner on port 4210..."),
             SizedBox(height: 16),
            ElevatedButton(
              onPressed: _returnScannedData,
              child: Text("OK"),
            ),
          ],
        );

      default:
        return  Center(child: Text("Invalid scanner type"));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding:  EdgeInsets.all(16.0),
      child: Padding(
        padding:  EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            Expanded(child: _buildScannerWidget()),
             SizedBox(height: 10),
            ValueListenableBuilder<List<String>>(
              valueListenable: _scannedBarcodes,
              builder: (context, barcodes, child) {
                if (barcodes.isEmpty) return  SizedBox.shrink();
                return SizedBox(
                  height: 100, // rain the height of the list
                  child: ListView.builder(
                    itemCount: barcodes.length,
                    itemBuilder: (context, index) {
                      final barcode = barcodes[index];
                      return ListTile(
                        dense: true,
                        title: Text(barcode),
                        trailing: IconButton(
                          icon:  Icon(Icons.close, color: Colors.red),
                          onPressed: () {
                            _scannedBarcodes.value = List.from(_scannedBarcodes.value)..removeAt(index);
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class CommonBarcodeScannerDialog extends StatefulWidget {
  final String scannerType;
   CommonBarcodeScannerDialog({super.key, required this.scannerType});

  @override
  State<CommonBarcodeScannerDialog> createState() => _CommonBarcodeScannerDialogState();
}

class _CommonBarcodeScannerDialogState extends State<CommonBarcodeScannerDialog> {
  final TextEditingController _bluetoothController = TextEditingController();
  final FocusNode _bluetoothFocusNode = FocusNode();
  final ValueNotifier<bool> _hasShownMessage = ValueNotifier(false);
  RawDatagramSocket? udpSocket;

  @override
  void initState() {
    super.initState();
    if (widget.scannerType == 'wifi') _startWifiListener();
    if (widget.scannerType == 'bluetooth') {
      Future.delayed(Duration(milliseconds: 300), () {
        _bluetoothFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    udpSocket?.close();
    _bluetoothFocusNode.dispose();
    _bluetoothController.dispose();
    _hasShownMessage.dispose();
    super.dispose();
  }

  void _returnBarcode(String barcode) {
    if (barcode.trim().isEmpty) return;
    Navigator.pop(context, barcode.trim());
  }

  void _startWifiListener() async {
    udpSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 4210);
    udpSocket!.listen((event) {
      final datagram = udpSocket!.receive();
      if (datagram != null) {
        final barcode = String.fromCharCodes(datagram.data).trim();
        _returnBarcode(barcode);
      }
    });
  }

  Widget _buildScannerWidget() {
    switch (widget.scannerType) {
      case 'camera':
        return MobileScanner(
          onDetect: (capture) {
            if (_hasShownMessage.value) return; // Prevent multiple detections while showing snackbar
            final barcode = capture.barcodes.firstOrNull;
            if (barcode?.rawValue == null) return;

            if (barcode!.format == BarcodeFormat.qrCode) {
              if (!_hasShownMessage.value) {
                _hasShownMessage.value = true;
                ScaffoldMessenger.of(context).showSnackBar(
                   SnackBar(
                    content: Text("QR codes are not supported."),
                    backgroundColor: Colors.red,
                  ),
                );
                Future.delayed( Duration(seconds: 2), () {
                  _hasShownMessage.value = false;
                });
              }
              return;
            }
            _returnBarcode(barcode.rawValue!);
          },
        );
      case 'bluetooth':
        return TextField(
          controller: _bluetoothController,
          focusNode: _bluetoothFocusNode,
          // autofocus is managed in initState
          onSubmitted: (value) {
            // No need to clear and refocus, just pop with the value
            _bluetoothController.clear();
            _returnBarcode(value);
            _bluetoothFocusNode.requestFocus();
          },
          decoration: InputDecoration(
            labelText: 'scan_using_bluetooth'.tr,
            border: OutlineInputBorder(),
          ),
        );
      case 'wifi':
        return  Center(child: Text("Listening for Wi-Fi scanner on port 4210..."));
      default:
        return  Center(child: Text("Invalid scanner type"));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      child: SizedBox(
        width: double.maxFinite,
        height: 400,
        // Padding can be part of the child to avoid unnecessary SizedBox
        child: Padding(padding:  EdgeInsets.all(16.0), child: _buildScannerWidget()),
      ),
    );
  }
}


class BarcodeScannerField extends StatefulWidget {
  final String labelText;
  final Function(String barcode) onBarcodeScanned;

   BarcodeScannerField({
    super.key,
    required this.labelText,
    required this.onBarcodeScanned,
  });

  @override
  State<BarcodeScannerField> createState() => _BarcodeScannerFieldState();
}

class _BarcodeScannerFieldState extends State<BarcodeScannerField> {
  String? _barcode;

  Future<void> _scanBarcode() async {
    final box = Hive.box('settingsBox');
    final scannerType = box.get('scanner_type', defaultValue: 'camera');

    final result = await showDialog<String>(
      context: context,
      builder: (_) => CommonBarcodeScannerDialog(scannerType: scannerType),
    );

    if (result != null && result.trim().isNotEmpty) {
      setState(() {
        _barcode = result.trim();
      });
      widget.onBarcodeScanned(_barcode!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _scanBarcode,
      child: Container(
        padding:  EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _barcode ?? widget.labelText,
                style: TextStyle(
                  fontSize: 16,
                  color: _barcode != null ? Colors.black : Colors.grey.shade600,
                ),
              ),
            ),
             Icon(Icons.qr_code_scanner),
          ],
        ),
      ),
    );
  }
}

class SearchWithQRField extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final ValueChanged<List<Map<String, dynamic>>> onFiltered;
  final TextEditingController? controller;

   SearchWithQRField({
    super.key,
    required this.items,
    required this.onFiltered,
    this.controller,
  });

  @override
  State<SearchWithQRField> createState() => _SearchWithQRFieldState();
}

class _SearchWithQRFieldState extends State<SearchWithQRField> {
  late final TextEditingController _controller;
  List<String> _scannedBarcodes = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFilter());
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _handleSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isNotEmpty) _scannedBarcodes.clear(); // clear scanned if typing manually
    });
    _applyFilter();
  }

  Future<void> _openBarcodeScanner() async {
    final box = Hive.box('settingsBox');
    final scannerType = box.get('scanner_type', defaultValue: 'camera');

    final scannedList = await showDialog<List<String>>(
      context: context,
      builder: (_) => CommonMultipleBarcodeScannerDialog(scannerType: scannerType),
    );

    if (scannedList != null && scannedList.isNotEmpty) {
      setState(() {
        _controller.clear();
        _searchQuery = '';
        _scannedBarcodes = scannedList
            .map((e) => e.trim().toLowerCase())
            .toSet()
            .toList();
      });
      _applyFilter();
    }
  }

  void _removeScannedBarcode(String code) {
    setState(() {
      _scannedBarcodes.remove(code);
    });
    _applyFilter();
  }

  void _clearScannedBarcodes() {
    setState(() {
      _scannedBarcodes.clear();
    });
    _applyFilter();
  }

  void _applyFilter() {
    final filtered = _filterItems(widget.items);
    widget.onFiltered(filtered);
  }
  List<Map<String, dynamic>> _filterItems(List<Map<String, dynamic>> items) {
    final query = _searchQuery.trim().toLowerCase();

    if (_scannedBarcodes.isNotEmpty) {
      final lowerBarcodes = _scannedBarcodes.map((e) => e.toLowerCase()).toList();

      return items.where((item) {
        final sku = (item['sku'] ?? '').toString().toLowerCase();
        final barcode = (item['barcode'] ?? '').toString().toLowerCase();
        return lowerBarcodes.contains(sku) || lowerBarcodes.contains(barcode);
      }).toList();
    }

    if (query.isEmpty) return items;
    // if (query.isEmpty) return items;

    return items.where((item) {
      final itemName = (item['item_name'] ?? '').toString().toLowerCase().trim();
      final categoryName = (item['category_name'] ?? '').toString().toLowerCase().trim();
      final barcode = (item['barcode'] ?? '').toString().toLowerCase().trim();
      final sku = (item['sku'] ?? '').toString().toLowerCase().trim();
      final trimmedQuery = query.toLowerCase().trim();

      bool matchesNameStart = itemName.split(' ').any((word) => word.startsWith(trimmedQuery));
      bool matchesCategoryStart = categoryName.split(' ').any((word) => word.startsWith(trimmedQuery));

      return matchesNameStart || matchesCategoryStart || barcode == trimmedQuery || sku == trimmedQuery;
    }).toList();
  }
    // return items.where((item) {
    //   final itemName = (item['item_name'] ?? '').toString().toLowerCase().trim();
    //   final categoryName = (item['category_name'] ?? '').toString().toLowerCase().trim();
    //   final barcode = (item['barcode'] ?? '').toString().toLowerCase().trim();
    //   final sku = (item['sku'] ?? '').toString().toLowerCase().trim();
    //   final trimmedQuery = query.toLowerCase().trim();
    //
    //   return itemName == trimmedQuery ||
    //       categoryName == trimmedQuery ||
    //       barcode == trimmedQuery ||
    //       sku == trimmedQuery;
    //   // final itemName = (item['item_name'] ?? '').toString().toLowerCase();
    //   // final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
    //   // final barcode = (item['barcode'] ?? '').toString().toLowerCase();
    //   // final sku = (item['sku'] ?? '').toString().toLowerCase();
    //   // return itemName == query || categoryName == query || barcode == query || sku == query;
    // }).toList();


  // List<Map<String, dynamic>> _filterItems(List<Map<String, dynamic>> items) {
  //   final query = _searchQuery.trim().toLowerCase();
  //
  //   if (_scannedBarcodes.isNotEmpty) {
  //     return items.where((item) {
  //       final sku = (item['sku'] ?? '').toString();
  //       final barcode = (item['barcode'] ?? '').toString();
  //       return _scannedBarcodes.contains(sku) || _scannedBarcodes.contains(barcode);
  //     }).toList();
  //   }
  //
  //   if (query.isEmpty) return items;
  //
  //   return items.where((item) {
  //     final itemName = (item['item_name'] ?? '').toString().toLowerCase();
  //     final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
  //     final barcode = (item['barcode'] ?? '').toString().toLowerCase();
  //     final sku = (item['sku'] ?? '').toString().toLowerCase();
  //     return itemName == query || categoryName == query || barcode == query || sku == query;
  //   }).toList();
  // }

  // List<Map<String, dynamic>> _filterItems(List<Map<String, dynamic>> items) {
  //   final query = _searchQuery;
  //   if (_scannedBarcodes.isNotEmpty) {
  //     return items.where((item) {
  //       final sku = (item['sku'] ?? '').toString();
  //       final barcode = (item['barcode'] ?? '').toString();
  //       return _scannedBarcodes.contains(sku) || _scannedBarcodes.contains(barcode);
  //     }).toList();
  //   }
  //
  //   if (query.isEmpty) return items;
  //
  //   return items.where((item) {
  //     final itemName = (item['item_name'] ?? '').toString().toLowerCase();
  //     final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
  //     final barcode = (item['barcode'] ?? '').toString().toLowerCase();
  //     return itemName.contains(query.toLowerCase()) ||
  //         categoryName.contains(query.toLowerCase()) ||
  //         barcode.contains(query.toLowerCase());
  //   }).toList();
  // }

  @override
  Widget build(BuildContext context) {
    // Always return filtered result on rebuild
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFilter());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding:  EdgeInsets.symmetric(horizontal: 16.0),
          decoration: BoxDecoration(
            color:  Color(0xFFF0F0F0), // Flat color
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Row(
            children: <Widget>[
               Icon(Icons.search, color: AppColors.primaryDarkColor),
               SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _controller,
                  onChanged: _handleSearchChanged,
                  decoration:  InputDecoration(
                    hintText: 'search_by_item_sku'.tr,
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              TextButton(
                onPressed: _openBarcodeScanner,
                child:  Text(
                  "Scan",
                  style: TextStyle(color: AppColors.primaryDarkColor),
                ),
              ),
            ],
          ),
        ),
        if (_scannedBarcodes.isNotEmpty) ...[
           SizedBox(height: 8),
          Wrap(
            spacing: 8.0,
            runSpacing: 4.0,
            children: <Widget>[
              for (var code in _scannedBarcodes)
                Chip(
                  label: Text(code),
                  deleteIcon:  Icon(Icons.close),
                  onDeleted: () => _removeScannedBarcode(code),
                  backgroundColor: Colors.grey[300],
                ),
              TextButton.icon(
                onPressed: _clearScannedBarcodes,
                icon:  Icon(Icons.clear_all),
                label:  Text("Clear All"),
              )
            ],
          ),
        ]
      ],
    );
  }
}

class SearchWithQRField2 extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final ValueChanged<List<Map<String, dynamic>>> onFiltered;
  final TextEditingController? controller;

   SearchWithQRField2({
    super.key,
    required this.items,
    required this.onFiltered,
    this.controller,
  });

  @override
  State<SearchWithQRField2> createState() => _SearchWithQRField2State();
}

class _SearchWithQRField2State extends State<SearchWithQRField2> {
  late final TextEditingController _controller;
  List<String> _scannedBarcodes = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFilter());
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _handleSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isNotEmpty) _scannedBarcodes.clear(); // clear scanned if typing manually
    });
    _applyFilter();
  }

  Future<void> _openBarcodeScanner() async {
    final box = Hive.box('settingsBox');
    final scannerType = box.get('scanner_type', defaultValue: 'camera');

    final scannedList = await showDialog<List<String>>(
      context: context,
      builder: (_) => CommonMultipleBarcodeScannerDialog(scannerType: scannerType),
    );

    if (scannedList != null && scannedList.isNotEmpty) {
      setState(() {
        _controller.clear();
        _searchQuery = '';
        _scannedBarcodes = scannedList
            .map((e) => e.trim().toLowerCase())
            .toSet()
            .toList();
      });
      _applyFilter();
    }
  }

  void _removeScannedBarcode(String code) {
    setState(() {
      _scannedBarcodes.remove(code);
    });
    _applyFilter();
  }

  void _clearScannedBarcodes() {
    setState(() {
      _scannedBarcodes.clear();
    });
    _applyFilter();
  }

  void _applyFilter() {
    final filtered = _filterItems(widget.items);
    widget.onFiltered(filtered);
  }
  List<Map<String, dynamic>> _filterItems(List<Map<String, dynamic>> items) {
    final query = _searchQuery.trim().toLowerCase();

    if (_scannedBarcodes.isNotEmpty) {
      final lowerBarcodes = _scannedBarcodes.map((e) => e.toLowerCase()).toList();

      return items.where((item) {
        final sku = (item['sku'] ?? '').toString().toLowerCase();
        final barcode = (item['barcode'] ?? '').toString().toLowerCase();
        return lowerBarcodes.contains(sku) || lowerBarcodes.contains(barcode);
      }).toList();
    }

    if (query.isEmpty) return items;
    // if (query.isEmpty) return items;

    return items.where((item) {
      final itemName = (item['item_name'] ?? '').toString().toLowerCase().trim();
      final categoryName = (item['category_name'] ?? '').toString().toLowerCase().trim();
      final barcode = (item['barcode'] ?? '').toString().toLowerCase().trim();
      final sku = (item['sku'] ?? '').toString().toLowerCase().trim();
      final trimmedQuery = query.toLowerCase().trim();

      bool matchesNameStart = itemName.split(' ').any((word) => word.startsWith(trimmedQuery));
      bool matchesCategoryStart = categoryName.split(' ').any((word) => word.startsWith(trimmedQuery));

      return matchesNameStart || matchesCategoryStart || barcode == trimmedQuery || sku == trimmedQuery;
    }).toList();
  }
  // return items.where((item) {
  //   final itemName = (item['item_name'] ?? '').toString().toLowerCase().trim();
  //   final categoryName = (item['category_name'] ?? '').toString().toLowerCase().trim();
  //   final barcode = (item['barcode'] ?? '').toString().toLowerCase().trim();
  //   final sku = (item['sku'] ?? '').toString().toLowerCase().trim();
  //   final trimmedQuery = query.toLowerCase().trim();
  //
  //   return itemName == trimmedQuery ||
  //       categoryName == trimmedQuery ||
  //       barcode == trimmedQuery ||
  //       sku == trimmedQuery;
  //   // final itemName = (item['item_name'] ?? '').toString().toLowerCase();
  //   // final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
  //   // final barcode = (item['barcode'] ?? '').toString().toLowerCase();
  //   // final sku = (item['sku'] ?? '').toString().toLowerCase();
  //   // return itemName == query || categoryName == query || barcode == query || sku == query;
  // }).toList();


  // List<Map<String, dynamic>> _filterItems(List<Map<String, dynamic>> items) {
  //   final query = _searchQuery.trim().toLowerCase();
  //
  //   if (_scannedBarcodes.isNotEmpty) {
  //     return items.where((item) {
  //       final sku = (item['sku'] ?? '').toString();
  //       final barcode = (item['barcode'] ?? '').toString();
  //       return _scannedBarcodes.contains(sku) || _scannedBarcodes.contains(barcode);
  //     }).toList();
  //   }
  //
  //   if (query.isEmpty) return items;
  //
  //   return items.where((item) {
  //     final itemName = (item['item_name'] ?? '').toString().toLowerCase();
  //     final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
  //     final barcode = (item['barcode'] ?? '').toString().toLowerCase();
  //     final sku = (item['sku'] ?? '').toString().toLowerCase();
  //     return itemName == query || categoryName == query || barcode == query || sku == query;
  //   }).toList();
  // }

  // List<Map<String, dynamic>> _filterItems(List<Map<String, dynamic>> items) {
  //   final query = _searchQuery;
  //   if (_scannedBarcodes.isNotEmpty) {
  //     return items.where((item) {
  //       final sku = (item['sku'] ?? '').toString();
  //       final barcode = (item['barcode'] ?? '').toString();
  //       return _scannedBarcodes.contains(sku) || _scannedBarcodes.contains(barcode);
  //     }).toList();
  //   }
  //
  //   if (query.isEmpty) return items;
  //
  //   return items.where((item) {
  //     final itemName = (item['item_name'] ?? '').toString().toLowerCase();
  //     final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
  //     final barcode = (item['barcode'] ?? '').toString().toLowerCase();
  //     return itemName.contains(query.toLowerCase()) ||
  //         categoryName.contains(query.toLowerCase()) ||
  //         barcode.contains(query.toLowerCase());
  //   }).toList();
  // }

  @override
  Widget build(BuildContext context) {
    // Always return filtered result on rebuild
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFilter());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding:  EdgeInsets.symmetric(horizontal: 16.0),
          decoration: BoxDecoration(
            color:  Color(0xFFF0F0F0), // Flat color
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Row(
            children: <Widget>[
               Icon(Icons.search, color: AppColors.primaryDarkColor),
               SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _controller,
                  onChanged: _handleSearchChanged,
                  decoration:  InputDecoration(
                    hintText: 'search_by_item_sku'.tr,
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),

              TextButton(
                onPressed: _openBarcodeScanner,
                child:  Text('Scan'.tr, style: TextStyle(color: AppColors.primaryDarkColor)),
              ),


            ],
          ),
        ),
        // if (_scannedBarcodes.isNotEmpty) ...[
        //    SizedBox(height: 8),
        //   Wrap(
        //     spacing: 8,
        //     children: [
        //       for (var code in _scannedBarcodes)
        //         Chip(
        //           label: Text(code),
        //           deleteIcon:  Icon(Icons.close),
        //           onDeleted: () => _removeScannedBarcode(code),
        //         ),
        //       TextButton.icon(
        //         onPressed: _clearScannedBarcodes,
        //         icon:  Icon(Icons.clear_all),
        //         label:  Text("Clear All"),
        //       )
        //     ],
        //   ),
        // ]
      ],
    );
  }
}

class ReusableButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color textColor;
  final double borderRadius;
  final EdgeInsets padding;

   ReusableButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor,
    this.textColor = Colors.white,
    this.borderRadius = 12,
    this.padding =  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: backgroundColor ?? AppColors.primaryDarkColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        padding: padding,
        elevation: 0, // Flat design
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: textColor),
             SizedBox(width: 8),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: textColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
