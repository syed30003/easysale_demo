import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/DataStruncture/LoginData.dart';
import 'package:provider/provider.dart';
import 'package:pos/widgets/CommonWidget.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/AppColors.dart';
import '../Services/toastService.dart';
import '../Services/apiService.dart';
import '../config/apiConfig.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:intl/intl.dart';
import 'Reports/CustomerPurchaseReportScreen.dart';
import 'homeScreen.dart';
import 'invoice_view_screen.dart';
import 'invoices_screen.dart';
import 'package:pos/config/language_provider.dart';

import 'item_Screen.dart';

class CreditManagementNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> customerInvoices = [];
  List<Map<String, dynamic>> selectedInvoices = [];
  String? _selectedStaffId = "";
  String? _selectedBranchId = "";
  List<Map<String, dynamic>> _branches = [];
  List<Map<String, dynamic>> _cashierList = [];
  String? get selectedStaffId => _selectedStaffId;
  List<Map<String, dynamic>> get cashierList => _cashierList;
  String? get selectedBranchId => _selectedBranchId;
  List<Map<String, dynamic>> get branches => _branches;
  bool _isLoadingCustomers = false;

  DateTime? _fromDate;
  DateTime? _toDate;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  void setFromDate(DateTime? date) {
    _fromDate = date;
    notifyListeners();
  }

  void setToDate(DateTime? date) {
    _toDate = date;
    notifyListeners();
  }

  void clearDateFilters() {
    _fromDate = null;
    _toDate = null;
    notifyListeners();
  }

  void setSelectedStaffId(String? staffId) {
    _selectedStaffId = staffId;
    notifyListeners();
  }

  void setSelectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  Future<void> loadBranches() async {
    try {
      _isLoadingCustomers = false;
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      _branches = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadCashiers(String? branchId) async {
    try {
      _isLoadingCustomers = false;
      final response = await _apiService.get(
        endpoint: ApiBath.get_cashier_list,
      );
      _cashierList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading cashiers: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadCreditCustomers() async {
    try {
      _isLoadingCustomers = true;
      final LoginData = await SessionStorageService.getUserInfo();
      final queryParams = {
        if (LoginData?.employeeRole != 'Admin') "branch_id": LoginData?.branchId,
        if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty && LoginData?.employeeRole == 'Admin')
          "branch_id": _selectedBranchId,
        if (_selectedStaffId != null && _selectedStaffId!.isNotEmpty) "employee_id": _selectedStaffId,
      };
      final response = await _apiService.get(
        endpoint: "${ApiBath.getCreditCustomers}",
        queryParameters: queryParams,
      );
      customers = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading credit customers: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      _isLoadingCustomers = false;
      notifyListeners();
    }
  }

  Future<void> loadCustomerInvoices(int customerId, {String? staffId, String? branchId}) async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getCreditCustomerInvoices,
        queryParameters: {
          "customerId": customerId.toString(),
          if (branchId != null && branchId.isNotEmpty) "branch_id": branchId,
          if (staffId != null && staffId.isNotEmpty) "employee_id": staffId,
          "t": DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );
      List<Map<String, dynamic>> allInvoices =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      if (_fromDate != null && _toDate != null) {
        customerInvoices = _filterInvoicesByDateRange(allInvoices, _fromDate!, _toDate!);
      } else {
        customerInvoices = allInvoices;
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading invoices: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      customerInvoices = [];
    } finally {
      notifyListeners();
    }
  }

  DateTime? _parseInvoiceDate(String dateStr) {
    if (dateStr.isEmpty) return null;
    try {
      return DateFormat('dd/MM/yyyy hh:mm a').parse(dateStr);
    } catch (_) {
      return DateTime.tryParse(dateStr);
    }
  }

  List<Map<String, dynamic>> _filterInvoicesByDateRange(
    List<Map<String, dynamic>> invoices,
    DateTime fromDate,
    DateTime toDate,
  ) {
    return invoices.where((invoice) {
      try {
        String invoiceDateStr = invoice['invoice_date']?.toString() ?? '';
        if (invoiceDateStr.isEmpty) return false;

        DateTime? invoiceDate = _parseInvoiceDate(invoiceDateStr);
        if (invoiceDate == null) return false;

        DateTime normalizedInvoiceDate = DateTime(invoiceDate.year, invoiceDate.month, invoiceDate.day);
        DateTime normalizedFromDate = DateTime(fromDate.year, fromDate.month, fromDate.day);
        DateTime normalizedToDate = DateTime(toDate.year, toDate.month, toDate.day);

        return !normalizedInvoiceDate.isBefore(normalizedFromDate) &&
               !normalizedInvoiceDate.isAfter(normalizedToDate);
      } catch (e) {
        if (kDebugMode) print('Error parsing invoice date: $e');
        return false;
      }
    }).toList();
  }

  Future<Map<String, dynamic>> payBalance({
    dynamic invoiceIds,
    dynamic customerId,
    required Map<String, dynamic> paymentDetails,
  }) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) {
        ToastificationService.showToast(
          description: 'User session expired. Please log in again.',
          type: ToastType.warning,
        );
        return {};
      }
      final connectivityResult = await Connectivity().checkConnectivity();
      if (!connectivityResult.contains(ConnectivityResult.mobile) &&
          !connectivityResult.contains(ConnectivityResult.wifi)) {
        ToastificationService.showToast(
          description: 'No internet connection. Payment will be processed once back online.',
          type: ToastType.warning,
        );
        return {};
      }
      final response = await _apiService.post(
        endpoint: ApiBath.payCreditBalance,
        data: {
          "customerId": customerId,
          if (invoiceIds.isNotEmpty)
            "invoiceIds": invoiceIds.map((e) => e.toString()).join(','),
          "paymentDetails": paymentDetails,
          "branchId": loginData.branchId,
        },
        isFormData: false,
      );
      if (response['success'] == true) {
        await loadCreditCustomers();
        return response['data'];
      } else {
        ToastificationService.showAlert('${response['message']}', 'Warning');
        return {};
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'An error occurred while processing the payment. Please try again later.',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error processing payment: $e');
        print('StackTrace: $stackTrace');
      }
      return {};
    }
  }
}

