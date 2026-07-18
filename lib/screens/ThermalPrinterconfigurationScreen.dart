import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/Services/toastService.dart'; // Assuming this exists for ToastService
import 'package:pos/config/AppColors.dart';
import 'package:pos/config/language_provider.dart';
import 'package:pos/widgets/CommonWidget.dart'; // Assuming this exists for PublicScaffold
import 'package:pos/widgets/textBoxWidget.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:app_settings/app_settings.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:hive/hive.dart';
import '../main.dart'; // Assuming navigatorKey is defined here
import 'package:permission_handler/permission_handler.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import '../widgets/buttonsWidget.dart'; // Import for ESC/POS utilities
// Helper function to show Snackbars (as you already have)
void showAppSnackBar(BuildContext context, String message, {bool isError = false, bool isInfo = false, bool isSuccess = false}) {
  Color backgroundColor;
  // Use a switch for cleaner color selection
  if (isError) {
    backgroundColor = Colors.red.shade700;
  } else if (isSuccess) {
    backgroundColor = Colors.green.shade700;
  } else if (isInfo) {
    backgroundColor = Colors.blue.shade700;
  } else {
    backgroundColor = Colors.grey.shade800;
  }

  final scaffoldMessenger = ScaffoldMessenger.of(context);
  // Check if context is still mounted before showing SnackBar
  if (!context.mounted) return;

  scaffoldMessenger.hideCurrentSnackBar(); // Hide any existing snackbars
  scaffoldMessenger.showSnackBar(
     SnackBar(
      content: Text(message),
      backgroundColor: backgroundColor,
      behavior: SnackBarBehavior.floating,
      action: SnackBarAction(
        label: 'dismiss'.tr,
        onPressed: () {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
        },
        textColor: Colors.white, // textColor is deprecated, but let's keep it for compatibility if needed.
      ),
    ),
  );
}
class BluetoothService extends ChangeNotifier {
  bool _bluetoothEnabled = false;
  bool _isConnected = false;
  List<BluetoothInfo> _devices = [];
  String? _selectedPrinterMac;

  bool get bluetoothEnabled => _bluetoothEnabled;
  bool get isConnected => _isConnected;
  List<BluetoothInfo> get devices => _devices;
  String? get selectedPrinterMac => _selectedPrinterMac;

  /// ✅ Check Bluetooth Status
  Future<void> checkBluetoothStatus() async {
    _bluetoothEnabled = await PrintBluetoothThermal.bluetoothEnabled;
    if (_bluetoothEnabled == false) {
      _devices = [];
      _selectedPrinterMac = null;
      _isConnected = false;
    } else {
      await scanPrinters(); // Automatically scan if Bluetooth is enabled
      await checkConnection(); // Check connection status on init
    }
    notifyListeners();
  }

  /// ✅ Enable/Disable Bluetooth (Opens OS settings)
  Future<void> toggleBluetooth(bool enabled) async {
   await AppSettings.openAppSettings(type: AppSettingsType.bluetooth);
    // A slight delay might be needed before calling checkBluetoothStatus to allow OS settings to apply.
    Future.delayed(const Duration(seconds: 1), () => checkBluetoothStatus());
  }

  /// ✅ Scan for Paired Devices
  Future<void> scanPrinters() async {
    if (!_bluetoothEnabled) {
      _devices = [];
      notifyListeners();
      return;
    }
    try {
      _devices = await PrintBluetoothThermal.pairedBluetooths;
    } catch (e) {
      if (kDebugMode) {
        print("Error scanning Bluetooth devices: $e");
      }
      if (navigatorKey.currentContext != null) {
        showAppSnackBar(
            navigatorKey.currentContext!, "Error scanning Bluetooth devices.",
            isError: true);
      }
    }
    notifyListeners();
  }

  /// ✅ Connect to Selected Bluetooth Printer
  Future<void> connectPrinter(String mac) async {
    final result = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
    if (kDebugMode) {
      print(result);
    }
    if (result) {
      _selectedPrinterMac = mac;
      _isConnected = true;
      if (navigatorKey.currentContext != null) {
        showAppSnackBar(
            navigatorKey.currentContext!, 'Bluetooth Printer Connected',
            isSuccess: true);
      }
    } else {
      _selectedPrinterMac = null;
      _isConnected = false;
      if (navigatorKey.currentContext != null) {
        showAppSnackBar(
            navigatorKey.currentContext!, 'Failed to connect to Bluetooth printer',
            isError: true);
      }
    }
    notifyListeners();
  }

  /// ✅ Check Bluetooth Connection Status
  Future<void> checkConnection() async {
    _isConnected = await PrintBluetoothThermal.connectionStatus;
    notifyListeners();
  }

  /// ✅ Disconnect Bluetooth Printer
  Future<void> disconnect() async {
    await PrintBluetoothThermal.disconnect;
    _isConnected = false;
    _selectedPrinterMac = null;
    if (navigatorKey.currentContext != null) {
      showAppSnackBar(
          navigatorKey.currentContext!, 'Bluetooth Printer Disconnected',
          isInfo: true);
    }
    notifyListeners();
  }
}
class WifiService extends ChangeNotifier {
  Socket? _socket;
  String? _selectedPrinterIp;
  bool _isConnected = false;

  String? get selectedPrinterIp => _selectedPrinterIp;
  bool get isConnected => _isConnected;

  Future<bool> autoConnectPrinter() async {
    final box = Hive.box('printer_settings');
    final ip = box.get('wifi_printer_ip');
    if (ip == null || ip is! String) {
      try {
        await _socket?.close();
      } catch (_) {
        _socket?.destroy();
      }
      _socket = null;
      _isConnected = false;
      return false;
    }

    try {
      final socket = await Socket.connect(ip, 9100, timeout: const Duration(seconds: 5));
      _socket = socket;
      _selectedPrinterIp = ip;
      _isConnected = true;
      notifyListeners();
      return true;
    } catch (e) {
      _socket = null;
      _isConnected = false;
      return false;
    }
  }

