import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/customer_screen.dart';
import 'package:pos/screens/ThermalPrinterconfigurationScreen.dart';
import 'package:pos/screens/reports_screen.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'dart:io';
import 'package:pos/config/language_provider.dart';

import '../Providers/HomeProvider.dart';
import '../Services/CommonService.dart';
import '../Services/apiService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import '../config/apiConfig.dart';
import '../main.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'CategoryScreen.dart';
import 'credit_management_screen.dart';
import 'homeScreen.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'invoice_edit_screen.dart';
import 'invoice_view_screen.dart';

import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';

class InvoiceNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> invoiceList = [];
  List<Map<String, dynamic>> itemWithPrice = [];
  Map<String, dynamic> singleInvoiceDetails = {};
  String selectedBranchIdForGetInvoice = "";
  String selectedCustomerIdForGetInvoice = "";
  String selectedEmployeeIdForGetInvoice = "";
  String selectedInvoiceStatusForGetInvoice = "";
  List<InvoiceItem> carttlist = [];
  DateTime selectedForGetDate = DateTime.now(); // 🔹 Stores selected date
  double totalAmount = 0.00; // Variable to store total amount
  // totalAmount = 0.0;
  double roundedTotalAmount = 0.00; // Variable to store the rounded total
  double roundOffDifference = 0.00; // Variable to store the round-off amount
  // List<Map<String, dynamic>> editedInvoiceItems = [];
  // Load items based on category
  Future<void> loadInvoices(
      String? date, dynamic branchId, customer_id, dynamic employee_id,
      {String? invoiceStatus}) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      var localBranchId = null;
      if (LoginData?.employeeRole != "Admin") {
        localBranchId = LoginData?.branchId;
      } else {
        localBranchId = branchId;
      }

      Map<String, dynamic> queryParams = {
        "branch_id": localBranchId ?? LoginData?.branchId,
        "from_date": date,
        "to_date": date,
        "customer_id": customer_id,
        "cashier_user_id": employee_id
      };

      if (invoiceStatus != null && invoiceStatus.isNotEmpty) {
        queryParams['invoice_status'] = invoiceStatus;
      }

      final response = await _apiService.get(
          endpoint: '${ApiBath.invoiceList}', queryParameters: queryParams);
      invoiceList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading invoiceList: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e\nStackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadInvoiceDetails(dynamic invoice_id) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService
          .get(endpoint: '${ApiBath.invoiceList}', queryParameters: {
        "invoice_id": invoice_id,
      });
      singleInvoiceDetails = response['data'] ?? {};
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading invoiceList: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e\nStackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  Future<void> PrintInvoice(BuildContext context, dynamic invoice_id) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService
          .get(endpoint: '${ApiBath.invoiceList}', queryParameters: {
        "invoice_id": invoice_id,
      });
      final invoiceData = response['data'] ?? {};
      if (invoiceData.isNotEmpty) {
        final invoiceItemsList =
            List<Map<String, dynamic>>.from(invoiceData['items'] ?? []);
        PrintService.invoiceBillPrint(
            context, invoiceData['invoiceData'], invoiceItemsList);
      }
      // return response['data'] ?? {};
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error: $e\nStackTrace: $stackTrace');
      }
      // return {};
    } finally {
      notifyListeners();
    }
  }

  Future<void> shareInvoiceViaWhatsApp({
    required String filePath,
    required String mobileNumber,
    required String invoiceNumber, // Invoice Number for message
    required String amount, // Invoice Amount
  }) async {
    // Check if the number is on WhatsApp
    if (await checkWhatsAppNumber(mobileNumber)) {
      // Verify if the invoice file exists
      if (await File(filePath).exists()) {
        // WhatsApp message content
        String message = Uri.encodeComponent(
            "Hello, \n\nHere is your invoice (Invoice No: $invoiceNumber) with a total amount of ₹$amount.\n"
            "Please find the attached PDF.\n\nThank you!");

        // WhatsApp URI with the invoice message
        final Uri uri =
            Uri.parse("whatsapp://send?phone=$mobileNumber&text=$message");

        // Launch WhatsApp
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // Show Snackbar for file not found
        ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
          SnackBar(
              content: Text('invoice_not_found'.tr),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<bool> checkWhatsAppNumber(String phone) async {
    final Uri url = Uri.parse("https://api.whatsapp.com/send?phone=$phone");
    if (await canLaunchUrl(url)) {
      // Show success Snackbar
      // ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
      //   SnackBar(content: Text("WhatsApp number is valid!"), backgroundColor: Colors.green),
      // );
      return true;
    } else {
      // Show error Snackbar
      // ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
      //   SnackBar(content: Text("This number is not on WhatsApp!"), backgroundColor: Colors.red),
      // );
      return true;
    }
  }

  Future<void> downloadAndSharePDF(
      dynamic billNumber, dynamic invoiceId) async {
    final ApiService apiService = ApiService();
    try {
      // 1. Fetch Invoice Data
      final response = await apiService.get(
        endpoint: '${ApiBath.invoiceList}',
        queryParameters: {"invoice_id": invoiceId},
      );
      if (response['data'] == null) {
        throw Exception('Invoice data not found.');
      }
      final Map<String, dynamic> invoiceData =
          response['data'] as Map<String, dynamic>;
      final List<Map<String, dynamic>> items =
          List<Map<String, dynamic>>.from(invoiceData['items'] ?? []);
      // 2. Prepare Invoice Data for PDF Generation
      final Map<String, dynamic> invoice = {
        ...?invoiceData['invoiceData'],
        'net_amount': (invoiceData['invoiceData']?['net_amount'] is num)
            ? invoiceData['invoiceData']['net_amount']
            : double.tryParse(
                    invoiceData['invoiceData']?['net_amount']?.toString() ??
                        '0.0') ??
                0.0,
      };

      final String? invoiceNumber = invoice['invoice_number']?.toString();
      if (invoiceNumber == null) {
        throw Exception('Invoice number is missing.');
      }

      // 3. Generate PDF and get file path
      final List<int> pdfBytes = await A4InvoiceStructure(invoice, items);

      final String filePath = await _savePdfToTemporaryFile(
        pdfBytes,
        '${invoice['invoice_number']}.pdf',
      );

      // 4. Share the PDF file
      await _sharePdfFile(filePath, invoiceNumber);

      // 5. Clean up by deleting the temporary file
      await _deleteFile(filePath);
    } on PlatformException catch (e) {
      // Handle platform-specific sharing errors
      if (kDebugMode) {
        print('Failed to share: ${e.message}');
      }
    } on Exception catch (e) {
      // Handle API or data processing errors
      if (kDebugMode) {
        print('An error occurred: ${e.toString()}');
      }
    }
  }

  Future<void> PrintA4Inovice(dynamic invoiceId) async {
    final ApiService apiService = ApiService();
    try {
      // 1. Fetch Invoice Data
      final response = await apiService.get(
        endpoint: '${ApiBath.invoiceList}',
        queryParameters: {"invoice_id": invoiceId},
      );
      if (response['data'] == null) {
        throw Exception('Invoice data not found.');
      }
      final Map<String, dynamic> invoiceData =
          response['data'] as Map<String, dynamic>;
      final List<Map<String, dynamic>> items =
          List<Map<String, dynamic>>.from(invoiceData['items'] ?? []);
      // 2. Prepare Invoice Data for PDF Generation
      final Map<String, dynamic> invoice = {
        ...?invoiceData['invoiceData'],
        'net_amount': (invoiceData['invoiceData']?['net_amount'] is num)
            ? invoiceData['invoiceData']['net_amount']
            : double.tryParse(
                    invoiceData['invoiceData']?['net_amount']?.toString() ??
                        '0.0') ??
                0.0,
      };

      final String? invoiceNumber = invoice['invoice_number']?.toString();
      if (invoiceNumber == null) {
        throw Exception('Invoice number is missing.');
      }
      // 3. Generate PDF and get file path
      final List<int> pdfBytes = await A4InvoiceStructure(invoice, items);
      await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async =>
              Uint8List.fromList(pdfBytes));
    } on PlatformException catch (e) {
      // Handle platform-specific sharing errors
      if (kDebugMode) {
        print('Failed to share: ${e.message}');
      }
    } on Exception catch (e) {
      // Handle API or data processing errors
      if (kDebugMode) {
        print('An error occurred: ${e.toString()}');
      }
    }
  }

  /// Helper function to save PDF bytes to a temporary file.
  Future<String> _savePdfToTemporaryFile(
      List<int> pdfBytes, String fileName) async {
    try {
      final Directory dir = await getTemporaryDirectory();
      final File file = File('${dir.path}/$fileName');
      await file.writeAsBytes(pdfBytes);
      return file.path;
    } catch (e) {
      throw Exception("Failed to save PDF file: $e");
    }
  }

  /// Helper function to share the PDF file with a subject and message.
  Future<void> _sharePdfFile(String filePath, String invoiceNumber) async {
    String subject = "Invoice #$invoiceNumber - Payment Receipt";
    String message =
        "Please find the payment receipt for Invoice #$invoiceNumber. Thank you for your payment.";

    await Share.shareXFiles(
      [XFile(filePath)],
      subject: subject,
      text: message,
    );
  }

  /// Helper function to delete a file at a given path.
  Future<void> _deleteFile(String filePath) async {
    try {
      final File file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        if (kDebugMode) {
          print("File deleted successfully");
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print("Failed to delete file: $e");
      }
    }
  }
  List<Map<String, dynamic>> editedInvoiceItems = [];

  List<Map<String, dynamic>> get cartItems => editedInvoiceItems;

  void addItem(Map<String, dynamic> item) {
    var existingItemIndex = editedInvoiceItems.indexWhere(
      (element) => element['item_id'] == item['item_id'],
    );

    if (existingItemIndex != -1) {
      editedInvoiceItems[existingItemIndex]['qty'] += 1;
    } else {
      item['qty'] = 1; // Initialize quantity if it's a new item
      editedInvoiceItems.add(item);
    }

    editedInvoiceItems = mapCartToInvoiceItems();
    notifyListeners();
  }

  void removeItem(int inventoryId) {
    editedInvoiceItems
        .removeWhere((item) => item['inventoryId'] == inventoryId);
    notifyListeners();
  }

  Future<void> updateQuantity(int inventoryId, int quantity) async {
    var existingItemIndex = editedInvoiceItems
        .indexWhere((item) => item['inventoryId'] == inventoryId);
    if (editedInvoiceItems[existingItemIndex]['is_track_stock'] == 'Y') {
      if (quantity > 0 &&
          quantity <= editedInvoiceItems[existingItemIndex]['stock']) {
      } else {
        return;
      }
    }
    if (existingItemIndex != -1) {
      editedInvoiceItems[existingItemIndex]['qty'] = quantity;
      notifyListeners();
    }
  }

  num getItemQuantity(int inventoryId) {
    var existingItem = editedInvoiceItems.firstWhere(
      (item) => item['inventory_id'] == inventoryId,
      orElse: () => {},
    );
    return existingItem.isNotEmpty ? num.parse(existingItem['qty']) : 0;
  }

  int getItemOriginalQuantity(int inventoryId) {
    var existingItem = singleInvoiceDetails['items'].firstWhere(
      (inventoryItem) => inventoryItem['inventory_id'] == inventoryId,
      orElse: () => {}, // Return null if not found
    );
    return existingItem.isNotEmpty ? existingItem['qty'] : 0;
  }

  num get cartCount {
    return editedInvoiceItems.fold(
        0, (sum, item) => sum + (double.parse(item['qty'].toString())));
  }

  List<Map<String, dynamic>> mapCartToInvoiceItems() {
    HomeNotifier homeNotifier =
        Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
    // homeNotifier.getAllInventoryList(null);
    return editedInvoiceItems.map((cartItem) {
      var editedItem = editedInvoiceItems.firstWhere(
        (item) => item['item_id'] == cartItem['item_id'],
        orElse: () => {}, // Return null if not found
      );
      // If editedItem exists, use it; otherwise, find inventory item
      var inventoryItem = homeNotifier.CurrentAllProductItems.firstWhere(
        (inventoryItem) => inventoryItem['item_id'] == cartItem['item_id'],
        orElse: () => {}, // Return null if not found
      );
      var originalInvoiceItem = singleInvoiceDetails['items'].firstWhere(
        (inventoryItem) => inventoryItem['item_id'] == cartItem['item_id'],
        orElse: () => {}, // Return null if not found
      );

      var insertItem = inventoryItem.isNotEmpty ? inventoryItem : editedItem;
      return {
        "original_qty": originalInvoiceItem['qty'],
        "invoice_item_id": editedItem['invoice_item_id'],
        "item_id": insertItem['item_id'],
        "inventory_id": insertItem['inventory_id'],

        // "gross_amount":(double.parse(cartItem['purchased_price'] ?? insertItem['item_price']))  * cartItem['qty'],
        // "net_amount": (double.parse(cartItem['purchased_price'] ?? insertItem['item_price']))  * cartItem['qty'],
        "gross_amount": (double.parse(insertItem['item_price'] ?? "0.00")) *
            (double.parse(cartItem['qty'].toString())),
        "net_amount": ((double.parse(insertItem['item_price'] ?? "0.00")) +
                (double.parse(insertItem['tax_amount']))) *
            (double.parse(cartItem['qty'].toString())),
        "tax_amount": double.parse(insertItem['tax_amount']),
        "qty": cartItem['qty'],
        "purchased_price": insertItem['item_price'],
        // "purchased_price":cartItem['purchased_price'] ?? insertItem['item_price'],
        "cost": insertItem['cost_price'] == null
            ? cartItem['cost']
            : insertItem['cost_price'],
        "selling_price": insertItem['selling_price'],
        "mrp": insertItem['mrp'],
        "item_name": insertItem['item_name'],
        "inStock": inventoryItem['stock_quantity'] > 0,
        "stock": (double.parse(originalInvoiceItem['qty'].toString()) ?? 0) +
            inventoryItem['stock_quantity'],
        "is_track_stock": inventoryItem['is_track_stock'],
        "taxes": inventoryItem['taxes'] != null ? inventoryItem['taxes'] : []
      };
    }).toList();
  }

  List<Map<String, dynamic>> listInvoiceItems() {
    HomeNotifier homeNotifier =
        Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
    // homeNotifier.getAllInventoryList(null);
    return editedInvoiceItems.map((cartItem) {
      return {
        "invoice_item_id": cartItem['invoice_item_id'],
        // "item_id":insertItem['item_id'],
        "inventory_id": cartItem['inventory_id'],
        "gross_amount": (double.parse(
                cartItem['purchased_price'] ?? cartItem['item_price'])) *
            cartItem['qty'],
        "net_amount": ((double.parse(
                    cartItem['purchased_price'] ?? cartItem['item_price'])) +
                double.parse(cartItem['tax_amount'].toString())) *
            cartItem['qty'],
        "tax_amount": double.parse(cartItem['tax_amount'].toString()),
        "qty": cartItem['qty'],
        "purchased_price":
            cartItem['purchased_price'] ?? cartItem['item_price'],
        "cost": cartItem['cost'],
        "selling_price": cartItem['selling_price'],
        "mrp": cartItem['mrp'],
        "item_name": cartItem['item_name'],
        "tax_amount": cartItem['tax_amount'],
        "price_taxes": cartItem['taxes']
      };
    }).toList();
  }

  // invoice_id, customer_id, customer_name, customer_mobile_number,
  // customer_email_address, customer_address, paymentInfo, invoice_items, user_id, branchId
  Future<Map<String, dynamic>> updateInvoice({
    required dynamic invoiceId,
    required dynamic customerId,
    required Map<String, dynamic> paymentDetails,
    String? customerName,
    String? customerMobileNo,
    String? customerAddress,
    String? customerEmailAddress,
  }) async {
    try {
      // Retrieve logged-in user data
      final LoginData = await SessionStorageService.getUserInfo();
      if (LoginData == null) {
        ToastificationService.showToast(
          description: 'User session expired. Please log in again.',
          type: ToastType.warning,
        );
        return {};
      }
      // Check internet connectivity

      // API call to generate invoice
      final response = await _apiService.post(
        endpoint: ApiBath.updateInvoice,
        data: {
          "invoice_id": invoiceId,
          "customer_id": customerId,
          "branchId": LoginData.branchId,
          "invoice_items": listInvoiceItems(),
          "paymentInfo": paymentDetails,
          "customer_name": customerName,
          "customer_mobile_number": customerMobileNo,
          "customer_address": customerAddress,
          "customer_email_address": customerEmailAddress,
        },
        isFormData: false,
      );

      // final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
      // if ((connectivityResult.contains(ConnectivityResult.none))) {
      //   SessionStorageService.clearCart();
      //   // SessionStorageService.clearCart();
      //   // ToastificationService.showToast(
      //   //   description: 'No internet connection. Please check your internet connection',
      //   //   type: ToastType.warning,
      //   // );
      //   return {};
      // }
      // Check API response
      if (response['success'] == true) {
        final invoiceData = response['data'];
        // SessionStorageService.clearCart();
        String formattedDate =
            DateFormat('yyyy-MM-dd').format(selectedForGetDate);
        // 🔹 Format date
        await loadInvoices(formattedDate, selectedBranchIdForGetInvoice,
            selectedCustomerIdForGetInvoice, selectedEmployeeIdForGetInvoice,
            invoiceStatus: selectedInvoiceStatusForGetInvoice);
        await loadInvoiceDetails(invoiceId);
        ToastificationService.showToast(
          description: 'Invoice updated successfully!',
          type: ToastType.success,
        );
        return invoiceData; // Return invoice data if needed
      } else {
        // API responded but with failure
        ToastificationService.showToast(
          description: 'Failed to update invoice: ${response['message']}',
          type: ToastType.warning,
        );
        if (kDebugMode) {
          print('Invoice updation Failed: ${response['message']}');
        }
        return {};
      }
    } catch (e, stackTrace) {
      // Handle unexpected errors
      ToastificationService.showToast(
        description:
            'An error occurred while updating the invoice. Please try again later.',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error updating invoice: $e');
        print('StackTrace: $stackTrace');
      }
      return {};
    }
  }

  Future<Map<String, dynamic>> updateInvoiceStatus({
    required dynamic invoiceId,
    required String invoiceStatus,
  }) async {
    try {
      // Retrieve logged-in user data
      final LoginData = await SessionStorageService.getUserInfo();
      if (LoginData == null) {
        ToastificationService.showToast(
          description: 'User session expired. Please log in again.',
          type: ToastType.warning,
        );
        return {};
      }
      // Check internet connectivity

      // API call to generate invoice
      final response = await _apiService.post(
        endpoint: ApiBath.updateInvoiceStatus,
        data: {
          "invoice_id": invoiceId,
          "invoice_status": invoiceStatus,
          "branchId": LoginData.branchId,
        },
        isFormData: false,
      );

      // final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
      // if ((connectivityResult.contains(ConnectivityResult.none))) {
      //   SessionStorageService.clearCart();
      //   // SessionStorageService.clearCart();
      //   // ToastificationService.showToast(
      //   //   description: 'No internet connection. Please check your internet connection',
      //   //   type: ToastType.warning,
      //   // );
      //   return {};
      // }
      // Check API response
      if (response['success'] == true) {
        final invoiceData = response['data'];
        // SessionStorageService.clearCart();
        String formattedDate =
            DateFormat('yyyy-MM-dd').format(selectedForGetDate);
        // 🔹 Format date
        await loadInvoices(formattedDate, selectedBranchIdForGetInvoice,
            selectedCustomerIdForGetInvoice, selectedEmployeeIdForGetInvoice,
            invoiceStatus: selectedInvoiceStatusForGetInvoice);
        await loadInvoiceDetails(invoiceId);
        ToastificationService.showToast(
          description: 'Invoice cancelled successfully!',
          type: ToastType.success,
        );
        return invoiceData; // Return invoice data if needed
      } else {
        // API responded but with failure
        ToastificationService.showToast(
          description: 'Failed to update invoice: ${response['message']}',
          type: ToastType.warning,
        );
        if (kDebugMode) {
          print('Invoice cancellation Failed: ${response['message']}');
        }
        return {};
      }
    } catch (e, stackTrace) {
      // Handle unexpected errors
      ToastificationService.showToast(
        description:
            'An error occurred while cancelling the invoice. Please try again later.',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error cancelling invoice: $e');
        print('StackTrace: $stackTrace');
      }
      return {};
    }
  }
}

class InvoiceListScreen extends StatefulWidget {
  @override
  _InvoiceListScreenState createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  bool isLoading = false;
  UserModel? loggedInData = null;
  TextEditingController customerSearchController = TextEditingController();

  // Add a filtered invoice list to store the filtered results
  List<Map<String, dynamic>> filteredInvoiceList = [];

  @override
  void initState() {
    super.initState();
    InvoiceNotifier notifier =
        Provider.of<InvoiceNotifier>(context, listen: false);
    notifier.selectedForGetDate = DateTime.now();
    loadInit(); // Load initial invoices for today
  }

  @override
  void dispose() {
    customerSearchController.dispose();
    super.dispose();
  }

  Future<void> loadInit() async {
    final LoginData = await SessionStorageService.getUserInfo();
    setState(() {
      loggedInData = LoginData;
    });

    InvoiceNotifier notifier =
        Provider.of<InvoiceNotifier>(context, listen: false);
    ReportsNotifier reportsNotifier =
        Provider.of<ReportsNotifier>(context, listen: false);

    setState(() {
      isLoading = true;
    });

    String formattedDate =
        DateFormat('yyyy-MM-dd').format(notifier.selectedForGetDate);
    if (LoginData?.employeeRole == "Admin") {
      reportsNotifier.loadBranches();
      reportsNotifier.loadCustomerList();
      reportsNotifier.loadCashiers();
    }

    setState(() {
      notifier.selectedBranchIdForGetInvoice = "";
      if (LoginData?.employeeRole != "Admin") {
        notifier.selectedBranchIdForGetInvoice =
            loggedInData!.branchId.toString();
      }
      notifier.selectedCustomerIdForGetInvoice = "";
      notifier.selectedInvoiceStatusForGetInvoice = "";
    });

    await notifier.loadInvoices(
      formattedDate,
      notifier.selectedBranchIdForGetInvoice,
      notifier.selectedCustomerIdForGetInvoice,
      notifier.selectedEmployeeIdForGetInvoice,
      invoiceStatus: notifier.selectedInvoiceStatusForGetInvoice,
    );

    // Initialize the filtered invoice list with the full invoice list
    setState(() {
      filteredInvoiceList = notifier.invoiceList;
      isLoading = false;
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    InvoiceNotifier notifier =
        Provider.of<InvoiceNotifier>(context, listen: false);
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: notifier.selectedForGetDate,
      firstDate: DateTime(2025),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != notifier.selectedForGetDate) {
      setState(() {
        notifier.selectedForGetDate = picked;
        isLoading = true;
      });

      String formattedDate =
          DateFormat('yyyy-MM-dd').format(notifier.selectedForGetDate);
      await notifier.loadInvoices(
        formattedDate,
        notifier.selectedBranchIdForGetInvoice,
        notifier.selectedCustomerIdForGetInvoice,
        notifier.selectedEmployeeIdForGetInvoice,
        invoiceStatus: notifier.selectedInvoiceStatusForGetInvoice,
      );

      // Reset the filtered invoice list after reloading
      setState(() {
        filteredInvoiceList = notifier.invoiceList;
        isLoading = false;
      });
    }
  }

  Future<void> onchangeBranch() async {
    setState(() {
      isLoading = true;
    });
    try {
      InvoiceNotifier notifier =
          Provider.of<InvoiceNotifier>(context, listen: false);
      ReportsNotifier reportsNotifier =
          Provider.of<ReportsNotifier>(context, listen: false);
      if (!reportsNotifier.customerList.any((item) =>
          item['customer_id'].toString() ==
          notifier.selectedCustomerIdForGetInvoice)) {
        notifier.selectedCustomerIdForGetInvoice =
            ''; // Reset if selected item is not in the list
      }

      if (!reportsNotifier.CashierList.any((item) =>
          item['user_id'].toString() ==
          notifier.selectedEmployeeIdForGetInvoice)) {
        notifier.selectedEmployeeIdForGetInvoice =
            ''; // Reset if selected item is not in the list
      }
      String formattedDate =
          DateFormat('yyyy-MM-dd').format(notifier.selectedForGetDate);
      await notifier.loadInvoices(
          formattedDate,
          notifier.selectedBranchIdForGetInvoice,
          notifier.selectedCustomerIdForGetInvoice,
          notifier.selectedEmployeeIdForGetInvoice,
          invoiceStatus: notifier.selectedInvoiceStatusForGetInvoice);

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        print("Error changing branch: $e");
      }
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'created':
        return Colors.blue;
      case 'edited':
        return Colors.orange;
      case 'refunded':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget buildAmountText(String label, String amount) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Text(
        '$label: ₹$amount',
        style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black),
      ),
    );
  }

  Widget _infoTile(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13.5, color: Colors.black87),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, String tooltip, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primaryDarkColor.withOpacity(0.06),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              FaIcon(icon, size: 16, color: AppColors.primaryDarkColor),
              const SizedBox(width: 6),
              Text(
                tooltip,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primaryDarkColor,
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    InvoiceNotifier notifier = Provider.of<InvoiceNotifier>(context);
    ReportsNotifier reportsNotifier = Provider.of<ReportsNotifier>(context);

    // Filter customers based on search query
    // List<Map<String, dynamic>> filteredCustomers = customerSearchController.text.isEmpty
    //     ? reportsNotifier.customerList
    //     : reportsNotifier.customerList.where((customer) {
    //   String query = customerSearchController.text.toLowerCase();
    //   return customer['customer_name']?.toLowerCase().contains(query) ?? false ||
    //       (customer['customer_id']?.toString() ?? '').contains(query);
    // }).toList();

    // Filter invoices based on customer name
    if (customerSearchController.text.isNotEmpty) {
      filteredInvoiceList = notifier.invoiceList.where((invoice) {
        String customerName = invoice['customer_name']?.toLowerCase() ?? '';
        String query = customerSearchController.text.toLowerCase();
        return customerName.contains(query);
      }).toList();
    } else {
      // If search text is empty, reset to the full invoice list
      filteredInvoiceList = notifier.invoiceList;
    }

    return PublicScaffold(
      isLoading: isLoading,
title: 'Invoices'.tr,
      body: Column(
        children: [
          // Date Picker Button
          Container(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'select_date'.tr,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                TextButton.icon(
                  onPressed: () => _selectDate(context),
                  icon: Icon(Icons.calendar_today, color: Colors.deepPurple),
                  label: Text(
                    DateFormat('dd/MM/yyyy')
                        .format(notifier.selectedForGetDate),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Branch Selection Dropdown (Preserved)
          if (loggedInData?.employeeRole == "Admin") ...[
            CustomDropdown(
              searchableDropdown: false,
              labelText: 'select_branch'.tr,
              value: notifier.selectedBranchIdForGetInvoice,
              items: [
                {"id": "", "name": 'all_branches'.tr},
                ...reportsNotifier.branchList.map(
                  (role) {
                    return {
                      "id": "${role['branch_id']}",
                      "name": "${role['branch_name']}"
                    };
                  },
                ).toList(),
              ],
              onChanged: (value) async {
                setState(() {
                  notifier.selectedBranchIdForGetInvoice = value ?? '';
                });
                await reportsNotifier.loadCustomerList(
                  branch_id: notifier.selectedBranchIdForGetInvoice,
                  cashier_id: null,
                  category_id: null,
                  item_id: null,
                );
                await onchangeBranch();
              },
            ),
            CustomDropdown(
              searchableDropdown: false,
              labelText: 'select_status'.tr,
              value: notifier.selectedInvoiceStatusForGetInvoice,
              items: [
                {"id": "", "name": 'active_invoices'.tr},
                {"id": "cancelled", "name": 'cancelled_invoices'.tr},
              ],
              onChanged: (value) async {
                setState(() {
                  notifier.selectedInvoiceStatusForGetInvoice = value ?? '';
                });
                await onchangeBranch();
              },
            ),
            CustomDropdown(
              searchableDropdown: false,
             labelText: notifier.selectedInvoiceStatusForGetInvoice == 'cancelled'
    ? "Cancelled By".tr
    : "Select Employee".tr,
              value: notifier.selectedEmployeeIdForGetInvoice,
              items: [
                {"id": "", "name": 'all_employees'.tr},
                ...reportsNotifier.CashierList.map(
                  (role) {
                    return {
                      "id": "${role['user_id']}",
                      "name": "${role['employee_name']}"
                    };
                  },
                ).toList(),
              ],
              onChanged: (value) async {
                setState(() {
                  notifier.selectedEmployeeIdForGetInvoice = value ?? '';
                });
                // await reportsNotifier.loadCustomerList(
                //   branch_id: notifier.selectedEmployeeIdForGetInvoice,
                //   cashier_id: null,
                //   category_id: null,
                //   item_id: null,
                // );
                await onchangeBranch();
              },
            ),
          ],

          // Customer Search Field
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'search_customer'.tr,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(children: [
                  TextField(
                    controller: customerSearchController,
                    decoration: InputDecoration(
hintText: 'Search by name'.tr,
                      prefixIcon: Icon(Icons.search),
                      border: InputBorder.none,
                    ),
                    onChanged: (value) {
                      setState(
                          () {}); // Rebuild to filter customers and invoices
                    },
                  ),
                  //   if (customerSearchController.text.isNotEmpty)
                  //     SizedBox(
                  //       height: 50,
                  //       child: ListView.builder(
                  //         padding: EdgeInsets.zero,
                  //         itemCount: filteredCustomers.length,
                  //         itemBuilder: (context, index) {
                  //           final customer = filteredCustomers[index];
                  //           return ListTile(
                  //             contentPadding: EdgeInsets.zero,
                  //             title: Text(customer['customer_name'] ?? 'No Name'),
                  //             onTap: () {
                  //               setState(() {
                  //                 notifier.selectedCustomerIdForGetInvoice = customer['customer_id'].toString();
                  //                 customerSearchController.text = customer['customer_name'];
                  //               });
                  //               String formattedDate = DateFormat('yyyy-MM-dd').format(notifier.selectedForGetDate);
                  //               notifier.loadInvoices(
                  //                 formattedDate,
                  //                 notifier.selectedBranchIdForGetInvoice,
                  //                 notifier.selectedCustomerIdForGetInvoice,
                  //               );
                  //             },
                  //           );
                  //         },
                  //       ),
                  //     ),
                  //   if (customerSearchController.text.isNotEmpty && filteredCustomers.isEmpty)
                  //     Align(
                  //       alignment: Alignment.centerLeft,
                  //       child: Text('No customers found'),
                  //     ),
                  // ],
                ]),
              ),
              if (notifier.selectedCustomerIdForGetInvoice.isNotEmpty)
                Row(
                  children: [
                    Text(
                      'Selected: ${reportsNotifier.customerList.firstWhere(
                        (c) =>
                            c['customer_id'].toString() ==
                            notifier.selectedCustomerIdForGetInvoice,
                        orElse: () => {'customer_name': 'Unknown'},
                      )['customer_name']}',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: Icon(Icons.clear, size: 18),
                      onPressed: () {
                        setState(() {
                          notifier.selectedCustomerIdForGetInvoice = '';
                          customerSearchController.clear();
                        });
                        String formattedDate = DateFormat('yyyy-MM-dd')
                            .format(notifier.selectedForGetDate);
                        notifier.loadInvoices(
                            formattedDate,
                            notifier.selectedBranchIdForGetInvoice,
                            '',
                            notifier.selectedEmployeeIdForGetInvoice,
                            invoiceStatus:
                                notifier.selectedInvoiceStatusForGetInvoice);
                      },
                    ),
                  ],
                ),
            ],
          ),

          // Invoice List
          Expanded(
            child: filteredInvoiceList.isNotEmpty
                ? ListView.builder(
                    itemCount: filteredInvoiceList.length,
                    itemBuilder: (context, index) {
                      final invoice = filteredInvoiceList[index];
                      DateTime invoiceTime = DateFormat("dd/MM/yyyy hh:mm a")
                          .parse(invoice["invoice_datetime_ist"]);
                      DateTime currentTime = DateTime.now();
                      // Check if within 24 hours and status is either 'created' or 'refunded'
                      bool isEditable =
                          currentTime.difference(invoiceTime).inHours <= 24 &&
                              (invoice['invoice_status'] == 'created' ||
                                  invoice['invoice_status'] == 'refunded');

                      String customerName =
                          invoice['customer_name'] ?? 'Walking Customer';
                      String branchName =
                          invoice['branch_name'] ?? 'Unknown Branch';

                      // Determine if the edit icon should be disabled (light grey)
                      bool isEditDisabled =
                          invoice["invoice_status"] == "cancelled" ||
                              invoice["invoice_status"] == "edited" ||
                              !isEditable; // Disable if not within 24 hours
                      return _OptimizedInvoiceCard(
                        invoice: invoice,
                        getStatusColor: getStatusColor,
                        infoTile: _infoTile,
                        actionBtn: _actionBtn,
                        onAction: loadInit,
                        notifier: notifier,
                      );

                    },
                  )
                : NoDataFoundScreen(
                    imagePath: null,
                    title: 'no_invoices_found'.tr,
                    message: 'no_invoices_msg'.tr,
                  ),
          ),
        ],
      ),
    );
  }
}

