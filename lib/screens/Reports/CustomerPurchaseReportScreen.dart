
import 'dart:async';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/companyinfo.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:intl/intl.dart';
import 'package:pos/widgets/textBoxWidget.dart';
import '../../Services/apiService.dart';
import '../../Services/toastService.dart';
import '../../config/apiConfig.dart';
import '../../widgets/FilterWidget.dart';
import 'package:pos/config/language_provider.dart';

import '../../widgets/buttonsWidget.dart';
import '../../widgets/lebelWidget.dart';
import '../ThermalPrinterconfigurationScreen.dart';
import '../credit_management_screen.dart';
import '../customer_screen.dart';
import 'package:provider/provider.dart';
import '../invoice_view_screen.dart';
import 'CustomerPurchaseReportScreen.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pos/Services/CommonService.dart';
import 'package:pos/Services/toastService.dart'; // Assuming this exists for ToastService
import 'package:pos/config/AppColors.dart';
import 'package:pos/widgets/CommonWidget.dart'; // Assuming this exists for PublicScaffold
import 'package:pos/widgets/textBoxWidget.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:app_settings/app_settings.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:hive/hive.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../Services/storageService.dart';
import 'package:pos/DataStruncture/LoginData.dart';

import 'SalesReport.dart';

class CustomerPurchaseReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool isLoading = false;

  // Internal filter storage
  List<String> _branchIds = [''];
  List<String> _employeeIds = [''];
  List<String> _customerIds = [''];
  List<String> _itemIds = [''];
  List<String> _categoryIds = [''];
  List<Map<String, dynamic>> _salesList = [];
  List<Map<String, dynamic>> _tableHeader = [];
  List<Map<String, dynamic>> _totalSummary = [];
  List<Map<String, dynamic>> chartData = [];
  List<Map<String, dynamic>> item_list = [];
  List<Map<String, dynamic>> category_list = [];
  List<Map<String, dynamic>> purchasedItem = [];
  List<Map<String, dynamic>> allCustomers = [];
  List<Map<String, dynamic>> paymentGroups = [];
  List<Map<String, dynamic>> paymentGroupDetails = [];
  Map<String, dynamic> customerDataStable = {};

  String _groupBy = 'branch';
  DateTime? _singleDate;

  // DateTimeRange? _dateRange;
  DateTimeRange _dateRange = DateTimeRange(
    start:
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
    end:
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
  );
  String? get selectedBranchId => _selectedBranchId;
  List<Map<String, dynamic>> get branches => _branches;

