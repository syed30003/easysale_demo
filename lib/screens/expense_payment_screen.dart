
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:pos/config/language_provider.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pos/config/AppColors.dart';
import 'package:provider/provider.dart';

import '../DataStruncture/LoginData.dart';
import '../Providers/AuthProvider.dart';
import '../Services/apiService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import '../config/Approutes.dart';
import '../config/apiConfig.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'branchesScreen.dart';

class PaymentReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> paymentData = [];
  List<Map<String, dynamic>> vendorList = [];
  DateTime _selectedDate = DateTime.now();
  String? _selectedBranchId;
  String? _selectedVendorId;
  String _selectedType = 'expense';
  bool _isLoading = false;
  List<Map<String, dynamic>> _paymentMethods = [];
  List<Map<String, dynamic>> _branches = [];
  DateTime? _fromDate = null;
  DateTime? _toDate = null;

  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  void setDateRange(DateTime from, DateTime to) {
    _fromDate = from;
    _toDate = to;
    notifyListeners();
    fetchPaymentReport();
  }

  List<Map<String, dynamic>> get branches => _branches;
  DateTime get selectedDate => _selectedDate;
  String? get selectedBranchId => _selectedBranchId;
  String? get selectedVendorId => _selectedVendorId;
  String get selectedType => _selectedType;
  bool get isLoading => _isLoading;
  List<Map<String, dynamic>> get paymentMethods => _paymentMethods;

  set selectedDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
    _fetchPaymentReportIfReady();
  }

  set selectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    _fetchPaymentReportIfReady();
  }

  set selectedVendorId(String? vendorId) {
    _selectedVendorId = vendorId;
    notifyListeners();
    _fetchPaymentReportIfReady();
  }

  set selectedType(String type) {
    if (_selectedType != type) {
      _selectedType = type;
      if (type == 'stock') {
        _selectedVendorId = '';
      } else {
        _selectedVendorId = null;
      }
      notifyListeners();
      _fetchPaymentReportIfReady();
    }
  }

  Future<void> loadPaymentMethods() async {
    try {
      final response =
          await _apiService.get(endpoint: ApiBath.PaymentMethodList);
      final List<dynamic>? responseData = response['data'] as List?;
      if (responseData != null) {
        _paymentMethods = responseData.cast<Map<String, dynamic>>();
        notifyListeners();
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading payment methods: ${e.toString()}',
        type: ToastType.danger,
      );
    }
  }

  Future<void> loadBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      final List<dynamic>? responseData = response['data'] as List?;
      if (responseData != null) {
        _branches = responseData.cast<Map<String, dynamic>>();
        notifyListeners();
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading branches: ${e.toString()}',
        type: ToastType.danger,
      );
    }
  }

  Future<void> listVendors() async {
    try {
      _isLoading = true;
      notifyListeners();
      final response = await _apiService.get(endpoint: ApiBath.listVendors);
      vendorList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error fetching vendors: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) print('Error: $e\n$stackTrace');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String getBranchName(dynamic branchId) {
    final branchIdStr = branchId.toString();
    final branch = _branches.firstWhere(
      (b) => b['branch_id'].toString() == branchIdStr,
      orElse: () => {'branch_name': 'Unknown Branch'},
    );
    return branch['branch_name'] as String;
  }

  Future<bool> deleteExpense(String expenseId) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) throw Exception("User information not available.");
      final response = await _apiService.post(
        endpoint: ApiBath.deleteExpenses,
        data: {"expense_id": expenseId, "user_id": loginData.userId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
description: 'Expense deleted successfully'.tr,
            type: ToastType.success);
        await fetchPaymentReport(); // Refresh the list after deletion
        return true;
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to delete expense.',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
          description: 'Error deleting expense: ${e.toString()}',
          type: ToastType.danger);
    }
    return false;
  }

  Future<bool> deleteStockPurchases(String stockPurchaseId) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) throw Exception("User information not available.");

      final response = await _apiService.post(
        endpoint:
            ApiBath.deleteStockPurchases, // Make sure this endpoint is correct
        data: {
          "stockPurchaseGroupId": stockPurchaseId,
          "user_id": loginData.userId,
        },
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Stock purchase deleted successfully'.tr,
          type: ToastType.success,
        );
        await fetchPaymentReport(); // Refresh the list after deletion (replace with your function)
        return true;
      } else {
        ToastificationService.showToast(
          description:
              response['message'] ?? 'Failed to delete stock purchase.',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error deleting stock purchase: ${e.toString()}',
        type: ToastType.danger,
      );
    }
    return false;
  }
  Future<Map<String, dynamic>> createPayment({
    required String payingKey,
    required double paidAmount,
    required String paymentMethod,
    required String remarks,
    dynamic stock_purchase_id,
    dynamic expense_id,
    String? branchId,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      final response = await _apiService.post(
        endpoint: ApiBath.CreatePayment,
        data: {
          'branch_id': branchId ?? _selectedBranchId,
          'paying_key':
              _selectedType == 'stock' ? stock_purchase_id : expense_id,
          'paid_amount': paidAmount,
          'payment_method': paymentMethod,
          'user_id': await _getUserId(),
          'remarks': remarks,
          'payfor': _selectedType == 'stock'
              ? 'stock_purchase'
              : _selectedType == 'expense'
                  ? 'expenses'
                  : 'general_purchase',
        },
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: response['message'] ?? 'Payment created successfully'.tr,
          type: ToastType.success,
        );
        await fetchPaymentReport();
        return {'success': true, 'data': response['data']};
      } else {
        throw Exception(response['message'] ?? 'Failed to create payment');
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error creating payment: ${e.toString()}',
        type: ToastType.danger,
      );
      return {'success': false, 'error': e.toString()};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> _getUserId() async {
    final user = await SessionStorageService.getUserInfo();
    return user?.toString() ?? '';
  }

  void _fetchPaymentReportIfReady() {
    if (_selectedBranchId != null) {
      fetchPaymentReport();
    }
  }

  Future<void> fetchPaymentReport() async {
    if (_selectedBranchId == null) return;
    try {
      _isLoading = true;
      notifyListeners();

      final LoginData = await SessionStorageService.getUserInfo();

      final String endpoint =
          _selectedType == 'expense' || _selectedType == 'purchase'
              ? ApiBath.PendingExpenseAndPurchaseList
              : ApiBath.PendingStockPurchaseList;

      final Map<String, dynamic> queryParameters = {
        'branch_id': LoginData?.employeeRole == 'Manager'
            ? LoginData?.branchId
            : _selectedBranchId,
        if (fromDate != null && toDate != null) ...{
          'from_date': DateFormat('yyyy-MM-dd').format(fromDate!),
          'to_date': DateFormat('yyyy-MM-dd').format(toDate!),
        },
        if (_selectedType == 'stock' &&
            _selectedVendorId != null &&
            _selectedVendorId!.isNotEmpty)
          'vendor_id': _selectedVendorId,
      };

      if (_selectedType == 'purchase') {
        queryParameters['expense_type'] = 'purchase';
      }

      final response = await _apiService.get(
        endpoint: endpoint,
        queryParameters: queryParameters,
      );
      final List<dynamic>? responseData = response['data'] as List?;
      if (responseData != null && responseData.isNotEmpty) {
        if (_selectedType == 'stock') {
          paymentData = responseData.map((item) {
            final List<Map<String, dynamic>> items =
                (item['purchased_items'] as List?)
                        ?.map((i) => i as Map<String, dynamic>)
                        .toList() ??
                    [];
            final List<String> itemNameList =
                items.map((i) => i['item_name'] as String).toList();
            final String firstItemName =
                itemNameList.isNotEmpty ? itemNameList[0] : 'N/A';
            final int additionalItemsCount = itemNameList.length - 1;

            return {
              'expenses_name': item['vendor_company_name'],
              'date': item['date'],
              'expense_for_the_day':
                  '$firstItemName +$additionalItemsCount items',
              'all_items': itemNameList,
              'purchasedItems': item['purchased_items'],
              'total_amount': item['total_balance_amount'],
              'total_paid_amount': item['total_paid_amount'],
              'total_balance_amount': item['total_balance_amount'],
              'remarks': 'Stock purchase from vendor: ${item['vendor_name']}',
              'stock_purchase_id': item['stock_purchase_id'],
              'expense_id': item['stock_purchase_id'],
              'category_name': item['category_name'],
              'branch_name': item['branch_name'],
              // 'branch_name': getBranchName(item['branch_id']),
              'branch_id':
                  item['branch_id'].toString(), // Add branch_id explicitly
              'vendor_id': item['vendor_id'],
            };
          }).toList();
        } else {
          paymentData = responseData.cast<Map<String, dynamic>>().map((item) {
            return {
              ...item,
              'branch_name': item['branch_name'],
            };
          }).toList();
        }
      } else {
        paymentData = [];
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading payment report: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e\nStackTrace: $stackTrace');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

class PaymentSummaryReportScreen extends StatefulWidget {
  const PaymentSummaryReportScreen({super.key});
  @override
  _PaymentSummaryReportScreenState createState() =>
      _PaymentSummaryReportScreenState();
}

class _PaymentSummaryReportScreenState
    extends State<PaymentSummaryReportScreen> {
  UserModel? loginData;
  String _searchQuery = '';

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    loginData = await SessionStorageService.getUserInfo();
    final notifier = Provider.of<PaymentReportNotifier>(context, listen: false);
    setState(() {
      notifier._fromDate = null;
      notifier._toDate = null;
    });

    if (loginData?.employeeRole == "Admin") {
      notifier.selectedBranchId = "";
    } else {
      final branchId = loginData?.branchId.toString();
      if (branchId != null) {
        notifier.selectedBranchId = branchId;
      }
    }

    await notifier.loadBranches();
    await notifier.listVendors();
    await Provider.of<BranchNotifier>(context, listen: false).loadBranches();
    await notifier.loadPaymentMethods();
    if (notifier.selectedBranchId != null) {
      await notifier.fetchPaymentReport();
    }
    if (notifier.selectedType == 'stock') {
      notifier.selectedVendorId = '';
    }
    setState(() {});
  }

  List<Map<String, dynamic>> _getFilteredPayments(
      PaymentReportNotifier notifier) {
    if (_searchQuery.isEmpty &&
        (notifier.selectedVendorId == null ||
            notifier.selectedVendorId!.isEmpty)) {
      return notifier.paymentData;
    }
    return notifier.paymentData.where((payment) {
      final query = _searchQuery.toLowerCase();
      if (notifier.selectedType == 'stock') {
        final vendorName =
            (payment['expenses_name'] ?? '').toString().toLowerCase();
        final matchesVendorName = vendorName.contains(query);
        final matchesVendorId = notifier.selectedVendorId == null ||
            notifier.selectedVendorId!.isEmpty ||
            payment['vendor_id']?.toString() == notifier.selectedVendorId;
        return matchesVendorName && matchesVendorId;
      } else {
        final itemName =
            (payment['expenses_name'] ?? '').toString().toLowerCase();
        final category = (payment['category'] ?? '').toString().toLowerCase();
        return itemName.contains(query) || category.contains(query);
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<PaymentReportNotifier>(context);
    final isLargeScreen = MediaQuery.of(context).size.width > 600;

    final filteredPayments = _getFilteredPayments(notifier);

    return PublicScaffold(
      title: 'Payment'.tr,
      body: Column(
        children: [
          // Tab Buttons
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: isLargeScreen ? MainAxisSize.max : MainAxisSize.min,
              children: [
                SizedBox(
                  width: 140,
                  height: 45,
                  child:
_buildTabButton(context, 'Expenses'.tr, 'expense', notifier),
                ),
                // SizedBox(
                //   width: 190,
                //   height: 45,
                //   child: _buildTabButton(context, 'General Purchases', 'purchase', notifier),
                // ),
                SizedBox(
                  width: 190,
                  height: 45,
                  child: _buildTabButton(
context, 'Stock Purchases'.tr, 'stock', notifier),                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Filters
          FilterContainer(
            autoSelectedDate: false,
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: loginData?.employeeRole == 'Admin',
            isAllBranch: loginData?.employeeRole == 'Admin',
            selectedDate: notifier.selectedDate,
            selectedBranch: notifier.selectedBranchId,
            loginData: loginData,
            onDateSelected: (DateTime selectedDate) {
              notifier.selectedDate = selectedDate;
            },
            onBranchSelected: (String? selectedBranchId) {
              notifier.selectedBranchId = selectedBranchId;
            },
            onDateRangeSelected: (DateTimeRange? pickedRange) {
              if (pickedRange != null) {
                notifier.setDateRange(pickedRange.start, pickedRange.end);
              }
            },
            onStartTimeSelected: (_) {},
            onEndTimeSelected: (_) {},
          ),
          if (notifier.selectedType == 'stock')
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 1.0, vertical: 8.0),
              child: CustomDropdown(
                labelText: 'Select Vendor'.tr,
                value: notifier.selectedVendorId,
                items: [
{'id': '', 'name': 'All Vendors'.tr},
                  ...notifier.vendorList.map<Map<String, String>>((vendor) {
                    return {
                      'id': vendor['vendor_id'].toString(),
                      'name':
                          vendor['vendor_name']?.toString() ?? 'Unknown Vendor'
                    };
                  }).toList(),
                ],
                onChanged: (value) {
                  notifier.selectedVendorId = value;
                  _searchController.clear();
                  _searchQuery = '';
                  setState(() {}); // Keep for now as it affects local state
                },
                searchableDropdown: false,
              ),
            ),
          const SizedBox(height: 10),
          if (notifier.selectedType != 'stock')
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.0),
              child: SearchField(
                controller: _searchController,
                hintText: 'Search category wise'.tr,
                onChanged: (value) => setState(() => _searchQuery = value),
                onClear: () => setState(() {
                  _searchQuery = '';
                  _searchController.clear();
                }),
                // backgroundColor: Colors.white,
                // borderColor: AppColors.d,
                borderRadius: 13.0,
                backgroundColor: Colors.white,
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.primaryDarkColor),
                borderColor: AppColors.darkGray,
              ),
            ),
          // Content
          Expanded(
            child: Consumer<PaymentReportNotifier>(
              builder: (context, notifier, _) {
                if (notifier.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (filteredPayments.isEmpty) {
                  return NoDataFoundScreen(
                    title: 'no_pending_payments'.tr,
                    message: 'no_pending_payments_msg'.tr,
                  );
                }
                return ListView.builder(
                  itemCount: filteredPayments.length,
                  itemBuilder: (context, index) {
                    final payment = filteredPayments[index];
                    final bool isAllBranch =
                        loginData?.employeeRole == 'Admin' &&
                            (notifier.selectedBranchId == '' ||
                                notifier.selectedBranchId == null);
                    return _PaymentCard(
                      payment: payment,
                      notifier: notifier,
                      isAllBranch: isAllBranch,
                      onDelete: () =>
                          _showDeleteConfirmation(context, payment, notifier),
                      onPay: (balance) => _showPaymentDialog(
                          context, payment, balance, notifier),
                      onShowItems: (items) =>
                          _showAllItemsDialog(context, items),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemSummary(BuildContext context, Map<String, dynamic> payment) {
    final items = payment['purchasedItems'];
    if (items == null || items.isEmpty) return const SizedBox();

    final firstItem = payment['expense_for_the_day']?.split(' +')[0] ?? 'N/A';
    final extraCount = payment['expense_for_the_day']?.split(' +').length == 2
        ? payment['expense_for_the_day'].split(' +')[1]
        : '';

    if (items.length > 1) {
      return GestureDetector(
        onTap: () {
          _showAllItemsDialog(context, items);
        },
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 13, color: AppColors.darkGray),
            children: [
              TextSpan(
                text: firstItem,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (extraCount.isNotEmpty)
                TextSpan(
                  text: ' +$extraCount',
                  style: const TextStyle(color: AppColors.primaryDarkColor),
                ),
            ],
          ),
        ),
      );
    }

    return Text(
      firstItem.toString().toUpperCase(),
      style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkGray),
      textAlign: TextAlign.end,
    );
  }

  void _showDeleteConfirmation(BuildContext context,
      Map<String, dynamic> payment, PaymentReportNotifier notifier) {
    showDialog(
      context: context,
      builder: (context) {
        return CustomConfirmationDialog(
          title: 'Confirm Deletion'.tr,
          content: 'Are you sure you want to delete this record?'.tr,
          confirmText: 'Delete'.tr,
cancelText: 'Cancel'.tr,
          onConfirm: () async {
            bool success = false;
            setState(() {
              notifier._isLoading = true;
            });
            if (notifier.selectedType == 'expense' ||
                notifier.selectedType == 'purchase') {
              success =
                  await notifier.deleteExpense('${payment['expense_id']}');
            } else {
              success = await notifier
                  .deleteStockPurchases('${payment['stock_purchase_id']}');
            }
            setState(() {
              notifier._isLoading = false;
            });
          },
        );
      },
    );
  }

  void _showAllItemsDialog(BuildContext context, List<dynamic> items) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: double.maxFinite,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  const Icon(Icons.shopping_cart_outlined,
                      color: AppColors.primaryDarkColor, size: 28),
                  const SizedBox(width: 10),
                  Text(
                    'purchased_items'.tr,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(thickness: 1),

              // Items List
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, thickness: 0.5),
                  itemBuilder: (context, index) {
                    final entry = items[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 8),
                      decoration: BoxDecoration(
                        color: index % 2 == 0
                            ? Colors.blue.shade50.withOpacity(0.2)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.fastfood,
                              color: AppColors.accentColor),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry['item_name'],
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.primaryDarkColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "x${entry['purchased_stock']}",
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDarkColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              // Close Button
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDarkColor,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 3,
                  ),
                  icon: const Icon(Icons.close, size: 18, color: Colors.white),
                  label: Text(
                    'close'.tr,
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  void _showPaymentDialog(BuildContext context, Map<String, dynamic> payment,
      double balanceAmount, PaymentReportNotifier notifier) {
    final TextEditingController amountController =
        TextEditingController(text: balanceAmount.toStringAsFixed(2));
    final TextEditingController remarksController = TextEditingController();
    String selectedPaymentMethod = notifier.paymentMethods.isNotEmpty
        ? notifier.paymentMethods.first['value']
        : 'cash';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          titlePadding: EdgeInsets.zero,
          title: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 0, 16),
            decoration: BoxDecoration(
              color: AppColors.primaryDarkColor,
            ),
            child:  Text(
              'Make Payment'.tr,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:  InputDecoration(
labelText: 'Amount'.tr,
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty)
                      return 'Please enter amount'.tr;
                    final amount = double.tryParse(value);
                    if (amount == null) return 'Invalid amount'.tr;                    if (amount > balanceAmount)
return 'Amount cannot exceed balance'.tr;                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedPaymentMethod,
                  decoration:  InputDecoration(
                    labelText: 'Payment Method'.tr,
                    border: OutlineInputBorder(),
                  ),
                  items: notifier.paymentMethods.map((method) {
                    return DropdownMenuItem<String>(
                      value: method['value'],
                      child: Text(method['name']),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      selectedPaymentMethod = value;
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: remarksController,
                  decoration:  InputDecoration(
                    labelText: 'Remarks (Optional)'.tr,
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child:  Text(
                'Cancel'.tr,
                style: TextStyle(
                    color: Colors.black87, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text) ?? 0;

                if (amount <= 0 || amount > balanceAmount) {
                  ToastificationService.showToast(
                    description: 'Please enter a valid amount'.tr,
                    type: ToastType.danger,
                  );
                  return;
                }

                final branchIdToUse = (notifier.selectedBranchId == '' ||
                        notifier.selectedBranchId == null)
                    ? payment['branch_id'].toString()
                    : notifier.selectedBranchId;

                final result = await notifier.createPayment(
                  payingKey: payment['expense_id']?.toString() ??
                      payment['stock_purchase_id'].toString(),
                  expense_id: payment['expense_id']?.toString(),
                  stock_purchase_id: payment['stock_purchase_id']?.toString(),
                  paidAmount: amount,
                  paymentMethod: selectedPaymentMethod,
                  remarks: remarksController.text,
                  branchId: branchIdToUse,
                );

                if (result['success'] == true) {
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDarkColor,
              ),
              child:  Text(
                'Confirm Payment'.tr,
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTabButton(BuildContext context, String text, String type,
      PaymentReportNotifier notifier) {
    final bool isSelected = notifier.selectedType == type;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: ElevatedButton(
        onPressed: () {
          notifier.selectedType = type;
          notifier.fetchPaymentReport();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected
              ? AppColors.secondaryDarkColor
              : AppColors.primarylight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? AppColors.primarylight : Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final Map<String, dynamic> payment;
  final PaymentReportNotifier notifier;
  final bool isAllBranch;
  final VoidCallback onDelete;
  final Function(double) onPay;
  final Function(List<dynamic>) onShowItems;

  const _PaymentCard({
    required this.payment,
    required this.notifier,
    required this.isAllBranch,
    required this.onDelete,
    required this.onPay,
    required this.onShowItems,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    final double totalPaidAmount =
        double.tryParse(payment['total_paid_amount']?.toString() ?? '0') ?? 0.0;
    final double totalBalanceAmount =
        double.tryParse(payment['total_balance_amount']?.toString() ?? '0') ??
            0.0;

    final textStyleTitle = TextStyle(
      fontSize: isTablet ? 18 : 14,
      fontWeight: FontWeight.bold,
      color: AppColors.primaryDarkColor,
    );

    final textStyleLabel = TextStyle(
      fontSize: isTablet ? 16 : 13,
      fontWeight: FontWeight.bold,
      color: AppColors.darkGray,
    );

    final textStyleInfo = TextStyle(
      fontSize: isTablet ? 14 : 12,
      color: AppColors.darkGray,
    );

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      color: Colors.white,
      child: Container(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(10),
            bottomRight: Radius.circular(10),
          ),
          border: Border(
              left: BorderSide(color: AppColors.primaryDarkColor, width: 4)),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    (payment['expenses_name'] ?? 'N/A')
                        .toString()
                        .toUpperCase(),
                    style: textStyleTitle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  (payment['date'] ?? 'N/A').toString(),
                  style: textStyleTitle.copyWith(
                      fontSize: isTablet ? 16 : 13, color: AppColors.darkGray),
                  textAlign: TextAlign.end,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (notifier.selectedType == 'stock')
              _buildItemSummary(context, payment['purchasedItems']),
            if (isAllBranch)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Branch'.tr + ': ${payment['branch_name']}',

                    style: textStyleInfo),
              ),
            if (notifier.selectedType != 'stock')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Category'.tr + ': ${payment['category_name']}',
                    style: textStyleInfo),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Paid'.tr + ': ₹${totalPaidAmount.toStringAsFixed(2)}',
                          style: textStyleLabel.copyWith(
                              color: AppColors.successColor)),
                      Text('Balance'.tr + ': ₹${totalBalanceAmount.toStringAsFixed(2)}',
                          style: textStyleLabel.copyWith(
                              color: AppColors.dangerColor)),
                    ],
                  ),
                ),
                if (totalPaidAmount == 0.0)
                  IconButton(
                      icon: const Icon(Icons.delete,
                          color: AppColors.dangerColor),
                      onPressed: onDelete),
                if (totalBalanceAmount > 0.0)
                  SizedBox(
                    width: isTablet ? 160 : 120,
                    child: ElevatedButton(
                      onPressed: () => onPay(totalBalanceAmount),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.successColor,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
child: Text('Pay'.tr + ' ₹${totalBalanceAmount.toStringAsFixed(0)}',
                        style: TextStyle(
                            fontSize: isTablet ? 15 : 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemSummary(BuildContext context, List<dynamic>? items) {
    if (items == null || items.isEmpty) return const SizedBox.shrink();

    final firstItemName = items.first['item_name'] ?? 'N/A';
    final additionalItemsCount = items.length - 1;

    return GestureDetector(
      onTap: () => onShowItems(items),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          additionalItemsCount > 0
              ? '$firstItemName +$additionalItemsCount more'
              : firstItemName,
          style: const TextStyle(
              fontSize: 13,
              color: AppColors.primaryDarkColor,
              fontWeight: FontWeight.w500),
          textAlign: TextAlign.end,
        ),
      ),
    );
  }
}