class _OptimizedInvoiceCard extends StatelessWidget {
  final Map<String, dynamic> invoice;
  final Color Function(String) getStatusColor;
  final Widget Function(IconData, String) infoTile;
  final Widget Function(IconData, String, VoidCallback) actionBtn;
  final Future<void> Function() onAction;
  final InvoiceNotifier notifier;

  const _OptimizedInvoiceCard({
    required this.invoice,
    required this.getStatusColor,
    required this.infoTile,
    required this.actionBtn,
    required this.onAction,
    required this.notifier,
  });

  @override
  Widget build(BuildContext context) {
    final String customerName = invoice['customer_name'] ?? 'Walking Customer';
    final String branchName = invoice['branch_name'] ?? 'Unknown Branch';
    final double netAmount =
        double.tryParse(invoice['net_amount']?.toString() ?? '0') ?? 0;
    final double refundAmount =
        double.tryParse(invoice['refund_amount']?.toString() ?? '0') ?? 0;
    final bool isCancelled = invoice["invoice_status"] == "cancelled";
    final Color statusColor = getStatusColor(invoice["invoice_status"]);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                InvoiceDetailsScreen(invoiceId: invoice["invoice_id"]),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border(
            left: BorderSide(color: statusColor, width: 4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Invoice # and Amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "#${invoice["invoice_number"]}",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDarkColor,
                    decoration: isCancelled ? TextDecoration.lineThrough : null,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isCancelled
                          ? 'Refund: ₹${refundAmount.toStringAsFixed(2)}'
                          : '₹${netAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color:
                            isCancelled ? Colors.red : AppColors.successColor,
                      ),
                    ),
                    if (isCancelled)
                      Text(
                        'Bill: ₹${netAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Row 2: Customer Name & Status
            Row(
              children: [
                const Icon(Icons.person, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    customerName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    invoice["invoice_status"].toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // Row 3: Date & Branch
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  invoice["invoice_datetime_ist"] ?? '',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.store, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    branchName,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Divider(height: 1, thickness: 0.5),
            ),
            // Row 4: Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
_buildAction(FontAwesomeIcons.eye, "View".tr, Colors.grey.shade700,                    () async {
                  final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => InvoiceDetailsScreen(
                              invoiceId: invoice["invoice_id"])));
                  if (result == true) await onAction();
                }),
                if (invoice["invoice_status"] == "created") ...[
                  const SizedBox(width: 16),
_buildAction(FontAwesomeIcons.penToSquare, "Edit".tr,
            Colors.blue.shade700, () async {
                    final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => InvoiceEditItemScreen(
                                invoiceId: invoice["invoice_id"])));
                    if (result == true) await onAction();
                  }),
                ],
                const SizedBox(width: 16),
_buildAction(FontAwesomeIcons.shareFromSquare, "Share".tr,                    Colors.green.shade700, () {
                  notifier.downloadAndSharePDF(
                      invoice['invoice_number'], invoice['invoice_id']);
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAction(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          FaIcon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w500, color: color),
          ),
        ],
      ),
    );
  }
}