// Set DateTimeRange from and to as today

  // GETTERS
  List<String> get branchIds => _branchIds;

  List<String> get employeeIds => _employeeIds;

  String get groupBy => _groupBy;

  List<String> get customerIds => _customerIds;

  List<String> get itemIds => _itemIds;

  List<String> get categoryIds => _categoryIds;

  List<Map<String, dynamic>> get salesList => _salesList;

  List<Map<String, dynamic>> get totalSummary => _totalSummary;

  List<Map<String, dynamic>> get tableHeader => _tableHeader;

  DateTime? get singleDate => _singleDate;

  DateTimeRange get dateRange => _dateRange;

  // New properties for branch management
  List<Map<String, dynamic>> _branches = [];
  String? _selectedBranchId = "";
  double get totalOutstandingAmount => allCustomers.fold(
      0.0,
      (sum, c) =>
          sum +
          (double.tryParse(c['total_outstanding_balance']?.toString() ?? '0') ??
              0.0));

  // String? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
    // Re-fetch customers when branch changes
    findAllCustomer();
  }

  Future<void> loadBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      _branches =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      debugPrint('Error loading branches: $e');
      debugPrint('StackTrace: $stackTrace');
    }
    notifyListeners();
  }

  // SETTERS (auto-fetch when updated)
  set branchIds(List<String> ids) {
    _branchIds = ids;
    fetchReport();
  }

  set groupBy(String ids) {
    _groupBy = ids;
    // if (widget.showItem) {

    fetchReport();
  }

  set employeeIds(List<String> ids) {
    _employeeIds = ids;
    fetchReport();
  }

  set customerIds(List<String> ids) {
    _customerIds = ids;
    fetchReport();
  }

  set itemIds(List<String> ids) {
    _itemIds = ids;
    fetchReport();
  }

  set categoryIds(List<String> ids) {
    _categoryIds = ids;
    fetchReport();
  }

  set singleDate(DateTime? date) {
    _singleDate = date;
    fetchReport();
  }

  set dateRange(DateTimeRange range) {
    _dateRange = range;
    fetchReport();
  }

  // Fetch report

  Future<Map<String, dynamic>> fetchReport() async {
    isLoading = true;
    notifyListeners();
    try {
      // Convert selected lists into comma-separated strings
      final branch_id = (branchIds ?? []).map((e) => e.toString()).join(',');
      final cashier_id = (employeeIds ?? []).map((e) => e.toString()).join(',');
      final category_id =
          (categoryIds ?? []).map((e) => e.toString()).join(',');
      final item_id = (itemIds ?? []).map((e) => e.toString()).join(',');
      final customer_id =
          (customerIds ?? []).map((e) => e.toString()).join(',');
      // Handle date range (default to today if null)
      final now = DateTime.now();
      final from_date = dateRange.start != null
          ? DateFormat('yyyy-MM-dd').format(dateRange.start)
          : DateFormat('yyyy-MM-dd').format(singleDate ?? now);

      final to_date = dateRange.end != null
          ? DateFormat('yyyy-MM-dd').format(dateRange.end)
          : DateFormat('yyyy-MM-dd').format(singleDate ?? now);

      // API call
      final response = await _apiService.get(
        endpoint: ApiBath.SalesProfitSummary,
        queryParameters: {
          "from_date": from_date,
          "to_date": to_date,
          "grouby": groupBy ?? '',
          "branch_id": branch_id,
          "employee_id": cashier_id,
          "category_id": category_id,
          "item_id": item_id,
          "customer_id": customer_id,
        },
      );

      // Parse API response
      final data = response['data'] ?? {};

      _tableHeader =
          (data['headers'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      _totalSummary =
          (data['summary'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      _salesList = (data['raw'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      chartData =
          (data['chartData'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      debugPrint("Report Data: $data");
      return data;
    } catch (e, stackTrace) {
      debugPrint("Error fetching report: $e");
      debugPrint('StackTrace: $stackTrace');
      return {};
    } finally {
      isLoading = false;

      notifyListeners();
    }
  }

  Future<List<Map<String, dynamic>>> getPaymentGroup({
    List<String>? branchIds,
    List<String>? employeeIds,
    List<String>? categoryIds,
    List<String>? itemIds,
    List<String>? customerIds,
    DateTimeRange? dateRange,
    String? groupBy,
    DateTime? singleDate,
  }) async {
    isLoading = true;
    paymentGroups = [];
    notifyListeners();
    try {
      // Convert selected lists into comma-separated strings
      final branch_id = (branchIds ?? []).map((e) => e.toString()).join(',');
      final cashier_id = (employeeIds ?? []).map((e) => e.toString()).join(',');
      final category_id =
          (categoryIds ?? []).map((e) => e.toString()).join(',');
      final item_id = (itemIds ?? []).map((e) => e.toString()).join(',');
      final customer_id =
          (customerIds ?? []).map((e) => e.toString()).join(',');
      // Handle date range (default to today if null)
      final now = DateTime.now();

      final response = await _apiService.get(
        endpoint: ApiBath.getPaymentGroup,
        queryParameters: {
          // "from_date": from_date,
          // "to_date": to_date,
          // "branch_id": branch_id,
          "customer_id": customer_id,
          "payment_type": 'Credit Payment'
        },
      );

      // Parse API response
      paymentGroups =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      debugPrint(paymentGroups.toString());

      return paymentGroups;
    } catch (e, stackTrace) {
      debugPrint("Error fetching report: $e");
      debugPrint('StackTrace: $stackTrace');
      return [];
    } finally {
      isLoading = false;

      notifyListeners();
    }
  }

  Future<List<Map<String, dynamic>>> getPaymentGroupDetail({
    String? groupId,
  }) async {
    isLoading = true;
    paymentGroupDetails = [];
    notifyListeners();
    try {
      // Convert selected lists into comma-separated strings

      final response = await _apiService.get(
        endpoint: ApiBath.getPaymentGroupDetail,
        queryParameters: {
          "group_id": groupId,
        },
      );

      // Parse API response
      paymentGroupDetails =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      debugPrint(paymentGroups.toString());
      return paymentGroupDetails;
    } catch (e, stackTrace) {
      debugPrint("Error fetching report: $e");
      debugPrint('StackTrace: $stackTrace');
      return [];
    } finally {
      isLoading = false;

      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> findSingleCustomer(
      {required dynamic customerId}) async {
    {
      isLoading = true;
      customerDataStable = {};
      notifyListeners();
      try {
        final response = await _apiService.get(
            endpoint: ApiBath.getCustomer,
            queryParameters: {"customer_id": customerId});

        customerDataStable =
            ((response['data'] as List?)?.cast<Map<String, dynamic>>() ??
                [])[0];
        return customerDataStable;
      } catch (e, stackTrace) {
        debugPrint('Error: $e');
        debugPrint('StackTrace: $stackTrace');
        return {};
      } finally {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<List<Map<String, dynamic>>> findAllCustomer() async {
    {
      allCustomers = [];
      isLoading = true;
      notifyListeners();
      try {
        final response = await _apiService
            .get(endpoint: ApiBath.getCustomer, queryParameters: {
          // Apply branch filter if selected
          if (_selectedBranchId != null && _selectedBranchId!.isNotEmpty)
            'branch_id': _selectedBranchId
        });
        allCustomers =
            (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        return allCustomers;
      } catch (e, stackTrace) {
        debugPrint('Error: $e');
        debugPrint('StackTrace: $stackTrace');
        return [];
      } finally {
        isLoading = false;

        notifyListeners();
      }
    }
  }
}

class CustomerPurchaseReportScreen extends StatefulWidget {
  final String? initialBranchId; // Add this to receive branch from main screen

  const CustomerPurchaseReportScreen({super.key, this.initialBranchId});

  @override
  State<CustomerPurchaseReportScreen> createState() =>
      _CustomerPurchaseReportScreenState();
}

class _CustomerPurchaseReportScreenState
    extends State<CustomerPurchaseReportScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;
  late TabController _tabController;
  String _query = '';
  UserModel? loginData; // Add this
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() => _currentTabIndex = _tabController.index);
    });
    loadInitialData();
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _tabController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _getFilteredCustomers(
      CustomerPurchaseReportNotifier customerNotifier) {
    return customerNotifier.allCustomers.where((c) {
      // Branch filter
      if (customerNotifier.selectedBranchId != null &&
          customerNotifier.selectedBranchId!.isNotEmpty &&
          c['branch_id']?.toString() != customerNotifier.selectedBranchId) {
        return false;
      }
      // Search filter
      if (_query.isEmpty) return true;
      final name = (c["customer_name"] ?? '').toString().toLowerCase();
      final phone = (c["mobile_number"] ?? '').toString();
      final q = _query.toLowerCase();
      return name.contains(q) || phone.contains(q);
    }).toList();
  }

  List<Map<String, dynamic>> _getVisibleCustomers(
      CustomerPurchaseReportNotifier customerNotifier) {
    final filtered = _getFilteredCustomers(customerNotifier);

    if (_currentTabIndex == 1) {
      // Credit Customers tab
      return filtered.where((c) {
        final outstandingBalance = double.tryParse(
                c['total_outstanding_balance']?.toString() ?? '0') ??
            0.0;
        return outstandingBalance > 0;
      }).toList();
    }

    return filtered; // All Customers tab
  }

  loadInitialData() async {
    final customerNotifier =
        Provider.of<CustomerPurchaseReportNotifier>(context, listen: false);

    // Get user info for role check
    loginData = await SessionStorageService.getUserInfo();

    // Set initial branch if provided, otherwise get from user session
    // if (widget.initialBranchId != null) {
    //   customerNotifier.setSelectedBranchId(widget.initialBranchId);
    // } else {
    //   // Get from user session if available
    //   if (loginData?.branchId != null) {
    //     customerNotifier.setSelectedBranchId(loginData!.branchId.toString());
    //   }
    // }

    // Only load branches if user is Admin
    // if (loginData?.employeeRole == 'Admin') {
    await customerNotifier.loadBranches();
    // }

    await customerNotifier.findAllCustomer();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      final q = _searchCtrl.text.trim();
      if (q == _query) return;
      setState(() {
        _query = q;
      });
    });
  }

  void _clearSearch() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
    });
    _searchFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final customerNotifier =
        Provider.of<CustomerPurchaseReportNotifier>(context);

    // This calculates the total outstanding for the currently selected branch/all branches
    final totalOutstanding = customerNotifier.allCustomers.where((c) {
      if (customerNotifier.selectedBranchId != null &&
          customerNotifier.selectedBranchId!.isNotEmpty &&
          c['branch_id']?.toString() != customerNotifier.selectedBranchId) {
        return false;
      }
      return true;
    }).fold(
        0.0,
        (sum, c) =>
            sum +
            (double.tryParse(
                    c['total_outstanding_balance']?.toString() ?? '0') ??
                0.0));

    return PublicScaffold(
      title: 'customers'.tr,
      body: Column(
        children: [
          // 🔧 Branch Selection (Admin only - similar to reference code)
          // if (loginData?.employeeRole == 'Admin' &&
          //     customerNotifier.branches.isNotEmpty)

          //  Column(
          //           crossAxisAlignment: CrossAxisAlignment.start,
          //           children: [
          //             CustomDropdown(
          //               searchableDropdown: false,
          //               labelText: "Select Branch",
          //               value: customerNotifier.selectedBranchId,
          //               items: [
          //                 {"id": "", "name": "All Branches"},
          //                 ...customerNotifier.branches.map((branch) {
          //                   return {
          //                     "id": branch['branch_id'].toString(),
          //                     "name": (branch['branch_name'] ?? 'Unknown Branch')
          //                         .toString(),
          //                   };
          //                 }).toList(),
          //               ],
          //               onChanged: (value) {
          //                 customerNotifier.setSelectedBranchId(value);
          //                 customerNotifier
          //                     .findAllCustomer(); // Reload customers with new branch filter
          //               },
          //             ),
          //             const SizedBox(height: 4),
          //           ],
          //         ),

          // 🔎 Search Bar
          TextField(
            controller: _searchCtrl,
            focusNode: _searchFocus,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'search_name_phone'.tr,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.clear),
                      tooltip: 'Clear',
                    )
                  : null,
              filled: true,
              fillColor: Colors.grey.shade200,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(25),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Total Outstanding Amount
          Container(
            // padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Card(
              elevation: 2,
              color: Colors.red.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.red.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                     Expanded(
                      child: Text(
'Total Outstanding Amount'.tr,                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.red,
                        ),
                      ),
                    ),
                    Text(
                      '₹${totalOutstanding.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Tab Bar
          TabBar(
            controller: _tabController,
            labelColor: Theme.of(context).primaryColor,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Theme.of(context).primaryColor,
            tabs:  [
              Tab(text: 'All Customers'.tr),
Tab(text: 'Credit Customers'.tr),
            ],
          ),

          // Result count
          // Replace the result count section in your build method:
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Consumer<CustomerPurchaseReportNotifier>(
                      builder: (context, customerNotifier, child) {
                    final filteredCustomers =
                        _getVisibleCustomers(customerNotifier);

                    return Text(
                      _query.isEmpty
                          ? 'All customers'.tr + ' • ${filteredCustomers.length}'
                          :'Results'.tr + ' • ${filteredCustomers.length} for "$_query"',

                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.7),
                          ),
                    );
                  }))),

          // 📋 Customer List
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // All Customers View
                _buildCustomerListView(),
                // Credit Customers View
                _buildCustomerListView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerListView() {
    return Consumer<CustomerPurchaseReportNotifier>(
        builder: (context, customerNotifier, child) {
      final customers = _getVisibleCustomers(customerNotifier);

      if (customers.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_search, size: 56, color: Colors.grey),
              const SizedBox(height: 12),
               Text('no_customers_found'.tr,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              Text(
                'try_different_search'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              if (_query.isNotEmpty) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.clear),
label: Text('Clear search'.tr),
                )
              ]
            ],
          ),
        );
      }

      return ListView.builder(
        itemCount: customers.length,
        itemBuilder: (context, index) {
          final c = customers[index];
          final customerNotifier = Provider.of<CustomerPurchaseReportNotifier>(
              context,
              listen: false);

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryDarkColor,
                  child: Icon(Icons.person, color: Colors.white)),
              title: Text(
                c["customer_name"] ?? '',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(c["mobile_number"] ?? ''),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("₹${c["total_purchased_amount"] ?? '0.00'}",
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  if (double.tryParse(
                            c["total_outstanding_balance"]?.toString() ?? '0',
                          ) !=
                          null &&
                      double.parse(
                            c["total_outstanding_balance"]?.toString() ?? '0',
                          ) >
                          0)
                    Text("Due".tr + ": ₹${c["total_outstanding_balance"]}"
,
                        style:
                            const TextStyle(color: Colors.red, fontSize: 12)),
                ],
              ),
              onTap: () {
                final notifier = Provider.of<CustomerPurchaseReportNotifier>(
                    context,
                    listen: false);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomerPurchaseStementScreen(
                      cusotmerData: c,
                      selectedBranchId: customerNotifier.selectedBranchId,
                    ),
                  ),
                );
              },
            ),
          );
        },
      );
    });
  }
}

