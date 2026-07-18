
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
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
import '../widgets/FilterWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/scannerWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'branchesScreen.dart';
import 'package:pos/config/language_provider.dart';

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:intl/intl.dart';
import 'package:pos/widgets/buttonsWidget.dart';
import '../../DataStruncture/LoginData.dart';
import '../../Services/apiService.dart';
import '../../Services/storageService.dart';
import '../../config/apiConfig.dart';
import '../../widgets/FilterWidget.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:pos/screens/ThermalPrinterconfigurationScreen.dart';
//import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';

import 'companyinfo.dart';

class ReportsNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> CashierList = [];
  List<Map<String, dynamic>> salesSummaryByCashier = [];
  List<Map<String, dynamic>> branchList = [];
  List<Map<String, dynamic>> salesSummaryByBranches = [];
  List<Map<String, dynamic>> itemList = [];
  List<Map<String, dynamic>> salesSummaryByItems = [];
  List<Map<String, dynamic>> categoryList = [];
  List<Map<String, dynamic>> salesSummaryByCategory = [];
  List<Map<String, dynamic>> customerList = [];
  Future<void> loadCashiers({String? branch_id}) async {
    try {
      final response = await _apiService
          .get(endpoint: ApiBath.get_cashier_list, queryParameters: {
        if (branch_id != null && branch_id.isNotEmpty) "branch_id": branch_id
      });
      CashierList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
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

  Future<void> loadCustomerList(
      {dynamic branch_id,
      dynamic cashier_id,
      dynamic item_id,
      dynamic category_id}) async {
    try {
      final response = await _apiService
          .get(endpoint: ApiBath.get_customer_list, queryParameters: {
        "branch_id": branch_id,
        "cashier_id": cashier_id,
        "category_id": category_id,
        "item_id": item_id,
      });
      customerList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadSalesSummaryForCashier({
    String? cashier_user_id,
    String? fromDate,
    String? toDate,
    String? fromTime,
    String? toTime,
  }) async {
    try {
      // Build query parameters
      final Map<String, dynamic> queryParams = {
        "cashier_user_id": cashier_user_id,
        'from_date': fromDate,
        'to_date': toDate,
        'from_time': fromTime,
        'to_time': toTime,
      };

      // Make API call with query parameters
      final response = await _apiService.get(
        endpoint: ApiBath.get_sales_report_by_cashier,
        queryParameters: queryParams,
      );

      // Parse the response data
      salesSummaryByCashier =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading sales summary: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.get_branch_list);
      branchList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadSalesSummaryForBranches({
    String? branch_id,
    String? cashier_user_id,
    String? category_id,
    String? customer_id,
    String? item_id,
    String? fromDate,
    String? toDate,
    String? fromTime,
    String? toTime,
  }) async {
    try {
      // Build query parameters
      final Map<String, dynamic> queryParams = {
        "branch_id": branch_id,
        "cashier_user_id": cashier_user_id,
        "category_id": category_id,
        "customer_id": customer_id,
        "item_id": item_id,
        'from_date': fromDate,
        'to_date': toDate,
        'from_time': fromTime,
        'to_time': toTime,
      };

      // Make API call with query parameters
      final response = await _apiService.get(
        endpoint: ApiBath.get_sales_report_by_branchs,
        queryParameters: queryParams,
      );

      // Parse the response data
      salesSummaryByBranches =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading sales summary: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadItemList(
      {String? branch_id,
      String? cashier_id,
      String? item_id,
      String? category_id}) async {
    try {
      final response = await _apiService.get(
          endpoint: ApiBath.get_item_list,
          queryParameters: {
            "branch_id": branch_id,
            "cashier_id": cashier_id,
            "category_id": category_id
          });
      itemList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadItems(
      {String? branch_id,
      String? cashier_id,
      String? item_id,
      String? category_id}) async {
    try {
      final response = await _apiService.get(
          endpoint: ApiBath.get_item_list,
          queryParameters: {
            "branch_id": branch_id,
            "cashier_id": cashier_id,
            "category_id": category_id
          });
      itemList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadSalesSummaryForItems({
    String? item_id,
    String? fromDate,
    String? toDate,
    String? fromTime,
    String? toTime,
  }) async {
    try {
      // Build query parameters
      final Map<String, dynamic> queryParams = {
        "item_id": item_id,
        'from_date': fromDate,
        'to_date': toDate,
        'from_time': fromTime,
        'to_time': toTime,
      };

      // Make API call with query parameters
      final response = await _apiService.get(
        endpoint: ApiBath.get_sales_report_by_item,
        queryParameters: queryParams,
      );

      // Parse the response data
      salesSummaryByItems =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading sales summary: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadCategories(
      {String? branch_id, String? cashier_id, String? item_id}) async {
    try {
      final response = await _apiService
          .get(endpoint: ApiBath.get_category_list, queryParameters: {
        "branch_id": branch_id,
        "cashier_id": cashier_id,
      });
      categoryList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadSalesSummaryForCategory({
    String? category_id,
    String? fromDate,
    String? toDate,
    String? fromTime,
    String? toTime,
  }) async {
    try {
      // Build query parameters
      final Map<String, dynamic> queryParams = {
        "category_id": category_id,
        'from_date': fromDate,
        'to_date': toDate,
        'from_time': fromTime,
        'to_time': toTime,
      };

      // Make API call with query parameters
      final response = await _apiService.get(
        endpoint: ApiBath.get_sales_report_by_category,
        queryParameters: queryParams,
      );

      // Parse the response data
      salesSummaryByCategory =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading sales summary: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }
}

class StockTransferHistoryNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _historyList = [];
  List<Map<String, dynamic>> _cashierList = [];
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String? _selectedBranchId;

  DateTime get fromDate => _fromDate;
  DateTime get toDate => _toDate;
  String? get selectedBranchId => _selectedBranchId;
  List<Map<String, dynamic>> get historyList => _historyList;
  List<Map<String, dynamic>> get cashierList => _cashierList;

  void setDateRange(DateTime from, DateTime to) {
    _fromDate = from;
    _toDate = to;
    notifyListeners();
    _fetchHistoryIfReady();
  }

  void setSelectedBranchId(String? branchId) {
    if (_selectedBranchId != branchId) {
      _selectedBranchId = branchId;
      notifyListeners();
      _fetchHistoryIfReady();
    }
  }

  void _fetchHistoryIfReady() {
    if (_selectedBranchId != null) {
      loadStockTransferHistory();
    }
  }

  Future<void> loadStockTransferHistory() async {
    if (_selectedBranchId == null) return;
    _historyList = [];
    notifyListeners();

    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getStockTransferHistory,
        queryParameters: {
          'branch_id': _selectedBranchId,
          'from_date': DateFormat('yyyy-MM-dd').format(_fromDate),
          'to_date': DateFormat('yyyy-MM-dd').format(_toDate),
        },
      );
      _historyList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading history: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    } finally {
      notifyListeners();
    }
  }
}

class StockTransferTile extends StatelessWidget {
  final Map<String, dynamic> transfer;
  final String destinationBranchName;

  const StockTransferTile({
    Key? key,
    required this.transfer,
    required this.destinationBranchName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        childrenPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        title: Text(
          "📦 ${transfer['item_name'] ?? 'N/A'}",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.black,
          ),
        ),
        subtitle: Text(
          "🔢 Transferred Qty: ${transfer['transferred_quantity']?.toString() ?? '0'}",
          style: const TextStyle(
            fontSize: 14,
            color:
                Color(0xFF2E8B57), // or AppColors.primaryDarkColor if defined
            fontWeight: FontWeight.w500,
          ),
        ),
        children: [
          const Divider(thickness: 1),
          _buildDetailRow("🕒 Transfer At", transfer['created_at_ist']),
          _buildDetailRow("🏪 Source Branch", transfer['source_branch_name']),
          _buildDetailRow("📍 Destination", destinationBranchName),
          _buildDetailRow("📦 Quantity", transfer['transferred_quantity']),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Flexible(
            child: Text(
              value?.toString() ?? 'N/A',
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class StockTransferReportScreen extends StatefulWidget {
  const StockTransferReportScreen({super.key});

  @override
  State<StockTransferReportScreen> createState() =>
      _StockTransferReportScreenState();
}

class _StockTransferReportScreenState extends State<StockTransferReportScreen> {
  UserModel? loginData;
  bool isLoading = true;
  String? selectedStaffId;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  List<Map<String, dynamic>> filteredList = [];
  @override
  void initState() {
    super.initState();
    loadUserData();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> loadUserData() async {
    loginData = await SessionStorageService.getUserInfo();
    final notifier =
        Provider.of<StockTransferHistoryNotifier>(context, listen: false);
    final branchNotifier = Provider.of<BranchNotifier>(context, listen: false);
    notifier.setDateRange(DateTime.now(), DateTime.now());

    await branchNotifier.loadBranches();

    if (loginData?.employeeRole == "Admin") {
      notifier.setSelectedBranchId("");
    } else {
      final branchId = loginData?.branchId.toString();
      if (branchId != null) {
        notifier.setSelectedBranchId(branchId);
      }
    }
    await notifier.loadStockTransferHistory();
    setState(() {
      filteredList = sortTransfersByDateDescending(notifier.historyList);
    });
    setState(() {
      isLoading = false;
    });
  }

  List<Map<String, dynamic>> sortTransfersByDateDescending(
      List<Map<String, dynamic>> transfers) {
    final sortedList = List<Map<String, dynamic>>.from(transfers);
    sortedList.sort((a, b) {
      DateTime dateA =
          DateTime.tryParse(a['created_at_ist'] ?? '') ?? DateTime(2000);
      DateTime dateB =
          DateTime.tryParse(b['created_at_ist'] ?? '') ?? DateTime(2100);
      return dateB.compareTo(dateA);
    });
    return sortedList;
  }

  @override
  Widget build(BuildContext context) {
    final branchNotifier = Provider.of<BranchNotifier>(context);
    final notifier = Provider.of<StockTransferHistoryNotifier>(context);
    final columnNames = [
      'Transfer At',
      'Item Name',
      'Source',
      'Destination',
      'Quantity'
    ];

    if (isLoading) {
      return PublicScaffold(
title: 'Stock Transfer History'.tr,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // final sortedList = sortTransfersByDateDescending(notifier.historyList);

    // // Filter the sortedList based on search query for item_name, category_name, or SKU
    // final filteredList = sortedList.where((transfer) {
    //   if (_searchQuery.isEmpty) {
    //     print("Search query is empty, returning all transfer data");
    //     return true;
    //   }
    //   final isNumericQuery = RegExp(r'^\d+$').hasMatch(_searchQuery);
    //   if (isNumericQuery) {
    //     final sku = (transfer['sku'] ?? '').toString().trim();
    //     print('Comparing SKU: "$sku" with Query: "$_searchQuery"');
    //     return sku == _searchQuery;
    //   } else {
    //     final itemName = (transfer['item_name'] ?? '').toString().toLowerCase().trim();
    //     final categoryName = (transfer['category_name'] ?? '').toString().toLowerCase().trim();
    //     final queryLower = _searchQuery.toLowerCase().trim();
    //     print('Non-numeric query: "$queryLower", Item Name: "$itemName", Category: "$categoryName"');
    //     return itemName.contains(queryLower) || categoryName.contains(queryLower);
    //   }
    // }).toList();

    final rowValues = filteredList.map((transfer) {
      final destinationBranch = branchNotifier.branches.firstWhere(
        (branch) =>
            branch['branch_id'].toString() ==
            transfer['destination_branch_id'].toString(),
        orElse: () => {'branch_name': 'Unknown'},
      )['branch_name'];

      return [
        transfer['created_at_ist'] ?? 'N/A',
        transfer['item_name'] ?? 'N/A',
        transfer['source_branch_name'] ?? 'N/A',
        destinationBranch ?? 'N/A',
        transfer['transferred_quantity']?.toString() ?? 'N/A',
      ];
    }).toList();

    final isAdmin = loginData?.employeeRole == 'Admin';

    return PublicScaffold(
title: 'Stock Transfer Report'.tr,
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: isAdmin,
            isAllBranch: isAdmin,
            selectedBranch: notifier.selectedBranchId,
            loginData: loginData,
            onDateSelected: (_) {},
            onDateRangeSelected: (DateTimeRange? pickedRange) {
              if (pickedRange != null) {
                notifier.setDateRange(pickedRange.start, pickedRange.end);
              }
            },
            onBranchSelected: (String? selectedBranchId) {
              notifier.setSelectedBranchId(selectedBranchId);
            },
            onStartTimeSelected: (_) {},
            onEndTimeSelected: (_) {},
          ),
          SearchWithQRField(
            items: sortTransfersByDateDescending(notifier.historyList),
            onFiltered: (List<Map<String, dynamic>> newFilteredList) async {
              // setState(() {
              setState(() {
                filteredList = newFilteredList;
              });
              // });
            },
          ),
          // Padding(
          //   padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 8.0),
          //   child: SearchField(
          //     controller: _searchController,
          //     hintText: 'Search by Item, Category, or SKU',
          //     backgroundColor: Colors.white,
          //     borderColor: Colors.blueGrey,
          //     borderRadius: 13.0,
          //     onChanged: (value) {
          //       setState(() {
          //         _searchQuery = value.trim();
          //         print("Search query updated: $_searchQuery");
          //       });
          //     },
          //     prefixIcon: Row(
          //       mainAxisSize: MainAxisSize.min,
          //       children: const [
          //         Icon(Icons.search, color: Colors.blue),
          //         SizedBox(width: 8),
          //       ],
          //     ),
          //   ),
          // ),

          Expanded(
            child: filteredList.isNotEmpty
                ? ListView.builder(
                    itemCount: filteredList.length,
                    itemBuilder: (context, index) {
                      final transfer = filteredList[index];

                      final destinationBranch =
                          branchNotifier.branches.firstWhere(
                        (branch) =>
                            branch['branch_id'].toString() ==
                            transfer['destination_branch_id'].toString(),
                        orElse: () => {'branch_name': 'Unknown'},
                      )['branch_name'];

                      return StockTransferTile(
                        transfer: transfer,
                        destinationBranchName: destinationBranch ?? 'Unknown',
                      );
                    },
                  )
                : Center(
                    child: Text(
                      'no_stock_transfer_data'.tr,
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
          )

          // Expanded(
          //   child: filteredList.isNotEmpty
          //       ? Column(
          //     children: [
          //       SizedBox(height: 10),
          //       Expanded(
          //         child: SingleChildScrollView(
          //           child: ReusableDataTable(
          //             columnNames: columnNames,
          //             rowValues: rowValues,
          //             headerColor: Colors.blue[800],
          //             rowColor: Colors.white,
          //             alternateRowColor: Colors.grey[100],
          //           ),
          //         ),
          //       ),
          //     ],
          //   )
          //       : NoDataFoundScreen(
          //     imagePath: null,
          //     title: "Oops! No Stock Transfer Report Data Yet",
          //     message:
          //     "Start managing your Stock Transfer Report and track your stock efficiently!",
          //   ),
          // ),
        ],
      ),
    );
  }
}

class StockTransferHistoryScreen extends StatefulWidget {
  const StockTransferHistoryScreen({super.key});

  @override
  State<StockTransferHistoryScreen> createState() =>
      _StockTransferHistoryScreenState();
}

class _StockTransferHistoryScreenState
    extends State<StockTransferHistoryScreen> {
  UserModel? loginData;

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    loginData = await SessionStorageService.getUserInfo();
    final notifier =
        Provider.of<StockTransferHistoryNotifier>(context, listen: false);
    if (loginData?.employeeRole == "Admin" ||
        loginData?.employeeRole == "Manager") {
      notifier.setSelectedBranchId(loginData?.branchId.toString());
    }
    Provider.of<BranchNotifier>(context, listen: false).loadBranches();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final branchNotifier = Provider.of<BranchNotifier>(context);
    final notifier = Provider.of<StockTransferHistoryNotifier>(context);
    final List<Map<String, dynamic>> sortedHistoryList =
        List.from(notifier.historyList);
    sortedHistoryList.sort((a, b) {
      DateTime dateA =
          DateTime.tryParse(a['created_at_ist'] ?? '') ?? DateTime(2000);
      DateTime dateB =
          DateTime.tryParse(b['created_at_ist'] ?? '') ?? DateTime(2100);
      return dateB.compareTo(dateA);
    });

    return PublicScaffold(
      title: 'Stock Transfer History'.tr,
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: loginData?.employeeRole == 'Admin',
            selectedBranch: notifier.selectedBranchId,
            loginData: loginData,
            onDateSelected: (_) {},
            onBranchSelected: (String? selectedBranchId) {
              notifier.setSelectedBranchId(selectedBranchId);
            },
            onDateRangeSelected: (DateTimeRange? pickedRange) {
              if (pickedRange != null) {
                notifier.setDateRange(pickedRange.start, pickedRange.end);
              }
            },
            onStartTimeSelected: (_) {},
            onEndTimeSelected: (_) {},
          ),
          Expanded(
            child: sortedHistoryList.isNotEmpty
                ? ListView.builder(
                    itemCount: sortedHistoryList.length,
                    itemBuilder: (context, index) {
                      final transfer = sortedHistoryList[index];
                      final destinationBranch =
                          branchNotifier.branches.firstWhere(
                        (branch) =>
                            branch['branch_id'].toString() ==
                            transfer['destination_branch_id'].toString(),
                        orElse: () => {'branch_name': 'Unknown'},
                      )['branch_name'];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        elevation: 4,
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                   Text(
'Item Name:'.tr,                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryDarkColor,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${transfer['item_name'] ?? 'N/A'}',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(),
                              Row(
                                children: [
                                  const Icon(Icons.arrow_upward,
                                      color: Colors.red),
                                  const SizedBox(width: 6),
                                  Text('Source: '.tr,
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  Expanded(
                                    child: Text(
                                      '${transfer['source_branch_name'] ?? 'N/A'}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.pink),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const Icon(Icons.arrow_downward,
                                      color: Colors.green),
                                  const SizedBox(width: 6),
                                  Text('Destination: '.tr,
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  Expanded(
                                    child: Text(
                                      '$destinationBranch',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.pink),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                              Text('Quantity: '.tr,

                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryDarkColor,
                                    ),
                                  ),
                                  Text(
                                    '${transfer['transferred_quantity']?.toString() ?? 'N/A'}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                 Text('Created At: '.tr,

                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryDarkColor,
                                    ),
                                  ),
                                  Text(
                                    '${transfer['created_at_ist'] ?? 'N/A'}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                : const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: SizedBox.shrink(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class InventoryReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> inventoryList = [];
  DateTime _selectedForGetDate = DateTime.now();
  String? _selectedBranchId;

  DateTime get selectedForGetDate => _selectedForGetDate;
  String? get selectedBranchId => _selectedBranchId;

  set selectedForGetDate(DateTime date) {
    _selectedForGetDate = date;
    notifyListeners();
    _fetchInventoryIfReady();
  }

  set selectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    _fetchInventoryIfReady();
  }

  void _fetchInventoryIfReady() {
    if (_selectedBranchId != null) {
      loadInventoryReport();
    }
  }

  Future<void> loadInventoryReport() async {
    if (_selectedBranchId == null) return;
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getInventory,
        queryParameters: {
          'branch_id': _selectedBranchId,
          'date': DateFormat('yyyy-MM-dd').format(_selectedForGetDate),
        },
      );

      inventoryList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading inventory: ${e.toString()}',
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
}

class InventoryReportsScreen extends StatefulWidget {
  const InventoryReportsScreen({super.key});

  @override
  State<InventoryReportsScreen> createState() => _InventoryReportsScreenState();
}

class _InventoryReportsScreenState extends State<InventoryReportsScreen> {
  UserModel? loginData;

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    loginData = await SessionStorageService.getUserInfo();
    final notifier =
        Provider.of<InventoryReportNotifier>(context, listen: false);
    // if (loginData?.employeeRole == "Admin" || loginData?.employeeRole == "Manager") {
    setState(() {
      notifier.selectedBranchId = loginData?.branchId.toString();
    });

    // }
    Provider.of<BranchNotifier>(context, listen: false).loadBranches();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final branchNotifier = Provider.of<BranchNotifier>(context);
    final notifier = Provider.of<InventoryReportNotifier>(context);

    return PublicScaffold(
title: 'Inventory Report'.tr,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              /// **Filter Container Integration**
              FilterContainer(
                enableDateFilter: true,
                enableDateRangeFilter: false,
                enableTimeRangeFilter: false,
                enableBranchFilter: loginData?.employeeRole == 'Admin',
                selectedDate: notifier.selectedForGetDate,
                selectedBranch: notifier.selectedBranchId,
                loginData: loginData,
                onDateSelected: (DateTime selectedDate) {
                  notifier.selectedForGetDate = selectedDate;
                },
                onBranchSelected: (String? selectedBranchId) {
                  notifier.selectedBranchId = selectedBranchId;
                },
                onDateRangeSelected: (DateTimeRange? selectedDateRange) {},
                onStartTimeSelected: (TimeOfDay? selectedStartTime) {},
                onEndTimeSelected: (TimeOfDay? selectedEndTime) {},
              ),

              const SizedBox(height: 16),

              Expanded(
                child: notifier.inventoryList.isEmpty
                    ? Center(child: Text('no_data_available'.tr))
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: _buildDataTable(
                            notifier.inventoryList, constraints.maxWidth),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// **Builds Scrollable DataTable (Color Updated)**
  Widget _buildDataTable(
      List<Map<String, dynamic>> inventoryList, double screenWidth) {
    return DataTableTheme(
      data: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(AppColors.primaryDarkColor),
        headingTextStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.white,
          fontSize: 16,
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: screenWidth),
          child: DataTable(
            headingRowHeight: 50,
            dataRowHeight: 45,
            border: TableBorder.all(color: Colors.yellowAccent, width: 1),
            columns: [
              _buildSimpleColumn('Item'.tr),
_buildSimpleColumn('Opening Stock'.tr),
_buildSimpleColumn('Received Stock'.tr),
_buildSimpleColumn('Total Adjustment'.tr),
_buildSimpleColumn('Total Sale'.tr),
_buildSimpleColumn('Transfer In'.tr),
_buildSimpleColumn('Transfer Out'.tr),
_buildSimpleColumn('Closing Stock'.tr),
            ],
            rows: inventoryList.map((item) {
              return DataRow(
                cells: [
                  _buildHighlightedCell(item['item_name'].toString(),
                      Colors.pink), // Orange & Bold
                  _buildHighlightedCell(item['opening_stock'].toString(),
                      Colors.green), // Green & Bold
                  _buildNormalCell(item['total_received_stock'].toString()),
                  _buildNormalCell(item['total_adjustment'].toString()),
                  _buildHighlightedCell(
                      item['total_sale'].toString(), Colors.red), // Red & Bold
                  _buildNormalCell(item['total_transfer_in'].toString()),
                  _buildNormalCell(item['total_transfer_out'].toString()),
                  _buildHighlightedCell(item['closing_stock'].toString(),
                      Colors.green), // Green & Bold
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  /// **Helper function to create a DataColumn**
  DataColumn _buildSimpleColumn(String title) {
    return DataColumn(
      label: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
      ),
    );
  }

  /// **Helper function to create a normal DataCell**
  DataCell _buildNormalCell(String text) {
    return DataCell(
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 50),
        child: Center(
          child: Text(
            text,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ),
    );
  }

  /// **Helper function to create a highlighted DataCell (Bold & Colored)**
  DataCell _buildHighlightedCell(String text, Color color) {
    return DataCell(
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 60),
        child: Center(
          child: Text(
            text,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color, // Color is dynamically applied
            ),
          ),
        ),
      ),
    );
  }
}

class StockAlertScreen extends StatefulWidget {
  const StockAlertScreen({super.key});

  @override
  State<StockAlertScreen> createState() => _StockAlertScreenState();
}

class _StockAlertScreenState extends State<StockAlertScreen>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  late TabController _tabController;
  String? _selectedBranchId;
  String? _dropdownValue;
  String searchQuery = '';
  List<Map<String, dynamic>> _allStockAlertData = [];
  List<Map<String, dynamic>> _lowStockAlertData = [];
  final ApiService _apiService = ApiService();
  UserModel? loggedIndData = null;
  List<Map<String, dynamic>> filteredList = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchStockAlertData(null);
  }

  Future<void> _fetchStockAlertData(String? branchId) async {
    setState(() => _isLoading = true);

    try {
      final queryParameters = <String, dynamic>{};
      final LoginData = await SessionStorageService.getUserInfo();
      setState(() {
        loggedIndData = LoginData;
      });
      if (LoginData?.employeeRole != 'Admin') {
        queryParameters['branch_id'] = LoginData?.branchId;
      }

      if (branchId != null && branchId.isNotEmpty) {
        queryParameters['branch_id'] = branchId;
      }

      final response = await _apiService.get(
        endpoint: ApiBath.getstockalert,
        queryParameters: queryParameters,
      );

      if (response['success'] == true) {
        _processResponseData(response);
      } else {
        _showErrorSnackBar(response['message'] ?? 'Failed to fetch data');
      }
    } catch (error) {
      _showErrorSnackBar('Error: $error');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _processResponseData(Map<String, dynamic> response) {
    final rawData =
        (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    setState(() {
      _allStockAlertData = rawData.map((item) {
        final stockQty =
            double.tryParse(item['stock_quantity'].toString()) ?? 0;
        return {
          ...item,
          'stock_status': stockQty == 0 ? 'No Stock' : item['stock_status']
        };
      }).toList();

      _lowStockAlertData = _allStockAlertData
          .where((item) => item['stock_status'] == 'Low Stock')
          .toList();
      filteredList =
          _tabController.index == 0 ? _allStockAlertData : _lowStockAlertData;
    });
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Widget _buildBranchDropdown(BranchNotifier branchNotifier) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0),
      child: CustomDropdown(
        searchableDropdown: false,
        labelText: 'select_branch'.tr,
        value: _dropdownValue,
        items: [
          {"id": "", "name": 'all_branches'.tr},
          ...branchNotifier.branches
              .map((branch) => {
                    "id": "${branch['branch_id']}",
                    "name": "${branch['branch_name']}"
                  })
              .toList(),
        ],
        onChanged: (value) {
          setState(() {
            _dropdownValue = value;
            _selectedBranchId = value?.isNotEmpty == true ? value : null;
            _fetchStockAlertData(_selectedBranchId);
          });
        },
      ),
    );
  }

  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      tabs: <Widget>[
Tab(text: 'All'.tr + ' (${_allStockAlertData.length})'),
Tab(text: 'Low Stock'.tr + ' (${_lowStockAlertData.length})'),
      ],
      onTap: (index) => setState(() {}),
      labelColor: Colors.black,
      unselectedLabelColor: Colors.black,
      indicatorColor: const Color(0xFF21409a),
      labelStyle: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
      ),
    );
  }

  Widget _buildDataTable() {
    // final filteredList = _tabController.index == 0
    //     ? _allStockAlertData.where((item) {
    //   final query = searchQuery.toLowerCase();
    //   if (query.isEmpty) return true;
    //
    //
    //   final isNumericQuery = RegExp(r'^\d+$').hasMatch(query);
    //   if (isNumericQuery) {
    //     final sku = (item['sku'] ?? '').toString();
    //     return sku == query;
    //   } else {
    //     final itemName = (item['item_name'] ?? '').toString().toLowerCase();
    //     return itemName.contains(query);
    //   }
    // }).toList()
    //     : _lowStockAlertData.where((item) {
    //   final query = searchQuery.toLowerCase();
    //   if (query.isEmpty) return true;
    //
    //
    //   final isNumericQuery = RegExp(r'^\d+$').hasMatch(query);
    //   if (isNumericQuery) {
    //     final sku = (item['sku'] ?? '').toString();
    //     return sku == query;
    //   } else {
    //     final itemName = (item['item_name'] ?? '').toString().toLowerCase();
    //     return itemName.contains(query);
    //   }
    // }).toList();

    if (filteredList.isEmpty) {
      return Expanded(
        child: NoDataFoundScreen(
          imagePath: null,
          title: 'no_stock_available'.tr,
          message: 'no_stock_transfer_msg'.tr,
        ),
      );
    }

    return Expanded(
      child: ReusableTableforstock(
        columnNames: [
          'date'.tr,
          'branch_name_label'.tr,
          'item_name'.tr,
          'mrp'.tr,
          'cost_price'.tr,
          'selling_price'.tr,
          'stock_quantity'.tr,
          'total_value'.tr,
          'status'.tr
        ],
        rowValues: filteredList.map((item) {
          final stockQty =
              double.tryParse(item['stock_quantity'].toString()) ?? 0;
          final status = stockQty == 0 ? 'No Stock' : item['stock_status'];
          final double totalValue =
              double.tryParse(item['total_value'].toString()) ?? 0.0;
          final String formattedTotalValue = totalValue.toStringAsFixed(2);

          return [
            item['date'],
            item['branch_name'],
            item['item_name'],
            item['mrp'],
            item['cost_price'],
            item['selling_price'],
            item['stock_quantity'],
            formattedTotalValue,
            status,
          ];
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final branchNotifier = Provider.of<BranchNotifier>(context);

    return PublicScaffold(
title: 'Stock Status'.tr,
      isLoading: _isLoading,
      body: Column(
        children: [
          if (loggedIndData?.employeeRole == 'Admin')
            _buildBranchDropdown(branchNotifier),
          SearchWithQRField(
            items: _tabController.index == 0
                ? _allStockAlertData
                : _lowStockAlertData,
            onFiltered: (List<Map<String, dynamic>> newFilteredList) async {
              // setState(() {
              setState(() {
                filteredList = newFilteredList;
              });
              // });
            },
          ),
          // Padding(
          //   padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 1),
          //   child: SearchField(
          //     hintText: 'Search by Item or SKU',
          //     backgroundColor: Colors.white,
          //     borderColor: Colors.blueGrey,
          //     borderRadius: 13.0,
          //     onChanged: (value) {
          //       setState(() {
          //         searchQuery = value;
          //       });
          //     },
          //   ),
          // ),
          if (_allStockAlertData.isNotEmpty) ...[
            _buildTabBar(),
            const SizedBox(height: 20.0),
            _buildDataTable(),
          ] else if (!_isLoading) ...[
            Expanded(
              child: NoDataFoundScreen(
                imagePath: null,
                title: 'no_stock_available'.tr,
                message: 'no_stock_transfer_msg'.tr,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}

class ReusableTableforstock extends StatelessWidget {
  final List<String> columnNames;
  final List<List<dynamic>> rowValues;
  final Color? headerColor;
  final Color? rowColor;
  final Color? alternateRowColor;

  const ReusableTableforstock({
    Key? key,
    required this.columnNames,
    required this.rowValues,
    this.headerColor,
    this.rowColor,
    this.alternateRowColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowColor:
              WidgetStateProperty.all(headerColor ?? Color(0xFF21409a)),
          columns: columnNames
              .map((colName) => DataColumn(
                    label: Text(
                      colName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ))
              .toList(),
          rows: List.generate(rowValues.length, (index) {
            final rowData = rowValues[index];
            final status = rowData.last.toString();

            Color backgroundColor;
            if (status == 'Low Stock') {
              backgroundColor =
                  const Color(0xFFFFF3CD); // Mild warning (light amber)
            } else if (status == 'No Stock') {
              backgroundColor =
                  const Color(0xFFF8D7DA); // Mild danger (light red)
            } else {
              backgroundColor = index.isEven
                  ? (rowColor ?? Colors.white)
                  : (alternateRowColor ?? Colors.grey.shade100);
            }

            return DataRow(
              color: WidgetStateProperty.all(backgroundColor),
              cells: rowData
                  .map((cellValue) => DataCell(
                        Center(
                          child: Text(
                            cellValue.toString(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: (status == 'Low Stock' ||
                                      status == 'No Stock')
                                  ? Colors.black
                                  : null,
                              fontWeight: (status == 'Low Stock' ||
                                      status == 'No Stock')
                                  ? FontWeight.bold
                                  : null,
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            );
          }),
        ),
      ),
    );
  }
}
class TaxReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _reportList = [];
  DateTime _selectedFromDate = DateTime.now();
  DateTime _selectedToDate = DateTime.now();
  String? _selectedBranchId;
  String? _selectedSaleType = 'regular'; // Set default value here

  DateTime get selectedFromDate => _selectedFromDate;
  DateTime get selectedToDate => _selectedToDate;
  String? get selectedBranchId => _selectedBranchId;
  String? get selectedSaleType => _selectedSaleType;
  List<Map<String, dynamic>> get reportList => _reportList;

  TaxReportNotifier() {
    final today = DateTime.now();
    final yesterday = DateTime.now();

    _selectedFromDate = yesterday;
    _selectedToDate = today;
    // _selectedSaleType = null; // No need to set to null initially
    Future.microtask(() => _fetchReportIfReady());
  }

  void setSelectedDateRange(DateTimeRange dateRange) {
    _selectedFromDate = dateRange.start;
    _selectedToDate = dateRange.end;
    notifyListeners();
    _fetchReportIfReady();
  }

  void setSelectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    _fetchReportIfReady();
  }

  void setSelectedSaleType(String? saleType) {
    _selectedSaleType = saleType;
    notifyListeners();
    _fetchReportIfReady();
  }

  void _fetchReportIfReady() {
    if (_selectedBranchId != null && _selectedSaleType != null) {
      loadTaxReport();
    }
  }

  Future<void> loadTaxReport() async {
    if (_selectedSaleType == null) return;

    _reportList = [];
    notifyListeners();

    try {
      final queryParameters = <String, dynamic>{
        'from_date': DateFormat('yyyy-MM-dd').format(_selectedFromDate),
        'to_date': DateFormat('yyyy-MM-dd').format(_selectedToDate),
        'saleType': _selectedSaleType!,
      };

      // NEW: Only include branch_id if it's not empty
      if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty) {
        queryParameters['branch_id'] = _selectedBranchId;
      }

      final response = await _apiService.get(
        endpoint: ApiBath.getTaxreport,
        queryParameters: queryParameters,
      );

      if (response['data'] != null && response['data'] is List) {
        _reportList = List<Map<String, dynamic>>.from(response['data']);
      } else {
        _reportList = [];
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error fetching data: $e');
        print('StackTrace: $stackTrace');
      }
      ToastificationService.showToast(
        description: 'Error loading tax report: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      notifyListeners();
    }
  }
}

class TaxReportScreen extends StatefulWidget {
  const TaxReportScreen({super.key});

  @override
  State<TaxReportScreen> createState() => _TaxReportScreenState();
}

class _TaxReportScreenState extends State<TaxReportScreen> {
  UserModel? loginData;
  bool _isShareButtonLoading = false;

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    final companyNotifier =
        Provider.of<CompanyInfoNotifier>(context, listen: false);
    companyNotifier.loadCompanyInfo();

    loginData = await SessionStorageService.getUserInfo();
    final notifier = Provider.of<TaxReportNotifier>(context, listen: false);

    if (loginData?.employeeRole == "Admin") {
      notifier.setSelectedBranchId("");
    } else {
      final branchId = loginData?.branchId.toString();
      if (branchId != null) {
        notifier.setSelectedBranchId(branchId);
      }
    }

    Provider.of<BranchNotifier>(context, listen: false).loadBranches();
    setState(() {});
  }

  Future<void> generateAndSharePdf() async {
    final notifier = Provider.of<TaxReportNotifier>(context, listen: false);
    final companyInfoNotifier =
        Provider.of<CompanyInfoNotifier>(context, listen: false);

    if (notifier.reportList.isEmpty) {
ToastificationService.showAlert('No data to generate a PDF.'.tr, 'Warning'.tr);
      return;
    }

    final companyInfo = companyInfoNotifier.companyInfo;
    final companyName = (companyInfo.value['company_name'] ?? 'Your Company')
        .toString()
        .toUpperCase();
    final companyPAN = companyInfo.value['pan_number'] ?? 'N/A';
    final companyAddress = companyInfo.value['company_address'] ?? 'N/A';
    final companyContact = companyInfo.value['company_mobile_number'] ?? 'N/A';
    final companyGST = companyInfo.value['gst_number'] ?? 'N/A';
    final companyFSSAINo = companyInfo.value['fssai_number'] ?? 'N/A';

    final pdf = pw.Document();

    final headers = notifier.reportList.first.keys.toList();
    final data = notifier.reportList
        .map((row) => row.values.toList().map((e) => e.toString()).toList())
        .toList();

    final formattedFromDate =
        DateFormat('yyyy-MM-dd').format(notifier.selectedFromDate);
    final formattedToDate =
        DateFormat('yyyy-MM-dd').format(notifier.selectedToDate);

    double totalQty = 0.0;
    double totalTaxAmount = 0.0;
    final Map<String, double> totalTaxMap = {};

    for (var row in notifier.reportList) {
      if (row['total_qty'] is num) {
        totalQty += row['total_qty'] as num;
      }
      if (row['total_tax_amount'] is num) {
        totalTaxAmount += row['total_tax_amount'] as num;
      }
      row.forEach((key, value) {
        if (key != 'item_name' &&
            key != 'total_qty' &&
            key != 'total_tax_amount' &&
            value is num) {
          totalTaxMap.update(key, (existingValue) => existingValue + value,
              ifAbsent: () => value.toDouble());
        }
      });
    }

    pdf.addPage(
      pw.Page(
        margin: const pw.EdgeInsets.symmetric(horizontal: 25, vertical: 25),
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Single-row Header with Company and Report Details
              pw.Table(
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(2),
                },
                children: [
                  pw.TableRow(
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(companyName,
                              style: pw.TextStyle(
                                  fontSize: 14,
                                  fontWeight: pw.FontWeight.bold)),
                          pw.Text(companyAddress,
                              style: const pw.TextStyle(fontSize: 8)),
                          pw.Text('Contact: $companyContact',
                              style: const pw.TextStyle(fontSize: 8)),
                          pw.Text('GSTIN: $companyGST',
                              style: pw.TextStyle(
                                  fontSize: 8, fontWeight: pw.FontWeight.bold)),
                          pw.Text('PAN: $companyPAN',
                              style: const pw.TextStyle(fontSize: 8)),
                          if (companyFSSAINo != 'N/A')
                            pw.Text('FSSAI: $companyFSSAINo',
                                style: const pw.TextStyle(fontSize: 8)),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text('Tax Report',
                              style: pw.TextStyle(
                                  fontSize: 14,
                                  fontWeight: pw.FontWeight.bold)),
                          pw.SizedBox(height: 5),
                          pw.Text(
                              'Period: ${formattedFromDate} to ${formattedToDate}',
                              style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold)),
                          // pw.Text(formattedFromDate, style: const pw.TextStyle(fontSize: 10)),
                          // pw.Text('to', style: const pw.TextStyle(fontSize: 10)),
                          // pw.Text(formattedToDate, style: const pw.TextStyle(fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              // Separator
              pw.Divider(thickness: 1, height: 20),

              // Report Table
              pw.Table.fromTextArray(
                headers: headers,
                data: data,
                border: pw.TableBorder.all(color: PdfColors.black),
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                  color: PdfColors.white,
                ),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.black),
                cellStyle: const pw.TextStyle(fontSize: 9),
                cellHeight: 25,
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                },
              ),

              pw.SizedBox(height: 20),

              // Summary Section
              pw.Text(
                'Report Summary',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
              ),
              pw.Divider(thickness: 1, height: 10),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Total Quantity:',
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold)),
                  pw.Text(totalQty.toStringAsFixed(2),
                      style: const pw.TextStyle(fontSize: 12)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Total Tax Amount:',
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold)),
                  pw.Text(totalTaxAmount.toStringAsFixed(2),
                      style: const pw.TextStyle(fontSize: 12)),
                ],
              ),
              ...totalTaxMap.entries.map(
                (entry) => pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Total ${entry.key}:',
                        style: pw.TextStyle(fontSize: 12)),
                    pw.Text(entry.value.toStringAsFixed(2),
                        style: const pw.TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: 'tax_report_${formattedFromDate}_to_${formattedToDate}.pdf');
  }
  @override
  Widget build(BuildContext context) {
    final branchNotifier = Provider.of<BranchNotifier>(context);
    final notifier = Provider.of<TaxReportNotifier>(context);
    final isAdmin = loginData?.employeeRole == 'Admin';

    return PublicScaffold(
title: 'Tax Report'.tr,
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: isAdmin,
            isAllBranch: isAdmin,
            selectedDate: notifier.selectedFromDate,
            selectedBranch: notifier.selectedBranchId,
            loginData: loginData,
            onDateSelected: (DateTime selectedDate) {},
            onDateRangeSelected: (DateTimeRange? selectedDateRange) {
              if (selectedDateRange != null) {
                notifier.setSelectedDateRange(selectedDateRange);
              }
            },
            onBranchSelected: (String? selectedBranchId) {
              notifier.setSelectedBranchId(selectedBranchId);
            },
            onStartTimeSelected: (_) {},
            onEndTimeSelected: (_) {},
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Radio(
                value: "regular",
                groupValue: notifier.selectedSaleType,
                onChanged: (String? value) {
                  notifier.setSelectedSaleType(value);
                },
              ),
             Text("Regular Sale".tr,

                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDarkColor),
              ),
              const SizedBox(width: 20),
              Radio(
                value: "quick_sale",
                groupValue: notifier.selectedSaleType,
                onChanged: (String? value) {
                  notifier.setSelectedSaleType(value);
                },
              ),
          Text("Quick Sale".tr,

                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDarkColor),
              ),
            ],
          ),
          Expanded(
            child: notifier.reportList.isNotEmpty
                ? ReusableDataTable(
                    columnNames: notifier.reportList.isNotEmpty
                        ? notifier.reportList.first.keys.toList()
                        : [],
                    rowValues: notifier.reportList.map((report) {
                      return report.values.toList();
                    }).toList(),
                    headerColor: AppColors.primaryDarkColor,
                    alternateRowColor: Colors.grey.shade200,
                  )
                : NoDataFoundScreen(
                    imagePath: null,
title: "Oops! No Tax Report Yet".tr,
message: "Start adding Tax and track your Sales efficiently!".tr,
                  ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomButton2(
loadingText: 'Processing...'.tr,
                onTap: () async {
                  await generateAndSharePdf();
                },
                icon: Icons.share,
text: 'SHARE'.tr,
                buttonColor: AppColors.successColor,
                isLoading: _isShareButtonLoading,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SaleSummaryNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final TextEditingController customerSearchController =
      TextEditingController();
  List<Map<String, dynamic>> salesData = [];
  List<Map<String, dynamic>> filteredSalesData = [];
  Map<String, dynamic> totals = {};
  double totalSoldQuantity = 0.0;
  double totalCostPrice = 0.0;
  double totalTotalSale = 0.0;
  double totalProfit = 0.0;
  DateTime _selectedForGetDate = DateTime.now();
  String? _selectedBranchId;
  String _selectedType = 'item'; // Default to 'item'
  DateTimeRange? _selectedDateRange;
  bool _isLoading = false;
  bool _isQuickSaleMode = false;
  List<String> uniqueCategories = [];
  List<String> uniqueItems = [];
  String? _selectedCategory;
  String? _selectedItem;
  // Add these new properties for employee filtering
  List<Map<String, dynamic>> _employeeList = [];
  String? _selectedEmployeeId = ""; // Default to all employees
  DateTime get selectedForGetDate => _selectedForGetDate;
  String? get selectedBranchId => _selectedBranchId;
  String get selectedType => _selectedType;
  DateTimeRange? get selectedDateRange => _selectedDateRange;
  bool get isLoading => _isLoading;
  bool get isQuickSaleMode => _isQuickSaleMode;
  List<String> get categories => uniqueCategories;
  List<String> get items => uniqueItems;
  String? get selectedCategory => _selectedCategory;
  String? get selectedItem => _selectedItem;
  // Add getters for new properties
  List<Map<String, dynamic>> get employeeList => _employeeList;
  String? get selectedEmployeeId => _selectedEmployeeId;
  set selectedForGetDate(DateTime date) {
    _selectedForGetDate = date;
    notifyListeners();
    _fetchSalesIfReady();
  }

  set selectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    _fetchSalesIfReady();
  }

  set selectedType(String type) {
    _selectedType = type;
    notifyListeners();
    _fetchSalesIfReady();
  }

  set selectedDateRange(DateTimeRange? dateRange) {
    _selectedDateRange = dateRange;
    notifyListeners();
    _fetchSalesIfReady();
  }

  set isQuickSaleMode(bool value) {
    _isQuickSaleMode = value;
    notifyListeners();
    _fetchSalesIfReady();
  }

  set selectedCategory(String? category) {
    _selectedCategory = category;
    _updateItemsDropdown();
    _filterSalesData();
    notifyListeners();
  }

  set selectedItem(String? item) {
    _selectedItem = item;
    _filterSalesData();
    notifyListeners();
  }

  // Add setter for selected employee
  set selectedEmployeeId(String? employeeId) {
    _selectedEmployeeId = employeeId;
    notifyListeners();
    _fetchSalesIfReady();
  }

  void _fetchSalesIfReady() {
    if (_selectedBranchId != null) {
      fetchSalesReport();
    }
  }

  void _groupSalesByCustomer() {
    final grouped = <String, Map<String, dynamic>>{};
    for (var item in filteredSalesData) {
      final customerId = item['customer_id']?.toString() ??
          item['customer_name']?.toString() ??
          'Unknown';
      final date = item['date'];
      final key = "$customerId-$date"; // group by customer + date
      if (!grouped.containsKey(key)) {
        grouped[key] = {
          'date': date,
          'customer_name': item['customer_name'] ?? 'Walk-in-Customer'.tr
,
          'net_sale': 0.0,
          'total_sale': 0.0,
          'profit': 0.0,
        };
      }
      grouped[key]!['net_sale'] +=
          double.tryParse(item['net_sale'].toString()) ?? 0.0;
      grouped[key]!['total_sale'] +=
          double.tryParse(item['total_sale'].toString()) ?? 0.0;
      grouped[key]!['profit'] +=
          double.tryParse(item['profit'].toString()) ?? 0.0;
    }
    filteredSalesData = grouped.values.toList();
  }

  Future<void> fetchSalesReport() async {
    if (_selectedBranchId == null) return;
    try {
      _isLoading = true;
      notifyListeners();
      // Reset filters
      _selectedCategory = null;
      _selectedItem = null;
      customerSearchController.clear();
      uniqueCategories = [];
      uniqueItems = [];
      final queryParams = {
        'branch_id': _selectedBranchId,
        'type': _selectedType == 'customer' ? 'all' : _selectedType,
        'from_date': _selectedDateRange != null
            ? DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start)
            : DateFormat('yyyy-MM-dd').format(_selectedForGetDate),
        'to_date': _selectedDateRange != null
            ? DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end)
            : DateFormat('yyyy-MM-dd').format(_selectedForGetDate),
        // Add employee filter if selected
        if (_selectedEmployeeId != null && _selectedEmployeeId!.isNotEmpty)
          'employee_id': _selectedEmployeeId,
      };
      final response = await _apiService.get(
        endpoint: _isQuickSaleMode
            ? '/report/get-quick-sale-report'
            : ApiBath.getSaleReport,
        queryParameters: queryParams,
      );
      salesData =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      totals = Map<String, dynamic>.from(response['totals'] ?? {});
      _extractDropdownData();
      _filterSalesData();
      // Load employees if needed
      if (_selectedType == 'item' || _selectedType == 'category') {
        await _loadEmployees();
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
description: 'Error loading sales report'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add this new method to load employees
  Future<void> _loadEmployees() async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.get_cashier_list,
        queryParameters: {
          // Commenting out the branch filter to get all employees regardless of branch
          if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty)
            'branch_id': _selectedBranchId,
        },
      );

      _employeeList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      // Reset selected employee if it's no longer in the list
      if (_selectedEmployeeId != null &&
          _selectedEmployeeId!.isNotEmpty &&
          !_employeeList
              .any((e) => e['employee_id'].toString() == _selectedEmployeeId)) {
        _selectedEmployeeId = "";
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading employees'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error loading employees: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }

  void _extractDropdownData() {
    uniqueCategories = salesData
        .map((sale) => sale['category_name']?.toString() ?? 'Unknown')
        .toSet()
        .toList();
    uniqueCategories.sort();
    _updateItemsDropdown();
  }

  void _updateItemsDropdown() {
    if (_selectedCategory == null) {
      uniqueItems = salesData
          .map((sale) => sale['item_name']?.toString() ?? 'Unknown')
          .toSet()
          .toList();
    } else {
      uniqueItems = salesData
          .where((sale) => sale['category_name'] == _selectedCategory)
          .map((sale) => sale['item_name']?.toString() ?? 'Unknown')
          .toSet()
          .toList();
    }
    uniqueItems.sort();
    if (_selectedItem != null && !uniqueItems.contains(_selectedItem)) {
      _selectedItem = null;
    }
  }

  void _filterSalesData() {
    filteredSalesData = List.from(salesData);
    if (_selectedCategory != null) {
      filteredSalesData = filteredSalesData
          .where((sale) => sale['category_name'] == _selectedCategory)
          .toList();
    }
    if (_selectedItem != null) {
      filteredSalesData = filteredSalesData
          .where((sale) => sale['item_name'] == _selectedItem)
          .toList();
    }
    if (_selectedType == 'customer' || _selectedType == 'Walk-in-Customer'.tr
) {
      _groupSalesByCustomer(); // Apply grouping only for these types
    }
    _calculateTotals();
  }

  void filterCustomers() {
    final searchText = customerSearchController.text.toLowerCase();
    filteredSalesData = salesData.where((sale) {
      final customerName =
          sale['customer_name']?.toString().toLowerCase() ?? '';
      return customerName.contains(searchText);
    }).toList();
    _calculateTotals();
    notifyListeners();
  }

  void _calculateTotals() {
    totalSoldQuantity = 0.0;
    totalCostPrice = 0.0;
    totalTotalSale = 0.0;
    totalProfit = 0.0;

    for (var item in filteredSalesData) {
      totalSoldQuantity +=
          double.tryParse(item['total_quantity']?.toString() ?? '0.0') ?? 0.0;
      totalCostPrice +=
          double.tryParse(item['total_sale']?.toString() ?? '0.0') ?? 0.0;
      totalTotalSale +=
          double.tryParse(item['net_sale']?.toString() ?? '0.0') ?? 0.0;
      totalProfit +=
          double.tryParse(item['profit']?.toString() ?? '0.0') ?? 0.0;
    }
  }

  @override
  void dispose() {
    customerSearchController.dispose();
    super.dispose();
  }
}

class SaleSummaryScreen extends StatefulWidget {
  @override
  _SaleSummaryScreenState createState() => _SaleSummaryScreenState();
}

class _SaleSummaryScreenState extends State<SaleSummaryScreen> {
  UserModel? loginData;
  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    loginData = await SessionStorageService.getUserInfo();
    final notifier = Provider.of<SaleSummaryNotifier>(context, listen: false);
    notifier.isQuickSaleMode = false;
    // if (loginData?.employeeRole == "Admin") {
    notifier.selectedBranchId = loginData?.branchId.toString();
    // }
    Provider.of<BranchNotifier>(context, listen: false).loadBranches();
    setState(() {});
  }

  Widget SaleSummeryTable(String type) {
    final notifier = Provider.of<SaleSummaryNotifier>(context, listen: false);
    List<String> columnNames = [];
    List<List<dynamic>> rowValues = [];
    if (type == 'item') {
      columnNames = [
        'Date'.tr,
        'Branch'.tr,
        'Employee'.tr,
        'Customer'.tr,
        'Item'.tr,
        'Sold Quantity'.tr,
        'Cost Price'.tr,
        'Total Sales'.tr,
        'Profit'.tr,
      ];
      rowValues = notifier.filteredSalesData.map((toElement) {
        return [
          toElement['date'],
          toElement['branch_name'],
          toElement['employee_name'],
          toElement['customer_name'] ??
              'Walk-in-Customer'.tr
, // Handle null customer
          toElement['name'],
          toElement['total_quantity'],
          double.tryParse(toElement['net_sale'].toString())
                  ?.toStringAsFixed(2) ??
              '0.00', // Format cost price
          double.tryParse(toElement['total_sale'].toString())
                  ?.toStringAsFixed(2) ??
              '0.00', // Format total sales
          double.tryParse(toElement['profit'].toString())?.toStringAsFixed(2) ??
              '0.00', // Format profit
        ];
      }).toList();
    } else if (type == 'category') {
      columnNames = [
        'Date'.tr,
        'Branch'.tr,
        'Employee'.tr,
        'Customer'.tr,
        'Category'.tr,
        'Cost Price'.tr,
        'Total Sales'.tr,
        'Profit'.tr,
      ];
      rowValues = notifier.filteredSalesData.map((toElement) {
        return [
          toElement['date'],
          toElement['branch_name'],
          toElement['employee_name'],
          toElement['customer_name'] ??
              'Walk-in-Customer'.tr
, // Handle null customer
          toElement['name'],
          double.tryParse(toElement['net_sale'].toString())
                  ?.toStringAsFixed(2) ??
              '0.00', // Format cost price
          double.tryParse(toElement['total_sale'].toString())
                  ?.toStringAsFixed(2) ??
              '0.00', // Format total sales
          double.tryParse(toElement['profit'].toString())?.toStringAsFixed(2) ??
              '0.00', // Format profit
        ];
      }).toList();
    } else if (type == 'branch') {
      columnNames = [
        'Date'.tr,
        'Branch Name'.tr,
        'Cost Price'.tr,
        'Total Sales'.tr,
        'Profit'.tr,
      ];
      rowValues = notifier.filteredSalesData.map((toElement) {
        return [
          toElement['date'],
          toElement['name'], // Assuming 'name' holds branch name
          toElement['net_sale'],
          toElement['total_sale'],
          toElement['profit'],
        ];
      }).toList();
    } else if (type == 'employee') {
      columnNames = [
        'Date'.tr,
        'Employee Name'.tr,
        'Cost Price'.tr,
        'Total Sales'.tr,
        'Profit'.tr,
      ];
      rowValues = notifier.filteredSalesData.map((toElement) {
        return [
          toElement['date'],
          toElement['name'], // Assuming 'name' holds employee name
          double.tryParse(toElement['net_sale'].toString())
                  ?.toStringAsFixed(2) ??
              '0.00', // Format cost price
          double.tryParse(toElement['total_sale'].toString())
                  ?.toStringAsFixed(2) ??
              '0.00', // Format total sales
          double.tryParse(toElement['profit'].toString())?.toStringAsFixed(2) ??
              '0.00', // Format profit
        ];
      }).toList();
    } else if (type == 'customer' || type == 'Walk-in-Customer'.tr
) {
      columnNames = [
        'Date'.tr,
        'Customer Name'.tr,
        'Cost Price'.tr,
        'Total Sales'.tr,
        'Profit'.tr,
      ];
      rowValues = notifier.filteredSalesData.map((toElement) {
        if (toElement['customer_name'] == 'Walk-in-Customer'.tr
 ||
            toElement['customer_name'] == null) {
          return [
            toElement['date'],
            toElement['customer_name'],
            double.tryParse(toElement['net_sale'].toString())
                    ?.toStringAsFixed(2) ??
                '0.00', // Format cost price
            double.tryParse(toElement['total_sale'].toString())
                    ?.toStringAsFixed(2) ??
                '0.00', // Format total sales
            double.tryParse(toElement['profit'].toString())
                    ?.toStringAsFixed(2) ??
                '0.00', // Format profit
          ];
        } else {
          return [
            toElement['date'],
            toElement['customer_name'],
            double.tryParse(toElement['net_sale'].toString())
                    ?.toStringAsFixed(2) ??
                '0.00', // Format cost price
            double.tryParse(toElement['total_sale'].toString())
                    ?.toStringAsFixed(2) ??
                '0.00', // Format total sales
            double.tryParse(toElement['profit'].toString())
                    ?.toStringAsFixed(2) ??
                '0.00', // Format profit
          ];
        }
      }).toList();
    }
    return
        // Expanded(
        // child:
        SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        children: [
          const SizedBox(height: 5),
          // Expanded(
          //   child:
          ReusableDataTable(
            columnNames: columnNames,
            rowValues: rowValues,
          ),
          // ),
        ],
      ),
    );
    // );
  }

  final List<Map<String, String>> branchList = [
    {'id': '1', 'name': 'Branch A'},
    {'id': '2', 'name': 'Branch B'},
  ];

  final List<Map<String, String>> employeeList = [
    {'id': '101', 'name': 'John'},
    {'id': '102', 'name': 'Alice'},
  ];

  final List<Map<String, String>> customerList = [
    {'id': '201', 'name': 'Customer X'},
    {'id': '202', 'name': 'Customer Y'},
  ];
  List<String> selectedBranchId = [];
  List<String> selectedEmployeeId = [];
  List<String> selectedCustomerId = [];
  DateTime? selectedDate;
  DateTimeRange? selectedDateRange;
  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<SaleSummaryNotifier>(context);
    final isLargeScreen = MediaQuery.of(context).size.width > 600;
    return PublicScaffold(
      title: notifier.isQuickSaleMode ? 'Quick Sales Report'.tr : 'Sales Summary'.tr,
      body: Column(
        children: [
          // Radio buttons
          Padding(
            padding: isLargeScreen
                ? const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16.0)
                : const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Radio<bool>(
                  value: false,
                  groupValue: notifier.isQuickSaleMode,
                  onChanged: (bool? value) {
                    if (value != null) {
                      notifier.isQuickSaleMode = value;
                      notifier.fetchSalesReport();
                    }
                  },
                  activeColor: AppColors.primaryDarkColor,
                ),
              Text("Regular Sale".tr,

                  style: TextStyle(
                    fontSize: isLargeScreen ? 20 : 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: isLargeScreen ? 40 : 20),
                Radio<bool>(
                  value: true,
                  groupValue: notifier.isQuickSaleMode,
                  onChanged: (bool? value) {
                    if (value != null) {
                      notifier.isQuickSaleMode = value;
                      notifier.fetchSalesReport();
                    }
                  },
                  activeColor: AppColors.primaryDarkColor,
                ),
                Text("Quick Sale".tr,

                  style: TextStyle(
                    fontSize: isLargeScreen ? 20 : 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ReusableFilterWidget(
                showBranch: true,
                showEmployee: true,
                showCustomer: true,
                showSingleDate: true,
                showDateRange: false,
                selectedBranchId: selectedBranchId,
                selectedEmployeeId: selectedEmployeeId,
                selectedCustomerId: selectedCustomerId,
                selectedDate: selectedDate,
                selectedDateRange: selectedDateRange,

                branchList: branchList,
                employeeList: employeeList,
                customerList: customerList,
                // resultList: notifier.salesData,
                showItem: true,
                showCategory: true,

                onBranchChanged: (value) =>
                    setState(() => selectedBranchId = value),
                onEmployeeChanged: (value) =>
                    setState(() => selectedEmployeeId = value),
                onCustomerChanged: (value) =>
                    setState(() => selectedCustomerId = value),
                onDateChanged: (date) => setState(() => selectedDate = date),
                onDateRangeChanged: (range) =>
                    setState(() => selectedDateRange = range),
                type: ReportFilterType.branch,
              )),
          // Tab Bar Section
          Consumer<SaleSummaryNotifier>(
            builder: (context, notifier, _) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize:
                      isLargeScreen ? MainAxisSize.max : MainAxisSize.min,
                  children: [
_buildTabButton(context, 'Item-wise'.tr, 0, notifier),
                    if (!notifier.isQuickSaleMode)
                    _buildTabButton(context, 'Category-wise'.tr, 1, notifier),
_buildTabButton(context, 'Branch-wise'.tr, 2, notifier),
_buildTabButton(context, 'Employee-wise'.tr, 3, notifier),
_buildTabButton(context, 'Customer-wise'.tr, 4, notifier),
                    // _buildTabButton(context, 'Walk-in-customer', 5, notifier),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 2),
                  // Filter Container
                  Consumer<SaleSummaryNotifier>(
                    builder: (context, notifier, _) {
                      return Column(children: [
                        FilterContainer(
                          isAllBranch: loginData?.employeeRole == "Admin",
                          enableDateFilter: false,
                          enableDateRangeFilter: true,
                          enableTimeRangeFilter: false,
                          enableBranchFilter:
                              loginData?.employeeRole == "Admin",
                          selectedDate: notifier.selectedForGetDate,
                          selectedBranch: notifier.selectedBranchId,
                          onDateSelected: (selectedDate) {
                            notifier.selectedForGetDate = selectedDate;
                            notifier.fetchSalesReport();
                          },
                          onBranchSelected: (selectedBranchId) {
                            notifier.selectedBranchId = selectedBranchId;
                            notifier.fetchSalesReport();
                            notifier._loadEmployees();
                          },
                          onDateRangeSelected: (selectedDateRange) {
                            if (selectedDateRange != null) {
                              notifier.selectedDateRange = selectedDateRange;
                              notifier.fetchSalesReport();
                            }
                          },
                          onStartTimeSelected: (_) {},
                          onEndTimeSelected: (_) {},
                        ),

                        // Employee filter (only for item-wise and category-wise)
                        if (notifier.selectedType == 'item' ||
                            notifier.selectedType == 'category')
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
"Select Employee:".tr,                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 8),
                              ValueListenableBuilder<bool>(
                                valueListenable: ValueNotifier(
                                    notifier.employeeList.isNotEmpty),
                                builder: (context, isNotEmpty, _) {
                                  return CustomDropdown(
                                    searchableDropdown: false,
                                    labelText: "Select Employee:".tr,
                                    value: notifier.selectedEmployeeId,
                                    items: [
                                 {"id": "", "name": "All Employees".tr},
 // Default option
                                      if (isNotEmpty)
                                        ...notifier.employeeList
                                            .map((employee) {
                                          return {
                                            "id": employee['employee_id']
                                                .toString(),
                                            "name": employee['employee_name']
                                                    ?.toString() ??
                                                "N/A",
                                          };
                                        }).toList(),
                                    ],
                                    onChanged: (value) async {
                                      notifier.selectedEmployeeId = value;
                                      await notifier.fetchSalesReport();
                                    },
                                    enabled: isNotEmpty,
                                  );
                                },
                              ),

                              // Check for empty sales data
                              SizedBox(height: 20),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
"Search Customer:".tr,                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 8),
                                  Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: Colors.grey.shade300),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: TextField(
                                      controller:
                                          notifier.customerSearchController,
                                      decoration: InputDecoration(
hintText: 'Search by name'.tr,
                                        prefixIcon: Icon(Icons.search),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 14),
                                      ),
                                      onChanged: (value) {
                                        notifier.filterCustomers();
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              // if (notifier.employeeList.isEmpty)
                              //   NoDataFoundScreen(
                              //     imagePath: null,
                              //     title: "Oops! Nothing Here",
                              //     message: "No sales data available.",
                              //   )
                            ],
                          ),

                        // Customer-specific filters
                        if (notifier.selectedType == 'customer' ||
                            notifier.selectedType == 'walk-in-customer')
                          Column(
                            children: [
                              // Category dropdown
                              Column(
                                children: [
               
                                  const SizedBox(height: 16),
                                  // Search Customer field
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
"Search Customer:".tr,                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold),
                                      ),
                                      SizedBox(height: 8),
                                      Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                              color: Colors.grey.shade300),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: TextField(
                                          controller:
                                              notifier.customerSearchController,
                                          decoration: InputDecoration(
hintText: 'Search by name'.tr,
                                            prefixIcon: Icon(Icons.search),
                                            border: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 14),
                                          ),
                                          onChanged: (value) {
                                            notifier.filterCustomers();
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          )
                      ]);
                    },
                  ),
                  // Totals card
                  if (notifier.totals.isNotEmpty)
                    notifier.isQuickSaleMode
                        ? QuickSaleTotalsCard(totals: notifier.totals)
                        : RegularSaleTotalsCard(
                            totalCostPrice: notifier.totalCostPrice,
                            totalTotalSale: notifier.totalTotalSale,
                            totalProfit: notifier.totalProfit,
                          ),
                  // Data table
                  Consumer<SaleSummaryNotifier>(
                    builder: (context, notifier, _) {
                      if (notifier.isLoading) {
                        return Center(child: CircularProgressIndicator());
                      } else if (notifier.filteredSalesData.isEmpty) {
                        return NoDataFoundScreen(
                          imagePath: null,
title: "Oops! Nothing Here".tr,
message: "No sales data available.".tr,                        );
                      } else {
                        return SaleSummeryTable(notifier.selectedType);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tab Button Builder
  Widget _buildTabButton(BuildContext context, String text, int index,
      SaleSummaryNotifier notifier) {
    final bool isSelected = notifier.selectedType == _getTypeFromIndex(index);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: ElevatedButton(
        onPressed: () {
          notifier.selectedType = _getTypeFromIndex(index);
          notifier.fetchSalesReport();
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

  // Helper function to map tab index to type
  String _getTypeFromIndex(int index) {
    switch (index) {
      case 0:
        return 'item';
      case 1:
        return 'category';
      case 2:
        return 'branch';
      case 3:
        return 'employee';
      case 4:
        return 'customer';
      case 5:
        return 'Walk-in-Customer'.tr
;
      default:
        return 'item';
    }
  }
}

class RegularSaleTotalsCard extends StatelessWidget {
  final double totalCostPrice;
  final double totalTotalSale;
  final double totalProfit;
  const RegularSaleTotalsCard({
    required this.totalCostPrice,
    required this.totalTotalSale,
    required this.totalProfit,
  });
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Container(
      width: screenWidth * 1,
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 1),
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black,
          width: 0.5,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Totals',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDarkColor,
                ),
              ),
              const SizedBox(height: 10),
              _buildTotalItem(
                 'Total Cross sale:'.tr, totalCostPrice.toStringAsFixed(2)),
              _buildTotalItem(
                  'Total Net sale:'.tr, totalTotalSale.toStringAsFixed(2)),
              _buildTotalItem('Total Profit:'.tr, totalProfit.toStringAsFixed(2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotalItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}

class QuickSaleTotalsCard extends StatelessWidget {
  final Map<String, dynamic> totals;
  const QuickSaleTotalsCard({required this.totals});
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Container(
      width: screenWidth * 1,
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 1),
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black,
          width: 0.5,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Totals',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDarkColor,
                ),
              ),
              const SizedBox(height: 10),
              _buildTotalItem('Total sales:'.tr,
                  totals['total_profit'] ?? 'No Data'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotalItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}
class InventoryReportProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  List<Map<String, dynamic>> _inventoryData = [];
  String? _selectedBranchId;
  DateTime _selectedFromDate = DateTime.now();
  DateTime _selectedToDate = DateTime.now();

  bool get isLoading => _isLoading;
  List<Map<String, dynamic>> get inventoryData => _inventoryData;
  String? get selectedBranchId => _selectedBranchId;
  DateTime get selectedFromDate => _selectedFromDate;
  DateTime get selectedToDate => _selectedToDate;

  InventoryReportProvider() {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    _selectedFromDate = today;
    _selectedToDate = today;
    _selectedBranchId = null;
    Future.microtask(() => _fetchReportIfReady());
  }

  void resetSelectedDateRange() {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    _selectedFromDate = today;
    _selectedToDate = today;
    notifyListeners();
  }

  void setSelectedDateRange(DateTimeRange dateRange) {
    _selectedFromDate = dateRange.start;
    _selectedToDate = dateRange.end;
    notifyListeners();
    _fetchReportIfReady();
  }

  void setSelectedDate(DateTime date) {
    _selectedFromDate = date;
    _selectedToDate = date;
    notifyListeners();
    _fetchReportIfReady();
  }

  void setSelectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    _fetchReportIfReady();
  }

  void _fetchReportIfReady() {
    if (_selectedBranchId != null) {
      loadInventoryReport();
    } else {
      _inventoryData = [];
      notifyListeners();
    }
  }

  Future<void> loadInventoryReport() async {
    if (_selectedBranchId == null) {
      return;
    }

    _inventoryData = [];
    _isLoading = true;
    notifyListeners();

    try {
      final queryParameters = <String, dynamic>{
        'branch_id': _selectedBranchId,
        'from_date': DateFormat('yyyy-MM-dd').format(_selectedFromDate),
        'to_date': DateFormat('yyyy-MM-dd').format(_selectedToDate),
      };

      final response = await _apiService.get(
        endpoint: ApiBath.getinventoryReport,
        queryParameters: queryParameters,
      );

      if (response['success'] == true && response['data'] is List) {
        _inventoryData =
            (response['data'] as List).cast<Map<String, dynamic>>();
        if (_inventoryData.isNotEmpty) {}
      } else {
        _inventoryData = [];
      }
    } catch (error) {
      if (kDebugMode) {
        print('loadInventoryReport: Error fetching inventory report: $error');
      }
      ;
      _inventoryData = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

class InventoryReport extends StatefulWidget {
  const InventoryReport({super.key});

  @override
  State<InventoryReport> createState() => _InventoryReportState();
}

class _InventoryReportState extends State<InventoryReport> {
  UserModel? loginData;
  String _searchQuery = '';
  List<Map<String, dynamic>> filteredData = [];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    loginData = await SessionStorageService.getUserInfo();
    final notifier =
        Provider.of<InventoryReportProvider>(context, listen: false);
    notifier.resetSelectedDateRange();
    notifier.setSelectedBranchId(loginData?.branchId.toString());
    await Provider.of<BranchNotifier>(context, listen: false).loadBranches();
    final reportProvider =
        Provider.of<InventoryReportProvider>(context, listen: false);

    setState(() {
      filteredData = reportProvider.inventoryData;
    });
  }

  @override
  Widget build(BuildContext context) {
    final branchNotifier = Provider.of<BranchNotifier>(context);
    final reportProvider = Provider.of<InventoryReportProvider>(context);

    return PublicScaffold(
title: 'Inventory Report'.tr,
      isLoading: reportProvider.isLoading,
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: true,
            enableDateRangeFilter: false,
            enableTimeRangeFilter: false,
            enableBranchFilter: loginData?.employeeRole == 'Admin',
            selectedDate: reportProvider.selectedFromDate,
            selectedBranch: reportProvider.selectedBranchId,
            loginData: loginData,
            onDateSelected: (DateTime selectedDate) {
              reportProvider.setSelectedDate(selectedDate);
            },
            onDateRangeSelected: (DateTimeRange? selectedDateRange) {
              if (selectedDateRange != null) {
                reportProvider.setSelectedDateRange(selectedDateRange);
              }
            },
            onBranchSelected: (String? selectedBranchId) {
              reportProvider.setSelectedBranchId(selectedBranchId);
            },
            onStartTimeSelected: (TimeOfDay? selectedStartTime) {},
            onEndTimeSelected: (TimeOfDay? selectedEndTime) {},
          ),
          const SizedBox(height: 10),
          SearchWithQRField(
            items: reportProvider.inventoryData,
            onFiltered: (List<Map<String, dynamic>> newFilteredList) {
              setState(() {
                filteredData = newFilteredList;
              });
            },
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filteredData.isNotEmpty
                ? ListView.builder(
                    itemCount: filteredData.length,
                    itemBuilder: (context, index) {
                      final item = filteredData[index];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          childrenPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          title: Text(
"📦 ${item['item_name'] ?? 'Item Name'.tr}",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
"📊 Balance Stock:".tr + " ${item['balance_stock'] ?? 0}",
                            style: TextStyle(
                              color: AppColors.primaryDarkColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          children: [
                            const Divider(thickness: 1),
                            _buildDetailRow(
                               "Opening Stock:".tr, item['opening_stock'] ?? 0,),
                            _buildDetailRow("Purchased Stock:".tr, item['purchased_stock'] ?? 0,),
                            _buildDetailRow(
                               "Added Stock:".tr, item['added_stock'] ?? 0,),
                            _buildDetailRow("Sale:".tr, item['sale'] ?? 0,),
                            _buildDetailRow("Adjustment Minus:".tr, item['adjustment_minus'] ?? 0,),
                            _buildDetailRow(
                               "Sale Return:".tr, item['sale_return'] ?? 0,),
                            _buildDetailRow(
                              "Transfer In:".tr, item['transfer_in'] ?? 0,),
                            _buildDetailRow(
                                "Transfer Out:".tr, item['transfer_out'] ?? 0,),
                            _buildDetailRow(
                              "Balance Stock:".tr, item['balance_stock'] ?? 0,),
                          ],
                        ),
                      );
                    },
                  )
                : reportProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    :  NoDataFoundScreen(
                        imagePath: null,
title: "Oops! No Inventory Data Yet".tr,
message: "Start managing your inventory and track your stock efficiently!".tr,
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(value?.toString() ?? '0'),
        ],
      ),
    );
  }
}

class ReusableDataTable extends StatelessWidget {
  final List<String> columnNames;
  final List<List<dynamic>> rowValues;
  final Color? headerColor;
  final Color? rowColor;
  final Color? alternateRowColor;

  const ReusableDataTable({
    Key? key,
    required this.columnNames,
    required this.rowValues,
    this.headerColor,
    this.rowColor,
    this.alternateRowColor,
  }) : super(key: key);

  @override
  Widget build(Context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowColor:
              WidgetStateProperty.all(headerColor ?? const Color(0xFF21409a)),
          columns: columnNames
              .map((colName) => DataColumn(
                    label: Text(
                      colName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ))
              .toList(),
          rows: List.generate(rowValues.length, (index) {
            final rowData = rowValues[index];
            return DataRow(
              color: WidgetStateProperty.all(
                index.isEven
                    ? (rowColor ?? Colors.white)
                    : (alternateRowColor ?? Colors.grey.shade200),
              ),
              cells: rowData
                  .map((cellValue) => DataCell(
                        Center(
                          child: Text(
                            cellValue.toString(),
                            textAlign: TextAlign.center,
style: cellValue.toString() == 'OK'.tr
                                ? const TextStyle(color: Colors.green)
                                : cellValue.toString() == 'Low Stock'
                                    ? const TextStyle(color: Colors.red)
                                    : null,
                          ),
                        ),
                      ))
                  .toList(),
            );
          }),
        ),
      ),
    );
  }
}

class BarChartWidget extends StatelessWidget {
  final List<BarChartItem> items;
  final double? maxValue;
  final String? title;
  final bool showValuesOnBars;
  final bool showLegend;
  final double barHeight;
  final double spacing;

  const BarChartWidget({
    super.key,
    required this.items,
    this.maxValue,
    this.title,
    this.showValuesOnBars = true,
    this.showLegend = true,
    this.barHeight = 14,
    this.spacing = 20,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveMaxValue = maxValue ?? _calculateMaxValue();
    final hasTitle = title != null && title!.isNotEmpty;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasTitle) ...[
              Text(
                title!,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
            ],
            Column(
              children: items
                  .map((item) => _buildBarItem(item, effectiveMaxValue))
                  .toList(),
            ),
            if (showLegend) ...[
              const SizedBox(height: 16),
              _buildLegend(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBarItem(BarChartItem item, double maxValue) {
    final barWidthFactor = maxValue > 0 ? (item.value.abs() / maxValue) : 0.0;
    final isNegative = item.value < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              item.label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (showValuesOnBars)
              Text(
                item.formattedValue,
                style: TextStyle(
                  color: isNegative ? Colors.red : Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Container(
                  width: constraints.maxWidth,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  width: constraints.maxWidth * barWidthFactor,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: isNegative ? Colors.red[300] : item.color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            );
          },
        ),
        SizedBox(height: spacing),
      ],
    );
  }

  Widget _buildLegend() {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: items.map((item) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 8),
            Text(item.label),
          ],
        );
      }).toList(),
    );
  }

  double _calculateMaxValue() {
    if (items.isEmpty) return 0.0;
    return items.map((e) => e.value.abs()).reduce((a, b) => a > b ? a : b);
  }
}

enum ValueFormat { currency, percentage }

class BarChartItem {
  final String label;
  final double value;
  final Color color;
  final String formattedValue;

  BarChartItem({
    required this.label,
    required this.value,
    required this.color,
    String? formattedValue,
    ValueFormat format = ValueFormat.currency,
  }) : formattedValue = formattedValue ?? _defaultFormat(value, format);

  static String _defaultFormat(double value, ValueFormat format) {
    switch (format) {
      case ValueFormat.currency:
        return '₹${value.toStringAsFixed(2)}';
      case ValueFormat.percentage:
        return '${value.toStringAsFixed(2)}%';
    }
  }
}

class RevenueReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? apiResponse;
  double totalRevenue = 0.00;
  double ProductLoss = 0.00;
  double totalExpense = 0.00;
  double balance = 0.00;
  double CreditAmount = 0.00;
  double refund = 0.00;
  double totalpayment = 0.00;
  double totalPurchase = 0.00;
  double totalStockPurchases = 0.00;
  DateTimeRange? _selectedDateRange;
  String? _selectedBranchId;
  double totalAdvanceAmount = 0.00;
  double totalOrderBalanceAmount = 0.00;

  double totalDiscountPercentage = 0.00;
  double totalDiscountAmount = 0.00;

  UserModel? _currentUser;
  List<Map<String, dynamic>> _branches = [];

  DateTimeRange? get selectedDateRange => _selectedDateRange;
  String? get selectedBranchId => _selectedBranchId;
  UserModel? get currentUser => _currentUser;
  List<Map<String, dynamic>> get branches => _branches;

  RevenueReportNotifier() {
    final today = DateTime.now();
    _selectedDateRange = DateTimeRange(start: today, end: today);
    loadUserAndBranches();
  }

  set selectedDateRange(DateTimeRange? dateRange) {
    if (dateRange != null) {
      _selectedDateRange = dateRange;
      notifyListeners();
      _fetchRevenueReportIfReady();
    }
  }

  set selectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    _fetchRevenueReportIfReady();
  }

  Future<void> loadUserAndBranches() async {
    _currentUser = await SessionStorageService.getUserInfo();

    if (_currentUser?.employeeRole == "Admin") {
      await _loadAllBranches();
      _selectedBranchId = "";
    } else {
      _selectedBranchId = _currentUser?.branchId.toString();
    }

    notifyListeners();
    _fetchRevenueReportIfReady();
  }

  Future<void> _loadAllBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      _branches =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print("Error fetching branches: $e");
        print("StackTrace: $stackTrace");
      }
    }
  }

  void _fetchRevenueReportIfReady() {
    if (_selectedBranchId != null && _selectedDateRange != null) {
      loadRevenueReport();
    }
  }

  void resetSelectedDateRange() {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    _selectedDateRange = DateTimeRange(start: today, end: today);
    notifyListeners();
  }

  Future<void> loadRevenueReport() async {
    if (_selectedBranchId == null || _selectedDateRange == null) return;
    try {
      String fromDate =
          DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start);
      String toDate = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end);
      final response = await _apiService.get(
        endpoint: ApiBath.getrevenue,
        queryParameters: {
          'branch_id': _selectedBranchId!,
          'from_date': fromDate,
          'to_date': toDate,
          'saleType': 'quick_sale',
        },
      );
      apiResponse = response;
      if (response == null || response['data'] == null) {
        resetData();
      } else {
        final data = response['data'];
        totalRevenue =
            double.tryParse(data['total_revenue'].toString()) ?? 0.00;
        totalExpense =
            double.tryParse(data['total_expense'].toString()) ?? 0.00;
        balance = double.tryParse(data['balance'].toString()) ?? 0.00;
        CreditAmount = double.tryParse(data['creditAmount'].toString()) ?? 0.00;
        refund = double.tryParse(data['total_refund'].toString()) ?? 0.00;
        totalPurchase =
            double.tryParse(data['total_general_purchase'].toString()) ?? 0.00;
        ProductLoss =
            double.tryParse(data['total_loss_value'].toString()) ?? 0.00;
        totalStockPurchases =
            double.tryParse(data['total_stock_purchase'].toString()) ?? 0.00;
        totalpayment =
            double.tryParse(data['total_order_payment_amount'].toString()) ??
                0.00;
        // Newly added
        // totalDiscountPercentage =
        //     double.tryParse(data['total_discount_percentage'].toString()) ?? 0.00;
        totalDiscountAmount =
            double.tryParse(data['total_discount_amount'].toString()) ?? 0.00;
        totalAdvanceAmount =
            double.tryParse(data['total_advance_amount'].toString()) ?? 0.00;
        totalOrderBalanceAmount =
            double.tryParse(data['total_order_balance_amount'].toString()) ??
                0.00;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print("Error fetching revenue report: $e");
        print("StackTrace: $stackTrace");
      }
    } finally {
      notifyListeners();
    }
  }

  void resetData() {
    totalRevenue = 0.00;
    totalExpense = 0.00;
    totalPurchase = 0.00;
    ProductLoss = 0.00;
    totalStockPurchases = 0.00;
    balance = 0.00;
    refund = 0.00;
    totalpayment = 0.00;
    totalAdvanceAmount = 0.00;
    totalOrderBalanceAmount = 0.00;
    CreditAmount = 0.00;

    // Reset new fields
    totalDiscountPercentage = 0.00;
    totalDiscountAmount = 0.00;

    notifyListeners();
  }
}

class RevenueReportScreen extends StatefulWidget {
  const RevenueReportScreen({super.key});

  @override
  State<RevenueReportScreen> createState() => _RevenueReportScreenState();
}

class _RevenueReportScreenState extends State<RevenueReportScreen> {
  UserModel? loginData;

  @override
  void initState() {
    super.initState();
    final notifier = Provider.of<RevenueReportNotifier>(context, listen: false);
    notifier.resetSelectedDateRange();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier =
          Provider.of<RevenueReportNotifier>(context, listen: false);
      notifier.resetSelectedDateRange();
      notifier.loadUserAndBranches();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<RevenueReportNotifier>(context);

    return PublicScaffold(
title: "Revenue".tr,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilterContainer(
              enableDateFilter: false,
              enableDateRangeFilter: true,
              enableTimeRangeFilter: false,
              enableBranchFilter: false,
              selectedDate: DateTime.now(),
              selectedBranch: notifier.selectedBranchId,
              onDateSelected: (DateTime selectedDate) {},
              onDateRangeSelected: (DateTimeRange? selectedDateRange) {
                notifier.selectedDateRange = selectedDateRange;
              },
              onBranchSelected: (String? selectedBranchId) {},
              onStartTimeSelected: (TimeOfDay? selectedStartTime) {},
              onEndTimeSelected: (TimeOfDay? selectedEndTime) {},
            ),
            if (notifier.currentUser?.employeeRole == "Admin")
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 1.0, vertical: 8),
                child: CustomDropdown(
                  searchableDropdown: false,
                  labelText: 'select_branch'.tr,
                  value: notifier.selectedBranchId,
                  items: [
                    {"id": "", "name": 'all_branches'.tr},
                    ...notifier.branches.map((branch) {
                      return {
                        "id": branch['branch_id'].toString(),
                        "name": branch['branch_name']?.toString() ??
                            "Unknown Branch",
                      };
                    }).toList(),
                  ],
                  onChanged: (value) {
                    notifier.selectedBranchId = value;
                  },
                ),
              ),
            const SizedBox(height: 24),
            if (notifier.selectedBranchId != null &&
                notifier.selectedDateRange != null)
              _buildRevenueSummary(notifier),
            if (notifier.selectedBranchId == null ||
                notifier.selectedDateRange == null)
               Padding(
                padding: EdgeInsets.only(top: 16.0),
                child: Text(
  "Please select a branch and date range to load the report.".tr,
                  style: TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueSummary(RevenueReportNotifier notifier) {
    final items = [
      BarChartItem(
label: "Revenue".tr,
        value: notifier.totalRevenue,
        color: Colors.green, // Income - bright green
      ),
      BarChartItem(
label: "Advance Amount for Order".tr,
        value: notifier.totalAdvanceAmount,
        color: Colors.teal.shade400,
      ),
      BarChartItem(
label: "Balance Amount For Order".tr,
        value: notifier.totalpayment,
        color: Colors.lightBlue, // Payment - bright blue
      ),
      // BarChartItem(
      //   label: "Amount Received For Order",
      //   value: notifier.totalpayment,
      //   color: Colors.lightBlue, // Payment - bright blue
      // ),
      BarChartItem(
label: "Expenses".tr,
        value: notifier.totalExpense,
        color: Colors.pink, // Expenses - clear red
      ),
      BarChartItem(
label: "Stock Purchases".tr,
        value: notifier.totalStockPurchases,
        color: Colors.orange, // Inventory - warm tone
      ),
      BarChartItem(
label: "General Purchases".tr,
        value: notifier.totalPurchase,
        color: Colors.deepOrange, // Operating costs
      ),
      BarChartItem(
label: "Product Loss".tr,
        value: notifier.ProductLoss,
        color: Colors.grey, // Loss - neutral gray
      ),
      BarChartItem(
label: "Refund".tr,
        value: notifier.refund,
        color: Colors.red, // Refund - gentle, visible
      ),
      BarChartItem(
label: "Discount Amount".tr,
        value: notifier.totalDiscountAmount,
        color: Colors.yellow.shade400,
      ),
      BarChartItem(
label: "Credit".tr,
        value: notifier.CreditAmount,
        color: Colors.blue, // Net value
      ),
      BarChartItem(
label: "Credit".tr,
        value: notifier.balance,
        color: Colors.purple, // Net value
      ),

      // Newly added
      // BarChartItem(
      //   label: "Discount (%)",
      //   value: notifier.totalDiscountPercentage,
      //   color: Colors.brown,
      // ),
    ];

    return Column(
      children: [
       Text("Revenue Summary".tr,

          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white, // Title text for dark background
          ),
        ),
        const SizedBox(height: 16),
        BarChartWidget(
          items: items,
          title: null,
          spacing: 36,
        ),
      ],
    );
  }
}

class TransactionReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  int cashCount = 0;
  double cashTotal = 0.0;
  int upiCount = 0;
  double upiTotal = 0.0;
  int creditCount = 0;
  double creditTotal = 0.0;
  int refundsCount = 0;
  double refundsTotal = 0.0;
  double totalReceived = 0.0;
  double totalOutstanding = 0.0;
  double paidTotal = 0.0;
  double pendingTotal = 0.0;

  DateTime _selectedForGetDate = DateTime.now();
  DateTimeRange? _selectedDateRange;
  String? _selectedBranchId;
  String? _selectedStaffId;
  bool _isLoadingCashiers = false;
  List<Map<String, dynamic>> _cashierList = [];

  UserModel? _currentUser;
  List<Map<String, dynamic>> _branches = [];

  DateTime get selectedForGetDate => _selectedForGetDate;
  DateTimeRange? get selectedDateRange => _selectedDateRange;
  String? get selectedBranchId => _selectedBranchId;
  String? get selectedStaffId => _selectedStaffId;
  bool get isLoadingCashiers => _isLoadingCashiers;
  List<Map<String, dynamic>> get cashierList => _cashierList;
  UserModel? get currentUser => _currentUser;
  List<Map<String, dynamic>> get branches => _branches;

  TransactionReportNotifier() {
    final today = DateTime.now();
    final yesterday = DateTime.now();
    _selectedDateRange = DateTimeRange(start: today, end: today);
    loadUserAndBranches();
  }

  Future<void> loadUserAndBranches() async {
    _currentUser = await SessionStorageService.getUserInfo();

    if (_currentUser?.employeeRole == "Admin") {
      await _loadAllBranches();
      _selectedBranchId = "";
    } else {
      _selectedBranchId = _currentUser?.branchId.toString();
    }

    await _loadCashiers(); // Load staff list

    loadTransactionReport();
    notifyListeners();
    // _fetchTransactionIfReady();
  }

  Future<void> _loadAllBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      _branches =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      ;
    }
  }

  Future<void> _loadCashiers() async {
    _isLoadingCashiers = true;
    notifyListeners();

    try {
      final response = await _apiService
          .get(endpoint: ApiBath.get_cashier_list, queryParameters: {
        if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty)
          'branch_id': _selectedBranchId
      });

      if (response['success'] == true) {
        _cashierList =
            (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        if (_selectedStaffId != null &&
            _selectedStaffId!.isNotEmpty &&
            !_cashierList
                .any((e) => e['employee_id'].toString() == _selectedStaffId)) {
          _selectedStaffId = "";
        }
      } else {
        debugPrint('Failed to load cashiers: ${response['message']}');
      }
    } catch (e) {
      debugPrint('Error loading cashiers'.tr + ': $e',);
    } finally {
      _isLoadingCashiers = false;
      notifyListeners();
    }
  }

  void setSelectedDateRange(DateTimeRange? dateRange) {
    if (dateRange != null) {
      _selectedDateRange = dateRange;
      loadTransactionReport();
      notifyListeners();
      // _fetchTransactionIfReady();
    }
  }

  void setSelectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    _loadCashiers();
    loadTransactionReport(); // Reload cashiers based on selected branch
    notifyListeners();
    // _fetchTransactionIfReady();
  }

  void setSelectedStaffId(String? staffId) {
    _selectedStaffId = staffId;
    loadTransactionReport();
    notifyListeners();
    // _fetchTransactionIfReady();
  }

  // void _fetchTransactionIfReady() {
  //   if (_selectedDateRange != null) {
  //   // if (_selectedBranchId != null && _selectedDateRange != null) {
  //     loadTransactionReport();
  //   }
  // }

  Future<void> loadTransactionReport() async {
    // if (_selectedBranchId == null || _selectedDateRange == null) return;

    try {
      String fromDate =
          DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start);
      String toDate = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end);

      final Map<String, dynamic> queryParams = {
        if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty)
          'branch_id': _selectedBranchId,
        if (_selectedStaffId != null && _selectedStaffId!.isNotEmpty)
          'employee_id': _selectedStaffId,
        'from_date': fromDate,
        'to_date': toDate,
      };

      final response = await _apiService.get(
        endpoint: ApiBath.gettransactionreport,
        queryParameters: queryParams,
      );

      if (response == null ||
          response['data'] == null ||
          response['data'] is! Map<String, dynamic>) {
        resetData();
      } else {
        final data = response['data'] as Map<String, dynamic>;

        cashCount =
            int.tryParse(data['cash']?['count']?.toString() ?? '0') ?? 0;
        cashTotal =
            double.tryParse(data['cash']?['total']?.toString() ?? '0.0') ?? 0.0;

        upiCount = int.tryParse(data['upi']?['count']?.toString() ?? '0') ?? 0;
        upiTotal =
            double.tryParse(data['upi']?['total']?.toString() ?? '0.0') ?? 0.0;

        creditCount =
            int.tryParse(data['credit']?['count']?.toString() ?? '0') ?? 0;
        creditTotal =
            double.tryParse(data['credit']?['total']?.toString() ?? '0.0') ??
                0.0;

        refundsCount =
            int.tryParse(data['refunds']?['count']?.toString() ?? '0') ?? 0;
        refundsTotal =
            double.tryParse(data['refunds']?['total']?.toString() ?? '0.0') ??
                0.0;

        totalReceived =
            double.tryParse(data['total_received']?.toString() ?? '0.0') ?? 0.0;
        pendingTotal = double.tryParse(
                data['credit_log']?['pending_total']?.toString() ?? '0.0') ??
            0.0;
        paidTotal = double.tryParse(
                data['credit_log']?['paid_total']?.toString() ?? '0.0') ??
            0.0;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print("Error fetching transaction report: $e");
        print("StackTrace: $stackTrace");
      }
    } finally {
      notifyListeners();
    }
  }

  void resetData() {
    cashCount = 0;
    cashTotal = 0.0;
    upiCount = 0;
    upiTotal = 0.0;
    creditCount = 0;
    creditTotal = 0.0;
    refundsCount = 0;
    refundsTotal = 0.0;
    totalReceived = 0.0;
    totalOutstanding = 0.0;
    paidTotal = 0.0;
    pendingTotal = 0.0;
    notifyListeners();
  }
}

class TransactionReportScreen extends StatefulWidget {
  const TransactionReportScreen({super.key});

  @override
  State<TransactionReportScreen> createState() =>
      _TransactionReportScreenState();
}

class _TransactionReportScreenState extends State<TransactionReportScreen> {
  @override
  void initState() {
    super.initState();
    loadInitialData();
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   final notifier =
    //   Provider.of<TransactionReportNotifier>(context, listen: false);
    //   notifier.loadUserAndBranches();
    // });
  }

  Future<void> loadInitialData() async {
    final notifier =
        Provider.of<TransactionReportNotifier>(context, listen: false);
    setState(() {
      final today = DateTime.now();
      final yesterday = DateTime.now();

      notifier._selectedDateRange = DateTimeRange(start: today, end: today);
    });
    await notifier.loadUserAndBranches();
    notifier.loadTransactionReport();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<TransactionReportNotifier>(context);

    return PublicScaffold(
      title: "Transactions".tr,      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: false,
            selectedDate: notifier.selectedForGetDate,
            selectedBranch: notifier.selectedBranchId,
            loginData: notifier.currentUser,
            onDateSelected: (DateTime selectedDate) {
              notifier.setSelectedDateRange(
                  DateTimeRange(start: selectedDate, end: selectedDate));
            },
            onDateRangeSelected: (DateTimeRange? selectedDateRange) {
              notifier.setSelectedDateRange(selectedDateRange);
            },
            onBranchSelected: (String? selectedBranchId) {},
            onStartTimeSelected: (TimeOfDay? selectedStartTime) {},
            onEndTimeSelected: (TimeOfDay? selectedEndTime) {},
          ),

          // Branch Dropdown for Admin
          if (notifier.currentUser?.employeeRole == "Admin")
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.0, vertical: 8),
              child: CustomDropdown(
                searchableDropdown: false,
                labelText: 'select_branch'.tr,
                value: notifier.selectedBranchId,
                items: [
                  {"id": "", "name": 'all_branches'.tr},
                  ...notifier.branches.map((branch) {
                    return {
                      "id": branch['branch_id'].toString(),
                      "name":
                          branch['branch_name']?.toString() ?? "Unknown Branch",
                    };
                  }).toList(),
                ],
                onChanged: (value) {
                  notifier.setSelectedBranchId(value);
                },
              ),
            ),

          // Staff / Cashier Dropdown for Admin
          if (notifier.currentUser?.employeeRole == "Admin")
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.0, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Text("Select Staff:".tr,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  notifier.isLoadingCashiers
                      ? const Center(child: CircularProgressIndicator())
                      : CustomDropdown(
                          searchableDropdown: false,
                          labelText: "Select Staff:".tr,
                          value: notifier.selectedStaffId,
                          items: [
                            {"id": "", "name": "All Staff".tr},
                            ...notifier.cashierList.map((staff) {
                              return {
                                "id": staff['employee_id'].toString(),
                                "name":
                                    staff['employee_name']?.toString() ?? "N/A",
                              };
                            }).toList(),
                          ],
                          onChanged: (value) {
                            notifier.setSelectedStaffId(value);
                          },
                        ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  "Collected Amount".tr
,
                  "₹${notifier.totalReceived.toStringAsFixed(2)}",
                  Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSummaryCard(
"Pending Amount".tr,
                  "₹${notifier.pendingTotal.toStringAsFixed(2)}",
                  Colors.red,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Transaction Chart
          _buildTransactionSummary(notifier),
        ],
      ),
    );
  }

  Widget _buildTransactionSummary(TransactionReportNotifier notifier) {
    final items = [
      BarChartItem(
        label: "Cash".tr,
        value: notifier.cashTotal,
        color: Colors.blue,
      ),
      BarChartItem(
label: "UPI".tr,
        value: notifier.upiTotal,
        color: Colors.orange,
      ),
      BarChartItem(
label: "Refunds".tr,
        value: notifier.refundsTotal,
        color: Colors.red,
      ),
    ];

    return BarChartWidget(
title: "Transaction Summary".tr,
      items: items,
      spacing: 20,
    );
  }

  Widget _buildSummaryCard(String title, String amount, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              amount,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StockPurchaseReportProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> stockPurchaseList = [];
  List<Map<String, dynamic>> vendorList = [];
  String? _selectedBranchId;
  DateTimeRange? _selectedDateRange;
  String? _selectedVendorId = '';
  bool isLoading = false;

  DateTimeRange? get selectedDateRange => _selectedDateRange;
  String? get selectedBranchId => _selectedBranchId;
  String? get selectedVendorId => _selectedVendorId;

  set selectedDateRange(DateTimeRange? range) {
    _selectedDateRange = range;
    notifyListeners();
    _loadStockPurchaseIfReady();
  }

  set selectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    _loadStockPurchaseIfReady();
  }

  set selectedVendorId(String? vendorId) {
    _selectedVendorId = vendorId;
    notifyListeners();
    _loadStockPurchaseIfReady();
  }

  Future<void> listVendors() async {
    try {
      isLoading = true;
      notifyListeners();
      final response = await _apiService.get(endpoint: ApiBath.listVendors);
      vendorList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error fetching vendors: ${e.toString()}',
        type: ToastType.danger,
      );
      debugPrint('Error: $e\n$stackTrace');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _loadStockPurchaseIfReady() {
    if (selectedBranchId != null && _selectedDateRange != null) {
      loadStockPurchaseReport();
    }
  }

  Future<void> loadStockPurchaseReport() async {
    if (_selectedDateRange == null) return;
    try {
      final queryParameters = <String, dynamic>{
        'from_date': DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start),
        'to_date': DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end),
      };
      if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty) {
        queryParameters['branch_id'] = _selectedBranchId!;
      }
      if (_selectedVendorId != null && _selectedVendorId!.isNotEmpty) {
        queryParameters['vendor_id'] = _selectedVendorId!;
      }
      final response = await _apiService.get(
        endpoint: ApiBath.getStockPurchaseReport,
        queryParameters: queryParameters,
      );
      stockPurchaseList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading stock purchase report: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      notifyListeners();
    }
  }
}

class StockPurchaseReportScreen extends StatefulWidget {
  const StockPurchaseReportScreen({super.key});

  @override
  State<StockPurchaseReportScreen> createState() =>
      _StockPurchaseReportScreenState();
}

class _StockPurchaseReportScreenState extends State<StockPurchaseReportScreen> {
  bool isLoading = false;
  UserModel? loginData;
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
  List<Map<String, dynamic>> filteredList = [];

  @override
  void initState() {
    super.initState();
    _initializeData();
    _searchController.addListener(() {
      setState(() {
        searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    loginData = await SessionStorageService.getUserInfo();
    final reportProvider =
        Provider.of<StockPurchaseReportProvider>(context, listen: false);
    final branchNotifier = Provider.of<BranchNotifier>(context, listen: false);
    await branchNotifier.loadBranches();
    await reportProvider.listVendors();
    final now = DateTime.now();
    reportProvider.selectedDateRange = DateTimeRange(start: now, end: now);
    if (loginData != null) {
      if (loginData!.employeeRole == "Admin") {
        reportProvider.selectedBranchId = "";
      } else {
        final branchId = loginData?.branchId.toString();
        if (branchId != null) {
          reportProvider.selectedBranchId = branchId;
        }
      }
    }
    reportProvider.selectedVendorId = '';
    await _loadStockPurchase();
  }

  Future<void> _loadStockPurchase() async {
    final reportProvider =
        Provider.of<StockPurchaseReportProvider>(context, listen: false);
    try {
      setState(() => isLoading = true);
      await reportProvider.loadStockPurchaseReport();
      setState(() {
        filteredList = reportProvider.stockPurchaseList;
      });
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading stock purchase report: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportProvider = Provider.of<StockPurchaseReportProvider>(context);
    final isAdmin = loginData?.employeeRole == 'Admin';

    return PublicScaffold(
      title: "Stock Purchase Report".tr,
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: isAdmin,
            isAllBranch: isAdmin,
            selectedDate: null,
            selectedBranch: reportProvider.selectedBranchId,
            loginData: loginData,
            onDateSelected: (_) {},
            onDateRangeSelected: (DateTimeRange? selectedDateRange) {
              reportProvider.selectedDateRange = selectedDateRange;
            },
            onBranchSelected: (String? selectedBranchId) {
              reportProvider.selectedBranchId = selectedBranchId;
            },
            onStartTimeSelected: (_) {},
            onEndTimeSelected: (_) {},
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: CustomDropdown(
labelText: 'Select Vendor'.tr,
                    value: reportProvider.selectedVendorId,
                    items: [
                      {'id': '', 'name': 'All Vendors'.tr},
                      ...reportProvider.vendorList
                          .map<Map<String, String>>((vendor) {
                        return {
                          'id': vendor['vendor_id'].toString(),
                          'name': vendor['vendor_name']?.toString() ??
                              'Unknown Vendor'
                        };
                      }).toList(),
                    ],
                    onChanged: (value) {
                      reportProvider.selectedVendorId = value;
                    },
                    searchableDropdown: false,
                  ),
                ),
              ],
            ),
          ),
          SearchWithQRField(
            items: reportProvider.stockPurchaseList,
            onFiltered: (List<Map<String, dynamic>> newFilteredList) async {
              // setState(() {
              setState(() {
                filteredList = newFilteredList;
              });
              // });
            },
          ),

          Expanded(
            child: isLoading || reportProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredList.isEmpty
                    ?  NoDataFoundScreen(
                        imagePath: null,
title: "Oops! Nothing Here".tr,
                        message:
                            "No stock purchases are available for the selected filters.",
                      )
                    : ListView.builder(
                        itemCount: filteredList.length,
                        padding: const EdgeInsets.all(12),
                        itemBuilder: (context, index) {
                          final purchase = filteredList[index];
                          final itemName =
                              purchase['item_name'] ?? 'Unknown Item';
                          final stock =
                              purchase['purchased_stock']?.toString() ?? '0';
                          final purchaseDate =
                              purchase['purchase_date'] ?? 'N/A';
                          final branchName =
                              purchase['branch_name'] ?? 'Unknown Branch';
                          final vendorName = purchase['vendor_name'] ?? '';
                          final vendorCompany =
                              purchase['vendor_company_name'] ?? '-';

                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 3,
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ExpansionTile(
                              tilePadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              title: Text(
                                "📦 $itemName",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              subtitle: Text(
                                "🔢 Purchased Stock: $stock",
                                style: const TextStyle(
                                    fontSize: 14, color: Colors.black87),
                              ),
                              childrenPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              children: [
                                Row(
                                  children: [
Text("🗓 Date: ".tr,
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    Text(purchaseDate),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
Text("🏪 Branch: ".tr,
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    Text(branchName),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
Text("🤝 Vendor: ".tr,
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    Expanded(
                                        child: Text(
                                            "$vendorName ($vendorCompany)")),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          )

          // Expanded(
          //   child: isLoading || reportProvider.isLoading
          //       ? Center(child: CircularProgressIndicator())
          //       : filteredList.isEmpty
          //       ? NoDataFoundScreen(
          //     imagePath: null,
          //     title: "Oops! Nothing Here",
          //     message: "No stock purchases are available for the selected filters.",
          //   )
          //       : ReusableDataTable(
          //     columnNames: ['Date', 'Branch Name', 'Vendor', 'Item', 'Quantity'],
          //     rowValues: filteredList.map((purchase) {
          //       return [
          //         purchase['purchase_date'] ?? 'N/A',
          //         "${purchase['branch_name'] ?? 'Unknown'}",
          //         "${purchase['vendor_name'] ?? ''} (${purchase['vendor_company_name'] ?? '-'})",
          //         "${purchase['item_name'] ?? 'Unknown'}",
          //         "${purchase['purchased_stock'] ?? '0'}",
          //       ];
          //     }).toList(),
          //   ),
          // ),
        ],
      ),
    );
  }
}

class CreditReportProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  List<Map<String, dynamic>> _creditData = [];
  String? _selectedBranchId;
  String? _selectedStaffId;
  DateTime _selectedFromDate = DateTime.now();
  DateTime _selectedToDate = DateTime.now();
  String _paymentStatus = 'paid'; // Default to paid tab
  List<Map<String, dynamic>> _cashierList = [];
  bool _isLoadingCashiers = false;

  bool get isLoading => _isLoading;

  List<Map<String, dynamic>> get creditData => _creditData;

  String? get selectedBranchId => _selectedBranchId;

  String? get selectedStaffId => _selectedStaffId;

  DateTime get selectedFromDate => _selectedFromDate;

  DateTime get selectedToDate => _selectedToDate;

  String get paymentStatus => _paymentStatus;

  List<Map<String, dynamic>> get cashierList => _cashierList;

  bool get isLoadingCashiers => _isLoadingCashiers;

  CreditReportProvider() {
    final today = DateTime.now();
    final yesterday = DateTime.now();
    _selectedFromDate = today;
    _selectedToDate = today;
    _selectedBranchId = null;
    _selectedStaffId = null;
    Future.microtask(() {
      _fetchReportIfReady();
      _loadCashiers();
    });
  }

  void setPaymentStatus(String status) {
    if (_paymentStatus != status) {
      _paymentStatus = status;
      notifyListeners();
      _fetchReportIfReady();
    }
  }

  void setSelectedDateRange(DateTimeRange dateRange) {
    _selectedFromDate = dateRange.start;
    _selectedToDate = dateRange.end;
    notifyListeners();
    _fetchReportIfReady();
  }

  void setSelectedBranchId(String? branchId) {
    if (_selectedBranchId != branchId) {
      _selectedBranchId = branchId;
      notifyListeners();
      _fetchReportIfReady();
    }
  }

  void setSelectedStaffId(String? staffId) {
    if (_selectedStaffId != staffId) {
      _selectedStaffId = staffId;
      notifyListeners();
      _fetchReportIfReady();
    }
  }

  void _fetchReportIfReady() {
    if (_selectedBranchId != null) {
      loadCreditReport();
    } else {
      _creditData = []; // Clear data when filters are invalid
      notifyListeners();
    }
  }

  Future<void> _loadCashiers() async {
    _isLoadingCashiers = true;
    notifyListeners();

    try {
      final response = await _apiService.get(
        endpoint: ApiBath.get_cashier_list,
      );

      if (response['success'] == true) {
        _cashierList =
            (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } else {
        debugPrint('Failed to load cashiers: ${response['message']}');
      }
    } catch (e) {
      debugPrint('Error loading cashiers'.tr + ': $e',);
    } finally {
      _isLoadingCashiers = false;
      notifyListeners();
    }
  }

  Future<void> loadCreditReport() async {
    if (_selectedBranchId == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      final queryParameters = {
        'branch_id': _selectedBranchId,
        'from_date': DateFormat('yyyy-MM-dd').format(_selectedFromDate),
        'to_date': DateFormat('yyyy-MM-dd').format(_selectedToDate),
        'payment_status': _paymentStatus,
        if (_selectedStaffId != null && _selectedStaffId!.isNotEmpty)
          'employee_id': _selectedStaffId,
      };

      final response = await _apiService.get(
        endpoint: ApiBath.creditreport,
        queryParameters: queryParameters,
      );

      debugPrint('Full API Response: ${jsonEncode(response)}');

      if (response['success'] == true) {
        // Remove the nested success check - the data is directly in the response
        final List<dynamic> dataList = response['data'] ?? [];
        debugPrint('Valid data received: ${dataList.length} items');

        _creditData = dataList
            .whereType<Map>()
            .map((e) => e.map((key, value) => MapEntry(key.toString(), value)))
            .toList();

        debugPrint(
            'First item in transformed data: ${_creditData.isNotEmpty ? _creditData.first : null}');
      } else {
        debugPrint('API returned success=false');
        _creditData = []; // Clear data if the API call fails
      }
    } catch (error) {
      debugPrint('Error loading credit report: $error');
      _creditData = []; // Clear data in case of an error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

class CreditReportScreen extends StatefulWidget {
  const CreditReportScreen({super.key});

  @override
  State<CreditReportScreen> createState() => _CreditReportScreenState();
}

class _CreditReportScreenState extends State<CreditReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  UserModel? loginData;
  TextEditingController customerSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => loadUserData());
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    customerSearchController.dispose();
    super.dispose();
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) {
      final status = _tabController.index == 0 ? 'paid' : 'pending';
      Provider.of<CreditReportProvider>(context, listen: false)
          .setPaymentStatus(status);
    }
  }

  Future<void> loadUserData() async {
    try {
      loginData = await SessionStorageService.getUserInfo();
      final notifier =
          Provider.of<CreditReportProvider>(context, listen: false);
      if (loginData?.employeeRole == "Admin") {
        setState(() {
          notifier.setSelectedBranchId("");
        });
      } else {
        notifier.setSelectedBranchId(loginData?.branchId.toString());
      }
      await Provider.of<BranchNotifier>(context, listen: false).loadBranches();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportProvider = Provider.of<CreditReportProvider>(context);

    return PublicScaffold(
title: 'Credit Transactions'.tr,
      isLoading: reportProvider.isLoading,
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: loginData?.employeeRole == 'Admin',
            isAllBranch: loginData?.employeeRole == 'Admin',
            selectedDate: reportProvider.selectedFromDate,
            selectedBranch: reportProvider.selectedBranchId,
            loginData: loginData,
            onDateSelected: (DateTime selectedDate) {},
            onDateRangeSelected: (DateTimeRange? selectedDateRange) {
              if (selectedDateRange != null) {
                reportProvider.setSelectedDateRange(selectedDateRange);
              }
            },
            onBranchSelected: (String? selectedBranchId) {
              reportProvider.setSelectedBranchId(selectedBranchId);
            },
            onStartTimeSelected: (TimeOfDay? selectedStartTime) {},
            onEndTimeSelected: (TimeOfDay? selectedEndTime) {},
          ),
          const SizedBox(height: 10),
          if (loginData?.employeeRole == 'Admin') ...[
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
               Text("Select Staff:".tr,

                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                reportProvider.isLoadingCashiers
                    ? const CircularProgressIndicator()
                    : CustomDropdown(
                        searchableDropdown: false,
                        labelText: "Select Staff:".tr,
                        value: reportProvider.selectedStaffId,
                        items: [
                       {"id": "", "name": "All Staff".tr},
                          ...reportProvider.cashierList.map((staff) {
                            return {
                              "id": staff['employee_id'].toString(),
                              "name":
                                  staff['employee_name']?.toString() ?? "N/A",
                            };
                          }).toList(),
                        ],
                        onChanged: (value) {
                          reportProvider.setSelectedStaffId(value);
                        },
                      ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               Text(
"Search Customer:".tr,                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: customerSearchController,
                  decoration:  InputDecoration(
hintText: 'Search by name'.tr,
                    prefixIcon: Icon(Icons.search),
                    border: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                  onChanged: (value) {
                    setState(() {});
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(8),
            ),
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: TabBar(
              controller: _tabController,
              tabs: [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children:  [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
Text("Paid".tr),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children:  [
                      Icon(Icons.error_outline, color: Colors.red),
                      SizedBox(width: 8),
                      Text("Pending".tr),
                    ],
                  ),
                ),
              ],
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.white,
              ),
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              unselectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.normal),
              padding: const EdgeInsets.all(4),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Consumer<CreditReportProvider>(
              builder: (context, reportProvider, _) {
                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildReportTable(reportProvider, 'paid'),
                    _buildReportTable(reportProvider, 'pending'),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportTable(CreditReportProvider reportProvider, String status) {
    final searchText = customerSearchController.text.toLowerCase();

    // No need to filter by payment_status since API already did that
    // Just apply the customer name search filter
    final filteredData = reportProvider.creditData.where((item) {
      final name = (item['customer_name'] ?? '').toString().toLowerCase();
      return searchText.isEmpty || name.contains(searchText);
    }).toList();

    if (reportProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredData.isEmpty) {
      return NoDataFoundScreen(
        isShowImage: false,
        imagePath: null,
title: "No Records Found".tr,
        message:
"There are no".tr + " ${status.toLowerCase()} " + "credit records for the selected filters".tr,
      );
    }

    List<String> columnNames;
    List<List<String>> rowValues;

    if (status.toUpperCase() == 'PAID') {
      columnNames = [
        'Date'.tr,
        'Customer'.tr,
'Branch Name'.tr,
'Staff'.tr,
        'Paid (Cash)'.tr  ,
'Paid (UPI)'.tr       ];
      rowValues = filteredData.map<List<String>>((item) {
        return [
          item['date']?.toString() ?? '',
          item['customer_name']?.toString() ?? '-',
          item['branch_name']?.toString() ?? '-',
          item['employee_name']?.toString() ?? '-',
          '₹${item['total_paid_cash']?.toString() ?? '0.00'}',
          '₹${item['total_paid_upi']?.toString() ?? '0.00'}',
        ];
      }).toList();
    } else {
      columnNames = [
        'Date'.tr,
        'Customer'.tr,
'Branch Name'.tr,
'Staff'.tr,
'Credit Amount'.tr
      ];
      rowValues = filteredData.where((item) {
        final amount = num.tryParse(
                '${item['total_credit_amount']?.toString() ?? '0.00'}') ??
            0;
        return amount > 0;
      }).map<List<String>>((item) {
        final amount = num.tryParse(
                '${item['total_credit_amount']?.toString() ?? '0.00'}') ??
            0;
        return [
          item['date']?.toString() ?? '',
          item['customer_name']?.toString() ?? '-',
          item['branch_name']?.toString() ?? '-',
          item['employee_name']?.toString() ?? '-',
          '₹${amount.toStringAsFixed(2)}',
        ];
      }).toList();
    }

    return Column(
      children: [
        Expanded(
            child: FixedColumnDataTable(headers: columnNames, data: rowValues)

            // ),
            ),
        if (status.toUpperCase() == 'PAID')
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ElevatedButton.icon(
              onPressed: () => _showTotalChartDialog(filteredData),
              icon: const Icon(Icons.bar_chart),
              label: Text("Show Total Paid".tr),

              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDarkColor,
                foregroundColor: Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  void _showTotalChartDialog(List<Map<String, dynamic>> data) {
    double totalCash = 0;
    double totalUpi = 0;

    for (var item in data) {
      totalCash +=
          double.tryParse(item['total_paid_cash']?.toString() ?? '0') ?? 0;
      totalUpi +=
          double.tryParse(item['total_paid_upi']?.toString() ?? '0') ?? 0;
    }

    double maxValue = [totalCash, totalUpi].reduce((a, b) => a > b ? a : b);
    double cashBarHeight = (totalCash / maxValue) * 150;
    double upiBarHeight = (totalUpi / maxValue) * 150;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Total Paid (Cash vs UPI)'.tr),

        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildBar(
                    height: cashBarHeight,
                    color: Colors.green,
                    label: 'Cash\n₹${totalCash.toStringAsFixed(2)}'),
                _buildBar(
                    height: upiBarHeight,
                    color: Colors.blue,
                    label: 'UPI\n₹${totalUpi.toStringAsFixed(2)}'),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'.tr),

          )
        ],
      ),
    );
  }

  Widget _buildBar(
      {required double height, required Color color, required String label}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 40,
          height: height,
          color: color,
        ),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center),
      ],
    );
  }
}

class ExpenseReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _expensesList = [];
  List<Map<String, dynamic>> _expensesCategoryList = [];
  String? _selectedBranchId;
  String? _selectedCategory;
  String? _searchQuery;
  DateTime _selectedDate = DateTime.now();
  DateTimeRange? _selectedDateRange;
  bool _isLoading = false;
  String? _errorMessage;

  // Public getters
  String? get selectedBranchId => _selectedBranchId;
  String? get selectedCategory => _selectedCategory;
  String? get searchQuery => _searchQuery;
  DateTime get selectedDate => _selectedDate;
  DateTimeRange? get selectedDateRange => _selectedDateRange;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get expensesList => _expensesList;
  List<Map<String, dynamic>> get expensesCategoryList => _expensesCategoryList;

  // Total filtered expenses calculation
  double get totalFilteredExpenses {
    return filteredExpenses.fold(
      0.0,
      (sum, expense) =>
          sum + (double.tryParse(expense['expense_amount'].toString()) ?? 0.0),
    );
  }

  // Setters for date and branch
  set selectedDate(DateTime date) {
    if (_selectedDate != date) {
      _selectedDate = date;
      _selectedDateRange = null;
      notifyListeners();
      _loadExpensesIfReady();
    }
  }

  set selectedDateRange(DateTimeRange? range) {
    if (_selectedDateRange != range) {
      _selectedDateRange = range;
      notifyListeners();
      _loadExpensesIfReady();
    }
  }

  // Setter for branch ID
  set selectedBranchId(String? branchId) {
    if (_selectedBranchId != branchId) {
      _selectedBranchId = branchId;
      notifyListeners();
      _loadExpensesIfReady();
    }
  }

  // Setters for category and search query
  void setSelectedCategory(String? category) {
    if (_selectedCategory != category) {
      _selectedCategory = category;
      notifyListeners();
    }
  }

  void setSearchQuery(String? query) {
    final newQuery = query?.toLowerCase();
    if (_searchQuery != newQuery) {
      _searchQuery = newQuery;
      notifyListeners();
    }
  }

  // Internal logic to load expenses when ready
  void _loadExpensesIfReady() {
    if (_selectedBranchId != null &&
        (_selectedDateRange != null || _selectedDate != null)) {
      loadExpenses();
    }
  }

  // Load expenses from API
  Future<void> loadExpenses({String? branchId}) async {
    final effectiveBranchId = branchId ?? _selectedBranchId;
    if (effectiveBranchId == null) {
      _errorMessage = 'Please select a branch.'.tr;

      _isLoading = false;
      _expensesList = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _expensesList = [];
    notifyListeners();

    try {
      final params = <String, String>{'branch_id': effectiveBranchId};
      if (_selectedDateRange != null) {
        params['from_date'] =
            DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start);
        params['to_date'] =
            DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end);
      } else {
        params['date'] = DateFormat('yyyy-MM-dd').format(_selectedDate);
      }

      final response = await _apiService.get(
          endpoint: ApiBath.getExpensesList, queryParameters: params);
      if (response != null && response['success'] == true) {
        _expensesList =
            (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        if (_expensesCategoryList.isEmpty) {
          await loadExpensesCategoryName();
        }
      } else {
        _errorMessage =
            response?['message']?.toString() ?? 'Failed to load expenses';
        _expensesList = [];
      }
    } catch (e) {
      _errorMessage = 'Error loading expenses: ${e.toString()}';
      _expensesList = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load expense categories from API
  Future<void> loadExpensesCategoryName() async {
    try {
      final response =
          await _apiService.get(endpoint: ApiBath.getExpenseCategoryNames);
      if (response != null && response['success'] == true) {
        _expensesCategoryList =
            (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } else {
        _expensesCategoryList = [];
      }
    } catch (e) {
      _expensesCategoryList = [];
    }
    notifyListeners();
  }

  // Filtered expenses based on category and search query
  List<Map<String, dynamic>> get filteredExpenses {
    List<Map<String, dynamic>> filtered = List.from(_expensesList);
    if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
      filtered = filtered
          .where((expense) => expense['category_name'] == _selectedCategory)
          .toList();
    }
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      filtered = filtered.where((expense) {
        final name = expense['expenses_name']?.toString().toLowerCase() ?? '';
        return name.contains(_searchQuery!);
      }).toList();
    }
    return filtered;
  }

  // Unique categories for dropdown
  List<String> get uniqueCategories {
    Set<String> categoriesSet;
    if (_expensesCategoryList.isNotEmpty) {
      categoriesSet = _expensesCategoryList
          .map((e) => e['category_name']?.toString())
          .where((name) => name != null && name.isNotEmpty)
          .cast<String>()
          .toSet();
    } else {
      categoriesSet = _expensesList
          .map((e) => e['category_name']?.toString())
          .where((name) => name != null && name.isNotEmpty)
          .cast<String>()
          .toSet();
    }
    final categories = categoriesSet.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    categories.insert(0, '');
    return categories;
  }
}

class ExpenseReportScreen extends StatefulWidget {
  @override
  _ExpenseReportScreenState createState() => _ExpenseReportScreenState();
}

class _ExpenseReportScreenState extends State<ExpenseReportScreen> {
  final TextEditingController _searchController = TextEditingController();
  UserModel? _loginData;

  @override
  void initState() {
    super.initState();
    _initializeData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    context
        .read<ExpenseReportNotifier>()
        .setSearchQuery(_searchController.text);
  }

  Future<void> _initializeData() async {
    _loginData = await SessionStorageService.getUserInfo();
    final branchNotifier = context.read<BranchNotifier>();
    final expensesNotifier = context.read<ExpenseReportNotifier>();
    await expensesNotifier.loadExpensesCategoryName();
    await branchNotifier.loadBranches();

    // Set default date range
    expensesNotifier.selectedDateRange =
        DateTimeRange(start: DateTime.now(), end: DateTime.now());

    String? initialBranchId = _loginData?.branchId?.toString();

    if (_loginData?.employeeRole == "Admin") {
      initialBranchId = ""; // All Branch for admin
    } else if (initialBranchId == null && branchNotifier.branches.isNotEmpty) {
      initialBranchId = branchNotifier.branches.first['id']?.toString();
    }

    if (initialBranchId != null) {
      expensesNotifier.selectedBranchId = initialBranchId;
    }
  }

  Widget _buildFilters(BuildContext context, ExpenseReportNotifier provider) {
    final expensesNotifier = context.read<ExpenseReportNotifier>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
      child: Column(
        children: [
          if (provider.uniqueCategories.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: CustomDropdown(
labelText: "Filter by Category".tr,
                value: provider.selectedCategory ?? '',
                items: [
                  {"id": "", "name": "Select category".tr},
                  ...provider.expensesCategoryList.map((category) {
                    return {
                      'id': category['category_name'].toString(),
                      'name': category['category_name'] as String,
                    };
                  }).toList(),
                ],
                // items: provider.uniqueCategories.map((category) {
                //   return {'id': category, 'name': category.isEmpty ? 'All Categories' : category};
                // }).toList(),
                onChanged: (value) {
                  expensesNotifier
                      .setSelectedCategory(value == '' ? null : value);
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: CustomTextField2(
              labelText: 'Search by Expense Name'.tr,
              controller: _searchController,
              keyboardType: TextInputType.text,
              suffixIcon:
                  _searchController.text.isEmpty ? Icons.search : Icons.clear,
              onSuffixIconPressed: _searchController.text.isEmpty
                  ? null
                  : () {
                      _searchController.clear();
                    },
            ),
          ),
          Card(
            elevation: 2.0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Colors.black, width: 1.0),
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                Text('Total Expense:'.tr,

                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    '₹${provider.totalFilteredExpenses.toStringAsFixed(2)}',
                    style: TextStyle(
                        fontSize: 16,
                        color: Colors.green[700],
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, ExpenseReportNotifier provider) {
    if (provider.isLoading) {
      return Expanded(child: Center(child: CircularProgressIndicator()));
    }
    if (provider.errorMessage != null) {
      return Expanded(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Text(
              provider.errorMessage!,
              style: TextStyle(color: Colors.red, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final filteredExpenses = provider.filteredExpenses;
    if (filteredExpenses.isEmpty) {
      return Expanded(
        child: NoDataFoundScreen(
          title: "No Expenses Found".tr,
          message: provider.expensesList.isEmpty
              ? "No expenses recorded for the selected branch and period."
              : "No expenses match your current filter criteria.",
        ),
      );
    }
    return Expanded(
      child: ReusableDataTable(
        columnNames: [
          'Date'.tr,
          'Expense Name'.tr,
          'Category'.tr,
'Amount (₹)'.tr,
        'Remarks'.tr,

        ],
        rowValues: filteredExpenses.map((expense) {
          final expenseName = expense['expenses_name']?.toString() ?? 'N/A';
          final categoryName = expense['category_name']?.toString() ?? 'N/A';
          final formattedDate =
              _formatDate(expense['expense_for_the_day']?.toString());
          final amount = double.tryParse(expense['expense_amount'].toString())
                  ?.toStringAsFixed(2) ??
              '0.00';
          final remarks = expense['remarks']?.toString().trim().isEmpty ?? true
              ? 'No remarks'.tr
              : expense['remarks'].toString();
          return [formattedDate, expenseName, categoryName, amount, remarks];
        }).toList(),
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      final date = DateFormat('yyyy-MM-dd').parse(dateString);
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expensesProvider = context.watch<ExpenseReportNotifier>();
    final expensesNotifier = context.read<ExpenseReportNotifier>();

    final isAdmin = _loginData?.employeeRole == 'Admin';

    return PublicScaffold(
      title: "Expenses".tr,
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: isAdmin,
            isAllBranch: isAdmin,
            selectedDate: expensesProvider.selectedDate,
            selectedBranch: expensesProvider.selectedBranchId,
            loginData: _loginData,
            onDateSelected: (date) => expensesNotifier.selectedDate = date,
            onDateRangeSelected: (range) =>
                expensesNotifier.selectedDateRange = range,
            onBranchSelected: (branchId) {
              expensesNotifier.selectedBranchId = branchId;
            },
            onStartTimeSelected: (_) {},
            onEndTimeSelected: (_) {},
          ),
          _buildFilters(context, expensesProvider),
          _buildContent(context, expensesProvider),
        ],
      ),
    );
  }
}

class GeneralPurchaseReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _purchasesList = [];
  List<Map<String, dynamic>> _purchaseCategoryList = [];
  String? _selectedBranchId;
  String? _selectedCategory;
  String? _searchQuery;
  DateTime _selectedDate = DateTime.now();
  DateTimeRange? _selectedDateRange;
  bool _isLoading = false;
  String? _errorMessage;

  String? get selectedBranchId => _selectedBranchId;
  String? get selectedCategory => _selectedCategory;
  String? get searchQuery => _searchQuery;
  DateTime get selectedDate => _selectedDate;
  DateTimeRange? get selectedDateRange => _selectedDateRange;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get purchasesList => _purchasesList;
  List<Map<String, dynamic>> get purchaseCategoryList => _purchaseCategoryList;

  double get totalFilteredPurchases {
    return filteredPurchases.fold(
      0.0,
      (sum, purchase) =>
          sum + (double.tryParse(purchase['expense_amount'].toString()) ?? 0.0),
    );
  }

  set selectedDate(DateTime date) {
    if (_selectedDate != date) {
      _selectedDate = date;
      _selectedDateRange = null;
      notifyListeners();
      _loadPurchasesIfReady();
    }
  }

  set selectedDateRange(DateTimeRange? range) {
    if (_selectedDateRange != range) {
      _selectedDateRange = range;
      notifyListeners();
      _loadPurchasesIfReady();
    }
  }

  set selectedBranchId(String? branchId) {
    if (_selectedBranchId != branchId) {
      _selectedBranchId = branchId;
      notifyListeners();
      _loadPurchasesIfReady();
    }
  }

  void setSelectedCategory(String? category) {
    if (_selectedCategory != category) {
      _selectedCategory = category;
      notifyListeners();
    }
  }

  void setSearchQuery(String? query) {
    final newQuery = query?.toLowerCase();
    if (_searchQuery != newQuery) {
      _searchQuery = newQuery;
      notifyListeners();
    }
  }

  void _loadPurchasesIfReady() {
    if (_selectedBranchId != null &&
        (_selectedDateRange != null || _selectedDate != null)) {
      loadPurchases();
    }
  }

  Future<void> loadPurchases({String? branchId}) async {
    final effectiveBranchId = branchId ?? _selectedBranchId;
    if (effectiveBranchId == null) {
      _errorMessage = "Please select a branch.";
      _isLoading = false;
      _purchasesList = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _purchasesList = [];
    notifyListeners();

    try {
      final params = <String, String>{
        'branch_id': effectiveBranchId,
        'expense_type': 'purchase'
      };

      if (_selectedDateRange != null) {
        params['from_date'] =
            DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start);
        params['to_date'] =
            DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end);
      } else {
        params['date'] = DateFormat('yyyy-MM-dd').format(_selectedDate);
      }

      final response = await _apiService.get(
          endpoint: ApiBath.getExpensesList, queryParameters: params);

      if (response != null && response['success'] == true) {
        _purchasesList =
            (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        if (_purchaseCategoryList.isEmpty) {
          await loadPurchaseCategories();
        }
      } else {
        _errorMessage =
            response?['message']?.toString() ?? 'Failed to load purchases';
        _purchasesList = [];
      }
    } catch (e) {
      _errorMessage = 'Error loading purchases: ${e.toString()}';
      _purchasesList = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPurchaseCategories() async {
    try {
      final response = await _apiService.get(
          endpoint: ApiBath.getExpenseCategoryNames,
          queryParameters: {'expense_type': 'purchase'} // Key difference
          );

      if (response != null && response['success'] == true) {
        _purchaseCategoryList =
            (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } else {
        _purchaseCategoryList = [];
      }
    } catch (e) {
      _purchaseCategoryList = [];
    }
    notifyListeners();
  }

  List<Map<String, dynamic>> get filteredPurchases {
    List<Map<String, dynamic>> filtered = List.from(_purchasesList);
    if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
      filtered = filtered
          .where((purchase) => purchase['category_name'] == _selectedCategory)
          .toList();
    }
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      filtered = filtered.where((purchase) {
        final name = purchase['expenses_name']?.toString().toLowerCase() ?? '';
        return name.contains(_searchQuery!);
      }).toList();
    }
    return filtered;
  }

  List<String> get uniqueCategories {
    Set<String> categoriesSet;
    if (_purchaseCategoryList.isNotEmpty) {
      categoriesSet = _purchaseCategoryList
          .map((e) => e['category_name']?.toString())
          .where((name) => name != null && name.isNotEmpty)
          .cast<String>()
          .toSet();
    } else {
      categoriesSet = _purchasesList
          .map((e) => e['category_name']?.toString())
          .where((name) => name != null && name.isNotEmpty)
          .cast<String>()
          .toSet();
    }
    final categories = categoriesSet.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    categories.insert(0, '');
    return categories;
  }
}

class GeneralPurchaseReportScreen extends StatefulWidget {
  const GeneralPurchaseReportScreen({super.key});
  @override
  _GeneralPurchaseReportScreenState createState() =>
      _GeneralPurchaseReportScreenState();
}

class _GeneralPurchaseReportScreenState
    extends State<GeneralPurchaseReportScreen> {
  final TextEditingController _searchController = TextEditingController();
  UserModel? _loginData;

  @override
  void initState() {
    super.initState();
    _initializeData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    context
        .read<GeneralPurchaseReportNotifier>()
        .setSearchQuery(_searchController.text);
  }

  Future<void> _initializeData() async {
    _loginData = await SessionStorageService.getUserInfo();
    final branchNotifier = context.read<BranchNotifier>();
    final purchaseNotifier = context.read<GeneralPurchaseReportNotifier>();
    await branchNotifier.loadBranches();
    purchaseNotifier.selectedDateRange =
        DateTimeRange(start: DateTime.now(), end: DateTime.now());
    String? initialBranchId = _loginData?.branchId?.toString();

    if (_loginData?.employeeRole == "Admin") {
      initialBranchId = "";
    } else if (initialBranchId == null && branchNotifier.branches.isNotEmpty) {
      initialBranchId = branchNotifier.branches.first['id']?.toString();
    }

    if (initialBranchId != null) {
      purchaseNotifier.selectedBranchId = initialBranchId;
    }
  }

  Widget _buildFilters(
      BuildContext context, GeneralPurchaseReportNotifier provider) {
    final purchaseNotifier = context.read<GeneralPurchaseReportNotifier>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
      child: Column(
        children: [
          if (provider.uniqueCategories.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: CustomDropdown(
labelText: "Filter by Category".tr,
                value: provider.selectedCategory ?? '',
                items: provider.uniqueCategories.map((category) {
                  return {
                    'id': category,
                    'name': category.isEmpty ? 'All Categories'.tr : category
                  };
                }).toList(),
                onChanged: (value) {
                  purchaseNotifier
                      .setSelectedCategory(value == '' ? null : value);
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: CustomTextField2(
              labelText: 'Search by Purchase Name'.tr,
              controller: _searchController,
              keyboardType: TextInputType.text,
              suffixIcon:
                  _searchController.text.isEmpty ? Icons.search : Icons.clear,
              onSuffixIconPressed: _searchController.text.isEmpty
                  ? null
                  : () {
                      _searchController.clear();
                    },
            ),
          ),
          Card(
            elevation: 2.0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Colors.black, width: 1.0),
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Purchases:'.tr,

                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    '₹${provider.totalFilteredPurchases.toStringAsFixed(2)}',
                    style: TextStyle(
                        fontSize: 16,
                        color: Colors.green[700],
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, GeneralPurchaseReportNotifier provider) {
    if (provider.isLoading) {
      return Expanded(child: Center(child: CircularProgressIndicator()));
    }
    if (provider.errorMessage != null) {
      return Expanded(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Text(
              provider.errorMessage!,
              style: TextStyle(color: Colors.red, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final filteredPurchases = provider.filteredPurchases;
    if (filteredPurchases.isEmpty) {
      return Expanded(
        child: NoDataFoundScreen(
          title: "No Purchases Found".tr,
          message: provider.purchasesList.isEmpty
              ? "No purchases recorded for the selected branch and period."
              : "No purchases match your current filter criteria.",
        ),
      );
    }
    return Expanded(
      child: ReusableDataTable(
        columnNames: [
          'Date'.tr,
          'Purchase Name'.tr,
          'Category'.tr,
'Amount (₹)'.tr,
'Remarks'.tr        ],
        rowValues: filteredPurchases.map((purchase) {
          final purchaseName = purchase['expenses_name']?.toString() ?? 'N/A';
          final categoryName = purchase['category_name']?.toString() ?? 'N/A';
          final formattedDate =
              _formatDate(purchase['expense_for_the_day']?.toString());
          final amount = double.tryParse(purchase['expense_amount'].toString())
                  ?.toStringAsFixed(2) ??
              '0.00';
          final remarks = purchase['remarks']?.toString().trim().isEmpty ?? true
              ? 'No remarks'.tr

              : purchase['remarks'].toString();
          return [formattedDate, purchaseName, categoryName, amount, remarks];
        }).toList(),
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      final date = DateFormat('yyyy-MM-dd').parse(dateString);
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchasesProvider = context.watch<GeneralPurchaseReportNotifier>();
    final purchasesNotifier = context.read<GeneralPurchaseReportNotifier>();

    final isAdmin = _loginData?.employeeRole == 'Admin';

    return PublicScaffold(
      title: "Purchase Report".tr,
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: isAdmin,
            isAllBranch: isAdmin,
            selectedDate: purchasesProvider.selectedDate,
            selectedBranch: purchasesProvider.selectedBranchId,
            loginData: _loginData,
            onDateSelected: (date) => purchasesNotifier.selectedDate = date,
            onDateRangeSelected: (range) =>
                purchasesNotifier.selectedDateRange = range,
            onBranchSelected: (branchId) {
              purchasesNotifier.selectedBranchId = branchId;
            },
            onStartTimeSelected: (_) {},
            onEndTimeSelected: (_) {},
          ),
          _buildFilters(context, purchasesProvider),
          _buildContent(context, purchasesProvider),
        ],
      ),
    );
  }
}

class TotalPaymentReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> paymentData = [];
  List<Map<String, dynamic>> filteredPaymentData = [];
  List<Map<String, dynamic>> vendorList = []; // Added vendor list
  Map<String, dynamic> totals = {};
  DateTime _selectedDate = DateTime.now();
  DateTimeRange? _selectedDateRange;
  String? _selectedBranchId;
  String? _selectedVendorId; // Added selected vendor ID
  String _selectedReportType = 'expense'; // 'expense', 'purchase', 'stock'
  bool _isLoading = false;
  UserModel? _currentUser;
  List<Map<String, dynamic>> _branches = [];

  TextEditingController categorySearchController = TextEditingController();
  String _categorySearchQuery = '';

  TextEditingController vendorSearchController = TextEditingController();
  String _vendorSearchQuery = '';

  DateTime get selectedDate => _selectedDate;
  DateTimeRange? get selectedDateRange => _selectedDateRange;
  String? get selectedBranchId => _selectedBranchId;
  String? get selectedVendorId => _selectedVendorId; // Getter for vendor ID
  String get selectedReportType => _selectedReportType;
  bool get isLoading => _isLoading;
  UserModel? get currentUser => _currentUser;
  List<Map<String, dynamic>> get branches => _branches;

  set selectedDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
    _fetchDataIfReady();
  }

  set selectedDateRange(DateTimeRange? dateRange) {
    _selectedDateRange = dateRange;
    notifyListeners();
    _fetchDataIfReady();
  }

  set selectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    _fetchDataIfReady();
  }

  set selectedVendorId(String? vendorId) {
    _selectedVendorId = vendorId;
    notifyListeners();
    applyFilters(); // Apply filters when vendor changes
  }

  set selectedReportType(String type) {
    _selectedReportType = type;

    // Clear search queries and reset vendor selection when switching report types
    _categorySearchQuery = '';
    _vendorSearchQuery = '';
    _selectedVendorId = ''; // Show "All Vendors" by default for stock

    categorySearchController.clear();
    vendorSearchController.clear();

    notifyListeners();
    _fetchDataIfReady();
  }

  String get categorySearchQuery => _categorySearchQuery;
  void setCategorySearchQuery(String value) {
    _categorySearchQuery = value;
    applyFilters();
    notifyListeners();
  }

  String get vendorSearchQuery => _vendorSearchQuery;
  void setVendorSearchQuery(String value) {
    _vendorSearchQuery = value;
    applyFilters();
    notifyListeners();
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
      if (kDebugMode) {
        print('Error: $e\n$stackTrace');
      }
      ;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void applyFilters() {
    List<Map<String, dynamic>> result = [...paymentData];

    // Apply category search for expense and purchase reports
    if (_selectedReportType != 'stock' && _categorySearchQuery.isNotEmpty) {
      final query = _categorySearchQuery.toLowerCase();
      result = result.where((item) {
        final categoryName =
            (item['category_name'] ?? '').toString().toLowerCase();
        return categoryName.contains(query);
      }).toList();
    }

    // Apply vendor search and vendor ID filter for stock report
    if (_selectedReportType == 'stock') {
      if (_vendorSearchQuery.isNotEmpty) {
        final query = _vendorSearchQuery.toLowerCase();
        result = result.where((item) {
          final vendorName =
              (item['vendor_name'] ?? '').toString().toLowerCase();
          return vendorName.contains(query);
        }).toList();
      }
      if (_selectedVendorId != null && _selectedVendorId!.isNotEmpty) {
        result = result.where((item) {
          return item['vendor_id']?.toString() == _selectedVendorId;
        }).toList();
      }
    }

    filteredPaymentData = result;
    notifyListeners();
  }

  Future<void> loadUserAndBranches() async {
    _currentUser = await SessionStorageService.getUserInfo();
    if (_currentUser?.employeeRole == "Admin") {
      await _loadAllBranches();
      _selectedBranchId = "";
    } else {
      _selectedBranchId = _currentUser?.branchId.toString();
    }

    await listVendors(); // Load vendors

    // Set default vendor selection only for 'stock'
    if (_selectedReportType == 'stock') {
      _selectedVendorId = '';
    }

    notifyListeners();
    fetchPaymentReport();
  }

  Future<void> _loadAllBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      _branches =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading branches'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }

  void _fetchDataIfReady() {
    if (_selectedBranchId != null) {
      fetchPaymentReport();
    }
  }

  Future<void> fetchPaymentReport() async {
    if (_selectedBranchId == null) return;
    try {
      _isLoading = true;
      notifyListeners();
      paymentData = [];
      totals = {};
      String endpoint;
      switch (_selectedReportType) {
        case 'expense':
          endpoint = ApiBath.ExpensePaymentReport;
          break;
        case 'purchase':
          endpoint = ApiBath.GeneralPurchasePaymentReport;
          break;
        case 'stock':
          endpoint = ApiBath.StockpurchasePaymentReport;
          break;
        default:
          endpoint = ApiBath.ExpensePaymentReport;
      }
      final queryParams = {
        if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty)
          'branch_id': _selectedBranchId,
        if (_selectedVendorId != null &&
            _selectedVendorId!.isNotEmpty &&
            _selectedReportType == 'stock')
          'vendor_id':
              _selectedVendorId, // Add vendor_id to query for stock report
        'from_date': _selectedDateRange != null
            ? DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start)
            : DateFormat('yyyy-MM-dd').format(_selectedDate),
        'to_date': _selectedDateRange != null
            ? DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end)
            : DateFormat('yyyy-MM-dd').format(_selectedDate),
      };
      final response = await _apiService.get(
        endpoint: endpoint,
        queryParameters: queryParams,
      );
      paymentData =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      applyFilters(); // Apply filters after fetching data
      totals = Map<String, dynamic>.from(response['totals'] ?? {});
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading payment report: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

class TotalpaymentReportScreen extends StatefulWidget {
  const TotalpaymentReportScreen({Key? key}) : super(key: key);

  @override
  _TotalpaymentReportScreenState createState() =>
      _TotalpaymentReportScreenState();
}

class _TotalpaymentReportScreenState extends State<TotalpaymentReportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier =
          Provider.of<TotalPaymentReportNotifier>(context, listen: false);
      notifier.loadUserAndBranches();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLargeScreen = MediaQuery.of(context).size.width > 600;
    final notifier = Provider.of<TotalPaymentReportNotifier>(context);

    return PublicScaffold(
      title: 'Payment Report'.tr,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: isLargeScreen ? MainAxisSize.max : MainAxisSize.min,
              children: [
                _buildTabButton(context, 'Expense'.tr,
 'expense', notifier),
                // _buildTabButton(
                //     context, 'General Purchase', 'purchase', notifier),
_buildTabButton(context, 'Stock Purchase'.tr,
'stock', notifier),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 2),
                  _buildFilterSection(notifier),
                  if (notifier.paymentData.isNotEmpty) ...[
                    _buildTotalsCard(notifier),
                    _buildSearchField(notifier),
                  ],
                  Consumer<TotalPaymentReportNotifier>(
                    builder: (context, notifier, _) {
                      if (notifier.isLoading) {
                        return Center(child: CircularProgressIndicator());
                      } else if (notifier.filteredPaymentData.isEmpty) {
                        return NoDataFoundScreen(
                          imagePath: null,
                          title: "No Payments Found".tr,
                          message:
"No payment data available for the selected filters.".tr,
                        );
                      } else {
                        return _buildPaymentTable(notifier);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection(TotalPaymentReportNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3.0),
      child: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: false,
            selectedDate: notifier.selectedDate,
            selectedBranch: notifier.selectedBranchId,
            onDateSelected: (date) => notifier.selectedDate = date,
            onDateRangeSelected: (dateRange) =>
                notifier.selectedDateRange = dateRange,
            onBranchSelected: (branchId) {},
            onStartTimeSelected: (_) {},
            onEndTimeSelected: (_) {},
          ),
          if (notifier.currentUser?.employeeRole == "Admin")
            CustomDropdown(
              searchableDropdown: false,
              labelText: 'select_branch'.tr,
              value: notifier.selectedBranchId,
              items: [
                {"id": "", "name": 'all_branches'.tr},
                ...notifier.branches.map((branch) {
                  return {
                    "id": branch['branch_id'].toString(),
                    "name":
                        branch['branch_name']?.toString() ?? "Unknown Branch",
                  };
                }).toList(),
              ],
              onChanged: (value) {
                notifier.selectedBranchId = value;
              },
            ),
          if (notifier.selectedReportType ==
              'stock') // Show dropdown only for stock report
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: CustomDropdown(
                searchableDropdown: false,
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
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabButton(BuildContext context, String text, String type,
      TotalPaymentReportNotifier notifier) {
    final bool isSelected = notifier.selectedReportType == type;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3.0),
      child: ElevatedButton(
        onPressed: () => notifier.selectedReportType = type,
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected
              ? AppColors.secondaryDarkColor
              : AppColors.primaryDarkColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? AppColors.primaryDarkColor : Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildTotalsCard(TotalPaymentReportNotifier notifier) {
    double totalPaid = notifier.filteredPaymentData.fold(
      0,
      (sum, item) =>
          sum + (double.tryParse(item['paid_amount']?.toString() ?? '0') ?? 0),
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black, width: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${notifier.selectedReportType.toUpperCase()} PAYMENT TOTALS',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDarkColor,
                ),
              ),
              const SizedBox(height: 10),
              _buildTotalItem(
                  'Total Paid Amount:'.tr,
 totalPaid.toStringAsFixed(2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotalItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          Text(value,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green)),
        ],
      ),
    );
  }

  Widget _buildSearchField(TotalPaymentReportNotifier notifier) {
    if (notifier.selectedReportType != 'expense' &&
        notifier.selectedReportType != 'purchase') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1.0, vertical: 8.0),
      child: SearchField(
        controller: notifier.selectedReportType == 'stock'
            ? notifier.vendorSearchController
            : notifier.categorySearchController,
        hintText: notifier.selectedReportType == 'stock'
            ? 'Search by Vendor...'.tr
            : 'Search by Category...',
        onChanged: (value) {
          if (notifier.selectedReportType == 'stock') {
            notifier.setVendorSearchQuery(value);
          } else {
            notifier.setCategorySearchQuery(value);
          }
        },
        onClear: () {
          if (notifier.selectedReportType == 'stock') {
            notifier.setVendorSearchQuery('');
          } else {
            notifier.setCategorySearchQuery('');
          }
        },
        prefixIcon: const Icon(Icons.search, color: Colors.blue),
      ),
    );
  }

  Widget _buildPaymentTable(TotalPaymentReportNotifier notifier) {
    List<String> columnNames = [];
    List<List<dynamic>> rowValues = [];

    switch (notifier.selectedReportType) {
      case 'expense':
        columnNames = [
          'Date'.tr,
          'Branch'.tr,
          'Category'.tr,
'Expense'.tr,
'Amount'.tr,
'Method'.tr,
'Remarks'.tr
        ];
        rowValues = notifier.filteredPaymentData
            .map((item) => [
                  item['payment_date'],
                  item['branch_name'],
                  item['category_name'],
                  item['expenses_name'],
                  item['paid_amount'],
                  item['payment_method'],
                  item['payment_remarks']?.toString().isEmpty ?? true
                      ? 'No remarks'.tr
                      : item['payment_remarks'],
                ])
            .toList();
        break;

      case 'purchase':
        columnNames = [
          'Date'.tr,
          'Branch'.tr,
          'Category'.tr,
          'Item'.tr,
'Amount'.tr,
'Method'.tr,
'Remarks'.tr
        ];
        rowValues = notifier.filteredPaymentData
            .map((item) => [
                  item['payment_date'],
                  item['branch_name'],
                  item['category_name'],
                  item['expenses_name'],
                  item['paid_amount'],
                  item['payment_method'],
                  item['payment_remarks']?.toString().isEmpty ?? true
                      ? 'No remarks'.tr

                      : item['payment_remarks'],
                ])
            .toList();
        break;

      case 'stock':
        columnNames = [
          'Date'.tr,
          'Branch'.tr,
          'Vendor'.tr,
         'Company'.tr,
          'Amount'.tr,
         'Method'.tr,
          'Remarks'.tr,
        ];
        rowValues = notifier.filteredPaymentData
            .map((item) => [
                  item['payment_date'],
                  item['branch_name'],
                  item['vendor_name'],
                  item['company_name'],
                  item['paid_amount'],
                  item['payment_method'],
                  item['remarks']?.toString().isEmpty ?? true
                      ?'No remarks'.tr

                      : item['remarks'],
                ])
            .toList();
        break;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ReusableDataTable(
        columnNames: columnNames,
        rowValues: rowValues,
      ),
    );
  }
}