class InvoiceCard extends StatelessWidget {
  final Map<String, dynamic> invoiceData;

  InvoiceCard({required this.invoiceData});

  @override
  Widget build(BuildContext context) {
    String invoiceStatus = invoiceData['invoice_status'] ?? 'Unknown';
    Color statusColor = getStatusColor(invoiceStatus);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 4,
      shadowColor: Colors.black26,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Container(
            decoration: BoxDecoration(
              color: AppColors.primaryDarkColor,
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
            ),
            padding: EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "#${invoiceData['invoice_number']}",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
                // Status Badge
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    invoiceStatus.toUpperCase(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildDetailRow(FontAwesomeIcons.fileInvoiceDollar,
                    "Invoice Amount", "₹${invoiceData['net_amount']}", true),
                buildDetailRow(
                    FontAwesomeIcons.moneyBillWave,
                    "Total Cash",
                    "₹${double.tryParse(invoiceData['paymentInfo']?[0]['cash']?.toString() ?? '0.00') ?? 0.00}",
                    true),
                buildDetailRow(
                    FontAwesomeIcons.mobileAlt,
                    "Total UPI",
                    "₹${double.tryParse(invoiceData['paymentInfo']?[0]['upi']?.toString() ?? '0.00') ?? 0.00}",
                    true),
                if (invoiceData["payable_amount"] != "0.00")
                  buildDetailRow(FontAwesomeIcons.creditCard, "Total Credit",
                      "₹${invoiceData["payable_amount"]}", true),
                if (invoiceData['invoice_status'] == "refunded")
                  buildDetailRow(
                      FontAwesomeIcons.moneyCheckAlt,
                      "Return Amount",
                      "₹${(double.tryParse(invoiceData['paymentInfo']?[0]['refunded_cash']?.toString() ?? '0.00') ?? 0.00) + (double.tryParse(invoiceData['paymentInfo']?[0]['refunded_upi']?.toString() ?? '0.00') ?? 0.00)}",
                      true),
                buildDetailRow(FontAwesomeIcons.wallet, "Received Amount",
                    "₹${invoiceData["paid_amount"]}", true),
                Divider(thickness: 1, color: Colors.grey[300]),
                buildDetailRow(FontAwesomeIcons.user, "Created By",
                    invoiceData['created_by_name'], false),
                buildDetailRow(FontAwesomeIcons.buildingCircleCheck,
                    "Created Branch", invoiceData['branch_name'], false),
                buildDetailRow(FontAwesomeIcons.calendarDay, "Date",
                    invoiceData['invoice_datetime_ist'], false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildDetailRow(
      IconData icon, String label, String value, bool isAmount) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue.shade800, size: 18),
          SizedBox(width: 8),
          Text("$label: ",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isAmount ? FontWeight.w700 : FontWeight.w500,
                color: Colors.black87,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  // Helper function to get status color
  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'refunded':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}
class SeperatePaymentScreen extends StatefulWidget {
  final String label;
  final double billAmount;
  final bool isCreditMode;
  final String buttonLabel;
  final Function(String paymentMethod, double cash, double upi, double credit)
      onPaymentComplete;
 
  SeperatePaymentScreen({
    this.isCreditMode = true,
    required this.label,
    required this.billAmount,
    required this.onPaymentComplete,
    String? buttonLabel,
    super.key,
  }) : buttonLabel = buttonLabel ?? "Complete Payment".tr;

  @override
  State<SeperatePaymentScreen> createState() => _SeperatePaymentScreenState();
}

class _SeperatePaymentScreenState extends State<SeperatePaymentScreen> {
  bool isLoading = false;
  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: widget.label,
      isLoading: false,
      body: CommonPaymentScreen(
        SelectCustomerButtonEnable: false,
        label: "",
        billAmount: widget.billAmount,
        onPaymentComplete: (paymentMethod, cash, upi, credit) async {
          setState(() {
            isLoading = true;
          });
          widget.onPaymentComplete(paymentMethod, cash, upi, credit);
          setState(() {
            isLoading = false;
          });
          // await updateInvoice(
          //     paymentMethod: paymentMethod,
          //     cash: cash,
          //     upi: upi,
          //     credit: credit);
        },
        isCreditMode: widget.isCreditMode,
        buttonLabel: widget.buttonLabel,
      ),
    );
  }
}

class CommonPaymentScreen extends StatefulWidget {
  final String label;
  final double billAmount;
  final bool isCreditMode;
  final String buttonLabel;
  final bool SelectCustomerButtonEnable;
  final bool customerValidation;
  final bool isSeperateCrditMode;
  final bool isSeperateCashMode;
  final bool isSeperateUpiMode;
  final Function(String paymentMethod, double cash, double upi, double credit)
      onPaymentComplete;

  CommonPaymentScreen(
      {this.isCreditMode = true,
      this.isSeperateCrditMode = true,
      this.isSeperateCashMode = true,
      this.isSeperateUpiMode = true,
      required this.label,
      required this.billAmount,
      required this.onPaymentComplete,
      required this.SelectCustomerButtonEnable,
      this.customerValidation = true,
      this.buttonLabel = "Complete Payment"});

  @override
  _CommonPaymentScreenState createState() => _CommonPaymentScreenState();
}

class _CommonPaymentScreenState extends State<CommonPaymentScreen> {
  String paymentMethod = 'Cash'; // Default payment method
  TextEditingController cashController = TextEditingController();
  TextEditingController upiController = TextEditingController();
  TextEditingController creditController = TextEditingController();
  TextEditingController splitCashController = TextEditingController();
  TextEditingController splitUpiController = TextEditingController();
  TextEditingController splitCreditController = TextEditingController();
  double changeAmount = 0.0;
  double remainingAmount = 0.0;
  double creditamount = 0.0;
  double upiamount = 0.0;
  double cashamount = 0.0;
  bool isLoading = false;
  @override
  void initState() {
    super.initState();
    remainingAmount = widget.billAmount;
    if (widget.isSeperateCashMode == false) {
      paymentMethod = 'UPI';
    }
    if (widget.isSeperateUpiMode == false) {
      paymentMethod = 'Cash';
    }
    if (widget.isSeperateUpiMode == false &&
        widget.isSeperateCashMode == false) {
      paymentMethod = 'Split';
    }
    _initializePaymentControllers();
  }

  @override
  void didUpdateWidget(CommonPaymentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reinitialize the controllers when the billAmount changes
    if (widget.billAmount != oldWidget.billAmount) {
      remainingAmount = widget.billAmount; // Update remaining amount
      _initializePaymentControllers();
    }
  }

  void _initializePaymentControllers() {
    if (widget.isCreditMode == false) {
      if (paymentMethod == 'Credit') {
        paymentMethod = "Cash";
      }
      creditController.text = "";
    }
    // Initialize payment controllers based on the selected payment method
    if (paymentMethod == 'Cash') {
      cashController.text =
          Commonservice.toTwoDecimal(widget.billAmount.toString());
    } else if (paymentMethod == 'UPI') {
      upiController.text =
          Commonservice.toTwoDecimal(widget.billAmount.toString());
    } else if (widget.isCreditMode == true && paymentMethod == 'Credit') {
      creditController.text =
          Commonservice.toTwoDecimal(widget.billAmount.toString());
    } else {
      calculateBalance();
      // If in Split mode, initialize as needed
      // splitController.text = widget.billAmount.toString();
    }
  }

  void calculateBalance() {
    double cashAmount = double.tryParse(cashController.text) ?? 0.0;
    double upiAmount = double.tryParse(upiController.text) ?? 0.0;

    double billAmount = widget.billAmount; // Total bill amount
    double remainingBalance = billAmount - (cashAmount + upiAmount);

    setState(() {
      if (cashAmount >= billAmount) {
        // If cash covers the bill, UPI should be 0.00
        upiController.text = '0.00';
        creditController.text = '0.00';
      } else {
        // If cash is not enough, keep UPI as is and adjust credit
        // upiController.text =  Commonservice.toTwoDecimal(upiAmount);
        creditController.text = Commonservice.toTwoDecimal(remainingBalance);
      }
    });
  }
  void onCashChanged() {
    setState(() {
      calculateBalance();
    });
  }

  List<int> getAvailableNotes(double billAmount) {
    List<int> noteDenominations = [
      1,
      2,
      5,
      10,
      20,
      50,
      100,
      200,
      500,
    ];
    int roundedBillAmount = billAmount.ceil();
    Set<int> availableNotes = {};

    // availableNotes.add(roundedBillAmount);

    for (int denomination in noteDenominations) {
      if (denomination >= roundedBillAmount) {
        availableNotes.add(denomination);
      } else {
        int remainder = roundedBillAmount % denomination;
        // print(remainder);
        if (remainder != 0) {
          if (kDebugMode) print(roundedBillAmount + (denomination - remainder));
          int nearestHigher = roundedBillAmount + (denomination - remainder);
          availableNotes.add(nearestHigher);
        }
      }
    }

    List<int> sortedNotes = availableNotes.toList();
    sortedNotes.sort();
    List<int> result = [];
    for (int i = 0; i < sortedNotes.length; i++) {
      if (sortedNotes[i] >= roundedBillAmount) {
        result.add(sortedNotes[i]);
      }
    }
    if (kDebugMode) {
      print(result);
    }
    return result;
  }

  void onUpiChanged() {
    setState(() {
      calculateBalance();
    });
  }

  @override
  Widget build(BuildContext context) {
    CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(context);

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header section
          Text(
            '${widget.label}',
            // 'Total Bill Amount: ₹${widget.billAmount}',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 20),
          SelectedCustomerWidget(
            onRemoveCustomer: (String option) async {},
          ),
          if ((paymentMethod == "Credit" ||
                  (creditController.text.isNotEmpty &&
                      double.tryParse(creditController.text) != null &&
                      double.parse(creditController.text) > 0)) &&
              widget.SelectCustomerButtonEnable == true &&
              customerNotifier.selectCustomerToSale.isEmpty &&
              widget.customerValidation == true)
            Align(
              alignment: Alignment.topRight,
              child: CustomButtonWithIcon(
                onPressed: () async {
                  final newCustomer = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SelectCustomerScreen(
                        onCustomerSelected: (selectedCustomer, Items) {
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  );
                },
                label: 'Add Customer',
                icon: Icons.add,
              ),
            ),
          SizedBox(height: 20),
          // Payment method options
          Text(
          'Select Payment Method'.tr,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 20),
          _buildPaymentOptionsSection(),
          SizedBox(height: 20),
          // Amount entry section based on the selected payment method
          if (paymentMethod == 'Cash')
_buildAmountEntrySection("Enter Cash Amount".tr, cashController),
          if (paymentMethod == 'UPI')
_buildAmountEntrySection("Enter UPI Amount".tr, upiController),
          if (paymentMethod == 'Credit' &&
              widget.isCreditMode == true &&
              widget.isSeperateCrditMode == true)
_buildAmountEntrySection("Enter Credit Amount".tr, creditController),

          // Split payment method: show all 3 fields (Cash, UPI, Credit)
    if (paymentMethod == 'Split') ...[
  _buildAmountEntrySection("Enter Cash Amount".tr, cashController),
  _buildAmountEntrySection("Enter UPI Amount".tr, upiController),
  if (widget.isCreditMode == true)
    _buildAmountEntrySection("Enter Credit Amount".tr, creditController),
],
          // Display change amount for cash payments if the cash entered is greater than the bill amount
          if (paymentMethod == 'Cash' &&
              double.tryParse(cashController.text) != null)
            _buildChangeAmountSection(),
          // Complete payment button
          if (paymentMethod == "Cash") ...[
            SizedBox(height: 20),
            buildAvailableNotes(getAvailableNotes(widget.billAmount)),
          ],
          SizedBox(height: 20),
          CommonButton(
            onPressed: () async {
              setState(() {
                isLoading = true;
              });
              double amount = _getAmountEntered();
              if (kDebugMode) {
                print(_getAmountEntered());
              }
              CustomerNotifier customerNotifier =
                  Provider.of<CustomerNotifier>(context, listen: false);
              HomeNotifier homeNotifier =
                  Provider.of<HomeNotifier>(context, listen: false);
              final isCustomerSelected =
                  customerNotifier.selectCustomerToSale.isNotEmpty;
              if (creditamount > 0 &&
                  !isCustomerSelected &&
                  widget.customerValidation == true) {
                ToastificationService.showToast(
                  description: "Please select a customer.",
                  type: ToastType.warning,
                );
                setState(() {
                  isLoading = false;
                });
                return;
              }
              if (paymentMethod != 'Cash') {
                if (amount > widget.billAmount) {
                  ToastificationService.showToast(
                    description: "Please pay the correct amount.",
                    type: ToastType.warning,
                  );
                  setState(() {
                    isLoading = false;
                  });
                  return;
                }
                if (amount < widget.billAmount) {
                  ToastificationService.showToast(
                    description:
                        "Insufficient payment. Please pay the full amount.",
                    type: ToastType.warning,
                  );
                  setState(() {
                    isLoading = false;
                  });
                  return;
                }
              } else {
                if (amount < widget.billAmount) {
                  ToastificationService.showToast(
                    description:
                        "Insufficient cash. Please pay the full amount.",
                    type: ToastType.warning,
                  );
                  setState(() {
                    isLoading = false;
                  });
                  return;
                }
              }

              setState(() {
                isLoading = true;
              });

              await widget.onPaymentComplete(paymentMethod,
                  cashamount - changeAmount, upiamount, creditamount);

              setState(() {
                isLoading = false;
              });
            },
            text: isLoading
                ? 'Processing...'
                : widget.buttonLabel, // ✅ Change label dynamically
          ),
        ],
      ),
    );
  }

  Widget buildAvailableNotes(List<int> availableNotes) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: availableNotes.map((note) {
          return _buildNoteCard(note);
        }).toList(),
      ),
    );
  }

  Widget _buildNoteCard(int note) {
    // Parse cashController.text to double for comparison
    bool isActive = double.tryParse(cashController.text) == note.toDouble();
    return GestureDetector(
      onTap: isActive
          ? null
          : () {
              setState(() {
                cashController.text = note.toString();
              });
              if (kDebugMode) {
                print("Tapped on ₹ $note");
              }
            },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300), // Smooth transition for changes
        curve: Curves.easeInOut, // Smooth animation curve
        margin: const EdgeInsets.symmetric(horizontal: 3.0, vertical: 3.0),
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.successColor
                  .withOpacity(0.1) // Subtle light active color
              : Colors.white,
          borderRadius:
              BorderRadius.circular(15.0), // Rounded corners with more curve
          border: Border.all(
            color: isActive
                ? AppColors.successColor
                : Colors.grey.shade300, // Clear border for inactive
            width: 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.white
                  .withOpacity(0.1), // Subtle shadow for floating effect
              blurRadius: 8.0,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            "₹ $note",
            style: TextStyle(
              color: isActive ? AppColors.successColor : Colors.black87,
              fontSize: 18, // Larger font for better readability
              fontWeight: FontWeight.w700, // Bold weight for emphasis
            ),
          ),
        ),
      ),
    );
  }

  double _getAmountEntered() {
    if (paymentMethod == 'Cash') {
      setState(() {
        cashamount = double.tryParse(cashController.text) ?? 0.0;
      });

      return double.tryParse(cashController.text) ?? 0.0;
    } else if (paymentMethod == 'UPI') {
      setState(() {
        upiamount = double.tryParse(upiController.text) ?? 0.0;
      });
      return double.tryParse(upiController.text) ?? 0.0;
    } else if (paymentMethod == 'Credit') {
      setState(() {
        creditamount = double.tryParse(creditController.text) ?? 0.0;
      });
      return double.tryParse(creditController.text) ?? 0.0;
    } else if (paymentMethod == 'Split') {
      // double cashAmount = double.tryParse(cashController.text) ?? 0.0;
      // double upiAmount = double.tryParse(upiController.text) ?? 0.0;
      // double creditAmount = double.tryParse(creditController.text) ?? 0.0;
      // c
      setState(() {
        upiamount = double.tryParse(upiController.text) ?? 0.0;
        creditamount = double.tryParse(creditController.text) ?? 0.0;
        cashamount = double.tryParse(cashController.text) ?? 0.0;
      });
      return cashamount + upiamount + creditamount;
    }

    return 0.0;
  }

  // Display change amount if cash entered is greater than bill amount
  Widget _buildChangeAmountSection() {
    double enteredCash = double.tryParse(cashController.text) ?? 0.0;
    changeAmount = enteredCash - widget.billAmount;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: EdgeInsets.all(
            8), // Add padding to the container for better spacing
        decoration: BoxDecoration(
          color: Colors.yellow
              .withOpacity(0.1), // Soft background color for highlighting
          borderRadius:
              BorderRadius.circular(8), // Rounded corners for the container
        ),
        child: Text(
'Change Amount'.tr + ': ₹${Commonservice.toTwoDecimal(changeAmount)}',
          style: TextStyle(
            fontSize: 16, // Increased font size for better readability
            fontWeight: FontWeight.bold, // Bo ld text for better emphasis
            color: Colors.black, // Black color for strong visibility
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOptionsSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (widget.isSeperateCashMode == true)
          _buildPaymentOption('Cash', Colors.green),
        if (widget.isSeperateUpiMode == true)
          _buildPaymentOption('UPI', Colors.blue),
        if (widget.isCreditMode == true && widget.isSeperateCrditMode == true)
          _buildPaymentOption('Credit', Colors.red),
        _buildPaymentOption('Split', Colors.orange), // New Split Option
      ],
    );
  }

  Widget _buildPaymentOption(String method, Color color) {
    return GestureDetector(
      onTap: () {
        _resetControllers();
        setState(() {
          paymentMethod = method; // Update payment method
          _resetControllers();
          _calculateRemainingAmount(); // Recalculate the remaining amount based on selected payment method
        });
        _resetControllers();
        setState(() {
          if (paymentMethod == 'Cash') {
            cashController.text = widget.billAmount.toString();
          } else if (paymentMethod == 'UPI') {
            upiController.text = widget.billAmount.toString();
          } else if (paymentMethod == 'Credit') {
            creditController.text = widget.billAmount.toString();
          } else if (paymentMethod == 'Split') {
            cashController.text = widget.billAmount.toString();
            // upiController.text = (widget.billAmount / 3).toString();
            // creditController.text = (widget.billAmount / 3).toString();
          }
          creditController.text = creditController.text.isNotEmpty
              ? Commonservice.toTwoDecimal(creditController.text)
              : "";
          cashController.text = cashController.text.isNotEmpty
              ? Commonservice.toTwoDecimal(cashController.text)
              : "";
          upiController.text = upiController.text.isNotEmpty
              ? Commonservice.toTwoDecimal(upiController.text)
              : "";
        });
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300), // Smooth transition
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: paymentMethod == method ? color : Colors.grey.shade200,
          borderRadius:
              BorderRadius.circular(12), // Larger radius for a modern look
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10, // Soft shadow effect
              offset: Offset(0, 5), // Shadow offset
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              method == 'Cash'
                  ? Icons.money
                  : method == 'UPI'
                      ? Icons.payment
                      : method == 'Credit'
                          ? Icons.credit_card
                          : Icons.splitscreen, // Icon based on payment method
              color: paymentMethod == method ? Colors.white : Colors.black,
              size: 15, // Adjusted icon size
            ),
            SizedBox(width: 4),
            Text(
              method,
              style: TextStyle(
                color: paymentMethod == method ? Colors.white : Colors.black,
                fontWeight: FontWeight
                    .w600, // Slightly lighter font weight for readability
                fontSize: 16, // Slightly larger font size for better visibility
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reset controllers when switching between payment methods
  Future<void> _resetControllers() async {
    cashController.clear();
    upiController.clear();
    creditController.clear();
    splitCashController.clear();
    splitUpiController.clear();
    splitCreditController.clear();
  }

  // Automatically update the remaining amount for split payments
  void _calculateRemainingAmount() {
    if (paymentMethod == 'Cash') {
      remainingAmount =
          widget.billAmount - (double.tryParse(cashController.text) ?? 0.0);
    } else if (paymentMethod == 'UPI') {
      remainingAmount =
          widget.billAmount - (double.tryParse(upiController.text) ?? 0.0);
    } else if (paymentMethod == 'Credit') {
      remainingAmount =
          widget.billAmount - (double.tryParse(creditController.text) ?? 0.0);
    } else if (paymentMethod == 'Split') {
      double splitCash = double.tryParse(splitCashController.text) ?? 0.0;
      double splitUpi = double.tryParse(splitUpiController.text) ?? 0.0;
      double splitCredit = double.tryParse(splitCreditController.text) ?? 0.0;
      remainingAmount =
          widget.billAmount - (splitCash + splitUpi + splitCredit);
    }
  }

  Widget _buildAmountEntrySection(
      String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: 'Enter amount',
            hintStyle: TextStyle(
              color:
                  Colors.grey.shade400, // Light grey hint text for a soft look
              fontSize: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(
                  15), // Softer, more modern rounded corners
              borderSide: BorderSide(
                color: AppColors
                    .primaryDarkColor, // Subtle dark color for the border
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(
                  15), // Consistent with the default rounded corners
              borderSide: BorderSide(
                color: AppColors
                    .primaryDarkColor, // Soft dark highlight when focused
                width: 2,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15), // Subtle curved edges
              borderSide: BorderSide(
                color: AppColors.primaryDarkColor
                    .withOpacity(0.6), // Soft border on enabled state
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(
                color: Colors.redAccent.shade200, // Subtle red for error state
                width: 1.5,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(
                color:
                    Colors.redAccent.shade200, // Highlight error when focused
                width: 2,
              ),
            ),
            contentPadding: EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 20), // More padding for better touch experience
            suffixIcon: IconButton(
              icon: Icon(Icons.clear,
                  color: Colors.grey.shade600), // Subtle clear icon color
              onPressed: () {
                controller.clear(); // Clear the text field
                setState(() {
                  _calculateRemainingAmount(); // Recalculate remaining amount after clearing
                });
              },
            ),
          ),
          style: TextStyle(
            fontWeight: FontWeight
                .w500, // Medium weight for balance between readability and elegance
            fontSize: 18, // Larger font size for readability
            color: Colors.black, // High contrast for the text color
          ),
          onChanged: (value) {
            _handleAmountChange();
          },
        )
      ],
    );
  }

  void _handleAmountChange() {
    if (paymentMethod == 'Split') {
      calculateBalance();
    }
    _calculateRemainingAmount();
  }
}