class CustomerPurchaseStementScreen extends StatefulWidget {
  final Map<String, dynamic> cusotmerData;
  final String? selectedBranchId; // Add this
  const CustomerPurchaseStementScreen({
    super.key,
    required this.cusotmerData,
    this.selectedBranchId, // Add this parameter
  });

  @override
  State<CustomerPurchaseStementScreen> createState() =>
      _CustomerPurchaseStementScreenState();
}

class _CustomerPurchaseStementScreenState
    extends State<CustomerPurchaseStementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<String> _customerIds = [];
  List<Map<String, dynamic>> chartData = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  loadInitialData() async {
    final customerReportNotifier =
        Provider.of<CustomerPurchaseReportNotifier>(context, listen: false);
    customerReportNotifier.findSingleCustomer(
        customerId: widget.cusotmerData['customer_id'].toString());
    setState(() {
      customerReportNotifier.groupBy = 'item';
      customerReportNotifier.customerIds = [
        widget.cusotmerData['customer_id'].toString()
      ];
      customerReportNotifier.branchIds = [''];
      customerReportNotifier.dateRange = DateTimeRange(
        start: DateTime(
            DateTime.now().year, DateTime.now().month, DateTime.now().day),
        end: DateTime(
            DateTime.now().year, DateTime.now().month, DateTime.now().day),
      );
    });

    await customerReportNotifier.fetchReport();
    _tabController.addListener(() async {
      if (_tabController.indexIsChanging) return; // skip while it's animating
      final index = _tabController.index;
      if (index == 0) {
        debugPrint("Account tab active");
      } else if (index == 1) {
        debugPrint("Purchase History tab active");
      } else if (index == 2) {
        debugPrint("Credit Transactions tab active");

        await customerReportNotifier.getPaymentGroup(
            customerIds: customerReportNotifier.customerIds);
      }
    });
    // final chartData2 = await customerReportNotifier.fetchReport(groupBy: 'item', customerIds: _customerIds);
    // final paymentGroup = await customerReportNotifier.getPaymentGroup(customerIds: _customerIds);
    //
    // setState(() {
    //   chartData = (chartData2['chartData'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    //   paymentGroups = (paymentGroup['chartData'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    // });
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CustomerPurchaseReportNotifier>(context);

    return PublicScaffold(
title: 'View Statement'.tr,
      isLoading: notifier.isLoading,
      body: Column(
        children: [
          // The Customer Detail Card remains at the top
          Container(
              margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: TabBar(
                onTap: (index) async {
                  // Handle tab click
                  if (index == 0) {
                    debugPrint("Account tab clicked");
                    // Navigator.push(context, MaterialPageRoute(builder: (_) => AccountScreen()));
                  } else if (index == 1) {
                    debugPrint("Purchase History tab clicked");
                    // Your action here
                  } else if (index == 2) {
                    debugPrint("Credit Transactions tab clicked");
                    await notifier.getPaymentGroup(
                        customerIds: notifier.customerIds);
                    // Your action here
                  }
                },
                controller: _tabController,
                isScrollable: true,
                indicator: BoxDecoration(
                  color: Theme.of(context).primaryColor, //
                  borderRadius: BorderRadius.circular(10), //
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDarkColor.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                indicatorPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: AppColors.primaryDarkColor,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                unselectedLabelStyle:
                    const TextStyle(fontWeight: FontWeight.normal),
                tabs:  [
                  Tab(icon: Icon(Icons.account_circle), text: 'account'.tr),
                  // Tab(icon: Icon(Icons.bar_chart), text: "Overview"),
                  Tab(icon: Icon(Icons.history), text: 'purchase_history'.tr),
                  // Tab(icon: Icon(Icons.receipt), text: "Invoices"),
                  Tab(
                      icon: Icon(Icons.credit_card),
                      text: 'credit_transactions'.tr),
                ],
              )),
          // TabBarView to show the content of each tab
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                SingleChildScrollView(
                  child: CustomerDetailCard(
                    customer_id:
                        "${notifier.customerDataStable['customer_id']}",
                    customerCode:
                        "${notifier.customerDataStable['customer_code']}",
                    name: "${notifier.customerDataStable['customer_name']}",
                    mobile: "${notifier.customerDataStable['mobile_number']}",
                    address:
                        "${notifier.customerDataStable['customer_address']}",
                    email: "${notifier.customerDataStable['email_address']}",
                    totalPurchased: double.parse(
                        "${notifier.customerDataStable['total_purchased_amount'] ?? 0}"),
                    totalPaid: double.parse(
                        "${notifier.customerDataStable['paid_amount'] ?? 0}"),
                    totalRefund: double.parse(
                        "${notifier.customerDataStable['refund_amount'] ?? 0}"),
                    outStandingAmount: double.parse(
                        "${notifier.customerDataStable['total_outstanding_balance'] ?? 0}"),

                    selectedBranchId: widget.selectedBranchId, // Add this line
                  ),
                ),

                // _buildOverviewTab(),
                _buildPurchaseHistoryTab(),
                // _buildInvoicesTab(),
                _buildCreditTransactionsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Tab Content Widgets ---

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Text('purchase_breakdown'.tr,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          // Your chart widget
          FancySyncfusionPieChart(chartData: chartData),
          const SizedBox(height: 20),
          Text('payment_breakdown'.tr,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          // Your payment group chart or list
          // FancySyncfusionPieChart(chartData: paymentGroups),
        ],
      ),
    );
  }

  final List<Map<String, dynamic>> options = [
{'id': 'item', 'name': 'Item'.tr, 'icon': Icons.inventory},
{'id': 'category', 'name': 'Category'.tr, 'icon': Icons.category},
{'id': 'Invoice'.tr, 'name': 'Invoices'.tr, 'icon': Icons.receipt},  ];

  Widget _buildPurchaseHistoryTab() {
    final notifier = Provider.of<CustomerPurchaseReportNotifier>(context);
    final List<String> headers = [
      notifier.groupBy == 'Customer'.tr
          ? 'Customer'
          : notifier.groupBy == 'Item'.tr
              ? 'Item'
              : notifier.groupBy == 'Invoice'.tr
                  ? 'Invoice'
                  : 'Category'.tr,
      if (notifier.groupBy == 'category' || notifier.groupBy == 'item')
        'Total Qty'.tr,
     'Total Sale'.tr,
      'Total Profit'.tr
    ];
    final List<List<dynamic>> data = notifier.chartData.map((e) {
      return [
        if (notifier.groupBy == 'invoice')
          GestureDetector(
              child: Row(
                children: [
                  Text(e['label'].toString()),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.receipt,
                    color: Colors.grey,
                    size: 18,
                  ),
                ],
              ),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => InvoiceDetailsScreen(
                        invoiceId: e['invoice_id'],
                      ),
                    ));
              })
        else
          e['label'].toString(),
        if (notifier.groupBy == 'category' || notifier.groupBy == 'item')
          e['total_quantity'].toString(),
        (double.parse(e['gross_sale'].toString())).toStringAsFixed(2),
        (double.parse(e['gross_profit'].toString())).toStringAsFixed(2),
      ];
    }).toList();

    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
