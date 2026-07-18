
import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:pos/Services/CommonService.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:pos/widgets/buttonsWidget.dart';
import 'package:pos/config/language_provider.dart';

import '../../DataStruncture/LoginData.dart';
import '../../Services/apiService.dart';
import '../../config/apiConfig.dart';
import '../../widgets/FilterWidget.dart';
import 'package:provider/provider.dart';
import '../../Services/storageService.dart';

class StockStatusReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _stockStatusList = [];
  final ValueNotifier<bool> _isLoading = ValueNotifier(false);
  List<String> _selectedBranchId=[""];

  // DateTime get fromDate => _fromDate;
  // DateTime get toDate => _toDate;
  List<String> get selectedBranchId => _selectedBranchId;
  List<Map<String, dynamic>> get stockStatusList => _stockStatusList;

  ValueNotifier<bool> get isLoading => _isLoading;

  Future<void> fetchStockStatusData() async {
    try {
      _stockStatusList = [];
      _isLoading.value = true;
      notifyListeners(); // Notify listeners to show the loading state

      final queryParameters = <String, dynamic>{};
      final loginData = await SessionStorageService.getUserInfo();

      // Determine the branch_id to use
      String? branchId;
      if (loginData?.employeeRole == 'Admin' || loginData?.employeeRole == 'Admin 2') {
        // For Admin roles, use the selected branches from the UI
        branchId = selectedBranchId.map((e) => e.toString()).join(',');
      } else {
        // For non-admin roles, use their specific branch ID
        branchId = loginData?.branchId.toString();
      }

      // Add branch_id to query parameters only if it's not null or empty
      if (branchId != null && branchId.isNotEmpty) {
        queryParameters['branch_id'] = branchId;
      }

      final response = await _apiService.get(
        endpoint: ApiBath.getstockalert,
        queryParameters: queryParameters,
      );

      if (response['success'] == true) {
        final rawData = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _stockStatusList = rawData;
      } else {
        // Handle the case where 'success' is false
        // You might want to show a more specific error message from the API
        // For example, based on response['message']
      }
    } catch (error) {
      // A robust way to handle the error, e.g., show a SnackBar or a dialog
      // _showErrorSnackBar('Error: $error');
    } finally {
      _isLoading.value = false;
      notifyListeners(); // Notify listeners to hide the loading state and update the UI
    }
  }

  set selectedBranchId(List<String> branchId) {
    _selectedBranchId = branchId;
    // notifyListeners();
    fetchStockStatusData();

  }




}

class StockStatusSummaryCard extends StatelessWidget {
  final int totalItems;
  final num totalStockQuantity;
  final double totalCostValue;
  final double totalSellingValue;
  final double totalProfit;

  const StockStatusSummaryCard({
    Key? key,
    required this.totalItems,
    required this.totalStockQuantity,
    required this.totalCostValue,
    required this.totalSellingValue,
    required this.totalProfit,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      color: AppColors.primaryDarkColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SummaryHeader(),
            const SizedBox(height: 16),
            _SummaryRow(icon: Icons.inventory, label: 'total_items_label'.tr, value: totalItems.toString()),
            _SummaryRow(icon: Icons.warehouse, label: 'stock_quantity'.tr, value: '${totalStockQuantity}'),
            _SummaryRow(icon: Icons.attach_money, label: 'cost_value'.tr, value: "₹ ${totalCostValue.toStringAsFixed(2)}"),
            _SummaryRow(icon: Icons.sell, label: 'selling_value'.tr, value: "₹ ${totalSellingValue.toStringAsFixed(2)}"),
            const Divider(height: 24, thickness: 1, color: Colors.white70),
            _SummaryRow(
              icon: Icons.trending_up,
              label: 'profit'.tr,
              value: "₹ ${totalProfit.toStringAsFixed(2)}",
              valueColor: totalProfit >= 0 ? Colors.white : AppColors.dangerColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.bar_chart, color: Colors.white, size: 26),
        const SizedBox(width: 8),
        Text(
          'Summary'.tr,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.secondaryDarkColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: valueColor ?? Colors.white,
            ), // Use provided valueColor or default to white
          ),
        ],
      ),
    );
  }
}

class StockStatusListReportScreen extends StatefulWidget {
  const StockStatusListReportScreen({super.key});

  @override
  State<StockStatusListReportScreen> createState() => _StockStatusListReportScreenState();
}

// The rest of your imports and methods remain the same.

class _StockStatusListReportScreenState extends State<StockStatusListReportScreen> with SingleTickerProviderStateMixin {
  UserModel? loginData;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  loadInitialData() async {
    loginData = await SessionStorageService.getUserInfo();
    final notifier = Provider.of<StockStatusReportNotifier>(context, listen: false);
    // Admin roles should see all branches by default, others their own
    if (loginData != null && loginData!.employeeRole != 'Admin' && loginData!.employeeRole != 'Admin 2') {
      notifier.selectedBranchId = [loginData!.branchId.toString()];
    } else {
      notifier.selectedBranchId = [""]; // Empty represents "All Branches"
    }
    await notifier.fetchStockStatusData();
    // No setState needed
  }