class InvoiceItem {
  final dynamic invoice_item_id;
  final int inventory_id;
  final int item_id;
  final String name;
  final String description;
  final double price;
  final int quantity;
  final bool inStock;
  final int stock;
  final String itemImage;
  final int branch_id;
  final String is_track_stock;
  final double mrp;
  final double cost;
  final double selling_price;

  InvoiceItem({
    this.invoice_item_id,
    required this.inventory_id,
    required this.name,
    required this.description,
    required this.price,
    required this.quantity,
    required this.inStock,
    required this.itemImage,
    required this.stock,
    required this.item_id,
    required this.branch_id,
    required this.is_track_stock,
    required this.mrp,
    required this.cost,
    required this.selling_price,
  });
}

class PaymentDetailsContainer extends StatelessWidget {
  final double totalCash;
  final double totalUpi;
  final double totalCredit;
  final double? totalRefund; // Optional refund

  const PaymentDetailsContainer({
    Key? key,
    required this.totalCash,
    required this.totalUpi,
    required this.totalCredit,
    this.totalRefund, // Optional
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRow("Total Cash", totalCash),
            _buildRow("Total UPI", totalUpi),
            _buildRow("Total Credit", totalCredit),
            if (totalRefund != null)
              _buildRow(
                  "Total Refund", totalRefund!), // Only show if refund exists
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          Text(
            "₹${amount.toStringAsFixed(2)}", // Format as currency
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class NumberToWordConverter {
  static const _words = [
    "zero",
    "one",
    "two",
    "three",
    "four",
    "five",
    "six",
    "seven",
    "eight",
    "nine",
    "ten",
    "eleven",
    "twelve",
    "thirteen",
    "fourteen",
    "fifteen",
    "sixteen",
    "seventeen",
    "eighteen",
    "nineteen",
    "twenty"
  ];
  static const _tens = [
    "",
    "",
    "twenty",
    "thirty",
    "forty",
    "fifty",
    "sixty",
    "seventy",
    "eighty",
    "ninety"
  ];

  String convert(int n) {
    if (n < 0) return 'minus ${convert(-n)}';
    if (n < 21) return _words[n];
    if (n < 100)
      return _tens[n ~/ 10] + (n % 10 != 0 ? " " + _words[n % 10] : "");
    if (n < 1000)
      return _words[n ~/ 100] +
          " hundred" +
          (n % 100 != 0 ? " and " + convert(n % 100) : "");
    if (n < 100000)
      return convert(n ~/ 1000) +
          " thousand" +
          (n % 1000 != 0 ? " " + convert(n % 1000) : "");
    if (n < 10000000)
      return convert(n ~/ 100000) +
          " lakh" +
          (n % 100000 != 0 ? " " + convert(n % 100000) : "");
    return convert(n ~/ 10000000) +
        " crore" +
        (n % 10000000 != 0 ? " " + convert(n % 10000000) : "");
  }
}

String _convertToWords(String amountStr) {
  double amount = double.tryParse(amountStr) ?? 0.0;
  int rupees = amount.toInt();
  if (rupees == 0) return 'ZERO RUPEES';
  final conv = NumberToWordConverter();
  return conv.convert(rupees).toUpperCase() + ' RUPEES';
}

Future<Uint8List> A4InvoiceStructure(
  Map<String, dynamic> invoiceData,
  List<Map<String, dynamic>> items,
) async {
  final pdf = pw.Document();

  // Fonts (use PdfGoogleFonts or local fonts if needed)
  final font = await PdfGoogleFonts.latoRegular();
  final boldFont = await PdfGoogleFonts.latoBold();

  final smallText =
      pw.TextStyle(font: font, fontSize: 8, color: PdfColors.grey800);
  final normal = pw.TextStyle(font: font, fontSize: 10, color: PdfColors.black);
  final bold =
      pw.TextStyle(font: boldFont, fontSize: 10, color: PdfColors.black);
  final bigTitle =
      pw.TextStyle(font: boldFont, fontSize: 16, color: PdfColors.black);
  final pw.TextStyle regularText =
      pw.TextStyle(font: font, fontSize: 10, color: PdfColors.black);
  final pw.TextStyle boldText =
      pw.TextStyle(font: boldFont, fontSize: 10, color: PdfColors.black);
  // Extract invoice-level fields (with defaults)
  final companyName = (invoiceData['company_name'] ??
          invoiceData['branch_name'] ??
          'YOUR BUSINESS')
      .toString();
  final branchName = (invoiceData['branch_name'] ?? '').toString();
  final companyAddress =
      (invoiceData['branch_address'] ?? invoiceData['company_address'] ?? '')
          .toString();
  final companyContact = (invoiceData['branch_contact'] ??
          invoiceData['company_mobile_number'] ??
          '')
      .toString();
  final companyEmail =
      (invoiceData['branch_email'] ?? invoiceData['company_email'] ?? '')
          .toString();
  final companyGST = (invoiceData['company_gst_number'] ?? '').toString();

  final invoiceNo =
      (invoiceData['invoice_number'] ?? invoiceData['invoice_no'] ?? 'INV-0001')
          .toString();
  final invoiceDateRaw = (invoiceData['invoice_datetime_ist'] ??
          invoiceData['invoice_date'] ??
          DateTime.now().toString())
      .toString();
  String formattedDate;
  try {
    final parsed = DateTime.parse(invoiceDateRaw);
    formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(parsed);
  } catch (_) {
    formattedDate = invoiceDateRaw;
  }

  final createdBy = (invoiceData['created_by_name'] ?? 'Admin').toString();

  final customerName =
      (invoiceData['customer_name'] ?? 'Walk-in Customer').toString();
  final customerAddress = (invoiceData['customer_address'] ?? '').toString();
  final customerContact = (invoiceData['customer_contact'] ?? '').toString();
  final customerGST = (invoiceData['gst_number'] ?? '').toString();

  // Payment / totals from invoiceData or compute from items
  double grossAmount =
      double.tryParse(invoiceData['gross_amount']?.toString() ?? '') ?? 0.0;
  double taxAbleAmount =
      double.tryParse(invoiceData['taxable_amount']?.toString() ?? '') ?? 0.0;
  double netAmount =
      double.tryParse(invoiceData['net_amount']?.toString() ?? '') ?? 0.0;
  double roundOff =
      double.tryParse(invoiceData['rounded_amount']?.toString() ?? '') ?? 0.0;
  // double discountAmount = double.tryParse(invoiceData['discount_amount']?.toString() ?? '') ?? 0.0;
  final totalCash =
      double.tryParse(invoiceData['init_cash_amount']?.toString() ?? "0.00") ??
          0.00;
  final totalUpi =
      double.tryParse(invoiceData['init_upi_amount']?.toString() ?? "0.00") ??
          0.00;
  final totalCredit = double.tryParse(
          invoiceData['init_credit_amount']?.toString() ?? "0.00") ??
      0.00;
  final refundAmount =
      double.tryParse(invoiceData['refund_amount']?.toString() ?? "0.00") ??
          0.00;
  final totalOutstandingBalance = double.tryParse(
          invoiceData['total_outstanding_amount_of_bill']?.toString() ??
              "0.00") ??
      0.00;
  final previousOutstanding = totalOutstandingBalance - totalCredit;
  final discountPercentage = double.tryParse(
          invoiceData['discount_percentage']?.toString() ?? "0.00") ??
      0.00;
  final discountAmount =
      double.tryParse(invoiceData['discount_amount']?.toString() ?? "0.00") ??
          0.00;

  // If totals absent, compute them from items
  if (grossAmount == 0) {
    grossAmount = items.fold(0.0, (s, it) {
      final price =
          (double.tryParse(it['price_without_tax']?.toString() ?? '0') ?? 0);
      final qty = (double.tryParse(it['qty']?.toString() ?? '0') ?? 0);
      return s + (price * qty);
    });
  }
  if (netAmount == 0) {
    netAmount = items.fold(0.0, (s, it) {
      final total = (double.tryParse(it['net_amount']?.toString() ?? '0') ?? 0);
      return s + total;
    });
  }

  // Aggregate tax summary (CGST & SGST and any others)
  final Map<String, double> taxSummary = {};
  for (final item in items) {
    final taxes = (item['taxes'] as List?) ?? [];
    for (final t in taxes) {
      final name = (t['tax_name'] ?? '').toString().trim();
      final amt = (double.tryParse(t['tax_amount']?.toString() ?? '0') ?? 0);
      taxSummary[name] = (taxSummary[name] ?? 0) + amt;
    }
  }
  pw.Widget headerSection() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Top GSTIN and Original Copy
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('GSTIN: $companyGST', style: normal),
            pw.Text('Original Copy', style: normal),
          ],
        ),
        pw.SizedBox(height: 6),
        // Company Title, Address & Contact
        pw.Center(child: pw.Text(companyName.toUpperCase(), style: bigTitle)),
        if (taxSummary.values.any((tax) => tax > 0))
          pw.Center(child: pw.Text('TAX INVOICE', style: bold))
        else
          pw.Center(child: pw.Text('INVOICE', style: bold)),
        pw.SizedBox(height: 4),
        pw.Center(
            child: pw.Text(companyAddress,
                style: smallText, textAlign: pw.TextAlign.center)),
        pw.Center(
            child: pw.Text('Mob: $companyContact, Email: $companyEmail',
                style: smallText)),
        pw.SizedBox(height: 8),

        // Invoice Details Row (Invoice No, Date, Place, Salesman, etc.)
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration:
              pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300)),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 2,
                child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Invoice No.: $invoiceNo', style: normal),
                      pw.Text('Invoice Date: $formattedDate', style: normal),
                      pw.Text('Salesman Name: $createdBy', style: normal),