BeautifulLabelWidget(text: 'View By'.tr + ': '),

        ProfessionalGroupByCardSelector(
            selectedItems: notifier.groupBy,
            onChanged: (id) {
              notifier.groupBy = id ?? 'item';
            },
            options: options),

        // REMOVED the ReusableFilterWidget with branch selection
        // Only show date range filter, no branch selection
        ReusableFilterWidget(
          type: ReportFilterType.branch,
          showBranch: false, // Changed to false to hide branch selection
          showDateRange: true,
          showSingleDate: false,
          showCustomer: false,
          showItem: false,
          showEmployee: false,
          selectedBranchId: notifier.branchIds,
          selectedDateRange: notifier.dateRange,
          branchList: [],
          employeeList: [],
          customerList: [],
          // resultList: notifier.salesList,
          onBranchChanged: (v) => notifier.branchIds = v,
          onDateRangeChanged: (v) => notifier.dateRange = v!,
        ),

        Expanded(
            child: Align(
                alignment: Alignment.center,
                child: FixedColumnDataTable(headers: headers, data: data))),
      ],
    );
  }

  Widget _buildInvoicesTab() {
    return  Center(child: Text('invoices_list'.tr));
  }

  Widget _buildCreditTransactionsTab() {
    final notifier = Provider.of<CustomerPurchaseReportNotifier>(context);
    if (notifier.paymentGroups.isEmpty) {
      return  Center(
        child: Text(
        'No payment groups found.'.tr,
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    } else {
      return ListView.builder(
        itemCount: notifier.paymentGroups.length,
        itemBuilder: (context, index) {
          final paymentGroup = notifier.paymentGroups[index];
          return PaymentGroupCard(paymentGroup: paymentGroup);
        },
      );
    }
  }
}

class PaymentGroupCard extends StatelessWidget {
  final Map<String, dynamic> paymentGroup;

  const PaymentGroupCard({Key? key, required this.paymentGroup})
      : super(key: key);

  // Helper function to format currency
  String _formatCurrency(dynamic amount) {
    if (amount == null) {
      return '₹0.00';
    }
    try {
      final double parsedAmount = double.parse(amount.toString());
      return '₹${parsedAmount.toStringAsFixed(2)}';
    } catch (e) {
      return '₹0.00';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Access data with null checks for safety
    final refNo = paymentGroup['paymentRefNo']?.toString() ?? 'N/A';
    final totalAmount = paymentGroup['total_amount']?.toString() ?? '0.00';
    final paymentType = paymentGroup['payment_type']?.toString() ?? 'Unknown';
    final createdAt = paymentGroup['created_at'];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Payment Ref No & Total Amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  refNo,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _formatCurrency(totalAmount),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDarkColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, thickness: 1),
            const SizedBox(height: 8),

            // Payment Type and Date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // _buildInfoRow('Type:', paymentType, Icons.credit_card),
_buildInfoRow('Date'.tr + ':', createdAt, Icons.calendar_today),
              ],
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PaymentDetailsScreen(
                      groupId: paymentGroup['group_id'],
                      paymentRefNo: paymentGroup['paymentRefNo'],
                    ),
                  ),
                );
              },
              child: _buildPaymentModesRow(
                cash: paymentGroup['cash'],
                upi: paymentGroup['upi'],
                credit: paymentGroup['credit'],
              ),
            )
            // Payment modes
          ],
        ),
      ),
    );
  }

  // Helper widget for a row with an icon and text
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[700]),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // Helper widget to display payment modes
  Widget _buildPaymentModesRow({dynamic cash, dynamic upi, dynamic credit}) {
    List<Widget> modeWidgets = [];

    final double cashAmount = double.tryParse(cash?.toString() ?? '0') ?? 0;
    final double upiAmount = double.tryParse(upi?.toString() ?? '0') ?? 0;
    final double creditAmount = double.tryParse(credit?.toString() ?? '0') ?? 0;

    if (cashAmount > 0) {
      modeWidgets.add(Chip(
        avatar: const Icon(Icons.money, color: AppColors.successColor),
        label: Text('Cash'.tr + ': ${_formatCurrency(cashAmount)}'),
        backgroundColor: Colors.lightGreen[50],
      ));
    }
    if (upiAmount > 0) {
      modeWidgets.add(Chip(
        avatar: const Icon(Icons.qr_code, color: AppColors.primaryDarkColor),
        label: Text('UPI'.tr + ': ${_formatCurrency(upiAmount)}'),
        backgroundColor: Colors.blue[50],
      ));
    }
    if (creditAmount > 0) {
      modeWidgets.add(Chip(
        avatar:
            const Icon(Icons.credit_card_rounded, color: AppColors.dangerColor),
        label: Text('Credit'.tr + ': ${_formatCurrency(creditAmount)}'),
        backgroundColor: Colors.red[50],
      ));
    }

    if (modeWidgets.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 8.0,
      runSpacing: 4.0,
      children: modeWidgets,
    );
  }
}

class CustomerDetailCard extends StatelessWidget {
  final dynamic customer_id;
  final String? customerCode;
  final String? name;
  final String? mobile;
  final String? email;
  final String? address;
  final double? totalPurchased;
  final double? totalPaid;
  final double? totalRefund;
  final double? outStandingAmount;
  final String? selectedBranchId; // Add this parameter

  const CustomerDetailCard({
    Key? key,
    this.customer_id,
    this.customerCode,
    this.name,
    this.mobile,
    this.email,
    this.address,
    this.totalPurchased,
    this.totalPaid,
    this.totalRefund,
    this.outStandingAmount,
    this.selectedBranchId, // Add this
  }) : super(key: key);

  String safeText(String? text) {
    return text ?? 'N/A';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 12,
      shadowColor: Colors.black38,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
              colors: [Colors.black87, Color(0xFF1A237E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔹 Top Row: Code + Icon
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
"Code".tr + ": ${safeText(customerCode)}",
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.person, color: Colors.white, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 🔹 Name
            Text(
              safeText(name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 14),

            // 🔹 Contact Info
            _infoRow(Icons.phone, safeText(mobile)),
            const SizedBox(height: 6),
            _infoRow(Icons.email, safeText(email)),
            const SizedBox(height: 6),
            _infoRow(Icons.location_on, safeText(address), maxLines: 2),

            const Divider(color: Colors.white24, height: 28, thickness: 1),

            // 🔹 Amounts Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _amountColumn(
                    'total_purchased'.tr, totalPurchased, Colors.tealAccent),
                _amountColumn('total_paid'.tr, totalPaid, Colors.lightGreen),
                _amountColumn('refund'.tr, totalRefund, Colors.orangeAccent),
              ],
            ),

            const SizedBox(height: 20),

            // 🔹 Outstanding Amount Highlight
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: (outStandingAmount ?? 0) > 0
                    ? const Color(0xFFE57373).withOpacity(0.9)
                    : const Color(0xFF81C784).withOpacity(0.9),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'outstanding_amount'.tr,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedCounter(
                    value: outStandingAmount ?? 0,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),

            if (outStandingAmount != null && outStandingAmount! > 0)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Center(
                  child: ElevatedButton(
                    onPressed: () => _showPaymentSheet(context),
                    style: const ButtonStyle(
                      backgroundColor:
                          WidgetStatePropertyAll(AppColors.secondaryDarkColor),
                    ),
                    child:  Text('collect_now'.tr,
                        style: TextStyle(color: Colors.black87)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showPaymentSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               Text(
                'select_payment_method'.tr,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),
               Text(
                'choose_payment_method'.tr,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 24),

              // Option 1: Invoice Selection Payment
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                      color: AppColors.primaryDarkColor.withOpacity(0.3)),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryDarkColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.list_alt,
                        color: AppColors.primaryDarkColor, size: 28),
                  ),
                  title:  Text(
                    'invoice_selection_payment'.tr,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle:  Text(
"Select specific invoices to pay from customer's invoice list".tr,
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios,
                      size: 16, color: Colors.grey),
                  onTap: () {
                    Navigator.pop(context); // Close the bottom sheet
                    _showInvoiceSelectionPayment(context);
                  },
                ),
              ),

              const SizedBox(height: 16),

              // Option 2: Quick Full Payment
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.orange.withOpacity(0.3)),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.flash_on,
                        color: Colors.orange.shade700, size: 28),
                  ),
                  title:  Text(
"Quick Full Payment".tr,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle:  Text(
"Pay the full outstanding amount immediately".tr,
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios,
                      size: 16, color: Colors.grey),
                  onTap: () {
                    Navigator.pop(context); // Close the bottom sheet
                    _showQuickFullPayment(context);
                  },
                ),
              ),

              const SizedBox(height: 24),

              // Cancel Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child:  Text(