class CreditCustomersScreen extends StatefulWidget {
  const CreditCustomersScreen();
  @override
  _CreditCustomersScreenState createState() => _CreditCustomersScreenState();
}

class _CreditCustomersScreenState extends State<CreditCustomersScreen> {
  bool isLoading = false;
  UserModel? loginData;
  TextEditingController customerSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => isLoading = true);
    loginData = await SessionStorageService.getUserInfo();
    final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
    await notifier.loadBranches();
    await notifier.loadCreditCustomers();
    setState(() => isLoading = false);
  }

  @override
  void dispose() {
    customerSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CreditManagementNotifier>(context);
    final filteredCustomers = notifier.customers.where((customer) {
      final searchText = customerSearchController.text.toLowerCase();
      final name = (customer['customer_name'] ?? '').toLowerCase();
      return name.contains(searchText);
    }).toList();
    double totalOutstanding = 0.0;
    for (var customer in filteredCustomers) {
      final balance = double.tryParse(customer['total_outstanding_balance'].toString()) ?? 0.0;
      totalOutstanding += balance;
    }

    return PublicScaffold(
      isLoading: isLoading,
      title: 'credit_customers'.tr,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomDropdown(
                      searchableDropdown: false,
                      labelText: 'select_branch'.tr,
                      value: notifier.selectedBranchId,
                      items: [
                        {"id": "", "name": 'all_branches'.tr},
                        ...notifier.branches.map((branch) {
                          final branchMap = branch;
                          return {
                            "id": branchMap['branch_id'].toString(),
                            "name": (branchMap['branch_name'] ?? 'Unknown Branch').toString(),
                          };
                        }).toList(),
                      ],
                      onChanged: (value) async {
                        setState(() => isLoading = true);
                        notifier.setSelectedBranchId(value);
                        if (value != null) {
                          notifier.loadCashiers(value);
                        }
                        await notifier.loadCreditCustomers();
                        setState(() => isLoading = false);
                      },
                    )
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField2(
                labelText: 'search_customer'.tr,
                controller: customerSearchController,
                onChanged: (value) {
                  setState(() {});
                },
              )
            ],
          ),
          Container(
            margin: const EdgeInsets.only(top: 8.0, bottom: 8.0),
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryDarkColor, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(Icons.account_balance_wallet, size: 28, color: AppColors.primaryDarkColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Total Outstanding'.tr,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDarkColor,
                    ),
                  ),
                ),
                Text(
                  '₹ ${totalOutstanding.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filteredCustomers.isNotEmpty
                ? ListView.builder(
                    itemCount: filteredCustomers.length,
                    itemBuilder: (context, index) {
                      final customer = filteredCustomers[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CustomerCreditInvoicesScreen(
                                customerId: customer['customer_id'],
                                staffId: notifier.selectedStaffId,
                                branchId: notifier.selectedBranchId,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          margin: EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                          padding: EdgeInsets.all(16.0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.account_circle, size: 45, color: Colors.teal),
                              SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      customer['customer_name'],
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Mobile'.tr + ': ${customer['mobile_number']}',
                                      style: TextStyle(fontSize: 14, color: Colors.black54),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '₹ ${customer['total_outstanding_balance']}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                : NoDataFoundScreen(
                    imagePath: null,
                    title: 'oops_nothing_here'.tr,
                    message: 'no_records_msg'.tr,
                  ),
          ),
        ],
      ),
    );
  }
}

class CustomerCreditInvoicesScreen extends StatefulWidget {
  final int customerId;
  final String? staffId;
  final String? branchId;

  const CustomerCreditInvoicesScreen({
    required this.customerId,
    this.staffId,
    this.branchId,
  });

  @override
  _CustomerCreditInvoicesScreenState createState() =>
      _CustomerCreditInvoicesScreenState();
}

class _CustomerCreditInvoicesScreenState extends State<CustomerCreditInvoicesScreen> {
  bool isLoading = false;
  Map<int, bool> selectedInvoices = {};
  List<Map<String, dynamic>> selectedInvoiceList = [];
  UserModel? loginData = null;
  bool _selectAll = false;

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  Future<void> _showDateRangePicker(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      currentDate: DateTime.now(),
      saveText: 'Done',
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: AppColors.primaryDarkColor,
            colorScheme: ColorScheme.light(primary: AppColors.primaryDarkColor),
            buttonTheme: ButtonThemeData(textTheme: ButtonTextTheme.primary),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
      notifier.setFromDate(picked.start);
      notifier.setToDate(picked.end);
      _loadInvoices();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Showing invoices from ${DateFormat('dd/MM/yyyy').format(picked.start)} to ${DateFormat('dd/MM/yyyy').format(picked.end)}',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _loadInvoices() async {
    setState(() => isLoading = true);
    loginData = await SessionStorageService.getUserInfo();
    String? branchId = widget.branchId ?? loginData?.branchId?.toString();
    String? staffId = widget.staffId ?? loginData?.employeeId?.toString();
    await Provider.of<CreditManagementNotifier>(context, listen: false)
        .loadCustomerInvoices(widget.customerId, staffId: staffId, branchId: branchId);
    setState(() => isLoading = false);
  }

  double _calculateTotal() {
    final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
    double total = 0;
    selectedInvoiceList.clear();
    for (var invoice in notifier.customerInvoices) {
      if (selectedInvoices[invoice['invoice_id']] == true) {
        total += double.tryParse(invoice['payable_amount'].toString()) ?? 0;
        selectedInvoiceList.add({
          'invoice_id': invoice['invoice_id'],
          'payable_amount': double.tryParse(invoice['payable_amount'].toString()) ?? 0,
        });
      }
    }
    return total;
  }