                      // pw.Text('Place of Supply: $placeOfSupply', style: normal),
                      // pw.Text('Reverse Charge: $reverseCharge', style: normal),
                    ]),
              ),
              // pw.Expanded(
              //   flex: 2,
              //   child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              //     // pw.Text('Salesman Name: $salemanName', style: normal),
              //     pw.Text('P.O. No: ${invoiceData['po_no'] ?? ''}', style: normal),
              //     pw.Text('Mode of Transport: ${invoiceData['mode_of_transport'] ?? ''}', style: normal),
              //     pw.Text('L.R. No: ${invoiceData['lr_no'] ?? ''}', style: normal),
              //     // pw.Text('Tax Free: $taxFree', style: normal),
              //   ]),
              // ),
            ],
          ),
        ),
        pw.SizedBox(height: 8),

        // Billed To / Shipped To
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // LEFT: Billed To
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300)),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Billed to:', style: bold),
                    pw.Text(customerName, style: normal),
                    pw.Text(customerAddress, style: smallText),
                    // pw.Text(customerState, style: normal),
                    pw.Text('GSTIN / UIN: $customerGST', style: bold),
                  ],
                ),
              ),
            ),
            pw.SizedBox(width: 8),
            // RIGHT: Shipped To
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300)),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Shipped to:', style: bold),
                    pw.Text(customerName, style: normal),
                    pw.Text(customerAddress, style: smallText),
                    // pw.Text(customerState, style: normal),
                    pw.Text('GSTIN / UIN: $customerGST', style: bold),
                  ],
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
      ],
    );
  }

  // Build items table. Columns: S.N, Description, HSN/SAC, Qty, Unit, Price, CGST Rate, CGST Amt, SGST Rate, SGST Amt, Amount
  pw.Widget _buildItemsTable({
    required List<Map<String, dynamic>> items,
    required pw.TextStyle boldText,
    required pw.TextStyle regularText,
  }) {
    // Check if any item has an HSN code
    final bool hasHsnCode = items.any((item) =>
        item['hsn_code'] != null && item['hsn_code'].toString().isNotEmpty);

    // Extract all unique tax names
    final Set<String> taxNames = {};
    for (final item in items) {
      final taxes = item['taxes'] as List? ?? [];
      for (final tax in taxes) {
        if (tax['tax_name'] != null) {
          taxNames.add(tax['tax_name'].toString());
        }
      }
    }
    final List<String> sortedTaxNames = taxNames.toList()..sort();

    // Build headers
    final List<String> headers = ['SL', 'ITEM'];
    if (hasHsnCode) headers.add('HSN');
    headers.addAll([
      // 'MRP',
      'PRICE', 'QTY'
    ]);

    // Add dynamic tax headers (Rate and Amount for each)
    for (final taxName in sortedTaxNames) {
      headers.add('$taxName Rate %');
      headers.add('$taxName Amt');
    }
    headers.add('AMOUNT');

    // Build column widths
    final Map<int, pw.FlexColumnWidth> columnWidths = {
      0: const pw.FlexColumnWidth(0.5), // SL
      1: const pw.FlexColumnWidth(3), // ITEM
    };
    int currentIndex = 2;
    if (hasHsnCode) {
      columnWidths[currentIndex++] = const pw.FlexColumnWidth(1.5); // HSN
    }
    columnWidths[currentIndex++] = const pw.FlexColumnWidth(1.5); // MRP
    columnWidths[currentIndex++] = const pw.FlexColumnWidth(1.5); // PRICE
    columnWidths[currentIndex++] = const pw.FlexColumnWidth(1); // QTY

    for (int i = 0; i < sortedTaxNames.length; i++) {
      columnWidths[currentIndex++] = const pw.FlexColumnWidth(1); // Tax Rate
      columnWidths[currentIndex++] = const pw.FlexColumnWidth(1); // Tax Amount
    }
    columnWidths[currentIndex++] = const pw.FlexColumnWidth(2); // AMOUNT

    // Build cell alignments
    final Map<int, pw.Alignment> cellAlignments = {
      0: pw.Alignment.centerLeft,
      1: pw.Alignment.centerLeft,
    };
    for (int i = 2; i < headers.length; i++) {
      cellAlignments[i] = pw.Alignment.centerRight;
    }

    return pw.Table.fromTextArray(
      border: null,
      headers: headers,
      headerStyle: boldText.copyWith(color: PdfColors.black),
      headerDecoration: pw.BoxDecoration(
          border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.black, width: 1.5))),
      cellStyle: regularText,
      rowDecoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200))),
      cellAlignment: pw.Alignment.center,
      columnWidths: columnWidths,
      cellAlignments: cellAlignments,
      data: items.asMap().entries.map((entry) {
        final index = entry.key + 1;
        final item = entry.value;
        final name = item['item_name']?.toString() ?? '';
        final hsn = item['hsn_code']?.toString() ?? '';
        // final mrp = double.tryParse(item['mrp']?.toString() ?? '0') ?? 0;
        final price =
            double.tryParse(item['price_without_tax']?.toString() ?? '0') ?? 0;
        final qty = num.tryParse(item['qty']?.toString() ?? '0') ?? 0;
        final total =
            (double.tryParse(item['net_amount']?.toString() ?? '0') ?? 0.0);

        final List<String> rowData = ['$index', name];
        if (hasHsnCode) rowData.add(hsn);
        rowData.addAll([
          // '${mrp.toStringAsFixed(2)}',
          '${price.toStringAsFixed(2)}',
          '$qty',
        ]);

        final itemTaxes = {
          for (var t in (item['taxes'] as List? ?? []))
            t['tax_name'].toString(): t
        };
        for (final taxName in sortedTaxNames) {
          final tax = itemTaxes[taxName];
          rowData.add(tax != null
              ? '${(double.tryParse(tax['tax_percentage']?.toString() ?? '0') ?? 0).toStringAsFixed(2)}%'
              : '0.00%');
          rowData.add(tax != null
              ? (double.tryParse(tax['tax_amount']?.toString() ?? '0') ?? 0)
                  .toStringAsFixed(2)
              : '0.00');
        }
        rowData.add('${total.toStringAsFixed(2)}');
        return rowData;
      }).toList(),
    );
  }

  pw.Widget summaryTaxTable() {
    // Calculate totals
    double taxableAmt = taxAbleAmount;
    double totalTax = taxSummary.values.fold(0.0, (s, v) => s + v);

    // If taxable amount is zero, return an empty container
    if (totalTax <= 0) {
      return pw.SizedBox(); // Return an empty widget
    } else {
      // Prepare headers and data for the transposed table
      List<pw.Widget> headers = [
        pw.Padding(
          padding: const pw.EdgeInsets.all(2),
          child: pw.Text('Taxable Amt',
              style: bold, textAlign: pw.TextAlign.right),
        )
      ];
      List<pw.Widget> dataRow = [
        pw.Padding(
          padding: const pw.EdgeInsets.all(2),
          child: pw.Text(
            taxableAmt.toStringAsFixed(2),
            style: normal,
            textAlign: pw.TextAlign.right,
          ),
        )
      ];

      for (final entry in taxSummary.entries) {
        headers.add(pw.Padding(
          padding: const pw.EdgeInsets.all(2),
          child: pw.Text(entry.key, style: bold, textAlign: pw.TextAlign.right),
        ));
        dataRow.add(pw.Padding(
          padding: const pw.EdgeInsets.all(2),
          child: pw.Text(
            entry.value.toStringAsFixed(2),
            style: normal,
            textAlign: pw.TextAlign.right,
          ),
        ));
      }

      // Add Total Tax
      headers.add(pw.Padding(
          padding: const pw.EdgeInsets.all(2),
          child: pw.Text('Total Tax',
              style: bold, textAlign: pw.TextAlign.right)));
      dataRow.add(pw.Padding(
          padding: const pw.EdgeInsets.all(2),
          child: pw.Text(totalTax.toStringAsFixed(2),
              style: normal, textAlign: pw.TextAlign.right)));

      return pw.Container(
        width: 300,
        child: pw.Table(
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.black, width: 0.5)),
              ),
              children: headers,
            ),
            pw.TableRow(children: dataRow),
          ],
        ),
      );
    }
  }

  // Summary block
  pw.Widget summaryBlock() {
    // Calculate totals if necessary
    double totalAmount = grossAmount;
    double taxableAmt = taxAbleAmount;
    double totalTax = taxSummary.values.fold(0.0, (s, v) => s + v);
    double finalTotal = netAmount;
    num totalQty = items.fold(
        0, (s, it) => s + (num.tryParse(it['qty']?.toString() ?? '0') ?? 0));

    return pw.Container(
      width: 260,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Total Units', style: normal),
                pw.Text(
                    totalQty
                        .toStringAsFixed(
                            totalQty.truncateToDouble() == totalQty ? 0 : 3)
                        .replaceAll(RegExp(r"([.]*0+)(?!.*\d)"), ""),
                    style: normal),
              ]),
          // pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          //   pw.Text('Taxable Amount', style: normal),
          //   pw.Text(taxableAmt.toStringAsFixed(2), style: normal),
          // ]),
          pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Sub Total', style: normal),
                pw.Text(totalAmount.toStringAsFixed(2), style: normal),
              ]),
          if (discountAmount > 0)
            pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Discount', style: normal),
                  pw.Text(discountAmount.toStringAsFixed(2), style: normal),
                ]),
          // pw.SizedBox(height: 4),
          // Show each tax label & total
          // for (final entry in taxSummary.entries)
          //   pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          //     pw.Text(entry.key, style: normal),
          //     pw.Text(entry.value.toStringAsFixed(2), style: normal),
          //   ]),
          pw.Divider(),
          pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Round Off', style: normal),
                pw.Text(roundOff.toStringAsFixed(2), style: normal),
              ]),
          pw.SizedBox(height: 6),
          pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('NET TOTAL', style: bold),
                pw.Text(finalTotal.toStringAsFixed(2), style: bold),
              ]),
          pw.SizedBox(height: 6),
          pw.Text(_convertToWords(finalTotal.toStringAsFixed(0)) + ' ONLY',
              style: smallText),
        ],
      ),
    );
  }

  pw.Widget paymentDetailsBlock() {
    return pw.Container(
      width: 260,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Payment Details:', style: bold),
          if (totalCash > 0)
            pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Cash Paid', style: normal),
                  pw.Text(totalCash.toStringAsFixed(2), style: normal)
                ]),
          if (totalUpi > 0)
            pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('UPI Paid', style: normal),
                  pw.Text(totalUpi.toStringAsFixed(2), style: normal)
                ]),
          if (totalCredit > 0)
            pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Credit', style: normal),
                  pw.Text(totalCredit.toStringAsFixed(2), style: normal)
                ]),
          if (refundAmount > 0)
            pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Refund Amount', style: normal),
                  pw.Text(refundAmount.toStringAsFixed(2), style: normal)
                ]),
          pw.Divider(),
          if (previousOutstanding > 0)
            pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Previous Outstanding', style: normal),
                  pw.Text(previousOutstanding.toStringAsFixed(2), style: normal)
                ]),
          if (totalOutstandingBalance > 0)
            pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Total Outstanding', style: bold),
                  pw.Text(totalOutstandingBalance.toStringAsFixed(2),
                      style: bold)
                ]),
        ],
      ),
    );
  }

  // Footer block: bank details, T&C, signature
  pw.Widget footerBlock() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Divider(),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // pw.Expanded(
            //   flex: 6,
            //   child: pw.Column(
            //     crossAxisAlignment: pw.CrossAxisAlignment.start,
            //     children: [
            //       pw.Text('Bank Details:', style: bold),
            //       pw.Text(invoiceData['bank_details']?.toString() ?? 'Bank A/C No: XXXXXXXXXXXXX, Bank: ABC LTD, Branch: CITY, IFSC: ABCD0000', style: smallText),
            //       pw.SizedBox(height: 6),
            //       pw.Text('Terms & Conditions', style: bold),
            //       pw.Text(invoiceData['terms_and_conditions']?.toString() ?? '1. Goods once sold will not be taken back.\n2. Interest @ 18% p.a. will be charged if payment is not made within stipulated time.\n3. Subject to local jurisdiction only.', style: smallText),
            //     ],
            //   ),
            // ),
            // pw.SizedBox(width: 8),
            pw.Expanded(
              flex: 4,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('For ' + companyName.toUpperCase(), style: bold),
                  pw.SizedBox(height: 36),
                  pw.Text('Authorised Signatory', style: smallText),
                ],
              ),
            )
          ],
        ),
      ],
    );
  }

  // Add a MultiPage with header/footer patterns
  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(12),
      header: (context) {
        return pw.Container(child: headerSection());
      },
      footer: (context) {
        return pw.Container(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('Page ${context.pageNumber} / ${context.pagesCount}',
              style: smallText),
        );
      },
      build: (context) => [
        // Items table
        _buildItemsTable(
            items: items, boldText: boldText, regularText: regularText),
        pw.SizedBox(height: 10),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [summaryBlock()],
        ),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.start,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            summaryTaxTable(),
            pw.SizedBox(width: 20),
            paymentDetailsBlock(),
          ],
        ),
        pw.SizedBox(height: 14),
        footerBlock(),
      ],
    ),
  );

  return pdf.save();
}