  Future<void> connectToPrinter(String ip) async {
    try {
      final socket = await Socket.connect(ip, 9100, timeout: const Duration(seconds: 5));
      _socket = socket;
      _selectedPrinterIp = ip;
      _isConnected = true;

      final box = Hive.box('printer_settings');
      await box.put('wifi_printer_ip', ip);

      showAppSnackBar(navigatorKey.currentContext!, 'Wi-Fi Printer Connected');
      notifyListeners();
    } catch (e) {
      _socket = null;
      _isConnected = false;
      showAppSnackBar(navigatorKey.currentContext!, 'Wi-Fi Printer Connection Failed: $e', isError: true);
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    try {
      await _socket?.close();
    } catch (_) {
      _socket?.destroy();
    }

    final box = Hive.box('printer_settings');
    await box.put('wifi_printer_ip', null);

    _socket = null;
    _selectedPrinterIp = null;
    _isConnected = false;

    showAppSnackBar(
      navigatorKey.currentContext!,
      'Wi-Fi Printer Disconnected',
      isInfo: true,
    );
    notifyListeners();
  }

  Future<void> printBytes(List<int> bytes) async {
    if (_socket == null || !_isConnected) {
      showAppSnackBar(navigatorKey.currentContext!, 'Wi-Fi Printer is not connected.', isError: true);
      return;
    }

    try {
      _socket!.add(bytes);
      await _socket!.flush();
      await _socket!.close();
    } catch (e) {
      showAppSnackBar(navigatorKey.currentContext!, 'Error printing to Wi-Fi printer: $e', isError: true);
      try {
        await _socket?.close();
      } catch (_) {
        _socket?.destroy();
      }
    } finally {
      _socket = null;
      _isConnected = false;
      _selectedPrinterIp = null;
      notifyListeners();
    }
  }

  Future<void> printTestReceipt(List<int> testBytes) async {
    final ip = _selectedPrinterIp;
    if (ip == null) {
      showAppSnackBar(navigatorKey.currentContext!, 'No printer selected for test print.', isError: true);
      return;
    }

    Socket? tempSocket;
    try {
      tempSocket = await Socket.connect(ip, 9100, timeout: const Duration(seconds: 5));
      tempSocket.add(testBytes);
      await tempSocket.flush();
    } catch (e) {
      showAppSnackBar(navigatorKey.currentContext!, 'Test print failed: $e', isError: true);
    } finally {
      try {
        await tempSocket?.close();
      } catch (_) {
        tempSocket?.destroy();
      }
      notifyListeners();
    }
  }
}
class PrintService {
  static Future<void> printBytes(BuildContext context, List<int> bytes) async {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    final wifiService = Provider.of<WifiService>(context, listen: false);
    await wifiService.autoConnectPrinter();

    if (kDebugMode) {
      print("📝 [DEBUG] Printing bytes to printer...");
    }
    if (bluetoothService.isConnected) {
      try {
        await PrintBluetoothThermal.writeBytes(bytes);
        showAppSnackBar(context, "Your print sent to Bluetooth printer", isSuccess: true);
      } catch (e) {
        showAppSnackBar(context, "Failed to send Bluetooth print", isError: true);
      }
    } else if (wifiService.isConnected) {
      try {
        await wifiService.printBytes(bytes); // Your Wi-Fi raw socket send
        showAppSnackBar(context, "Your print sent to Wi-Fi printer", isSuccess: true);
      } catch (e) {
        showAppSnackBar(context, "Failed to send Wi-Fi print", isError: true);
      }
    } else {
      showAppSnackBar(context, "No printer connected.", isInfo: true);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ThermalPrinterConfigurationScreen()));
    }
  }


  static Future<void> invoiceBillPrint(
      BuildContext context,
      Map<String, dynamic> invoice,
      List<Map<String, dynamic>> items,
      ) async
  {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    List<int> bytes = [];
    final companyName = (invoice['company_name'] ?? 'Your Company').toString().toUpperCase();
    final branchName = (invoice['branch_name'] ?? 'Your Branch').toString().toUpperCase();
    final companyPAN = invoice['company_pan_number'];
    final companyAddress = invoice['branch_address'] ?? invoice['company_address'] ?? '';
    final companyContact = invoice['branch_contact'] ?? invoice['company_mobile_number'] ?? '';
    final companyGST = invoice['company_gst_number'] ?? '';
    final companyFSSAINo = invoice['company_fssai_number'] ?? '';
    final invoiceNo = invoice['invoice_number'] ?? 'na'.tr;
    final invoiceDate = invoice['invoice_datetime_ist'] ?? 'Unknown';
    final createdBy = invoice['created_by_name'] ?? 'na'.tr;
    final customerName = invoice['customer_name'] ?? 'Walk-in Customer';
    final customerContact = invoice['customer_contact'] ?? '';
    // final totalCash = double.tryParse(invoice['paymentInfo']?.first?['cash']?.toString() ?? '0') ?? 0;
    // final totalUpi = double.tryParse(invoice['paymentInfo']?.first?['upi']?.toString() ?? '0') ?? 0;
    // final totalCredit = double.tryParse(invoice['payable_amount']?.toString() ?? '0') ?? 0;
    final totalCash = double.tryParse(invoice['init_cash_amount']?.toString() ?? '0') ?? 0;
    final totalUpi = double.tryParse(invoice['init_upi_amount']?.toString() ?? '0') ?? 0;
    final totalCredit = double.tryParse(invoice['init_credit_amount']?.toString() ?? '0') ?? 0;
    final outstanding = double.tryParse(invoice['total_outstanding_amount_of_bill']?.toString() ?? '0') ?? 0;
    final previousOutstanding = outstanding - totalCredit;
    final grossAmount = double.tryParse(invoice['gross_amount']?.toString() ?? '0') ?? 0;
    final taxAmount = double.tryParse(invoice['tax_amount']?.toString() ?? '0') ?? 0;
    final discountAmount = double.tryParse(invoice['discount_amount']?.toString() ?? '0') ?? 0; // Added
    final netAmount = double.tryParse(invoice['net_amount']?.toString() ?? '0') ?? 0;
    final refundAmount = double.tryParse(invoice['refund_amount']?.toString() ?? '0') ?? 0;
    final roundOff = double.tryParse(invoice['rounded_amount']?.toString() ?? '0') ?? 0;
    final totalQty = items.fold<num>(0, (sum, item) => sum + (num.tryParse(item['qty']?.toString() ?? '0') ?? 0));
    String formattedDate = invoiceDate;
    try {
      final parsed = DateFormat('yyyy-MM-dd HH:mm:ss').parse(invoiceDate);
      formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(parsed);
    } catch (_) {}
    final String printedTime = DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.now());

    bytes += generator.hr(ch: '=');
    bytes += generator.text(
        companyName,
        styles: PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        )
    );
    if (branchName.isNotEmpty) bytes += generator.text("Branch: $branchName", styles: PosStyles(align: PosAlign.center));
    if (companyAddress.isNotEmpty) bytes += generator.text(companyAddress, styles: PosStyles(align: PosAlign.center));
    if (companyContact.isNotEmpty) bytes += generator.text("Contact: $companyContact", styles: PosStyles(align: PosAlign.center));
    if (companyGST.isNotEmpty) bytes += generator.text("GSTIN: $companyGST", styles: PosStyles(align: PosAlign.center));
    if (companyPAN !=null && companyPAN.isNotEmpty) bytes += generator.text("PAN: $companyPAN", styles: PosStyles(align: PosAlign.center));

    if (companyFSSAINo.isNotEmpty) bytes += generator.text("FSSAI: $companyFSSAINo", styles: PosStyles(align: PosAlign.center));
    bytes += generator.hr(ch: '=');

    bytes += generator.row([
      PosColumn(text: 'Inv. No:', width: 4, styles: PosStyles(bold: true)),
      PosColumn(text: invoiceNo, width: 8),
    ]);
    bytes += generator.row([
      PosColumn(text: 'date_colon'.tr, width: 4, styles: PosStyles(bold: true)),
      PosColumn(text: formattedDate, width: 8),
    ]);

    bytes += generator.row([
      PosColumn(text: 'Biller Name:', width: 4, styles: PosStyles(bold: true)),
      PosColumn(text: createdBy, width: 8),
    ]);
    if(customerName != 'Walk-in Customer'){
      bytes += generator.row([
        PosColumn(text: 'customer_colon'.tr, width: 4, styles: PosStyles(bold: true)),
        PosColumn(text: customerName, width: 8),
      ]);
      if (customerContact.isNotEmpty) {
        bytes += generator.row([
          PosColumn(text: 'Contact:', width: 4, styles: PosStyles(bold: true)),
          PosColumn(text: customerContact, width: 8),
        ]);
      }
    }
    bytes += generator.hr(ch: '-');

    bytes += generator.row([
      PosColumn(text: 'Item', width: 6, styles: PosStyles(bold: true)),
      PosColumn(text: 'Qty', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
      PosColumn(text: 'Rate', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
      PosColumn(text: 'Amt', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
    ]);
    bytes += generator.hr(ch: '-');

    for (final item in items) {
      final name = item['item_name'] ?? 'na'.tr;
      final price = double.tryParse(item['purchased_price']?.toString() ?? '0') ?? 0;
      final qty = num.tryParse(item['qty']?.toString() ?? '0') ?? 0;
      final total = price * qty;
      // final trimmedName = name.length > 20 ? '${name.substring(0, 17)}...' : name;
      final trimmedName =name;
      bytes += generator.row([
        PosColumn(text: trimmedName, width: 6),
        PosColumn(text: qty.toString(), width: 2, styles: PosStyles(align: PosAlign.right)),
        PosColumn(text: price.toStringAsFixed(2), width: 2, styles: PosStyles(align: PosAlign.right)),
        PosColumn(text: total.toStringAsFixed(2), width: 2, styles: PosStyles(align: PosAlign.right)),
      ]);
    }
    bytes += generator.hr(ch: '-');

    bytes += generator.row([
      PosColumn(text: 'Total Units:', width: 8, styles: PosStyles(bold: true)),
      PosColumn(text: totalQty.toStringAsFixed(totalQty.truncateToDouble() == totalQty ? 0 : 3).replaceAll(RegExp(r"([.]*0+)(?!.*\d)"), ""), width: 4, styles: PosStyles(align: PosAlign.right, bold: true)),
    ]);
    bytes += generator.hr(ch: '-');

    // START: REORDERED SECTIONS

    // 1. Subtotal, Discount, Tax, Round Off

    bytes += generator.row([
      PosColumn(text: 'subtotal_colon'.tr, width: 8),
      PosColumn(text: grossAmount.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
    ]);
    if (discountAmount > 0) {
      bytes += generator.row([
        PosColumn(text: 'Discount:', width: 8),
        PosColumn(text: '-${discountAmount.toStringAsFixed(2)}', width: 4, styles: PosStyles(align: PosAlign.right)),
      ]);
    }
    // if (taxAmount > 0) {
    //   bytes += generator.row([
    //     PosColumn(text: 'tax_colon'.tr, width: 8),
    //     PosColumn(text: taxAmount.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
    //   ]);
    // }
    if (roundOff != 0) {
      bytes += generator.row([
        PosColumn(text: 'Round Off:', width: 8),
        PosColumn(text: roundOff.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
      ]);
    }

    // Net Total (with bold and large text)
    bytes += generator.hr(ch: '=');
    bytes += generator.row([
      PosColumn(text: 'NET TOTAL:', width: 6, styles: PosStyles(bold: true, height: PosTextSize.size2, width: PosTextSize.size2)),
      PosColumn(text: netAmount.toStringAsFixed(2), width: 6, styles: PosStyles(align: PosAlign.right, bold: true, height: PosTextSize.size2, width: PosTextSize.size2)),
    ]);
    bytes += generator.hr(ch: '=');

    // 2. Payment Details

    if (totalCash > 0) {
      bytes += generator.row([
        PosColumn(text: 'Cash Paid:', width: 8),
        PosColumn(text: totalCash.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
      ]);
    }
    if (totalUpi > 0) {
      bytes += generator.row([
        PosColumn(text: 'UPI Paid:', width: 8),
        PosColumn(text: totalUpi.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
      ]);
    }
    if (refundAmount > 0) {
      bytes += generator.row([
        PosColumn(text: 'Return:', width: 8, styles: PosStyles(bold: true)),
        PosColumn(text: '-${refundAmount.toStringAsFixed(2)}', width: 4, styles: PosStyles(align: PosAlign.right)),
      ]);
    }
    if (totalCredit > 0) {
      bytes += generator.row([
        PosColumn(text: 'Credit:', width: 8, styles: PosStyles(bold: true)),
        PosColumn(text: totalCredit.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
      ]);
    }

    // 3. Tax Split Details
    Map<String, double> taxSummary = {};
    for (final item in items) {
      final taxes = item['taxes'] ?? [];
      if (taxes is List) {
        for (final tax in taxes) {
          final name = tax['tax_name'] ?? 'No Tax';
          final amount = double.tryParse(tax['tax_amount']?.toString() ?? '0') ?? 0;
          taxSummary[name] = (taxSummary[name] ?? 0) + amount;
        }
      }
    }
    if (taxSummary.isNotEmpty) {
      bytes += generator.hr(ch: '-');
      taxSummary.forEach((name, total) {
        bytes += generator.row([
          PosColumn(text: name, width: 6),
          PosColumn(text: total.toStringAsFixed(2), width: 6, styles: PosStyles(align: PosAlign.right)),
        ]);
      });
      bytes += generator.hr(ch: '-');
    }

    // 4. Customer Outstandings
    if (previousOutstanding > 0 || outstanding > 0) {
      bytes += generator.row([
        PosColumn(text: 'Previous Out:', width: 8),
        PosColumn(text: previousOutstanding.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Total Out:', width: 8),
        PosColumn(text: outstanding.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
      ]);
    }

    // END: REORDERED SECTIONS

    bytes += generator.feed(1); // Add a small space before the final messages
    bytes += generator.hr(ch: '=');
    bytes += generator.text('THANK YOU FOR YOUR VISIT!', styles: PosStyles(align: PosAlign.center, bold: true, width: PosTextSize.size1));
    bytes += generator.text('Printed at: $printedTime', styles: PosStyles(align: PosAlign.center, fontType: PosFontType.fontA));
    bytes += generator.feed(2);
    bytes += generator.cut();


    await PrintService.printBytes(context, bytes);
  }


  // static Future<void> testPrint(
  //     BuildContext context,
  //     Map<String, dynamic> invoice,
  //     List<Map<String, dynamic>> items,
  //     ) async
  // {
  //   final profile = await CapabilityProfile.load();
  //   final generator = Generator(PaperSize.mm80, profile);
  //   List<int> bytes = [];
  //
  //   // --- Data Extraction and Null-Safety ---
  //   final companyName = (invoice['company_name'] ?? 'Your Company').toString().toUpperCase();
  //   final branchName = (invoice['branch_name'] ?? 'Your Branch').toString().toUpperCase();
  //   final companyAddress = invoice['branch_address'] ?? invoice['company_address'] ?? '';
  //   final companyContact = invoice['branch_contact'] ?? invoice['company_mobile_number'] ?? '';
  //   final companyGST = invoice['company_gst_number'] ?? '';
  //   final companyPAN = invoice['company_pan_number'] ?? '';
  //   final companyFSSAINo = invoice['company_fssai_number'] ?? '';
  //
  //   final invoiceNo = invoice['invoice_number'] ?? 'na'.tr;
  //   final invoiceDate = invoice['invoice_datetime_ist'] ?? 'Unknown';
  //   final createdBy = invoice['created_by_name'] ?? 'na'.tr;
  //
  //   final customerName = invoice['customer_name'] ?? 'Walk-in Customer';
  //   final customerAddress = invoice['customer_address'] ?? '';
  //   final customerContact = invoice['customer_contact'] ?? '';
  //   final customerGST = invoice['customer_gst'] ?? '';
  //   final customerFSSAI = invoice['customer_fssai'] ?? '';
  //
  //   final paymentInfoList = invoice['paymentInfo'] as List<dynamic>? ?? [];
  //   final paymentInfo = paymentInfoList.isNotEmpty ? paymentInfoList.first as Map<String, dynamic> : {};
  //   final totalCash = double.tryParse(paymentInfo['cash']?.toString() ?? '0') ?? 0;
  //   final totalUpi = double.tryParse(paymentInfo['upi']?.toString() ?? '0') ?? 0;
  //   final totalCredit = double.tryParse(invoice['payable_amount']?.toString() ?? '0') ?? 0;
  //   final outstanding = double.tryParse(invoice['total_outstanding_balance']?.toString() ?? '0') ?? 0;
  //   final previousOutstanding = outstanding - totalCredit;
  //
  //   final grossAmount = double.tryParse(invoice['gross_amount']?.toString() ?? '0') ?? 0;
  //   final taxAmount = double.tryParse(invoice['tax_amount']?.toString() ?? '0') ?? 0;
  //   final netAmount = double.tryParse(invoice['net_amount']?.toString() ?? '0') ?? 0;
  //   final refundAmount = double.tryParse(invoice['refund_amount']?.toString() ?? '0') ?? 0;
  //   final roundOff = double.tryParse(invoice['rounded_amount']?.toString() ?? '0') ?? 0;
  //
  //   final discountPercentage = double.tryParse(invoice['discount_percentage']?.toString() ?? '0') ?? 0;
  //   final discountAmount = double.tryParse(invoice['discount_amount']?.toString() ?? '0') ?? 0;
  //
  //   // Calculate total items
  //   final totalItems = items.fold<num>(0, (sum, item) => sum + (num.tryParse(item['qty']?.toString() ?? '0') ?? 0));
  //
  //   String formattedDate = invoiceDate;
  //   try {
  //     final parsed = DateFormat('yyyy-MM-dd HH:mm:ss').parse(invoiceDate);
  //     formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(parsed);
  //   } catch (_) {}
  //
  //   final String printedTime = DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.now());
  //
  //   // --- Header: Company Info with strong branding, no extra space ---
  //   // bytes += generator.hr(ch: '=');
  //   bytes += generator.text(
  //       companyName,
  //       styles: PosStyles(
  //         align: PosAlign.center,
  //         bold: true,
  //         height: PosTextSize.size2,
  //         width: PosTextSize.size2,
  //       )
  //   );
  //   if (branchName.isNotEmpty) bytes += generator.text("Branch: $branchName", styles: PosStyles(align: PosAlign.center));
  //   if (companyAddress.isNotEmpty) bytes += generator.text(companyAddress, styles: PosStyles(align: PosAlign.center));
  //   if (companyContact.isNotEmpty) bytes += generator.text("Contact: $companyContact", styles: PosStyles(align: PosAlign.center));
  //   if (companyGST.isNotEmpty) bytes += generator.text("GSTIN: $companyGST", styles: PosStyles(align: PosAlign.center));
  //   if (companyFSSAINo.isNotEmpty) bytes += generator.text("FSSAI No: $companyFSSAINo", styles: PosStyles(align: PosAlign.center));
  //   bytes += generator.hr(ch: '-');
  //
  //   // --- Invoice & Customer Info with minimal space ---
  //   bytes += generator.row([
  //     PosColumn(text: 'Inv. No:', width: 4, styles: PosStyles(bold: true)),
  //     PosColumn(text: invoiceNo, width: 8),
  //   ]);
  //   bytes += generator.row([
  //     PosColumn(text: 'date_colon'.tr, width: 4, styles: PosStyles(bold: true)),
  //     PosColumn(text: formattedDate, width: 8),
  //   ]);
  //   bytes += generator.row([
  //     PosColumn(text: 'Biller:', width: 4, styles: PosStyles(bold: true)),
  //     PosColumn(text: createdBy, width: 8),
  //   ]);
  //   if(customerName != 'Walk-in Customer'){
  //     bytes += generator.row([
  //       PosColumn(text: 'customer_colon'.tr, width: 4, styles: PosStyles(bold: true)),
  //       PosColumn(text: customerName, width: 8),
  //     ]);
  //   }
  //   bytes += generator.hr(ch: '-');
  //
  //   // --- Item Table (Clean and aligned with bold headers) ---
  //   bytes += generator.row([
  //     PosColumn(text: 'Item', width: 6, styles: PosStyles(bold: true)),
  //     PosColumn(text: 'Qty', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
  //     PosColumn(text: 'Rate', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
  //     PosColumn(text: 'Amt', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
  //   ]);
  //   bytes += generator.hr(ch: '-');
  //
  //   for (final item in items) {
  //     final name = item['item_name'] ?? 'na'.tr;
  //     final price = double.tryParse(item['purchased_price']?.toString() ?? '0') ?? 0;
  //     final qty = num.tryParse(item['qty']?.toString() ?? '0') ?? 0;
  //     final total = price * qty;
  //     final trimmedName = name.length > 20 ? '${name.substring(0, 17)}...' : name;
  //
  //     bytes += generator.row([
  //       PosColumn(text: trimmedName, width: 6),
  //       PosColumn(text: qty.toString(), width: 2, styles: PosStyles(align: PosAlign.right)),
  //       PosColumn(text: price.toStringAsFixed(2), width: 2, styles: PosStyles(align: PosAlign.right)),
  //       PosColumn(text: total.toStringAsFixed(2), width: 2, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //   bytes += generator.hr(ch: '-');
  //
  //   bytes += generator.row([
  //     PosColumn(text: 'Total Items:', width: 8, styles: PosStyles(bold: true)),
  //     PosColumn(text: totalItems.toString(), width: 4, styles: PosStyles(align: PosAlign.right)),
  //   ]);
  //   bytes += generator.hr(ch: '-');
  //
  //   // --- Totals Summary (No Title, Minimal Space) ---
  //   bytes += generator.row([
  //     PosColumn(text: 'subtotal_colon'.tr, width: 8),
  //     PosColumn(text: grossAmount.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
  //   ]);
  //   if (taxAmount > 0) {
  //     bytes += generator.row([
  //       PosColumn(text: 'tax_colon'.tr, width: 8),
  //       PosColumn(text: taxAmount.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //   if (discountAmount > 0) {
  //     bytes += generator.row([
  //       PosColumn(text: 'Discount:', width: 8),
  //       PosColumn(text: '-${discountAmount.toStringAsFixed(2)}', width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //   if (roundOff != 0) {
  //     bytes += generator.row([
  //       PosColumn(text: 'Round Off:', width: 8),
  //       PosColumn(text: roundOff.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //
  //   bytes += generator.hr(ch: '-');
  //   bytes += generator.row([
  //     PosColumn(text: 'net_total_upper'.tr, width: 8, styles: PosStyles(bold: true, height: PosTextSize.size2)),
  //     PosColumn(text: netAmount.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right, bold: true, height: PosTextSize.size2)),
  //   ]);
  //   bytes += generator.hr(ch: '-');
  //
  //   // --- Payment Details and Outstanding Balance (No Title) ---
  //   if (totalCash > 0) {
  //     bytes += generator.row([
  //       PosColumn(text: 'Cash:', width: 8, styles: PosStyles(bold: true)),
  //       PosColumn(text: totalCash.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //   if (totalUpi > 0) {
  //     bytes += generator.row([
  //       PosColumn(text: 'UPI:', width: 8, styles: PosStyles(bold: true)),
  //       PosColumn(text: totalUpi.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //   if (totalCredit > 0) {
  //     bytes += generator.row([
  //       PosColumn(text: 'Credit:', width: 8, styles: PosStyles(bold: true)),
  //       PosColumn(text: totalCredit.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //   if (refundAmount > 0) {
  //     bytes += generator.row([
  //       PosColumn(text: 'Return:', width: 8, styles: PosStyles(bold: true)),
  //       PosColumn(text: '-${refundAmount.toStringAsFixed(2)}', width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //   if (previousOutstanding > 0 || outstanding > 0) {
  //     bytes += generator.hr(ch: '-');
  //     bytes += generator.row([
  //       PosColumn(text: 'Previous Out:', width: 8),
  //       PosColumn(text: previousOutstanding.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //     bytes += generator.row([
  //       PosColumn(text: 'Total Out:', width: 8),
  //       PosColumn(text: outstanding.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
  //     ]);
  //   }
  //   bytes += generator.hr(ch: '=');
  //
  //   // --- Tax Summary (No Title) ---
  //   Map<String, double> taxSummary = {};
  //   for (final item in items) {
  //     final taxes = item['taxes'] ?? [];
  //     if (taxes is List) {
  //       for (final tax in taxes) {
  //         final name = tax['tax_name'] ?? 'No Tax';
  //         final amount = double.tryParse(tax['tax_amount']?.toString() ?? '0') ?? 0;
  //         taxSummary[name] = (taxSummary[name] ?? 0) + amount;
  //       }
  //     }
  //   }
  //   if (taxSummary.isNotEmpty) {
  //     bytes += generator.hr(ch: '-');
  //     taxSummary.forEach((name, total) {
  //       bytes += generator.row([
  //         PosColumn(text: name, width: 6),
  //         PosColumn(text: total.toStringAsFixed(2), width: 6, styles: PosStyles(align: PosAlign.right)),
  //       ]);
  //     });
  //     bytes += generator.hr(ch: '-');
  //   }
  //
  //
  //   // --- Footer with clear message and time ---
  //   bytes += generator.text('THANK YOU FOR YOUR VISIT!', styles: PosStyles(align: PosAlign.center, bold: true, width: PosTextSize.size1));
  //   bytes += generator.text('Printed at: $printedTime', styles: PosStyles(align: PosAlign.center, fontType: PosFontType.fontA));
  //   bytes += generator.feed(2);
  //   bytes += generator.cut();
  //
  //   await PrintService.printBytes(context, bytes);
  // }

  // static Future<void> testPrint(
 //      BuildContext context,
 //      Map<String, dynamic> invoice,
 //      List<Map<String, dynamic>> items,
 //      ) async
 //  {
 //    // await  PrintService.testPrint(context, invoice, items);
 //    // return;
 //    final profile = await CapabilityProfile.load();
 //    final generator = Generator(PaperSize.mm80, profile);
 //    List<int> bytes = [];
 //
 //    // --- Header Information ---
 //    final companyName = invoice['company_name'] ?? invoice['branch_name'] ?? 'Your Branch';
 //    final companyAddress = invoice['branch_address'] ?? invoice['company_address'] ?? '';
 //    final companyEmail = invoice['branch_email'] ?? invoice['company_email'] ?? '';
 //    final companyContact = invoice['branch_contact'] ?? invoice['company_mobile_number'] ?? '';
 //    final companyGST = invoice['company_gst_number'] ?? '';
 //    final companyPAN = invoice['company_pan_number'] ?? '';
 //    final companyFSSAINo = invoice['company_fssai_number'];
 //
 //
 //    final invoiceNo = invoice['invoice_number'] ?? 'na'.tr;
 //    final invoiceDate = invoice['invoice_datetime_ist'] ?? 'Unknown';
 //    final createdBy = invoice['created_by_name'] ?? 'na'.tr;
 //
 //    final customerName = invoice['customer_name'] ?? 'Walk-in Customer';
 //    final customerAddress = invoice['customer_address'] ?? '';
 //    final customerContact = invoice['customer_contact'] ?? '';
 //    final customerGST = invoice['customer_gst'] ?? '';
 //    final customerFSSAI = invoice['customer_fssai'] ?? '';
 //
 //    final paymentInfo = invoice['paymentInfo'][0];
 //    final totalCash = double.tryParse(paymentInfo['cash']?.toString() ?? '0') ?? 0;
 //    final totalUpi = double.tryParse(paymentInfo['upi']?.toString() ?? '0') ?? 0;
 //    final totalCredit = double.tryParse(invoice['payable_amount']?.toString() ?? '0') ?? 0;
 //    final outstanding = double.tryParse(invoice['total_outstanding_balance']?.toString() ?? '0') ?? 0;
 //    final previousOutstanding = outstanding - totalCredit;
 //
 //    final grossAmount = double.tryParse(invoice['gross_amount']?.toString() ?? '0') ?? 0;
 //    final taxAmount = double.tryParse(invoice['tax_amount']?.toString() ?? '0') ?? 0;
 //    final netAmount = double.tryParse(invoice['net_amount']?.toString() ?? '0') ?? 0;
 //    final refundAmount = double.tryParse(invoice['refund_amount']?.toString() ?? '0') ?? 0;
 //    final roundOff = double.tryParse(invoice['rounded_amount']?.toString() ?? '0') ?? 0;
 //
 //    final discountPercentage = double.tryParse(invoice['discount_percentage']?.toString() ?? '0') ?? 0;
 //    final discountAmount = double.tryParse(invoice['discount_amount']?.toString() ?? '0') ?? 0;
 //
 //    String formattedDate = invoiceDate;
 //    try {
 //      final parsed = DateFormat('yyyy-MM-dd HH:mm:ss').parse(invoiceDate);
 //      formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(parsed);
 //    } catch (_) {}
 //
 //    // --- Company Info ---
 //    bytes += generator.text(companyName, styles: PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2));
 //    if (companyAddress.isNotEmpty) bytes += generator.text(companyAddress, styles: PosStyles(align: PosAlign.center));
 //    if (companyEmail.isNotEmpty) bytes += generator.text("Email: $companyEmail", styles: PosStyles(align: PosAlign.center));
 //    if (companyContact.isNotEmpty) bytes += generator.text("Contact: $companyContact", styles: PosStyles(align: PosAlign.center));
 //    if (companyGST.isNotEmpty) bytes += generator.text("GSTIN: $companyGST", styles: PosStyles(align: PosAlign.center));
 //    if (companyPAN.isNotEmpty) bytes += generator.text("PAN: $companyPAN", styles: PosStyles(align: PosAlign.center));
 //    bytes += generator.hr();
 //
 //    // --- Invoice Info ---
 //    bytes += generator.row([
 //      PosColumn(
 //        text: 'Invoice No:',
 //        width: 3,
 //        styles: PosStyles(bold: true),
 //      ),
 //      PosColumn(
 //        text: invoiceNo,
 //        width: 9,
 //      ),
 //    ]);
 //    bytes += generator.row([
 //      PosColumn(
 //        text: 'date_colon'.tr,
 //        width: 3,
 //        styles: PosStyles(bold: true),
 //      ),
 //      PosColumn(
 //        text: formattedDate,
 //        width: 9,
 //      ),
 //    ]);
 //    bytes += generator.row([
 //      PosColumn(
 //        text: 'Biller:',
 //        width: 3,
 //        styles: PosStyles(bold: true),
 //      ),
 //      PosColumn(
 //        text: createdBy,
 //        width: 9,
 //      ),
 //    ]);
 //
 //    // bytes += generator.text("Invoice No: $invoiceNo");
 //    // bytes += generator.text("Date     : $formattedDate");
 //    // bytes += generator.text("Biller   : $createdBy");
 //    bytes += generator.hr();
 //
 //    // --- Item Table ---
 //    bytes += generator.row([
 //      PosColumn(text: 'Item', width: 6, styles: PosStyles(bold: true)),
 //      PosColumn(text: 'Qty', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
 //      PosColumn(text: 'Rate', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
 //
 //      PosColumn(text: 'Amt', width: 2, styles: PosStyles(bold: true, align: PosAlign.right)),
 //    ]);
 //
 //
 //    for (final item in items) {
 //      final name = item['item_name'] ?? 'na'.tr;
 //      final price = double.tryParse(item['purchased_price']?.toString() ?? '0') ?? 0;
 //      final qty = num.tryParse(item['qty']?.toString() ?? '0') ?? 0;
 //      final total = price * qty;
 //
 //      bytes += generator.row([
 //        PosColumn(text: name.length > 15 ? name.substring(0, 15) : name, width: 6),
 //        PosColumn(text: qty.toString(), width: 2, styles: PosStyles(align: PosAlign.right)),
 //        PosColumn(text: price.toStringAsFixed(2), width: 2, styles: PosStyles(align: PosAlign.right)),
 //        PosColumn(text: total.toStringAsFixed(2), width: 2, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //    bytes += generator.hr();
 //
 //    // --- Totals ---
 //    bytes += generator.row([
 //      PosColumn(text: 'subtotal'.tr, width: 8),
 //      PosColumn(text: grossAmount.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
 //    ]);
 //    bytes += generator.row([
 //      PosColumn(text: 'Tax'.tr, width: 8),
 //      PosColumn(text: taxAmount.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
 //    ]);
 //    if (discountAmount > 0) {
 //      bytes += generator.row([
 //        PosColumn(text: 'Discount (${discountPercentage.toStringAsFixed(2)}%)', width: 8),
 //        PosColumn(text: '-${discountAmount.toStringAsFixed(2)}', width: 4, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //
 //
 //    if (roundOff != 0) {
 //      bytes += generator.row([
 //        PosColumn(text: 'round_off'.tr, width: 8),
 //        PosColumn(text: '${roundOff.toStringAsFixed(2)}', width: 4, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //
 //    bytes += generator.hr();
 //    bytes += generator.row([
 //      PosColumn(text: 'TOTAL', width: 8, styles: PosStyles(bold: true)),
 //      PosColumn(text: netAmount.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right, bold: true)),
 //    ]);
 //    bytes += generator.hr();
 //
 //    // --- Payment Summary ---
 //    if (totalCash > 0) {
 //      bytes += generator.row([
 //        PosColumn(text: 'cash'.tr, width: 8,styles: PosStyles(bold: true)),
 //        PosColumn(text: totalCash.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //    if (totalUpi > 0) {
 //      bytes += generator.row([
 //        PosColumn(text: 'upi'.tr, width: 8 ,styles: PosStyles(bold: true)),
 //        PosColumn(text: totalUpi.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //    if (totalCredit > 0) {
 //      bytes += generator.row([
 //        PosColumn(text: 'credit'.tr, width: 8,styles: PosStyles(bold: true)),
 //        PosColumn(text: totalCredit.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //    if (refundAmount > 0) {
 //      bytes += generator.row([
 //        PosColumn(text: 'Return', width: 8),
 //        PosColumn(text: '-${refundAmount.toStringAsFixed(2)}', width: 4, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //    // --- Tax Summary ---
 //    Map<String, double> taxSummary = {};
 //    for (final item in items) {
 //      final qty =  1;
 //      final taxes = item['taxes'] ?? [];
 //      if (taxes is List) {
 //        for (final tax in taxes) {
 //          final name = tax['tax_name'] ?? 'No Tax';
 //          final amount = double.tryParse(tax['tax_amount']?.toString() ?? '0') ?? 0;
 //          taxSummary[name] = (taxSummary[name] ?? 0) + amount * qty;
 //        }
 //      }
 //    }
 //
 //    if (taxSummary.isNotEmpty) {
 //      bytes += generator.hr();
 //      bytes += generator.text('Tax Summary', styles: PosStyles(align: PosAlign.center, bold: true));
 //      taxSummary.forEach((name, total) {
 //        bytes += generator.row([
 //          PosColumn(text: name, width: 6),
 //          PosColumn(text: total.toStringAsFixed(2), width: 6, styles: PosStyles(align: PosAlign.right)),
 //        ]);
 //      });
 //      bytes += generator.hr();
 //    }
 //
 //
 //    // --- Customer Details ---
 //    bytes += generator.feed(1);
 //    bytes += generator.text('Customer: $customerName');
 //    if (customerAddress.isNotEmpty) bytes += generator.text('Address : $customerAddress');
 //    if (customerContact.isNotEmpty) bytes += generator.text('Contact : $customerContact');
 //    if (customerGST.isNotEmpty) bytes += generator.text('GST     : $customerGST');
 //    if (customerFSSAI.isNotEmpty) bytes += generator.text('FSSAI   : $customerFSSAI');
 //    // --- Outstanding ---
 //    if (previousOutstanding > 0) {
 //      bytes += generator.row([
 //        PosColumn(text: 'previous_outstanding'.tr, width: 8),
 //        PosColumn(text: previousOutstanding.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //    if (outstanding > 0) {
 //      bytes += generator.row([
 //        PosColumn(text: 'Total Outstanding'.tr, width: 8),
 //        PosColumn(text: outstanding.toStringAsFixed(2), width: 4, styles: PosStyles(align: PosAlign.right)),
 //      ]);
 //    }
 //
 //
 //    // --- Footer ---
 //    bytes += generator.feed(1);
 //    bytes += generator.text('Thank you for your visit!', styles: PosStyles(align: PosAlign.center, bold: true));
 //    bytes += generator.feed(2);
 //    bytes += generator.cut();
 //
 //    await PrintService.printBytes(context, bytes);
 //  }

  static Future<void> requestBluetoothPermissions() async {
    final connectStatus = await Permission.bluetoothConnect.status;
    final scanStatus = await Permission.bluetoothScan.status;

    if (connectStatus.isPermanentlyDenied || scanStatus.isPermanentlyDenied) {
      if (navigatorKey.currentContext != null) {
        ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
          SnackBar(
            content: const Text("Please enable Bluetooth permissions in settings"),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: "Settings",
              onPressed: () {
                openAppSettings();
              },
            ),
          ),
        );
      }
      return;
    }

    if (!connectStatus.isGranted) {
      await Permission.bluetoothConnect.request();
    }
    if (!scanStatus.isGranted) {
      await Permission.bluetoothScan.request();
    }
  }

  /// Helper to generate common receipt bytes
  static Future<List<int>> _generateReceiptBytes(String printerType) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile); // Assuming 80mm paper

    List<int> bytes = [];

    bytes += generator.text(
      'YOUR COMPANY NAME',
      styles: const PosStyles(
        align: PosAlign.center,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
        bold: true,
      ),
    );
    bytes += generator.feed(1);
    bytes += generator.hr();
    bytes += generator.text(
      'Date: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.hr();
    bytes += generator.feed(1);

    bytes += generator.row([
      PosColumn(text: 'Item', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(text: 'Price'.tr, width: 6, styles: const PosStyles(bold: true, align: PosAlign.right)),
    ]);
    bytes += generator.text('-', styles: const PosStyles(align: PosAlign.center)); // Separator line
    bytes += generator.row([
      PosColumn(text: 'Coffee', width: 6),
      PosColumn(text: '₹150.00', width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Sandwich', width: 6),
      PosColumn(text: '₹200.00', width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Water', width: 6),
      PosColumn(text: '₹50.00', width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);
    bytes += generator.feed(1);
    bytes += generator.hr();
    bytes += generator.feed(1);
    bytes += generator.row([
      PosColumn(text: 'Total'.tr, width: 6, styles: const PosStyles(bold: true, height: PosTextSize.size2, width: PosTextSize.size2)),
      PosColumn(text: '₹400.00', width: 6, styles: const PosStyles(bold: true, height: PosTextSize.size2, width: PosTextSize.size2, align: PosAlign.right)),
    ]);
    bytes += generator.feed(2);
    bytes += generator.text('Printer Type: $printerType', styles: const PosStyles(align: PosAlign.center));
    bytes += generator.feed(1);
    bytes += generator.text(
      'Thank you for your purchase!',
      styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
    );
    bytes += generator.feed(3); // More feeds for paper advance
    bytes += generator.cut();

    return bytes;
  }
  static Future<void> printReceiptBluetooth(BuildContext context) async {
    await requestBluetoothPermissions();

    final bluetoothService =
    Provider.of<BluetoothService>(context, listen: false);
    await bluetoothService.checkConnection(); // Refresh connection status

    if (!bluetoothService.isConnected) {
      showAppSnackBar(
          context, "Bluetooth printer not connected. Please configure.",
          isError: true);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ThermalPrinterConfigurationScreen()),
      );
      return;
    }

    try {
      final List<int> bytes = await _generateReceiptBytes("Bluetooth");
      await PrintBluetoothThermal.writeBytes(bytes); // Use printBytes
      showAppSnackBar(context, "Print sent to Bluetooth printer", isSuccess: true);
    } catch (e) {
      print("Error printing to Bluetooth: $e");
      showAppSnackBar(
          context, "Error printing to Bluetooth printer.",
          isError: true);
    }
  }
  static Future<void> printReceiptBluetooth2(BuildContext context,List<int> bytes) async {
    await requestBluetoothPermissions();

    final bluetoothService =
    Provider.of<BluetoothService>(context, listen: false);
    await bluetoothService.checkConnection(); // Refresh connection status

    if (!bluetoothService.isConnected) {
      showAppSnackBar(
          context, "Bluetooth printer not connected. Please configure.",
          isError: true);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ThermalPrinterConfigurationScreen()),
      );
      return;
    }

    try {
      // final List<int> bytes = await _generateReceiptBytes("Bluetooth");
      await PrintBluetoothThermal.writeBytes(bytes); // Use printBytes
      showAppSnackBar(context, "Print sent to Bluetooth printer", isSuccess: true);
    } catch (e) {
      print("Error printing to Bluetooth: $e");
      showAppSnackBar(
          context, "Error printing to Bluetooth printer.",
          isError: true);
    }
  }
  static Future<void> printReceiptWifi(BuildContext context) async {
    final wifiService = Provider.of<WifiService>(context, listen: false);

    if (!wifiService.isConnected || wifiService.selectedPrinterIp == null) {
      showAppSnackBar(
          context, "Wi-Fi printer not configured. Please connect.",
          isError: true);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ThermalPrinterConfigurationScreen(initialTab: 1)), // Go to Wi-Fi tab
      );
      return;
    }

    try {
      final List<int> bytes = await _generateReceiptBytes("Wi-Fi");
      await wifiService.printBytes(bytes); // Use printBytes
      showAppSnackBar(context, "Print sent to Wi-Fi printer", isSuccess: true);
    } catch (e) {
      print("Error printing to Wi-Fi: $e");
      showAppSnackBar(
          context, "Error printing to Wi-Fi printer.",
          isError: true);
    }
  }
//   static void testPrint(BuildContext context, Map<String, dynamic> invoice, List<Map<String, dynamic>> items) async {
//     String invoiceNo = invoice['invoice_number'] ?? "N/A";
//     String invoiceDate = invoice['invoice_datetime_ist'] ?? "Unknown Date";
//     String createdByName = invoice['created_by_name'] ?? "N/A";
//     String customerName = invoice['customer_name'] ?? "Walk-in Customer";
//     String customerAddress = invoice['customer_address'] ?? "N/A";
//     String customerContact = invoice['customer_contact'] ?? "N/A";
//     String paymentMethod = invoice['payment_method'] ?? "Cash";
//     String branchName = invoice['branch_name'] ?? 'NEW SHOP';
//
//     final paymentInfo = invoice['paymentInfo'][0];
//     double totalCash = double.parse(paymentInfo['cash']?.toString() ?? "0.00");
//     double totalUpi = double.parse(paymentInfo['upi']?.toString() ?? "0.00");
//     double totalCredit = double.tryParse(invoice['payable_amount']?.toString() ?? "0.00") ?? 0.00;
//
//     double totalOutstandingBalance = double.tryParse(invoice['total_outstanding_balance']?.toString() ?? "0.00") ?? 0.00;
//     double previousOutstanding = totalOutstandingBalance - totalCredit;
//
// // ✅ Extract discount fields
//     double discountPercentage = double.tryParse(invoice['discount_percentage']?.toString() ?? "0.00") ?? 0.00;
//     double discountAmount = double.tryParse(invoice['discount_amount']?.toString() ?? "0.00") ?? 0.00;
//
// // Format date
//     String formattedDate = "Unknown Date";
//     if (invoiceDate != "Unknown Date") {
//       try {
//         DateFormat inputFormat = DateFormat('yyyy-MM-dd HH:mm:ss');
//         DateTime parsedDate = inputFormat.parse(invoiceDate);
//         formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(parsedDate);
//       } catch (e) {
//         formattedDate = invoiceDate;
//       }
//     }
//
// // Header
//     String receipt = """
// ==============================================
//            $branchName
// createdBy: $createdByName
// ==============================================
// Invoice No : $invoiceNo
// Date       : $formattedDate
// Customer   : $customerName
//              $customerAddress
//              $customerContact
// """;
//
//     receipt += """
// ==============================================
// Item Name       Price    Qty     Total
// ==============================================
// """;
//
// // Loop through items
//     for (var item in items) {
//       String name = item['item_name']?.toString() ?? "N/A";
//       // int qty = int.tryParse(item['qty']?.toString() ?? "0") ?? 0;
//       num qty = num.tryParse(item['qty']?.toString() ?? "0") ?? 0;
//       double price = double.tryParse(item['purchased_price']?.toString() ?? "0.00") ?? 0.00;
//       double itemTotal = price * qty;
//
//       // Format strings for fixed-width alignment
//       String qtyStr = qty.toString().padLeft(3);
//       String priceStr = "${price.toStringAsFixed(2)}";
//       String totalStr = "${itemTotal.toStringAsFixed(2)}";
//
//       receipt += "${name.padRight(15).substring(0, 15)} $priceStr  $qtyStr      $totalStr\n";
//     }
//
// // Subtotal, tax, and total
//     String subtotal = "${invoice['gross_amount'] ?? "0.00"}";
//     String taxAmount = "${invoice['tax_amount'] ?? "0.00"}";
//     String total = "${invoice['net_amount'] ?? "0.00"}";
//
//     receipt += """
// ==============================================
// Subtotal              : ${subtotal.padLeft(15)}
// Tax                   : ${taxAmount.padLeft(15)}
// ==============================================
// TOTAL                 : ${total.padLeft(15)}
// ==============================================
// """;
//
//     final refundAmount = double.tryParse(invoice['refund_amount'] ?? "0.00") ?? 0.00;
//
//     if (refundAmount > 0.00) {
//       receipt += """Refund                :           ${refundAmount.toStringAsFixed(2).padLeft(5)}
// """;
//     }
//     if (discountPercentage > 0 || discountAmount > 0) {
//       receipt += "Discount (${discountPercentage.toStringAsFixed(2)}%)     :           ${discountAmount.toStringAsFixed(2)}\n";
//     }
//
// // Add payment details dynamically
//     if (totalCash > 0) {
//       receipt += "Cash                  :           ${totalCash.toStringAsFixed(2)}\n";
//     }
//     if (totalUpi > 0) {
//       receipt += "Online                :           ${totalUpi.toStringAsFixed(2)}\n";
//
//
//
//     }
//
//     if (totalCredit > 0) {
//       receipt += "Current outstanding   :           ${totalCredit.toStringAsFixed(2)}\n";
//     }
//
// // Add Previous Outstanding if applicable
// //     if (previousOutstanding > 0) {
//     if(invoice['customer_id'] !=null){
//       receipt += "Previous Outstanding  :           ${previousOutstanding.toStringAsFixed(2)}\n";
//      }
//
//     if (totalOutstandingBalance > 0) {
//       receipt += "Total Outstanding     :           ${totalOutstandingBalance.toStringAsFixed(2)}\n";
//     }
//
//     receipt += """
// ==============================================
//                 Thank You!
//               Visit Again!
// ==============================================
// """;
//
// // Send receipt to printer
//     await PrintService.printReceipt(context, receipt);
//   }


}
class ThermalPrinterConfigurationScreen extends StatefulWidget {
  final int initialTab;

  const ThermalPrinterConfigurationScreen({Key? key, this.initialTab = 0}) : super(key: key);

  @override
  _ThermalPrinterConfigurationScreenState createState() => _ThermalPrinterConfigurationScreenState();
}
class _ThermalPrinterConfigurationScreenState extends State<ThermalPrinterConfigurationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _wifiIpController = TextEditingController();
  final TextEditingController _wifiPortController = TextEditingController();
  bool isPrinting = false;
  bool isLoading =false;
  String? savedIp;
  @override
  void initState() {
    super.initState();
    requestPermission();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    Provider.of<BluetoothService>(context, listen: false).checkBluetoothStatus();


    final wifiService = Provider.of<WifiService>(context, listen: false);
    if (wifiService.selectedPrinterIp != null) {
      _wifiIpController.text = wifiService.selectedPrinterIp!;
      _wifiPortController.text ='9100';
    } else {
      _wifiPortController.text = '9100';
    }
    loadSavedIp();
  }
   void requestPermission()async{
     await PrintService. requestBluetoothPermissions();

   }
  Future<void> loadSavedIp() async {
    setState(() {
      isLoading=true;
    });

    final wifiService = Provider.of<WifiService>(context,listen: false);
    wifiService.autoConnectPrinter();
    final box = Hive.box('printer_settings');
    final ip = box.get('wifi_printer_ip');

    if (ip != null && ip is String) {

      // final socket= await Socket.connect(ip, 9100, timeout: const Duration(seconds: 5));
      setState(() {
        savedIp = ip;
        _wifiIpController.text = ip;
        // wifiService._selectedPrinterIp=ip;
        // wifiService. _socket = socket;
      });
    }
    setState(() {
      isLoading=false;
    });

  }

  Future<void> saveIp(String ip) async {
    setState(() {
      isLoading=true;
    });

    final box = Hive.box('printer_settings');
    await box.put('wifi_printer_ip', ip);
    setState(() {
      savedIp = ip;
    });
    setState(() {
      isLoading=false;
    });

  }
  Future<void> testWifiPrint() async {
    setState(() {
      isLoading = true;
    });

    final ip = _wifiIpController.text.trim();
    if (ip.isEmpty) {
      ToastificationService.showAlert('Please enter printer IP address', 'Validation Failed');
      setState(() {
        isLoading = false;
      });
      return;
    }

    try {
      setState(() => isPrinting = true);
      await saveIp(ip);

      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);
      final List<int> bytes = [];

      // Header
      bytes.addAll(generator.text(
        'POS SHOP NAME',
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      ));
      bytes.addAll(generator.text(
        '123, Sample Street, City\nPhone: 1234567890',
        styles: const PosStyles(align: PosAlign.center),
      ));
      bytes.addAll(generator.hr());

      // Date & Bill No
      bytes.addAll(generator.row([
        PosColumn(text: 'Bill No: 1001', width: 6),
        PosColumn(
          text: 'Date: ${DateTime.now().toString().split(".").first}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]));

      bytes.addAll(generator.hr());

      // Items
      bytes.addAll(generator.row([
        PosColumn(text: 'Item', width: 6, styles: const PosStyles(bold: true)),
        PosColumn(text: 'Qty', width: 2, styles: const PosStyles(bold: true)),
        PosColumn(text: 'Price'.tr, width: 4, styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]));

      bytes.addAll(generator.row([
        PosColumn(text: 'Milk 1L', width: 6),
        PosColumn(text: '2', width: 2),
        PosColumn(text: 'Rs 50.00', width: 4, styles: const PosStyles(align: PosAlign.right)),
      ]));

      bytes.addAll(generator.row([
        PosColumn(text: 'Bread', width: 6),
        PosColumn(text: '1', width: 2),
        PosColumn(text: 'Rs 25.00', width: 4, styles: const PosStyles(align: PosAlign.right)),
      ]));

      bytes.addAll(generator.row([
        PosColumn(text: 'Eggs 6pc', width: 6),
        PosColumn(text: '1', width: 2),
        PosColumn(text: 'Rs 40.00', width: 4, styles: const PosStyles(align: PosAlign.right)),
      ]));

      bytes.addAll(generator.hr());

      // Totals
      bytes.addAll(generator.row([
        PosColumn(text: 'subtotal'.tr, width: 8),
        PosColumn(text: 'Rs 115.00', width: 4, styles: const PosStyles(align: PosAlign.right)),
      ]));

      bytes.addAll(generator.row([
        PosColumn(text: 'Tax (5%)', width: 8),
        PosColumn(text: 'Rs 5.75', width: 4, styles: const PosStyles(align: PosAlign.right)),
      ]));

      bytes.addAll(generator.hr());

      bytes.addAll(generator.row([
        PosColumn(text: 'TOTAL', width: 8, styles: const PosStyles(bold: true)),
        PosColumn(text: 'Rs 120.75', width: 4, styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]));

      bytes.addAll(generator.feed(1));
      bytes.addAll(generator.text(
        'Thank you for shopping!',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ));
      bytes.addAll(generator.feed(3));
      bytes.addAll(generator.cut());

      final socket = await Socket.connect(ip, 9100, timeout: const Duration(seconds: 10));

      socket.add(bytes);
      await socket.flush();
      await Future.delayed(const Duration(milliseconds: 200));
      await socket.close();

      ToastificationService.showAlert('Sample bill printed via Wi-Fi', 'Success'.tr);
    } catch (e) {
      ToastificationService.showAlert(e.toString(), 'Print failed');
    } finally {
      setState(() {
        isPrinting = false;
        isLoading = false;
      });
    }
  }



  @override
  void dispose() {
    _tabController.dispose();
    _wifiIpController.dispose();
    _wifiPortController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bluetoothService = Provider.of<BluetoothService>(context);
    final wifiService = Provider.of<WifiService>(context);
    bluetoothService.  checkBluetoothStatus();
    Provider.of<BluetoothService>(context).checkBluetoothStatus();
    return PublicScaffold(
      title: 'printer_configuration'.tr,
      isLoading: isLoading,
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Bluetooth'),
              Tab(text: 'Wi-Fi'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildBluetoothConfig(bluetoothService),
                _buildWifiConfig(wifiService),
              ],
            ),
          ),

        ],
      ),
    );
  }

  Widget _buildBluetoothConfig(BluetoothService bluetoothService) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 4,
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: SwitchListTile(
                title:   Text('enable_bluetooth'.tr),
                value: bluetoothService.bluetoothEnabled,
                onChanged: (enabled) async {
                  await bluetoothService.toggleBluetooth(enabled);
                },
              ),
            ),
          ),

          if (bluetoothService.bluetoothEnabled) ...[
            const SizedBox(height: 12),
            Card(

              elevation: 4,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     Text(
                      'paired_bluetooth_devices'.tr,
                      style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    bluetoothService.devices.isEmpty && !bluetoothService.bluetoothEnabled
                        ?  Text('bluetooth_off'.tr)
                        : bluetoothService.devices.isEmpty
                        ?  Text('no_paired_bluetooth'.tr)
                        : DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: bluetoothService.selectedPrinterMac,
                        hint:  Text(
                          'choose_a_printer'.tr,
                          style: TextStyle(
                              fontSize: 16, color: Colors.grey),
                        ),
                        isExpanded: true,
                        items: bluetoothService.devices.map((device) {
                          return DropdownMenuItem(
                            value: device.macAdress,
                            child: Text(device.name),
                          );
                        }).toList(),
                        onChanged: (value) async {
                          if (kDebugMode) {
                            print(value);
                          }
                          if (value != null) {
                            await bluetoothService.connectPrinter(value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (bluetoothService.selectedPrinterMac != null)
                      Text(
                        'Connected: ${bluetoothService.selectedPrinterMac}',
                        style: const TextStyle(color: Colors.green),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Scan Button (Small)
                        ElevatedButton.icon(
                          onPressed: () async {
                            await bluetoothService.scanPrinters();
                            showAppSnackBar(context, "Scanning for devices...", isInfo: true);
                          },
                          icon: const Icon(Icons.bluetooth_searching, size: 18, color: Colors.white),
                          label:  Text(
                            'Scan'.tr,
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: const Color(0xFF1565C0), // Deep Blue
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            elevation: 3,
                            shadowColor: AppColors.primaryDarkColor,
                          ),
                        ),

                        // Disconnect Button (Only if connected)
                        if (bluetoothService.isConnected)
                          ElevatedButton.icon(
                            onPressed: () async {
                              await bluetoothService.disconnect();
                            },
                            icon: const Icon(Icons.link_off, size: 18, color: Colors.white),
                            label:  Text(
                              'disconnect'.tr,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                            ),
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: const Color(0xFFC62828), // Deep Red
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                              elevation: 3,
                              shadowColor: Colors.redAccent.withOpacity(0.4),
                            ),
                          ),
                      ],
                    )

                  ],
                ),
              ),
            ),
            // const SizedBox(height: 12),
            // ElevatedButton(
            //   onPressed: () {
            //     PrintService.printReceiptBluetooth(context);
            //   },
            //   child: const Text('test_bluetooth_print'.tr),
            // ),
          ],
        ],
      ),
    );
  }
  List<String> foundPrinters = [];


  Widget _buildWifiConfig(WifiService wifiService) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [

          Card(
            elevation: 4,
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text(
                    'wifi_printer_config'.tr,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                    CustomTextField2(
                    controller: _wifiIpController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    labelText: "Printer IP Address",
                    hintText: 'e.g., 192.168.1.100',

                  ),
                  const SizedBox(height: 20),
                  CustomTextField2(
                    controller: _wifiPortController,
                    keyboardType: TextInputType.number,
                      labelText: 'printer_port'.tr,
                      hintText: 'e.g., 9100',

                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Connect Wi-Fi Printer
                      ButtonBelowTextWidget(
                        onTap: () async {
                          setState(() {
                            isLoading=true;
                          });
                          final ip = _wifiIpController.text.trim();
                          final port = int.tryParse(_wifiPortController.text.trim());
                          if (ip.isNotEmpty && port != null) {
                            final res = await wifiService.connectToPrinter(ip);
                            // if (res) {
                              await saveIp(ip);
                            // }
                          } else {
                            showAppSnackBar(
                              context,
                              "Please enter a valid IP address and port.",
                              isError: true,
                            );
                          }
                          setState(() {
                            isLoading=false;
                          });
                        },
                        icon: Icons.wifi,
                        text: "Connect",
                        iconColor: AppColors.primaryDarkColor,
                      ),

                      // Test Print
                      ButtonBelowTextWidget(
                        onTap: () async {
                          setState(() {
                            isLoading=true;
                          });
                          await testWifiPrint();
                          setState(() {
                            isLoading=false;
                          });
                        },
                        icon: Icons.print,
                        iconColor: Colors.green,
                        text: "Test Print",
                        // backgroundColor: Colors.green[700]!,
                      ),

                      // Disconnect Button
                      if (wifiService.isConnected)
                        ButtonBelowTextWidget(
                          onTap: () {
                            wifiService.disconnect();
                            _wifiIpController.clear();
                            _wifiPortController.text = '9100';
                          },
                          icon: Icons.link_off,
                          iconColor: Colors.red,
                          text: "Disconnect",
                          // backgroundColor: const Color(0xFFC62828),
                        ),
                    ],
                  ),

                  // Row(
                  //   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  //   children: [
                  //     // Connect Wi-Fi Printer Button (Compact)
                  //     ElevatedButton.icon(
                  //       onPressed: () async {
                  //         final ip = _wifiIpController.text.trim();
                  //         final port = int.tryParse(_wifiPortController.text.trim());
                  //         if (ip.isNotEmpty && port != null) {
                  //           // await wifiService.connectPrinter(ip);
                  //           final res =await wifiService.connectPrinter(_wifiIpController.text, port: int.parse(_wifiPortController.text));
                  //           if(res){
                  //             await saveIp(_wifiIpController.text);
                  //           }
                  //
                  //         } else {
                  //           showAppSnackBar(
                  //             context,
                  //             "Please enter a valid IP address and port.",
                  //             isError: true,
                  //           );
                  //         }
                  //       },
                  //       icon: const Icon(Icons.wifi, size: 18, color: Colors.white),
                  //       label: const Text(
                  //         'connect'.tr,
                  //         style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  //       ),
                  //       style: ElevatedButton.styleFrom(
                  //         foregroundColor: Colors.white,
                  //         backgroundColor: const Color(0xFF0277BD), // Dark cyan-blue
                  //         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  //         shape: RoundedRectangleBorder(
                  //           borderRadius: BorderRadius.circular(25),
                  //         ),
                  //         elevation: 3,
                  //         shadowColor: AppColors.primaryDarkColor,
                  //       ),
                  //     ),
                  //     ElevatedButton(
                  //       onPressed: () async {
                  //         await testWifiPrint();
                  //       },
                  //       child: Text("Test Wi-Fi Print"),
                  //     ),
                  //
                  //     // Disconnect Button (Compact)
                  //     if (wifiService.isConnected)
                  //       ElevatedButton.icon(
                  //         onPressed: () {
                  //           wifiService.disconnect();
                  //           _wifiIpController.clear();
                  //           _wifiPortController.text = '9100'; // Reset
                  //         },
                  //         icon: const Icon(Icons.link_off, size: 18, color: Colors.white),
                  //         label: const Text(
                  //           'disconnect'.tr,
                  //           style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  //         ),
                  //         style: ElevatedButton.styleFrom(
                  //           foregroundColor: Colors.white,
                  //           backgroundColor: const Color(0xFFC62828), // Dark red
                  //           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  //           shape: RoundedRectangleBorder(
                  //             borderRadius: BorderRadius.circular(25),
                  //           ),
                  //           elevation: 3,
                  //           shadowColor: Colors.redAccent.withOpacity(0.3),
                  //         ),
                  //       ),
                  //   ],
                  // ),


                  const SizedBox(height: 10),
                  if (wifiService.isConnected)
                    Text(
                      'Connected to: ${wifiService.selectedPrinterIp}:9100',
                      style: const TextStyle(color: Colors.green),
                    ),
                ],
              ),
            ),
          ),

        ],
      ),
    );
  }
}