  // --- Summary Calculation Methods ---
  int _calculateTotalItems(List<Map<String, dynamic>> list) {
    return list.length;
  }

  num _calculateTotalStockQuantity(List<Map<String, dynamic>> list) {
    return list.fold<double>(0.0, (sum, item) {
      final quantity = item['stock_quantity'] ?? 0.0;
      return sum + quantity;
    });
  }

  double _calculateTotalCostValue(List<Map<String, dynamic>> list) {
    return list.map((item) => double.tryParse(item['totalCostValue'].toString()) ?? 0.0).sum;
  }

  double _calculateTotalSellingValue(List<Map<String, dynamic>> list) {
    return list.map((item) => double.tryParse(item['totalSellingValue'].toString()) ?? 0.0).sum;
  }

  double _calculateTotalProfit(List<Map<String, dynamic>> list) {
    return list.map((item) => double.tryParse(item['totalProfit'].toString()) ?? 0.0).sum;
  }

  // New method to show the summary in a Bottom Sheet
  void _showSummaryBottomSheet(BuildContext context, List<Map<String, dynamic>> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) {
            return ListView(
              controller: controller,
              children: [
                StockStatusSummaryCard(
                  totalItems: _calculateTotalItems(data),
                  totalStockQuantity: _calculateTotalStockQuantity(data),
                  totalCostValue: _calculateTotalCostValue(data),
                  totalSellingValue: _calculateTotalSellingValue(data),
                  totalProfit: _calculateTotalProfit(data),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StockStatusReportNotifier>(
      builder: (context, notifier, child) {
        // Filtered lists for each tab
        final allStock = notifier.stockStatusList;
        final lowStock = allStock.where((item) => item['stock_status'] == 'Low Stock').toList();
        final noStock = allStock.where((item) => item['stock_status'] == 'No Stock').toList();
        final currentStock = allStock.where((item) => item['stock_status'] == 'OK').toList();

        return PublicScaffold(
          title: 'Stock Status Report'.tr,
          body: Column(
            children: [
              if (loginData != null) // Ensure loginData is loaded before showing filter
                ReusableFilterWidget(
                  type: ReportFilterType.branch,
                  showBranch: loginData?.employeeRole == 'Admin' || loginData?.employeeRole == 'Admin 2',
                  showDateRange: false,
                  showSingleDate: false,
                  showCustomer: false,
                  showItem: false,
                  showEmployee: false,
                  selectedBranchId: notifier.selectedBranchId,
                  branchList: const [],
                  employeeList: const [],
                  customerList: const [],
                  onBranchChanged: (v) => notifier.selectedBranchId = v,
                ),
              ListTile(
                title: Text('View Overall Summary'.tr, style: const TextStyle(fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => _showSummaryBottomSheet(context, allStock),
                tileColor: AppColors.lightGrey,
              ),
              TabBar(
                controller: _tabController,
                labelColor: AppColors.primaryDarkColor,
                unselectedLabelColor: Colors.grey.shade600,
                indicatorColor: AppColors.secondaryDarkColor,
                isScrollable: true,
                tabs: [
                  Tab(text: 'All Stock'.tr + ' (${allStock.length})'),
                  Tab(text: 'In Stock'.tr + ' (${currentStock.length})'),
                  Tab(text: 'Low Stock'.tr + ' (${lowStock.length})'),
                  Tab(text: 'No Stock'.tr + ' (${noStock.length})'),
                ],
              ),
              Expanded(
                child: ValueListenableBuilder<bool>(
                  valueListenable: notifier.isLoading,
                  builder: (context, isLoading, _) {
                    if (isLoading) {
                      return const LoaderWidget();
                    }
                    return TabBarView(
                      controller: _tabController,
                      children: [
                        _buildDataTable(allStock),
                        _buildDataTable(currentStock),
                        _buildDataTable(lowStock),
                        _buildDataTable(noStock),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      });

  }

  Widget _buildDataTable(List<Map<String, dynamic>> data) {
    if (data.isEmpty) {
      return  Center(child: Text('no_data_found_msg'.tr));
    }
    return FixedColumnDataTable(
      headers: ['Item'.tr, 'Stock'.tr, 'Cost'.tr, 'Selling'.tr, 'Profit'.tr],
      data: List<List<String>>.generate(data.length, (index) {
        final e = data[index];
        return [
          e['item_name'].toString(),
          Commonservice.formatQuantity(e['stock_quantity']),
          (e['totalCostValue'] ?? 0.0).toStringAsFixed(2),
          (e['totalSellingValue'] ?? 0.0).toStringAsFixed(2),
          (e['totalProfit'] ?? 0.0).toStringAsFixed(2),
        ];
      }),
    );
  }
}