Future<Uint8List> A4TransportInvoiceStructure(
  Map<String, dynamic> invoiceData,
  List<Map<String, dynamic>> items,
  Map<String, String> transportDetails,
) async {
  final pdf = pw.Document();
  final font = await PdfGoogleFonts.latoRegular();
  final boldFont = await PdfGoogleFonts.latoBold();

  final smallText =
      pw.TextStyle(font: font, fontSize: 8, color: PdfColors.grey800);
  final normal = pw.TextStyle(font: font, fontSize: 9, color: PdfColors.black);
  final bold =
      pw.TextStyle(font: boldFont, fontSize: 9, color: PdfColors.black);
  final bigTitle =
      pw.TextStyle(font: boldFont, fontSize: 14, color: PdfColors.black);

  final companyName = (invoiceData['company_name'] ??
          invoiceData['branch_name'] ??
          'YOUR BUSINESS')
      .toString();
  final companyAddress =
      (invoiceData['branch_address'] ?? invoiceData['company_address'] ?? '')
          .toString();
  final companyContact = (invoiceData['branch_contact'] ??
          invoiceData['company_mobile_number'] ??
          '')
      .toString();
  final companyEmail =
      (invoiceData['branch_email'] ?? invoiceData['company_email'] ?? '')
          .toString();
  final companyGST = (invoiceData['company_gst_number'] ?? '').toString();

  final invoiceNo = (invoiceData['invoice_number'] ?? 'INV-0001').toString();
  final invoiceDateRaw =
      (invoiceData['invoice_datetime_ist'] ?? DateTime.now().toString())
          .toString();
  String formattedDate;
  try {
    final parsed = DateTime.parse(invoiceDateRaw);
    formattedDate = DateFormat('dd/MM/yyyy').format(parsed);
  } catch (_) {
    formattedDate = invoiceDateRaw;
  }

  final customerName =
      (invoiceData['customer_name'] ?? 'Walk-in Customer').toString();
  final customerAddress = (invoiceData['customer_address'] ?? '').toString();
  final customerGST = (invoiceData['gst_number'] ?? '').toString();

  double netAmount =
      double.tryParse(invoiceData['net_amount']?.toString() ?? '') ?? 0.0;
  double grossAmount =
      double.tryParse(invoiceData['gross_amount']?.toString() ?? '') ?? 0.0;
  final discountAmount =
      double.tryParse(invoiceData['discount_amount']?.toString() ?? '0') ?? 0.0;
  final roundOff =
      double.tryParse(invoiceData['rounded_amount']?.toString() ?? '0') ?? 0.0;

  if (grossAmount == 0) {
    grossAmount = items.fold(0.0, (s, it) {
      final price =
          double.tryParse(it['price_without_tax']?.toString() ?? '0') ?? 0;
      final qty = double.tryParse(it['qty']?.toString() ?? '0') ?? 0;
      return s + (price * qty);
    });
  }
  if (netAmount == 0) {
    netAmount = items.fold(
        0.0,
        (s, it) =>
            s + (double.tryParse(it['net_amount']?.toString() ?? '0') ?? 0));
  }

  // ✅ TAX SUMMARY - items இல் இருந்து aggregate பண்றோம்
  final Map<String, double> transportTaxSummary = {};
  for (final item in items) {
    // taxes or price_taxes key - இரண்டையும் try பண்றோம்
    final taxes = (item['taxes'] as List?)?.isNotEmpty == true
        ? (item['taxes'] as List)
        : (item['price_taxes'] as List?) ?? [];
    for (final t in taxes) {
      final name = (t['tax_name'] ?? '').toString().trim();
      final amt = double.tryParse(t['tax_amount']?.toString() ?? '0') ?? 0;
      if (name.isNotEmpty) {
        transportTaxSummary[name] = (transportTaxSummary[name] ?? 0) + amt;
      }
    }
  }
  final double totalTransportTax =
      transportTaxSummary.values.fold(0.0, (s, v) => s + v);
  final double taxableAmount = grossAmount - totalTransportTax;

  // Transport details
  final dispatchedThrough = transportDetails['dispatched_through'] ?? '';
  final destination = transportDetails['destination'] ?? '';
  final vehicleNo = transportDetails['vehicle_no'] ?? '';
  final billOfLading = transportDetails['bill_of_lading'] ?? '';

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(14),
      header: (context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Company Header
            pw.Center(
                child: pw.Text(companyName.toUpperCase(), style: bigTitle)),
            pw.Center(child: pw.Text('TAX INVOICE', style: bold)),
            pw.Center(
                child: pw.Text(companyAddress,
                    style: smallText, textAlign: pw.TextAlign.center)),
            pw.Center(
                child: pw.Text('Mob: $companyContact  Email: $companyEmail',
                    style: smallText)),
            pw.Center(child: pw.Text('GSTIN: $companyGST', style: normal)),
            pw.SizedBox(height: 6),

            // Invoice No + Date + Transport Details box
            pw.Container(
              decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400, width: 0.5)),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // LEFT: Invoice details + Customer
                  pw.Expanded(
                    flex: 5,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(5),
                      decoration: const pw.BoxDecoration(
                        border: pw.Border(
                            right: pw.BorderSide(
                                color: PdfColors.grey400, width: 0.5)),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('Invoice No.: $invoiceNo', style: normal),
                          pw.Text('Dated: $formattedDate', style: normal),
                          pw.SizedBox(height: 4),
                          pw.Text('Consignee (Ship to):', style: bold),
                          pw.Text(customerName, style: normal),
                          if (customerAddress.isNotEmpty)
                            pw.Text(customerAddress, style: smallText),
                          if (customerGST.isNotEmpty)
                            pw.Text('GSTIN: $customerGST', style: normal),
                          pw.SizedBox(height: 4),
                          pw.Text('Buyer (Bill to):', style: bold),
                          pw.Text(customerName, style: normal),
                          if (customerGST.isNotEmpty)
                            pw.Text('GSTIN: $customerGST', style: normal),
                        ],
                      ),
                    ),
                  ),
                  // RIGHT: Transport details
                  pw.Expanded(
                    flex: 5,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _transportRow('Dispatched through', dispatchedThrough,
                              normal, bold),
                          _transportRow(
                              'Destination', destination, normal, bold),
                          _transportRow('Bill of Lading/LR-RR No.',
                              billOfLading, normal, bold),
                          _transportRow(
                              'Motor Vehicle No.', vehicleNo, normal, bold),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 6),
          ],
        );
      },
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Page ${context.pageNumber} / ${context.pagesCount}',
            style: smallText),
      ),
      build: (context) => [
        // Items Table
        pw.Table.fromTextArray(
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          headers: [
            'SL',
            'Description of Goods',
            'HSN/SAC',
            'Qty',
            'Rate\n(Incl.Tax)',
            'Rate',
            'Per',
            'Disc.\n%',
            'Amount'
          ],
          headerStyle: bold,
          headerDecoration: pw.BoxDecoration(color: PdfColors.grey200),
          cellStyle: normal,
          cellAlignment: pw.Alignment.centerRight,
          cellAlignments: {
            0: pw.Alignment.center,
            1: pw.Alignment.centerLeft,
            2: pw.Alignment.center,
            3: pw.Alignment.centerRight,
            4: pw.Alignment.centerRight,
            5: pw.Alignment.centerRight,
            6: pw.Alignment.center,
            7: pw.Alignment.centerRight,
            8: pw.Alignment.centerRight,
          },
          columnWidths: {
            0: const pw.FlexColumnWidth(0.5),
            1: const pw.FlexColumnWidth(3.5),
            2: const pw.FlexColumnWidth(1.2),
            3: const pw.FlexColumnWidth(0.8),
            4: const pw.FlexColumnWidth(1.2),
            5: const pw.FlexColumnWidth(1.2),
            6: const pw.FlexColumnWidth(0.7),
            7: const pw.FlexColumnWidth(0.8),
            8: const pw.FlexColumnWidth(1.3),
          },
          data: items.asMap().entries.map((entry) {
            final i = entry.key + 1;
            final item = entry.value;
            final name = item['item_name']?.toString() ?? '';
            final hsn = item['hsn_code']?.toString() ?? '';
            final qty = item['qty']?.toString() ?? '0';
            final unit = item['uom'] ?? item['unit'] ?? 'NOS';
            final rateInclTax =
                double.tryParse(item['purchased_price']?.toString() ?? '0') ??
                    0;
            final rateExclTax =
                double.tryParse(item['price_without_tax']?.toString() ?? '0') ??
                    rateInclTax;
            final disc = double.tryParse(
                    item['discount_percentage']?.toString() ?? '0') ??
                0;
            final amount =
                double.tryParse(item['net_amount']?.toString() ?? '0') ?? 0;
            return [
              '$i',
              name,
              hsn,
              qty,
              rateInclTax.toStringAsFixed(2),
              rateExclTax.toStringAsFixed(2),
              unit,
              '${disc.toStringAsFixed(0)}%',
              amount.toStringAsFixed(2),
            ];
          }).toList(),
        ),

        pw.SizedBox(height: 8),

        // ✅ Totals + Tax Summary - இரண்டும் சேர்த்து காட்றோம்
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // LEFT: Tax Summary Table (tax இருந்தால் மட்டும்)
            if (totalTransportTax > 0)
              pw.Expanded(
                flex: 5,
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
                  ),
                  child: pw.Table(
                    border: pw.TableBorder.all(
                        color: PdfColors.grey300, width: 0.5),
                    children: [
                      // Header Row
                      pw.TableRow(
                        decoration:
                            const pw.BoxDecoration(color: PdfColors.grey200),
                        children: [
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(3),
                              child: pw.Text('Tax Type', style: bold)),
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(3),
                              child: pw.Text('Taxable Amt',
                                  style: bold, textAlign: pw.TextAlign.right)),
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(3),
                              child: pw.Text('Tax Amt',
                                  style: bold, textAlign: pw.TextAlign.right)),
                        ],
                      ),
                      // Tax rows
                      ...transportTaxSummary.entries
                          .map(
                            (entry) => pw.TableRow(
                              children: [
                                pw.Padding(
                                    padding: const pw.EdgeInsets.all(3),
                                    child: pw.Text(entry.key, style: normal)),
                                pw.Padding(
                                    padding: const pw.EdgeInsets.all(3),
                                    child: pw.Text(
                                        taxableAmount.toStringAsFixed(2),
                                        style: normal,
                                        textAlign: pw.TextAlign.right)),
                                pw.Padding(
                                    padding: const pw.EdgeInsets.all(3),
                                    child: pw.Text(
                                        entry.value.toStringAsFixed(2),
                                        style: normal,
                                        textAlign: pw.TextAlign.right)),
                              ],
                            ),
                          )
                          .toList(),
                      // Total Tax Row
                      pw.TableRow(
                        decoration:
                            const pw.BoxDecoration(color: PdfColors.grey100),
                        children: [
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(3),
                              child: pw.Text('Total Tax', style: bold)),
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(3),
                              child: pw.Text('', style: normal)),
                          pw.Padding(
                              padding: const pw.EdgeInsets.all(3),
                              child: pw.Text(
                                  totalTransportTax.toStringAsFixed(2),
                                  style: bold,
                                  textAlign: pw.TextAlign.right)),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              pw.Expanded(flex: 5, child: pw.SizedBox()),

            pw.SizedBox(width: 8),

            // RIGHT: Amount Summary
            pw.Expanded(
              flex: 5,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Sub Total', style: normal),
                      pw.Text(grossAmount.toStringAsFixed(2), style: normal)
                    ],
                  ),
                  if (discountAmount > 0)
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Discount', style: normal),
                        pw.Text(discountAmount.toStringAsFixed(2),
                            style: normal)
                      ],
                    ),
                  // ✅ Tax breakdown - amount summary-லயும் காட்றோம்
                  if (totalTransportTax > 0) ...[
                    pw.Divider(color: PdfColors.grey300),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Taxable Amt', style: normal),
                        pw.Text(taxableAmount.toStringAsFixed(2), style: normal)
                      ],
                    ),
                    ...transportTaxSummary.entries
                        .map(
                          (entry) => pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(entry.key, style: normal),
                              pw.Text(entry.value.toStringAsFixed(2),
                                  style: normal)
                            ],
                          ),
                        )
                        .toList(),
                  ],
                  if (roundOff != 0)
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Round Off', style: normal),
                        pw.Text(roundOff.toStringAsFixed(2), style: normal)
                      ],
                    ),
                  pw.Divider(color: PdfColors.black),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Amount Chargeable', style: bold),
                      pw.Text('₹ ${netAmount.toStringAsFixed(2)}', style: bold),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),

        pw.SizedBox(height: 8),

        // Amount in words
        pw.Text(
          'Amount Chargeable (in words): ${_convertToWords(netAmount.toStringAsFixed(0))} ONLY',
          style: bold,
        ),

        pw.SizedBox(height: 16),

        // Signature
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('For ${companyName.toUpperCase()}', style: bold),
                pw.SizedBox(height: 36),
                pw.Text('Authorised Signatory', style: smallText),
              ],
            ),
          ],
        ),
      ],
    ),
  );

  return pdf.save();
}