"Cancel".tr,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showInvoiceSelectionPayment(BuildContext context) {
    // Convert customer_id to int
    int? customerIdInt;
    try {
      customerIdInt = int.tryParse(customer_id.toString());
    } catch (e) {
      debugPrint('Error converting customer_id to int: $e');
    }

    // Check if conversion was successful
    if (customerIdInt == null) {
      ToastificationService.showToast(
        description: "Invalid customer ID".tr
,
        type: ToastType.danger,
      );
      return;
    }

    debugPrint('Navigating to CustomerCreditInvoicesScreen with:');
    debugPrint('Customer ID: $customerIdInt');
    debugPrint('Customer Name: $name');

    // Get the navigator state before closing the bottom sheet
    final navigator = Navigator.of(context);

    // Close the bottom sheet and then navigate
    Navigator.pop(context); // Close the bottom sheet

    // Initialize the CreditManagementNotifier with customer data
    final creditNotifier =
        Provider.of<CreditManagementNotifier>(context, listen: false);
    creditNotifier.customers = [
      {
        'customer_id': customerIdInt,
        'customer_name': name,
        'mobile_number': mobile,
        'total_outstanding_balance': outStandingAmount,
      }
    ];

    // Navigate using the stored navigator state
    // PASS EMPTY STRINGS TO MATCH REFERENCE CODE BEHAVIOR
    navigator
        .push(
      MaterialPageRoute(
        builder: (context) => CustomerCreditInvoicesScreen(
          customerId: customerIdInt!, // Pass as int
          branchId: "", // PASS EMPTY STRING instead of selectedBranchId
          staffId: "", // PASS EMPTY STRING
        ),
      ),
    )
        .then((_) {
      // Refresh data when returning from invoice screen
      final customerReportNotifier =
          Provider.of<CustomerPurchaseReportNotifier>(context, listen: false);
      customerReportNotifier.findSingleCustomer(customerId: customer_id);
      customerReportNotifier.findAllCustomer();
    });
  }

  void _showQuickFullPayment(BuildContext context) {
    final amountController =
        TextEditingController(text: outStandingAmount?.toStringAsFixed(2));
    final formKey = GlobalKey<FormState>();
    final notifier =
        Provider.of<CreditManagementNotifier>(context, listen: false);
    final customerReportNotifiers =
        Provider.of<CustomerPurchaseReportNotifier>(context, listen: false);

    // Convert customer_id to int
    int? customerIdInt;
    try {
      customerIdInt = int.tryParse(customer_id.toString());
    } catch (e) {
      debugPrint('Error converting customer_id to int: $e');
    }

    if (customerIdInt == null) {
      ToastificationService.showToast(
        description: "Invalid customer ID".tr,
        type: ToastType.danger,
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text(
"Quick Full Payment".tr,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Outstanding Amount: ₹${outStandingAmount?.toStringAsFixed(2) ?? '0.00'}",
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField2(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    hintText: "Enter payment amount".tr,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Please enter an amount".tr;
                      }
                      final enteredAmount = double.tryParse(value);
                      if (enteredAmount == null) {
                        return "Please enter a valid number".tr;
                      }
                      if (enteredAmount > outStandingAmount!) {
                        return "Amount cannot exceed outstanding balance".tr;
                      }
                      if (enteredAmount <= 0) {
                        return "Amount must be greater than 0".tr;
                      }
                      return null;
                    },
                    labelText: 'Payment Amount',
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          double amount = double.parse(amountController.text);
                          if (amount > 0) {
                            Navigator.pop(context); // Close bottom sheet

                            // Navigate to payment screen with full amount
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CreditPaymentScreen(
                                  label: "Full Payment",
                                  onPaymentComplete: (paymentMethod,
                                      double cashAmount,
                                      double upiAmount,
                                      double creditAmount) async {
                                    try {
                                      // FIXED: Proper credit amount validation
                                      if (creditAmount >= amount) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Credit amount must be less than the total amount.',
                                              style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500),
                                            ),
                                            backgroundColor: Colors.redAccent,
                                            duration: Duration(seconds: 2),
                                          ),
                                        );
                                        return;
                                      }

                                      final notifier =
                                          Provider.of<CreditManagementNotifier>(
                                              context,
                                              listen: false);
                                      final invoiceData =
                                          await notifier.payBalance(
                                        customerId: customerIdInt!
                                            .toString(), // FIXED: Convert to string
                                        // Use the converted int
                                        invoiceIds:
                                            '', // Empty for full payment
                                        paymentDetails: {
                                          "mode": paymentMethod.toLowerCase(),
                                          "upi": upiAmount,
                                          "cash": cashAmount,
                                          "credit": creditAmount,
                                        },
                                      );

                                      if (invoiceData.isNotEmpty) {
                                        await customerReportNotifiers
                                            .findSingleCustomer(
                                                customerId: customer_id);
                                        customerReportNotifiers
                                            .findAllCustomer();

                                        String transactionId =
                                            '${invoiceData['paymentRefNo']}';
                                        String groupId =
                                            '${invoiceData['group_id']}';
                                        String date =
                                            '${invoiceData['payment_created_at']}';

                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                PaymentSuccessScreen2(
                                              transactionId: transactionId,
                                              amountPaid: amount.toString(),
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
                                                    builder: (_) =>
                                                        PaymentDetailsScreen(
                                                      groupId: int.parse(
                                                          groupId.toString()),
                                                      paymentRefNo:
                                                          transactionId,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        );
                                      }
                                    } catch (e, errorStack) {
                                      debugPrint(e.toString());
                                      debugPrint(errorStack.toString());
                                      ToastificationService.showToast(
                                        description:
                                            "Error processing payment: ${e.toString()}",
                                        type: ToastType.danger,
                                      );
                                    }
                                  },
                                  SelectCustomerButtonEnable: true,
                                  totalAmount: amount,
                                  isCreditMode: true,
                                  selectedInvoices: [],
                                ),
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDarkColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 4,
                      ),
                      child:  Text("Proceed to Payment".tr,
                          style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String text, {int maxLines = 1}) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _amountColumn(String label, double? amount, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "₹${(amount ?? 0).toStringAsFixed(2)}",
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class AnimatedCounter extends StatelessWidget {
  final double value;
  final TextStyle style;

  const AnimatedCounter({Key? key, required this.value, required this.style})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    // You'd typically use an `AnimatedBuilder` or `TweenAnimationBuilder` here
    // to create a smooth counting animation. For this example, we'll just
    // display the number directly.
    return Text(
      "₹${value.toStringAsFixed(2)}",
      style: style,
    );
  }
}

class PaymentDetailsScreen extends StatefulWidget {
  final int groupId;
  final String paymentRefNo;

  const PaymentDetailsScreen({
    Key? key,
    required this.groupId,
    required this.paymentRefNo,
  }) : super(key: key);

  @override
  _PaymentDetailsScreenState createState() => _PaymentDetailsScreenState();
}