  DateTime? _parseInvoiceDate(String dateStr) {
    if (dateStr.isEmpty) return null;
    try {
      return DateFormat('dd/MM/yyyy hh:mm a').parse(dateStr);
    } catch (_) {
      return DateTime.tryParse(dateStr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CreditManagementNotifier>(context);
    final customer = notifier.customers.firstWhere(
      (element) => element['customer_id'] == widget.customerId,
      orElse: () => {},
    );

    return PublicScaffold(
      isLoading: isLoading,
      title: 'customer_invoices'.tr,
      body: Column(
        children: [
          Card(
            elevation: 4,
            margin: const EdgeInsets.all(8.0),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Icon(Icons.account_circle, size: 60, color: AppColors.primaryDarkColor),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer['customer_name'] ?? "Customer Name",
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Mobile: ${customer['mobile_number'] ?? "N/A"}',
                          style: const TextStyle(fontSize: 14, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.all(12),
            margin: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'filter_by_date'.tr,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _showDateRangePicker(context),
                  child: Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            notifier.fromDate != null && notifier.toDate != null
                                ? '${DateFormat('dd/MM/yyyy').format(notifier.fromDate!)} - ${DateFormat('dd/MM/yyyy').format(notifier.toDate!)}'
                                : 'select_date_range'.tr,
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                        if (notifier.fromDate != null && notifier.toDate != null)
                          IconButton(
                            icon: Icon(Icons.clear, size: 18, color: Colors.red),
                            onPressed: () {
                              notifier.clearDateFilters();
                              _loadInvoices();
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.grey[100],
            child: Row(
              children: [
                Checkbox(
                  value: _selectAll,
                  onChanged: (bool? value) {
                    setState(() {
                      _selectAll = value ?? false;
                      final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
                      for (var invoice in notifier.customerInvoices) {
                        final invoiceId = invoice['invoice_id'] as int?;
                        if (invoiceId != null) {
                          selectedInvoices[invoiceId] = _selectAll;
                        }
                      }
                      _calculateTotal();
                    });
                  },
                ),
                Text('select_all'.tr, style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(width: 8),
                Text(
"(${selectedInvoices.values.where((isSelected) => isSelected).length}/${notifier.customerInvoices.length} ${'selected'.tr})",
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: notifier.customerInvoices.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.grey),
              itemBuilder: (context, index) {
                final invoice = notifier.customerInvoices[index];
                final invoiceId = invoice['invoice_id'] as int?;
                if (invoiceId == null) return const SizedBox.shrink();

                // Date → invoice_date (already IST, parse with correct format)
                String invoiceDateStr = invoice['invoice_date']?.toString() ?? '';
                DateTime? parsedDate = _parseInvoiceDate(invoiceDateStr);
                final formattedDate = parsedDate != null
                    ? DateFormat('yyyy-MM-dd').format(parsedDate)
                    : 'N/A';

                // Time → created_at (UTC → IST)
                // MySQL returns "2026-06-08 05:21:00" (space, no T, no Z)
                // Must replace space→T and append Z so Dart parses as UTC
                // then toLocal() converts to IST correctly
                String isoDate = invoice['created_at']?.toString() ?? '';
                print('DEBUG created_at raw: $isoDate');
                final parsedDateTime = isoDate.isNotEmpty
                    ? DateTime.tryParse(
                        isoDate
                            .replaceFirst(' ', 'T') // MySQL space → ISO T
                            .replaceAll(RegExp(r'Z|\+.*$'), '') // strip existing offset
                            + 'Z', // treat as UTC
                      )
                    : null;
                final formattedTime = parsedDateTime != null
                    ? DateFormat('hh:mm a').format(parsedDateTime.toLocal())
                    : 'N/A';

                return ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => InvoiceDetailsScreen(invoiceId: invoiceId),
                      ),
                    );
                  },
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        invoice['invoice_number'] ?? 'N/A',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '$formattedDate, $formattedTime',
                        style: const TextStyle(color: Colors.teal),
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
'Payable'.tr + ': ₹${invoice['payable_amount'] ?? 0}',
                        style: const TextStyle(color: Colors.black87),
                      ),
                      if (loginData?.employeeRole == 'Admin' && invoice['branch_name'] != null)
                        Text(
                         'Branch'.tr + ': ${invoice['branch_name'] ?? 'N/A'}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                    ],
                  ),
                  trailing: Checkbox(
                    value: selectedInvoices[invoiceId] ?? false,
                    onChanged: (isSelected) {
                      setState(() {
                        selectedInvoices[invoiceId] = isSelected ?? false;
                        _calculateTotal();
                        final currentNotifier = Provider.of<CreditManagementNotifier>(context, listen: false);
                        final allSelected = currentNotifier.customerInvoices.every((invoice) {
                          final id = invoice['invoice_id'] as int?;
                          return id != null && (selectedInvoices[id] ?? false);
                        });
                        _selectAll = allSelected;
                      });
                    },
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                     Text(
                     'Total Amount'.tr + ':',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black54),
                    ),
                    Text(
                      '₹${_calculateTotal().toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CommonButton(
                  onPressed: () async {
                    double totalAmount = _calculateTotal();
                    if (totalAmount > 0) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CreditPaymentScreen(
                            label: "",
                            onPaymentComplete: (paymentMethod, double cashAmount, double upiAmount, double creditAmount) async {
                              try {
                                setState(() => isLoading = true);
                                if (creditAmount >= totalAmount) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
'Credit amount must be less than the total amount.'.tr,                                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                                      ),
                                      backgroundColor: Colors.redAccent,
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                  return;
                                }
                                final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
                                final invoiceData = await notifier.payBalance(
                                  invoiceIds: selectedInvoiceList.map((e) => e['invoice_id']).toList(),
                                  customerId: widget.customerId,
                                  paymentDetails: {
                                    "mode": paymentMethod.toLowerCase(),
                                    "upi": upiAmount,
                                    "cash": cashAmount,
                                    "credit": creditAmount,
                                  },
                                );
                                if (invoiceData.isNotEmpty) {
                                  String transactionId = '${invoiceData['paymentRefNo']}';
                                  String date = '${invoiceData['payment_created_at']}';
                                  String groupId = '${invoiceData['group_id']}';
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PaymentSuccessScreen2(
                                        transactionId: transactionId,
                                        amountPaid: totalAmount.toString(),
                                        paymentDate: date,
                                        onBackToHome: () {
                                          Navigator.pop(context);
                                          Navigator.pop(context);
                                          Navigator.pop(context);
                                        },
                                        onViewDetails: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => PaymentDetailsScreen(
                                                groupId: int.parse(groupId.toString()),
                                                paymentRefNo: transactionId,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                ToastificationService.showToast(
description: "Error processing payment".tr + ": ${e.toString()}",
                                  type: ToastType.danger,
                                );
                              } finally {
                                setState(() => isLoading = false);
                              }
                            },
                            SelectCustomerButtonEnable: true,
                            totalAmount: totalAmount,
                            selectedInvoices: selectedInvoiceList,
                            isCreditMode: true,
                          ),
                        ),
                      );
                    } else {
                      ToastificationService.showToast(
                        description: 'select_invoice_to_pay'.tr,
                        type: ToastType.warning,
                      );
                    }
                  },
                  text: 'proceed_to_payment'.tr,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CreditPaymentScreen extends StatefulWidget {
  final double totalAmount;
  final List<Map<String, dynamic>> selectedInvoices;
  final String label;
  final bool isCreditMode;
  final String buttonLabel;
  final bool SelectCustomerButtonEnable;
  final bool isSeperateCrditMode;
  final Function(String paymentMethod, double cash, double upi, double credit) onPaymentComplete;

   CreditPaymentScreen({
    this.isCreditMode = true,
    this.isSeperateCrditMode = false,
    required this.label,
    required this.onPaymentComplete,
    required this.SelectCustomerButtonEnable,
    this.buttonLabel = 'Complete Payment',
    required this.totalAmount,
    required this.selectedInvoices,
    super.key,
  });

  @override
  State<CreditPaymentScreen> createState() => _CreditPaymentScreenState();
}

class _CreditPaymentScreenState extends State<CreditPaymentScreen> {
  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
title: "Total Pay".tr + " : ₹${widget.totalAmount.toStringAsFixed(2)}",
      isOfflineScreen: false,
      isLoading: isLoading,
      body: CommonPaymentScreen(
        SelectCustomerButtonEnable: widget.SelectCustomerButtonEnable,
        label: widget.label ?? '',
        billAmount: widget.totalAmount,
        onPaymentComplete: (paymentMethod, cash, upi, credit) async {
          setState(() => isLoading = true);
          await widget.onPaymentComplete(paymentMethod, cash, upi, credit);
          if (mounted) setState(() => isLoading = false);
        },
        isCreditMode: widget.isCreditMode,
        buttonLabel: widget.buttonLabel,
        customerValidation: false,
        isSeperateCrditMode: widget.isSeperateCrditMode,
      ),
    );
  }
}

// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import 'package:pos/DataStruncture/LoginData.dart';
// import 'package:provider/provider.dart';
// import 'package:pos/widgets/CommonWidget.dart';
// import '../Services/connectivityService.dart';
// import '../Services/storageService.dart';
// import '../config/AppColors.dart';
// import '../Services/toastService.dart';
// import '../Services/apiService.dart';
// import '../config/apiConfig.dart';
// import '../widgets/buttonsWidget.dart';
// import '../widgets/dialogWidget.dart';
// import '../widgets/lebelWidget.dart';
// import '../widgets/textBoxWidget.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:connectivity_plus/connectivity_plus.dart';
// import 'package:intl/intl.dart';
// import 'Reports/CustomerPurchaseReportScreen.dart';
// import 'homeScreen.dart';
// import 'invoice_view_screen.dart';
// import 'invoices_screen.dart';
// import 'package:pos/config/language_provider.dart';

// import 'item_Screen.dart';

// class CreditManagementNotifier extends ChangeNotifier {
//   final ApiService _apiService = ApiService();
//   List<Map<String, dynamic>> customers = [];
//   List<Map<String, dynamic>> customerInvoices = [];
//   List<Map<String, dynamic>> selectedInvoices = [];
//   String? _selectedStaffId = "";
//   String? _selectedBranchId = "";
//   List<Map<String, dynamic>> _branches = [];
//   List<Map<String, dynamic>> _cashierList = [];
//   String? get selectedStaffId => _selectedStaffId;
//   List<Map<String, dynamic>> get cashierList => _cashierList;
//   String? get selectedBranchId => _selectedBranchId;
//   List<Map<String, dynamic>> get branches => _branches;
//   bool _isLoadingCustomers = false;

//   DateTime? _fromDate;
//   DateTime? _toDate;
//   DateTime? get fromDate => _fromDate;
//   DateTime? get toDate => _toDate;

//   void setFromDate(DateTime? date) {
//     _fromDate = date;
//     notifyListeners();
//   }

//   void setToDate(DateTime? date) {
//     _toDate = date;
//     notifyListeners();
//   }

//   void clearDateFilters() {
//     _fromDate = null;
//     _toDate = null;
//     notifyListeners();
//   }

//   void setSelectedStaffId(String? staffId) {
//     _selectedStaffId = staffId;
//     notifyListeners();
//   }

//   void setSelectedBranchId(String? branchId) {
//     _selectedBranchId = branchId;
//     notifyListeners();
//   }

//   Future<void> loadBranches() async {
//     try {
//       _isLoadingCustomers = false;
//       final response = await _apiService.get(endpoint: ApiBath.getBranches);
//       _branches = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading branches: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       if (kDebugMode) {
//         print('Error: $e');
//         print('StackTrace: $stackTrace');
//       }
//     } finally {
//       notifyListeners();
//     }
//   }

//   Future<void> loadCashiers(String? branchId) async {
//     try {
//       _isLoadingCustomers = false;
//       final response = await _apiService.get(
//         endpoint: ApiBath.get_cashier_list,
//       );
//       _cashierList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading cashiers: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       if (kDebugMode) {
//         print('Error: $e');
//         print('StackTrace: $stackTrace');
//       }
//     } finally {
//       notifyListeners();
//     }
//   }

//   Future<void> loadCreditCustomers() async {
//     try {
//       _isLoadingCustomers = true;
//       final LoginData = await SessionStorageService.getUserInfo();
//       final queryParams = {
//         if (LoginData?.employeeRole != 'Admin') "branch_id": LoginData?.branchId,
//         if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty && LoginData?.employeeRole == 'Admin')
//           "branch_id": _selectedBranchId,
//         if (_selectedStaffId != null && _selectedStaffId!.isNotEmpty) "employee_id": _selectedStaffId,
//       };
//       final response = await _apiService.get(
//         endpoint: "${ApiBath.getCreditCustomers}",
//         queryParameters: queryParams,
//       );
//       customers = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading credit customers: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       if (kDebugMode) {
//         print('Error: $e');
//         print('StackTrace: $stackTrace');
//       }
//     } finally {
//       _isLoadingCustomers = false;
//       notifyListeners();
//     }
//   }

//   Future<void> loadCustomerInvoices(int customerId, {String? staffId, String? branchId}) async {
//     try {
//       final response = await _apiService.get(
//         endpoint: ApiBath.getCreditCustomerInvoices,
//         queryParameters: {
//           "customerId": customerId.toString(),
//           if (branchId != null && branchId.isNotEmpty) "branch_id": branchId,
//           if (staffId != null && staffId.isNotEmpty) "employee_id": staffId,
//           "t": DateTime.now().millisecondsSinceEpoch.toString(),
//         },
//       );
//       List<Map<String, dynamic>> allInvoices =
//           (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//       if (_fromDate != null && _toDate != null) {
//         customerInvoices = _filterInvoicesByDateRange(allInvoices, _fromDate!, _toDate!);
//       } else {
//         customerInvoices = allInvoices;
//       }
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading invoices: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       if (kDebugMode) {
//         print('Error: $e');
//         print('StackTrace: $stackTrace');
//       }
//       customerInvoices = [];
//     } finally {
//       notifyListeners();
//     }
//   }

//   DateTime? _parseInvoiceDate(String dateStr) {
//     if (dateStr.isEmpty) return null;
//     try {
//       return DateFormat('dd/MM/yyyy hh:mm a').parse(dateStr);
//     } catch (_) {
//       return DateTime.tryParse(dateStr);
//     }
//   }

//   List<Map<String, dynamic>> _filterInvoicesByDateRange(
//     List<Map<String, dynamic>> invoices,
//     DateTime fromDate,
//     DateTime toDate,
//   ) {
//     return invoices.where((invoice) {
//       try {
//         String invoiceDateStr = invoice['invoice_date']?.toString() ?? '';
//         if (invoiceDateStr.isEmpty) return false;

//         DateTime? invoiceDate = _parseInvoiceDate(invoiceDateStr);
//         if (invoiceDate == null) return false;

//         DateTime normalizedInvoiceDate = DateTime(invoiceDate.year, invoiceDate.month, invoiceDate.day);
//         DateTime normalizedFromDate = DateTime(fromDate.year, fromDate.month, fromDate.day);
//         DateTime normalizedToDate = DateTime(toDate.year, toDate.month, toDate.day);

//         return !normalizedInvoiceDate.isBefore(normalizedFromDate) &&
//                !normalizedInvoiceDate.isAfter(normalizedToDate);
//       } catch (e) {
//         if (kDebugMode) print('Error parsing invoice date: $e');
//         return false;
//       }
//     }).toList();
//   }

//   Future<Map<String, dynamic>> payBalance({
//     dynamic invoiceIds,
//     dynamic customerId,
//     required Map<String, dynamic> paymentDetails,
//   }) async {
//     try {
//       final loginData = await SessionStorageService.getUserInfo();
//       if (loginData == null) {
//         ToastificationService.showToast(
//           description: 'User session expired. Please log in again.',
//           type: ToastType.warning,
//         );
//         return {};
//       }
//       final connectivityResult = await Connectivity().checkConnectivity();
//       if (!connectivityResult.contains(ConnectivityResult.mobile) &&
//           !connectivityResult.contains(ConnectivityResult.wifi)) {
//         ToastificationService.showToast(
//           description: 'No internet connection. Payment will be processed once back online.',
//           type: ToastType.warning,
//         );
//         return {};
//       }
//       final response = await _apiService.post(
//         endpoint: ApiBath.payCreditBalance,
//         data: {
//           "customerId": customerId,
//           if (invoiceIds.isNotEmpty)
//             "invoiceIds": invoiceIds.map((e) => e.toString()).join(','),
//           "paymentDetails": paymentDetails,
//           "branchId": loginData.branchId,
//         },
//         isFormData: false,
//       );
//       if (response['success'] == true) {
//         await loadCreditCustomers();
//         return response['data'];
//       } else {
//         ToastificationService.showAlert('${response['message']}', 'Warning');
//         return {};
//       }
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'An error occurred while processing the payment. Please try again later.',
//         type: ToastType.danger,
//       );
//       if (kDebugMode) {
//         print('Error processing payment: $e');
//         print('StackTrace: $stackTrace');
//       }
//       return {};
//     }
//   }
// }

// class CreditCustomersScreen extends StatefulWidget {
//   const CreditCustomersScreen();
//   @override
//   _CreditCustomersScreenState createState() => _CreditCustomersScreenState();
// }

// class _CreditCustomersScreenState extends State<CreditCustomersScreen> {
//   bool isLoading = false;
//   UserModel? loginData;
//   TextEditingController customerSearchController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _loadInitialData();
//   }

//   Future<void> _loadInitialData() async {
//     setState(() => isLoading = true);
//     loginData = await SessionStorageService.getUserInfo();
//     final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
//     await notifier.loadBranches();
//     await notifier.loadCreditCustomers();
//     setState(() => isLoading = false);
//   }

//   @override
//   void dispose() {
//     customerSearchController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final notifier = Provider.of<CreditManagementNotifier>(context);
//     final filteredCustomers = notifier.customers.where((customer) {
//       final searchText = customerSearchController.text.toLowerCase();
//       final name = (customer['customer_name'] ?? '').toLowerCase();
//       return name.contains(searchText);
//     }).toList();
//     double totalOutstanding = 0.0;
//     for (var customer in filteredCustomers) {
//       final balance = double.tryParse(customer['total_outstanding_balance'].toString()) ?? 0.0;
//       totalOutstanding += balance;
//     }

//     return PublicScaffold(
//       isLoading: isLoading,
//       title: 'credit_customers'.tr,
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     CustomDropdown(
//                       searchableDropdown: false,
//                       labelText: 'select_branch'.tr,
//                       value: notifier.selectedBranchId,
//                       items: [
//                         {"id": "", "name": 'all_branches'.tr},
//                         ...notifier.branches.map((branch) {
//                           final branchMap = branch;
//                           return {
//                             "id": branchMap['branch_id'].toString(),
//                             "name": (branchMap['branch_name'] ?? 'Unknown Branch').toString(),
//                           };
//                         }).toList(),
//                       ],
//                       onChanged: (value) async {
//                         setState(() => isLoading = true);
//                         notifier.setSelectedBranchId(value);
//                         if (value != null) {
//                           notifier.loadCashiers(value);
//                         }
//                         await notifier.loadCreditCustomers();
//                         setState(() => isLoading = false);
//                       },
//                     )
//                   ],
//                 ),
//               ],
//             ),
//           ),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               CustomTextField2(
//                 labelText: 'search_customer'.tr,
//                 controller: customerSearchController,
//                 onChanged: (value) {
//                   setState(() {});
//                 },
//               )
//             ],
//           ),
//           Container(
//             margin: const EdgeInsets.only(top: 8.0, bottom: 8.0),
//             padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: AppColors.primaryDarkColor, width: 1.5),
//             ),
//             child: Row(
//               children: [
//                 Icon(Icons.account_balance_wallet, size: 28, color: AppColors.primaryDarkColor),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Text(
//                     'Total Outstanding'.tr,
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.primaryDarkColor,
//                     ),
//                   ),
//                 ),
//                 Text(
//                   '₹ ${totalOutstanding.toStringAsFixed(2)}',
//                   style: const TextStyle(
//                     fontSize: 18,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.red,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Expanded(
//             child: filteredCustomers.isNotEmpty
//                 ? ListView.builder(
//                     itemCount: filteredCustomers.length,
//                     itemBuilder: (context, index) {
//                       final customer = filteredCustomers[index];
//                       return GestureDetector(
//                         onTap: () {
//                           Navigator.push(
//                             context,
//                             MaterialPageRoute(
//                               builder: (context) => CustomerCreditInvoicesScreen(
//                                 customerId: customer['customer_id'],
//                                 staffId: notifier.selectedStaffId,
//                                 branchId: notifier.selectedBranchId,
//                               ),
//                             ),
//                           );
//                         },
//                         child: Container(
//                           margin: EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
//                           padding: EdgeInsets.all(16.0),
//                           decoration: BoxDecoration(
//                             color: Colors.white,
//                             borderRadius: BorderRadius.circular(12),
//                             border: Border.all(color: Colors.grey.shade300),
//                           ),
//                           child: Row(
//                             children: [
//                               Icon(Icons.account_circle, size: 45, color: Colors.teal),
//                               SizedBox(width: 16),
//                               Expanded(
//                                 child: Column(
//                                   crossAxisAlignment: CrossAxisAlignment.start,
//                                   children: [
//                                     Text(
//                                       customer['customer_name'],
//                                       style: TextStyle(
//                                         fontSize: 18,
//                                         fontWeight: FontWeight.bold,
//                                         color: Colors.black87,
//                                       ),
//                                     ),
//                                     SizedBox(height: 4),
//                                     Text(
//                                       'Mobile'.tr + ': ${customer['mobile_number']}',
//                                       style: TextStyle(fontSize: 14, color: Colors.black54),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                               Text(
//                                 '₹ ${customer['total_outstanding_balance']}',
//                                 style: TextStyle(
//                                   fontSize: 16,
//                                   fontWeight: FontWeight.bold,
//                                   color: Colors.redAccent,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       );
//                     },
//                   )
//                 : NoDataFoundScreen(
//                     imagePath: null,
//                     title: 'oops_nothing_here'.tr,
//                     message: 'no_records_msg'.tr,
//                   ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class CustomerCreditInvoicesScreen extends StatefulWidget {
//   final int customerId;
//   final String? staffId;
//   final String? branchId;

//   const CustomerCreditInvoicesScreen({
//     required this.customerId,
//     this.staffId,
//     this.branchId,
//   });

//   @override
//   _CustomerCreditInvoicesScreenState createState() =>
//       _CustomerCreditInvoicesScreenState();
// }

// class _CustomerCreditInvoicesScreenState extends State<CustomerCreditInvoicesScreen> {
//   bool isLoading = false;
//   Map<int, bool> selectedInvoices = {};
//   List<Map<String, dynamic>> selectedInvoiceList = [];
//   UserModel? loginData = null;
//   bool _selectAll = false;

//   @override
//   void initState() {
//     super.initState();
//     _loadInvoices();
//   }

//   Future<void> _showDateRangePicker(BuildContext context) async {
//     final DateTimeRange? picked = await showDateRangePicker(
//       context: context,
//       firstDate: DateTime(2020),
//       lastDate: DateTime.now(),
//       currentDate: DateTime.now(),
//       saveText: 'Done',
//       builder: (context, child) {
//         return Theme(
//           data: ThemeData.light().copyWith(
//             primaryColor: AppColors.primaryDarkColor,
//             colorScheme: ColorScheme.light(primary: AppColors.primaryDarkColor),
//             buttonTheme: ButtonThemeData(textTheme: ButtonTextTheme.primary),
//           ),
//           child: child!,
//         );
//       },
//     );
//     if (picked != null) {
//       final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
//       notifier.setFromDate(picked.start);
//       notifier.setToDate(picked.end);
//       _loadInvoices();
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'Showing invoices from ${DateFormat('dd/MM/yyyy').format(picked.start)} to ${DateFormat('dd/MM/yyyy').format(picked.end)}',
//           ),
//           duration: Duration(seconds: 2),
//         ),
//       );
//     }
//   }

//   Future<void> _loadInvoices() async {
//     setState(() => isLoading = true);
//     loginData = await SessionStorageService.getUserInfo();
//     String? branchId = widget.branchId ?? loginData?.branchId?.toString();
//     String? staffId = widget.staffId ?? loginData?.employeeId?.toString();
//     await Provider.of<CreditManagementNotifier>(context, listen: false)
//         .loadCustomerInvoices(widget.customerId, staffId: staffId, branchId: branchId);
//     setState(() => isLoading = false);
//   }

//   double _calculateTotal() {
//     final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
//     double total = 0;
//     selectedInvoiceList.clear();
//     for (var invoice in notifier.customerInvoices) {
//       if (selectedInvoices[invoice['invoice_id']] == true) {
//         total += double.tryParse(invoice['payable_amount'].toString()) ?? 0;
//         selectedInvoiceList.add({
//           'invoice_id': invoice['invoice_id'],
//           'payable_amount': double.tryParse(invoice['payable_amount'].toString()) ?? 0,
//         });
//       }
//     }
//     return total;
//   }

//   DateTime? _parseInvoiceDate(String dateStr) {
//     if (dateStr.isEmpty) return null;
//     try {
//       return DateFormat('dd/MM/yyyy hh:mm a').parse(dateStr);
//     } catch (_) {
//       return DateTime.tryParse(dateStr);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final notifier = Provider.of<CreditManagementNotifier>(context);
//     final customer = notifier.customers.firstWhere(
//       (element) => element['customer_id'] == widget.customerId,
//       orElse: () => {},
//     );

//     return PublicScaffold(
//       isLoading: isLoading,
//       title: 'customer_invoices'.tr,
//       body: Column(
//         children: [
//           Card(
//             elevation: 4,
//             margin: const EdgeInsets.all(8.0),
//             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//             child: Padding(
//               padding: const EdgeInsets.all(8.0),
//               child: Row(
//                 children: [
//                   Icon(Icons.account_circle, size: 60, color: AppColors.primaryDarkColor),
//                   const SizedBox(width: 16),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           customer['customer_name'] ?? "Customer Name",
//                           style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           'Mobile: ${customer['mobile_number'] ?? "N/A"}',
//                           style: const TextStyle(fontSize: 14, color: Colors.black54),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           Container(
//             padding: EdgeInsets.all(12),
//             margin: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
//             decoration: BoxDecoration(
//               color: Colors.grey[50],
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: Colors.grey),
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'filter_by_date'.tr,
//                   style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//                 ),
//                 SizedBox(height: 12),
//                 GestureDetector(
//                   onTap: () => _showDateRangePicker(context),
//                   child: Container(
//                     padding: EdgeInsets.all(12),
//                     decoration: BoxDecoration(
//                       border: Border.all(color: Colors.grey),
//                       borderRadius: BorderRadius.circular(4),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(Icons.calendar_today, size: 18),
//                         SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             notifier.fromDate != null && notifier.toDate != null
//                                 ? '${DateFormat('dd/MM/yyyy').format(notifier.fromDate!)} - ${DateFormat('dd/MM/yyyy').format(notifier.toDate!)}'
//                                 : 'select_date_range'.tr,
//                             style: TextStyle(fontSize: 14),
//                           ),
//                         ),
//                         if (notifier.fromDate != null && notifier.toDate != null)
//                           IconButton(
//                             icon: Icon(Icons.clear, size: 18, color: Colors.red),
//                             onPressed: () {
//                               notifier.clearDateFilters();
//                               _loadInvoices();
//                             },
//                           ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Container(
//             padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//             color: Colors.grey[100],
//             child: Row(
//               children: [
//                 Checkbox(
//                   value: _selectAll,
//                   onChanged: (bool? value) {
//                     setState(() {
//                       _selectAll = value ?? false;
//                       final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
//                       for (var invoice in notifier.customerInvoices) {
//                         final invoiceId = invoice['invoice_id'] as int?;
//                         if (invoiceId != null) {
//                           selectedInvoices[invoiceId] = _selectAll;
//                         }
//                       }
//                       _calculateTotal();
//                     });
//                   },
//                 ),
//                 Text('select_all'.tr, style: TextStyle(fontWeight: FontWeight.bold)),
//                 SizedBox(width: 8),
//                 Text(
// "(${selectedInvoices.values.where((isSelected) => isSelected).length}/${notifier.customerInvoices.length} ${'selected'.tr})",
//                   style: TextStyle(color: Colors.grey[600]),
//                 ),
//               ],
//             ),
//           ),
//           Expanded(
//             child: ListView.separated(
//               itemCount: notifier.customerInvoices.length,
//               separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.grey),
//               itemBuilder: (context, index) {
//                 final invoice = notifier.customerInvoices[index];
//                 final invoiceId = invoice['invoice_id'] as int?;
//                 if (invoiceId == null) return const SizedBox.shrink();

//                 // Date → invoice_date (already IST, parse with correct format)
//                 String invoiceDateStr = invoice['invoice_date']?.toString() ?? '';
//                 DateTime? parsedDate = _parseInvoiceDate(invoiceDateStr);
//                 final formattedDate = parsedDate != null
//                     ? DateFormat('yyyy-MM-dd').format(parsedDate)
//                     : 'N/A';

//                 // Time → created_at (UTC → IST)
//                 String isoDate = invoice['created_at']?.toString() ?? '';
//                 final parsedDateTime = isoDate.isNotEmpty
//                     ? DateTime.tryParse(
//                         isoDate.contains('Z') || isoDate.contains('+')
//                             ? isoDate
//                             : '${isoDate}Z',
//                       )
//                     : null;
//                 final formattedTime = parsedDateTime != null
//                     ? DateFormat('hh:mm a').format(parsedDateTime.toLocal())
//                     : 'N/A';

//                 return ListTile(
//                   onTap: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) => InvoiceDetailsScreen(invoiceId: invoiceId),
//                       ),
//                     );
//                   },
//                   title: Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Text(
//                         invoice['invoice_number'] ?? 'N/A',
//                         style: const TextStyle(fontWeight: FontWeight.bold),
//                       ),
//                       Text(
//                         '$formattedDate, $formattedTime',
//                         style: const TextStyle(color: Colors.teal),
//                       ),
//                     ],
//                   ),
//                   subtitle: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
// 'Payable'.tr + ': ₹${invoice['payable_amount'] ?? 0}',
//                         style: const TextStyle(color: Colors.black87),
//                       ),
//                       if (loginData?.employeeRole == 'Admin' && invoice['branch_name'] != null)
//                         Text(
//                          'Branch'.tr + ': ${invoice['branch_name'] ?? 'N/A'}',
//                           style: const TextStyle(color: Colors.grey),
//                         ),
//                     ],
//                   ),
//                   trailing: Checkbox(
//                     value: selectedInvoices[invoiceId] ?? false,
//                     onChanged: (isSelected) {
//                       setState(() {
//                         selectedInvoices[invoiceId] = isSelected ?? false;
//                         _calculateTotal();
//                         final currentNotifier = Provider.of<CreditManagementNotifier>(context, listen: false);
//                         final allSelected = currentNotifier.customerInvoices.every((invoice) {
//                           final id = invoice['invoice_id'] as int?;
//                           return id != null && (selectedInvoices[id] ?? false);
//                         });
//                         _selectAll = allSelected;
//                       });
//                     },
//                   ),
//                 );
//               },
//             ),
//           ),
//           Container(
//             padding: const EdgeInsets.all(16.0),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.grey.withOpacity(0.2),
//                   blurRadius: 8,
//                   offset: const Offset(0, -4),
//                 ),
//               ],
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                      Text(
//                      'Total Amount'.tr + ':',
//                       style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black54),
//                     ),
//                     Text(
//                       '₹${_calculateTotal().toStringAsFixed(2)}',
//                       style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 CommonButton(
//                   onPressed: () async {
//                     double totalAmount = _calculateTotal();
//                     if (totalAmount > 0) {
//                       Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (context) => CreditPaymentScreen(
//                             label: "",
//                             onPaymentComplete: (paymentMethod, double cashAmount, double upiAmount, double creditAmount) async {
//                               try {
//                                 setState(() => isLoading = true);
//                                 if (creditAmount >= totalAmount) {
//                                   ScaffoldMessenger.of(context).showSnackBar(
//                                     SnackBar(
//                                       content: Text(
// 'Credit amount must be less than the total amount.'.tr,                                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
//                                       ),
//                                       backgroundColor: Colors.redAccent,
//                                       duration: Duration(seconds: 2),
//                                     ),
//                                   );
//                                   return;
//                                 }
//                                 final notifier = Provider.of<CreditManagementNotifier>(context, listen: false);
//                                 final invoiceData = await notifier.payBalance(
//                                   invoiceIds: selectedInvoiceList.map((e) => e['invoice_id']).toList(),
//                                   customerId: widget.customerId,
//                                   paymentDetails: {
//                                     "mode": paymentMethod.toLowerCase(),
//                                     "upi": upiAmount,
//                                     "cash": cashAmount,
//                                     "credit": creditAmount,
//                                   },
//                                 );
//                                 if (invoiceData.isNotEmpty) {
//                                   String transactionId = '${invoiceData['paymentRefNo']}';
//                                   String date = '${invoiceData['payment_created_at']}';
//                                   String groupId = '${invoiceData['group_id']}';
//                                   Navigator.push(
//                                     context,
//                                     MaterialPageRoute(
//                                       builder: (context) => PaymentSuccessScreen2(
//                                         transactionId: transactionId,
//                                         amountPaid: totalAmount.toString(),
//                                         paymentDate: date,
//                                         onBackToHome: () {
//                                           Navigator.pop(context);
//                                           Navigator.pop(context);
//                                           Navigator.pop(context);
//                                         },
//                                         onViewDetails: () {
//                                           Navigator.push(
//                                             context,
//                                             MaterialPageRoute(
//                                               builder: (_) => PaymentDetailsScreen(
//                                                 groupId: int.parse(groupId.toString()),
//                                                 paymentRefNo: transactionId,
//                                               ),
//                                             ),
//                                           );
//                                         },
//                                       ),
//                                     ),
//                                   );
//                                 }
//                               } catch (e) {
//                                 ToastificationService.showToast(
// description: "Error processing payment".tr + ": ${e.toString()}",
//                                   type: ToastType.danger,
//                                 );
//                               } finally {
//                                 setState(() => isLoading = false);
//                               }
//                             },
//                             SelectCustomerButtonEnable: true,
//                             totalAmount: totalAmount,
//                             selectedInvoices: selectedInvoiceList,
//                             isCreditMode: true,
//                           ),
//                         ),
//                       );
//                     } else {
//                       ToastificationService.showToast(
//                         description: 'select_invoice_to_pay'.tr,
//                         type: ToastType.warning,
//                       );
//                     }
//                   },
//                   text: 'proceed_to_payment'.tr,
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class CreditPaymentScreen extends StatefulWidget {
//   final double totalAmount;
//   final List<Map<String, dynamic>> selectedInvoices;
//   final String label;
//   final bool isCreditMode;
//   final String buttonLabel;
//   final bool SelectCustomerButtonEnable;
//   final bool isSeperateCrditMode;
//   final Function(String paymentMethod, double cash, double upi, double credit) onPaymentComplete;

//    CreditPaymentScreen({
//     this.isCreditMode = true,
//     this.isSeperateCrditMode = false,
//     required this.label,
//     required this.onPaymentComplete,
//     required this.SelectCustomerButtonEnable,
//     this.buttonLabel = 'Complete Payment',
//     required this.totalAmount,
//     required this.selectedInvoices,
//     super.key,
//   });

//   @override
//   State<CreditPaymentScreen> createState() => _CreditPaymentScreenState();
// }

// class _CreditPaymentScreenState extends State<CreditPaymentScreen> {
//   bool isLoading = false;

//   @override
//   Widget build(BuildContext context) {
//     return PublicScaffold(
// title: "Total Pay".tr + " : ₹${widget.totalAmount.toStringAsFixed(2)}",
//       isOfflineScreen: false,
//       isLoading: isLoading,
//       body: CommonPaymentScreen(
//         SelectCustomerButtonEnable: widget.SelectCustomerButtonEnable,
//         label: widget.label ?? '',
//         billAmount: widget.totalAmount,
//         onPaymentComplete: (paymentMethod, cash, upi, credit) async {
//           setState(() => isLoading = true);
//           await widget.onPaymentComplete(paymentMethod, cash, upi, credit);
//           if (mounted) setState(() => isLoading = false);
//         },
//         isCreditMode: widget.isCreditMode,
//         buttonLabel: widget.buttonLabel,
//         customerValidation: false,
//         isSeperateCrditMode: widget.isSeperateCrditMode,
//       ),
//     );
//   }
// }