// Helper for transport detail rows
pw.Widget _transportRow(
    String label, String value, pw.TextStyle normal, pw.TextStyle bold) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 4),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(flex: 3, child: pw.Text(label, style: normal)),
        pw.Text(' : ', style: normal),
        pw.Expanded(flex: 3, child: pw.Text(value, style: bold)),
      ],
    ),
  );
}

class InvoiceDetailsProvider extends ChangeNotifier {
  Map<String, dynamic> invoiceDetails = {};
  List<Map<String, dynamic>> invoiceItemsList = [];
  List<Map<String, dynamic>> editedInvoiceItems = [];
  bool isLoading = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> fetchInvoiceDetails(int? invoiceId) async {
    if (invoiceId == null) {
      if (kDebugMode) print("Invoice ID is null.");
      return;
    }

    final LoginData = await SessionStorageService.getUserInfo();
    if (LoginData == null) {
      if (kDebugMode) print("User session data not found");
      return;
    }

    isLoading = true;
    _safeNotifyListeners();
    try {
      final response = await ApiService().get(
        endpoint: ApiBath.invoiceList,
        queryParameters: {
          'invoice_id': invoiceId.toString(),
          'branch_id': LoginData.branchId?.toString() ?? '0'
        },
      );

      if (response['success'] == true && response['data'] != null) {
        Map<String, dynamic> invoiceData =
            response['data'] as Map<String, dynamic>;
        invoiceItemsList =
            List<Map<String, dynamic>>.from(invoiceData['items'] ?? []);
        invoiceDetails = {
          ...?invoiceData['invoiceData'],
          'net_amount': double.tryParse(
                  invoiceData['invoiceData']?['net_amount']?.toString() ??
                      '0.0') ??
              0.0,
        };
        if (kDebugMode) {
          print(invoiceItemsList);
        }
        editedInvoiceItems =
            List<Map<String, dynamic>>.from(invoiceItemsList.map((item) => {
                  ...item,
                  'originalQty': item['qty'],
                }));
      } else {
        if (kDebugMode) {
          print("Error fetching invoice details: ${response['message']}");
        }
      }
    } catch (e) {
      if (kDebugMode) print("Error loading invoice details: ${e.toString()}");
    } finally {
      isLoading = false;
      _safeNotifyListeners();
    }
  }