class _PaymentDetailsScreenState extends State<PaymentDetailsScreen> {
  bool _isShareButtonLoading = false;
  bool _isPrintButtonLoading = false;
  late Future<List<Map<String, dynamic>>> _paymentDetails;
  final currencyFormatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: 'Rs. ',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _paymentDetails = _fetchPaymentDetails();
  }

  /// Fetches payment details from the provider.
  Future<List<Map<String, dynamic>>> _fetchPaymentDetails() async {
    final customerReportNotifier = Provider.of<CustomerPurchaseReportNotifier>(
      context,
      listen: false,
    );
    final companyInfo = Provider.of<CompanyInfoNotifier>(
      context,
      listen: false,
    );
    await companyInfo.loadCompanyInfo();
    return await customerReportNotifier.getPaymentGroupDetail(
      groupId: widget.groupId.toString(),
    );
  }

  /// Handles the refresh action for the `RefreshIndicator`.
  Future<void> _handleRefresh() async {
    setState(() {
      _paymentDetails = _fetchPaymentDetails();
    });
    await _paymentDetails;
  }

  /// Formats a number to the specified currency format.
  String _formatCurrency(dynamic amount) {
    if (amount == null || amount.toString().isEmpty) {
      return currencyFormatter.format(0.0);
    }
    try {
      final value = double.tryParse(amount.toString()) ?? 0.0;
      return currencyFormatter.format(value);
    } catch (e) {
      return currencyFormatter.format(0.0);
    }
  }

  Future<List<int>> _getThermalReceiptBytes(
      BuildContext context,
      Map<String, dynamic> mainPayment,
      List<Map<String, dynamic>> paymentItems) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    List<int> bytes = [];

    // Correctly define companyInfo. The listen: false is crucial here as this is not in a build method.
    final companyInfoNotifier =
        Provider.of<CompanyInfoNotifier>(context, listen: false);
    await companyInfoNotifier.loadCompanyInfo(); // Ensure info is loaded
    final companyInfo = companyInfoNotifier.companyInfo;
    final companyName = (companyInfo.value['company_name'] ?? 'Your Company')
        .toString()
        .toUpperCase();
    final branchName = (mainPayment['branch_name'] ?? 'Your Branch').toString();
    final companyAddress = mainPayment['branch_address'] ??
        companyInfo.value['company_address'] ??
        '';
    final companyContact = mainPayment['branch_mobile'] ??
        companyInfo.value['company_mobile_number'] ??
        '';
    final companyGST = companyInfo.value['gst_number'] ?? '';
    final billRef = mainPayment['paymentRefNo'] ?? 'N/A';
    final billDate = mainPayment['created_at'] ?? 'Unknown';
    final createdBy = mainPayment['created_by_name'] ?? 'N/A';
    final customerName = mainPayment['customer_name'] ?? 'Walk-in Customer';
    final customerContact = mainPayment['customer_mobile'] ?? '';

    bytes += generator.text(companyName,
        styles: const PosStyles(
            align: PosAlign.center,
            bold: true,
            height: PosTextSize.size2,
            width: PosTextSize.size2));
    bytes += generator.text('Branch: $branchName',
        styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text(companyAddress,
        styles: const PosStyles(align: PosAlign.center));
    if (companyContact.isNotEmpty)
      bytes += generator.text('Ph: $companyContact',
          styles: const PosStyles(align: PosAlign.center));
    if (companyGST.isNotEmpty)
      bytes += generator.text('GSTIN: $companyGST',
          styles: const PosStyles(align: PosAlign.center));
    bytes += generator.emptyLines(1);
    bytes += generator.text('PAYMENT RECEIPT',
        styles: const PosStyles(align: PosAlign.center, bold: true));
    bytes += generator.hr();

    // --- Bill & Customer Details ---
    bytes += generator.text('Bill Ref: $billRef');
    bytes += generator.text('Date: $billDate');
    bytes += generator.text('Created By: $createdBy');
    bytes += generator.hr();

    bytes += generator.text('Customer: $customerName');
    if (customerContact.isNotEmpty)
      bytes += generator.text('Ph: $customerContact');
    bytes += generator.hr();

    // --- Transaction Breakdown (List Format) ---
    bytes += generator.text('Transaction Breakdown',
        styles: const PosStyles(bold: true));
    bytes += generator.hr();

    for (var item in paymentItems) {
      final refNumber = item['ref_number'] ?? 'N/A';
      final invoiceDate = item['initial_bill_created_at'] ?? 'N/A';
      final invoiceAmount = _formatCurrency(item['invoice_amount']);
      final previousBalance = _formatCurrency(item['previous_credit_amount']);
      final paidAmount = _formatCurrency(item['paid_amount']);
      final balanceAfter = _formatCurrency(item['credit']);

      bytes += generator.text('Inv No: $refNumber');
      bytes += generator.text('Date: $invoiceDate');
      bytes += generator.text('Inv. Amount: $invoiceAmount');
      bytes += generator.text('Balance Before: $previousBalance');
      bytes += generator.text('Current Paid: $paidAmount');
      bytes += generator.text('Balance After: $balanceAfter');
      bytes += generator.emptyLines(1); // Space between each transaction
    }

    bytes += generator.hr();

    // --- Payment & Outstanding Summary ---
    bytes +=
        generator.text('Payment Summary', styles: const PosStyles(bold: true));
    bytes += generator.hr();

    if (double.tryParse(mainPayment['total_cash']?.toString() ?? '0')! > 0) {
      bytes += generator.row([
        PosColumn(text: 'Cash Paid:', width: 6),
        PosColumn(
            text: _formatCurrency(mainPayment['total_cash']),
            width: 6,
            styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]);
    }
    if (double.tryParse(mainPayment['total_upi']?.toString() ?? '0')! > 0) {
      bytes += generator.row([
        PosColumn(text: 'UPI Paid:', width: 6),
        PosColumn(
            text: _formatCurrency(mainPayment['total_upi']),
            width: 6,
            styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]);
    }

    bytes += generator.emptyLines(1);

    bytes += generator.row([
      PosColumn(
          text: 'TOTAL RECEIVED:',
          width: 6,
          styles: const PosStyles(bold: true, height: PosTextSize.size1)),
      PosColumn(
          text: _formatCurrency(mainPayment['total_paid']),
          width: 6,
          styles: const PosStyles(
              bold: true, align: PosAlign.right, height: PosTextSize.size1)),
    ]);
    bytes += generator.hr();

    bytes += generator.text('Outstanding Balance',
        styles: const PosStyles(bold: true));
    bytes += generator.hr();

    bytes += generator.row([
      PosColumn(text: 'Previous Outstanding:', width: 6),
      PosColumn(
          text: _formatCurrency(
              mainPayment['previous_outstanding_amount_of_bill']),
          width: 6,
          styles: const PosStyles(align: PosAlign.right)),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Current Outstanding:', width: 6),
      PosColumn(
          text: _formatCurrency(
              mainPayment['total_current_credit_amount_of_bill']),
          width: 6,
          styles: const PosStyles(align: PosAlign.right)),
    ]);

    bytes += generator.emptyLines(1);

    bytes += generator.row([
      PosColumn(
          text: 'TOTAL OUTSTANDING:',
          width: 6,
          styles: const PosStyles(bold: true, height: PosTextSize.size1)),
      PosColumn(
          text:
              _formatCurrency(mainPayment['total_outstanding_amount_of_bill']),
          width: 6,
          styles: const PosStyles(
              bold: true, align: PosAlign.right, height: PosTextSize.size1)),
    ]);

    bytes += generator.hr();

    // --- Footer ---
    bytes += generator.text('Thank you for your business!',
        styles: const PosStyles(align: PosAlign.center, bold: true));
    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }

  Future<Uint8List> _generatePdfBytes(
      PdfPageFormat format,
      BuildContext context,
      Map<String, dynamic> mainPayment,
      List<Map<String, dynamic>> paymentItems) async {
    final companyInfo =
        Provider.of<CompanyInfoNotifier>(context, listen: false).companyInfo;
    final companyName = (companyInfo.value['company_name'] ?? 'Your Company')
        .toString()
        .toUpperCase();
    final branchName = (mainPayment['branch_name'] ?? 'Your Branch').toString();
    final companyPAN = companyInfo.value['pan_number'] ?? '';
    final companyAddress = mainPayment['branch_address'] ??
        companyInfo.value['company_address'] ??
        '';
    final companyContact = mainPayment['branch_mobile'] ??
        companyInfo.value['company_mobile_number'] ??
        '';
    final companyGST = companyInfo.value['gst_number'] ?? '';
    final companyFSSAINo = companyInfo.value['fssai_number'] ?? '';
    final billRef = mainPayment['paymentRefNo'] ?? 'N/A';
    final billDate = mainPayment['created_at'] ?? 'Unknown';
    final createdBy = mainPayment['created_by_name'] ?? 'N/A';
    final customerName = mainPayment['customer_name'] ?? 'Walk-in Customer';
    final customerContact = mainPayment['customer_mobile'] ?? '';

    // final pdf = pw.Document();
// Remove the existing pdf.addPage...
    final pdf = pw.Document();

// Add the MultiPage widget
    pdf.addPage(
      pw.MultiPage(
        // <-- Use MultiPage
        margin: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        pageFormat: format,

        // Header only appears on the first page's content area
        build: (pw.Context context) {
          // Return a list of widgets that will flow across pages.
          return [
            // 1. Static Header/Details (Only on the first page)
            pw.Partitions(
              children: [
                pw.Partition(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // This is the entire static header content from your original code:
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          // 1. Company Details Column
                          pw.Expanded(
                            flex: 3,
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(companyName,
                                    style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold,
                                        fontSize: 18)),
                                pw.Text('Branch: $branchName',
                                    style: const pw.TextStyle(fontSize: 12)),
                                pw.Text(companyAddress,
                                    style: const pw.TextStyle(
                                        fontSize: 10,
                                        color: PdfColors.grey700)),
                                if (companyContact.isNotEmpty)
                                  pw.Text('Ph: $companyContact',
                                      style: const pw.TextStyle(
                                          fontSize: 10,
                                          color: PdfColors.grey700)),
                                if (companyGST.isNotEmpty)
                                  pw.Text('GSTIN: $companyGST',
                                      style: const pw.TextStyle(
                                          fontSize: 10,
                                          color: PdfColors.grey700)),
                                if (companyPAN.isNotEmpty)
                                  pw.Text('PAN: $companyPAN',
                                      style: const pw.TextStyle(
                                          fontSize: 10,
                                          color: PdfColors.grey700)),
                                if (companyFSSAINo.isNotEmpty)
                                  pw.Text('FSSAI: $companyFSSAINo',
                                      style: const pw.TextStyle(
                                          fontSize: 10,
                                          color: PdfColors.grey700)),
                              ],
                            ),
                          ),
                          pw.SizedBox(width: 10),

                          // 2. Bill Details Column
                          pw.Expanded(
                            flex: 2,
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text('Bill Details',
                                    style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold,
                                        fontSize: 14,
                                        color: PdfColors.blueGrey700)),
                                _buildPdfInfoRow('Payment Ref No.', '$billRef'),
                                _buildPdfInfoRow('Date', '$billDate'),
                                _buildPdfInfoRow('Created By', '$createdBy'),
                              ],
                            ),
                          ),
                          pw.SizedBox(width: 10),

                          // 3. Customer Details Column
                          pw.Expanded(
                            flex: 2,
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.end,
                              children: [
                                pw.Text('Customer Details',
                                    style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold,
                                        fontSize: 14,
                                        color: PdfColors.blueGrey700)),
                                pw.Text(customerName,
                                    style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold,
                                        fontSize: 16)),
                                if (customerContact.isNotEmpty)
                                  pw.Text(customerContact,
                                      style: const pw.TextStyle(
                                          fontSize: 12,
                                          color: PdfColors.grey700)),
                                if (mainPayment['customer_address'] != null &&
                                    mainPayment['customer_address'].isNotEmpty)
                                  pw.Text(mainPayment['customer_address'],
                                      style: const pw.TextStyle(
                                          fontSize: 10,
                                          color: PdfColors.grey700)),
                                if (mainPayment['customer_gst_number'] !=
                                        null &&
                                    mainPayment['customer_gst_number']
                                        .isNotEmpty)
                                  pw.Text(
                                      'GSTIN: ${mainPayment['customer_gst_number']}',
                                      style: const pw.TextStyle(
                                          fontSize: 10,
                                          color: PdfColors.grey700)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      pw.Divider(height: 5), // Divider after header

                      // Transaction Breakdown Table Header
                      pw.Header(
                        level: 0,
                        child: pw.Text('Transaction Breakdown'.tr,

                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 14,
                                color: PdfColors.blueGrey700)),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // 2. Transaction Breakdown Table (Paginatable Content)
            pw.Table.fromTextArray(
              // Headers will repeat on new pages with MultiPage by default
              headers: [
                '${mainPayment['payment_type'] == 'Invoice Payment' ? 'Invoice Date.' : 'Order Date.'}',
                '${mainPayment['payment_type'] == 'Invoice Payment' ? 'Invoice No.' : 'Order No.'}',
'Invoice Amount'.tr,
                'Balance Before',
                'Current Paid',
                'Balance After'
              ],
              data: paymentItems // <--- **NO LIMIT**
                  .map((item) {
                return [
                  item['initial_bill_created_at'] ?? 'N/A',
                  item['ref_number'] ?? 'N/A',
                  _formatCurrency(item['invoice_amount']),
                  _formatCurrency(item['previous_credit_amount']),
                  _formatCurrency(item['paid_amount']),
                  _formatCurrency(item['credit']),
                ];
              }).toList(),
              border: pw.TableBorder.all(color: PdfColors.grey400),
              headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                  color: PdfColors.white),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignment: pw.Alignment.center,
              cellPadding: const pw.EdgeInsets.all(5),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.5),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(2),
                4: const pw.FlexColumnWidth(2),
              },
            ),

            pw.SizedBox(height: 20),

            // 3. Summary Totals and Outstanding (Will appear immediately after the table ends)
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Payment Methods Breakdown
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Payment Methods',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 14,
                              color: PdfColors.blueGrey700)),
                      if (double.tryParse(
                              mainPayment['total_cash']?.toString() ?? '0')! >
                          0)
                        _buildPdfInfoRow('Cash Amount',
                            _formatCurrency(mainPayment['total_cash'])),
                      if (double.tryParse(
                              mainPayment['total_upi']?.toString() ?? '0')! >
                          0)
                        _buildPdfInfoRow('UPI Amount',
                            _formatCurrency(mainPayment['total_upi'])),
                    ],
                  ),
                ),
                pw.SizedBox(width: 20),
                // Final Summary Totals
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      _buildPdfTotalRow('Payment Received:',
                          _formatCurrency(mainPayment['total_paid']),
                          isBold: true),
                      pw.SizedBox(height: 10),
                      pw.Divider(thickness: 1),
                      pw.Text('Outstanding Balance',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 14,
                              color: PdfColors.red800)),
                      _buildPdfTotalRow(
                          'Previous Outstanding:',
                          _formatCurrency(mainPayment[
                              'previous_outstanding_amount_of_bill']),
                          isBold: false),
                      _buildPdfTotalRow(
                          'Current Outstanding:',
                          _formatCurrency(mainPayment[
                              'total_current_credit_amount_of_bill']),
                          isBold: false),
                      _buildPdfTotalRow(
                          'Total Outstanding:',
                          _formatCurrency(
                              mainPayment['total_outstanding_amount_of_bill']),
                          isBold: true,
                          valueStyle: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 16,
                            color: PdfColors.red800,
                          )),
                    ],
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            // 4. Footer (Moved to the end of the flow content)
            pw.Divider(),
            pw.Center(
              child: pw.Text('Thank you for your business!',
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: 12)),
            ),
          ];
        },
      ),
    );
    return pdf.save();
  }

  /// Helper function to build a row for the PDF document.
  pw.Widget _buildPdfInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.0),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('$label:',
              style:
                  const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  /// Helper function to build a total row for the PDF document.
  pw.Widget _buildPdfTotalRow(String label, String value,
      {bool isBold = false, pw.TextStyle? valueStyle}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.0),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
              style: pw.TextStyle(
                  fontWeight:
                      isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                  fontSize: 12)),
          pw.Text(value,
              style: valueStyle ??
                  pw.TextStyle(
                      fontWeight:
                          isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
                      fontSize: 12)),
        ],
      ),
    );
  }

  /// Generates the byte data for a PDF document.
  Future<void> _sharePdf(Map<String, dynamic> mainPayment,
      List<Map<String, dynamic>> paymentItems) async {
    setState(() {
      _isShareButtonLoading = true;
    });
    try {
      final pdfBytes = await _generatePdfBytes(
          PdfPageFormat.a4, context, mainPayment, paymentItems);
      await Printing.sharePdf(
          bytes: pdfBytes,
          filename: 'payment_receipt_${widget.paymentRefNo}.pdf',
          body: 'Payment Receipt for Bill ${widget.paymentRefNo}');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error sharing PDF".tr + ":")),
      );
    } finally {
      setState(() {
        _isShareButtonLoading = false;
      });
    }
  }

  /// Handles printing to a thermal printer.
  Future<void> _printToThermalPrinter(Map<String, dynamic> mainPayment,
      List<Map<String, dynamic>> paymentItems) async {
    setState(() {
      _isPrintButtonLoading = true;
    });
    try {
      final bytes =
          await _getThermalReceiptBytes(context, mainPayment, paymentItems);
      await PrintService.printBytes(context, bytes);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error printing".tr + ":")),
      );
    } finally {
      setState(() {
        _isPrintButtonLoading = false;
      });
    }
  }

  /// Handles sharing the PDF.

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: 'Bill No'.tr + '. ${widget.paymentRefNo}',
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _paymentDetails,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator.adaptive());
          } else if (snapshot.hasError) {
            return Center(
              child: Container(
                // padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 50, color: Colors.red),
                    const SizedBox(height: 10),
                    Text('Error: ${snapshot.error}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _handleRefresh,
                      child:  Text("Try Again".tr),
                    ),
                  ],
                ),
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return RefreshIndicator(
              onRefresh: _handleRefresh,
              child:  SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child:
                        Text("No payment details found. Pull down to refresh.".tr),
                  ),
                ),
              ),
            );
          } else {
            final paymentItems = snapshot.data!;
            final mainPayment = paymentItems.first;

            return RefreshIndicator(
              onRefresh: _handleRefresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildMainPaymentCard(mainPayment),
                    const SizedBox(height: 20),
                     Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        'Transaction Breakdown'.tr,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildPaymentList(paymentItems),
                    const SizedBox(height: 20),
                    // Previous Outstanding Amount
                    if (mainPayment['previous_outstanding_amount_of_bill'] !=
                        null)
                      _buildDetailRow(
                        label: 'Previous Outstanding'.tr,
                        value: _formatCurrency(
                            mainPayment['previous_outstanding_amount_of_bill']),
                        isBold: false,
                      ),

                    // New Current Credit Amount
                    if (mainPayment['total_current_credit_amount_of_bill'] !=
                        null)
                      _buildDetailRow(
                        label: 'Current Credit'.tr,
                        value: _formatCurrency(
                            mainPayment['total_current_credit_amount_of_bill']),
                        isBold: true,
                      ),

                    // _buildDetailRow(
                    //   label: 'Current Paid',
                    //   value: _formatCurrency(mainPayment['paid_amount']),
                    //   isBold: true,
                    // ),

                    // Total Outstanding Amount
                    if (mainPayment['total_outstanding_amount_of_bill'] != null)
                      _buildDetailRow(
                        label: 'Total Outstanding'.tr,
                        value: _formatCurrency(
                            mainPayment['total_outstanding_amount_of_bill']),
                        isBold: true,
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CustomButton2(
                          loadingText: 'Printing...',
                          onTap: () =>
                              _printToThermalPrinter(mainPayment, paymentItems),
                          icon: Icons.print,
                          text: 'PRINT'.tr,
                          isLoading: _isPrintButtonLoading,
                        ),
                        const SizedBox(width: 20),
                        CustomButton2(
                          loadingText: 'Processing...',
                          onTap: () => _sharePdf(mainPayment, paymentItems),
                          icon: Icons.share,
                          text: 'SHARE'.tr,

                          buttonColor: AppColors.successColor,
                          isLoading: _isShareButtonLoading,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          }
        },
      ),
    );
  }

  /// Builds a detailed card for the main payment information.
  Widget _buildMainPaymentCard(Map<String, dynamic> mainPayment) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      elevation: 6.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
'Bill Reference'.tr + ': ${mainPayment['paymentRefNo']}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDarkColor),
            ),
            const Divider(
                height: 20, thickness: 1.5, color: AppColors.primaryDarkColor),
            _buildInfoRow(
              icon: Icons.attach_money,
              label: 'Bill Amount'.tr,

              value: _formatCurrency(mainPayment['total_amount']),
              valueStyle: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDarkColor,
              ),
            ),
            _buildInfoRow(
              icon: Icons.attach_money,
              label: 'Total Paid'.tr,

              value: _formatCurrency(mainPayment['total_paid']),
              valueStyle: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 10),
            _buildPaymentMethodRows(mainPayment),

            // _buildInfoRow(
            //   icon: Icons.timelapse,
            //   label: 'Payment Status',
            //   value: (mainPayment['payment_status'] ?? 'N/A').toUpperCase(),
            //   valueStyle: const TextStyle(
            //     fontWeight: FontWeight.bold,
            //     color: Colors.blueAccent,
            //   ),
            // ),
            _buildInfoRow(
              icon: Icons.calendar_today,
              label: 'Date'.tr,
              value: mainPayment['created_at'],
            ),
          ],
        ),
      ),
    );
  }

  /// Helper widget to build payment method rows if the amount is greater than 0.
  Widget _buildPaymentMethodRows(Map<String, dynamic> mainPayment) {
    final List<Widget> rows = [];
    if (double.parse(mainPayment['total_cash'] ?? '0') > 0) {
      rows.add(_buildInfoRow(
        icon: Icons.paid,
        label: 'Cash'.tr,
        value: _formatCurrency(mainPayment['cash']),
      ));
    }
    if (double.parse(mainPayment['total_upi'] ?? '0') > 0) {
      rows.add(_buildInfoRow(
        icon: Icons.qr_code,
        label: 'UPI'.tr,
        value: _formatCurrency(mainPayment['upi']),
      ));
    }
    if (double.parse(mainPayment['total_credit'] ?? '0') > 0) {
      rows.add(_buildInfoRow(
        icon: Icons.credit_card,
        label: 'Credit'.tr,

        value: _formatCurrency(mainPayment['credit']),
      ));
    }
    return Column(children: rows);
  }

  /// Builds a list of transaction breakdown items.
  Widget _buildPaymentList(List<Map<String, dynamic>> paymentItems) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: paymentItems.length,
      itemBuilder: (context, index) {
        final item = paymentItems[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          elevation: 3.0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- Invoice Number and Icon ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.receipt_long,
                            color: Colors.blue, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          'Invoice'.tr + ': ${item['ref_number'] ?? 'N/A'}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ],
                    ),
                    Text(
                      _formatCurrency(item['paid_amount']),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),

                const Divider(height: 20, thickness: 1),

                // --- Transaction Breakdown Details ---
                _buildDetailRow(
                  label: 'Invoice Amount'.tr,
                  value: _formatCurrency(item['invoice_amount']),
                  isBold: false,
                ),
                if (item['previous_credit_amount'] != null)
                  _buildDetailRow(
                    label: 'Balance Amount'.tr,
                    value: _formatCurrency(item['previous_credit_amount']),
                    isBold: false,
                  ),
                _buildDetailRow(
                  label: 'Current Paid'.tr,

                  value: _formatCurrency(item['paid_amount']),
                  isBold: true,
                ),
                _buildDetailRow(
                  label: 'New Balance'.tr,

                  value: _formatCurrency(item['credit']),
                  isBold: true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(
      {required String label, required String value, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isBold ? Colors.black87 : Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  /// Helper widget to build a consistent info row.
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    TextStyle? valueStyle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.black54,
              ),
            ),
          ),
          Text(
            value,
            textAlign: TextAlign.end,
            style: valueStyle ?? const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class PaymentSuccessScreen2 extends StatelessWidget {
  final String transactionId;
  final String amountPaid;
  final String paymentDate;
  final VoidCallback onBackToHome;
  final VoidCallback onViewDetails;

  const PaymentSuccessScreen2({
    Key? key,
    required this.transactionId,
    required this.amountPaid,
    required this.paymentDate,
    required this.onBackToHome,
    required this.onViewDetails,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async {
          // Return 'false' to prevent the user from popping the screen.
          return false;
        }, // Prevents the user from popping this screen
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.black),
              onPressed: () {
                onBackToHome();
              },
            ),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Success Icon or Animation
                  const Icon(
                    Icons.check_circle_outline,
                    color: Colors.green,
                    size: 100,
                  ),
                  const SizedBox(height: 24),

                  // Main Heading
                  Text(
'Payment Successful!'.tr,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                  ),
                  const SizedBox(height: 8),

                  // Subtitle
                  Text(
'Payment has been processed successfully.'.tr,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 40),

                  // Transaction Details Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          context,
'Transaction ID'.tr,
                          transactionId,
                        ),
                        const Divider(height: 20, color: Colors.grey),
                        _buildDetailRow(
                          context,
'Bill Amount'.tr,
                          amountPaid,
                          isBold: true,
                        ),
                        const Divider(height: 20, color: Colors.grey),
                        _buildDetailRow(
                          context,
'Date & Time'.tr,
                          paymentDate,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Call to Action Buttons
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: onBackToHome,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child:  Text(
'Back to Home'.tr,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: onViewDetails,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child:  Text(
'View Order Details'.tr,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ));
  }

  Widget _buildDetailRow(BuildContext context, String title, String value,
      {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Text(
          value,
          style: isBold
              ? Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.bold)
              : Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}