  void updateQuantity(num invoiceItemId, num newQty) {
    final index = editedInvoiceItems
        .indexWhere((item) => item['invoice_item_id'] == invoiceItemId);
    if (index != -1) {
      editedInvoiceItems[index]['qty'] = newQty;
      _safeNotifyListeners();
    }
  }

  Future<void> updateInvoice({
    required int? invoiceId,
    required int? customerId,
    required Map<String, dynamic> paymentDetails,
    required String? customerName,
    required String? customerMobileNo,
    required String? customerAddress,
    required String? customerEmailAddress,
    required double discountPercentage,
    required double discountAmount,
    required String invoiceStatus,
  }) async {
    if (invoiceId == null) {
      if (kDebugMode) print("Invoice ID is null.");
      return;
    }
    isLoading = true;
    _safeNotifyListeners();
    try {
      final userData = await SessionStorageService.getUserInfo();
      if (userData == null) {
        ToastificationService.showToast(
          description: 'User session expired. Please log in again.',
          type: ToastType.warning,
        );
        return;
      }
      List<Map<String, dynamic>> myeditedItems = editedInvoiceItems;

      final branchId = userData.branchId;

// Step 1: Convert existing edited items list to Map for fast lookup
      final editedIds = myeditedItems
          .where((item) => item['invoice_item_id'] != null)
          .map((item) => item['invoice_item_id'])
          .toSet();

// Step 2: Add missing items from original invoiceItemsList with qty = 0
      for (final item in invoiceItemsList) {
        final id = item['invoice_item_id'];
        if (id != null && !editedIds.contains(id)) {
          myeditedItems.add({
            ...item,
            'qty': 0,
            'originalQty': item['qty'], // Keep original
          });
        }
      }

      final payload = {
        "invoice_id": invoiceId,
        "branch_id": branchId ?? null,
        "user_id": invoiceDetails['user_id'] ?? null,
        "customer_id": customerId ?? null,
        "invoice_items": myeditedItems
            .map((item) => {
                  "invoice_item_id": item['invoice_item_id'] ?? null,
                  "inventory_id": item['inventory_id'] ?? null,
                  "quantity": item['qty'] ?? 0,
                  "purchased_price":
                      double.tryParse(item['purchased_price'].toString()) ?? 0,
                  "sale_type": item['sale_type'] ?? "regular",
                  "taxes": item['taxes'] ?? [],
                })
            .toList(),
        "cash": paymentDetails['cash'] ?? 0,
        "upi": paymentDetails['upi'] ?? 0,
        "invoice_status": invoiceStatus,
        "credit": paymentDetails['credit'] ?? 0,
        "discount_amount": discountAmount,
        "discount_percentage": discountAmount,
        "changedRows": 0,
      };

      if (kDebugMode) {
        print(payload);
      }

      final response = await ApiService().post(
        endpoint: ApiBath.updateInvoice,
        data: payload,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: response['message'] ?? "Invoice updated successfully",
          type: ToastType.success,
        );
        await fetchInvoiceDetails(invoiceId);
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? "Failed to update invoice",
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: "Error updating invoice: $e",
        type: ToastType.warning,
      );
    } finally {
      isLoading = false;
      _safeNotifyListeners();
    }
  }

  Future<void> cancelInvoice(int? invoiceId,
      {dynamic cash = 0, dynamic upi = 0}) async {
    if (invoiceId == null) {
      if (kDebugMode) print("Invoice ID is null.");
      return;
    }
    isLoading = true;
    _safeNotifyListeners();
    try {
      final userData = await SessionStorageService.getUserInfo();
      if (userData == null) {
        ToastificationService.showToast(
          description: 'User session expired. Please log in again.',
          type: ToastType.warning,
        );
        return;
      }
      final payload = {
        "invoice_id": invoiceId,
        "cash": cash.toString(),
        "upi": upi.toString(),
        "credit": 0.00.toString(),
        "invoice_status": "cancelled",
        "branch_id": userData.branchId,
        "user_id": invoiceDetails['user_id'] ?? null,
      };
      final response = await ApiService().post(
        endpoint: ApiBath.CancelInvoice,
        data: payload,
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: response['message'] ?? "Invoice cancelled successfully",
          type: ToastType.success,
        );
        // await fetchInvoiceDetails(null);
        final invoiceDetailsProvider = Provider.of<InvoiceDetailsProvider>(
            navigatorKey.currentContext!,
            listen: false);
        await invoiceDetailsProvider.fetchInvoiceDetails(null);
        // invoiceDetails = {};
        // invoiceItemsList = [];
        // editedInvoiceItems = [];
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? "Failed to cancel invoice",
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: "Error cancelling invoice: $e",
        type: ToastType.warning,
      );
    } finally {
      isLoading = false;
      _safeNotifyListeners();
    }
  }

  void _safeNotifyListeners() {
    if (!_disposed) {
      notifyListeners();
    }
  }
}
