

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/config/apiConfig.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:pos/config/language_provider.dart';

import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/Services/apiService.dart';
import 'package:pos/Services/storageService.dart';
import '../../widgets/FilterWidget.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'StockPurchaseReportScreen.dart';


class NewRevenueReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  bool isLoading=false;

  List<String> _selectedBranchId=[""];

  List<String> get selectedBranchId => _selectedBranchId;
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
  double totalAdvanceAmount = 0.00;
  double totalOrderBalanceAmount=0.00;
  DateTime? _singleDate;

  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime(DateTime
        .now()
        .year, DateTime
        .now()
        .month, DateTime
        .now()
        .day),
    end: DateTime(DateTime
        .now()
        .year, DateTime
        .now()
        .month, DateTime
        .now()
        .day),
  );

  double totalDiscountAmount = 0.00;
  DateTimeRange get dateRange => _dateRange;
  DateTime? get singleDate => _singleDate;

  set dateRange(DateTimeRange range) {
    _dateRange = range;
    fetchRevenue();
  }

  Future<void> fetchRevenue() async {
    try {
      isLoading = true;
      notifyListeners();

      final queryParameters = <String, dynamic>{};
      final loginData = await SessionStorageService.getUserInfo();

      // Determine the branch_id to use
      String? branchId;
      if (loginData?.employeeRole == 'Admin' || loginData?.employeeRole == 'Admin 2') {
        branchId = selectedBranchId.map((e) => e.toString()).join(',');
      } else {
        branchId = loginData?.branchId.toString();
      }

      if (branchId != null && branchId.isNotEmpty) {
        queryParameters['branch_id'] = branchId;
      }

      final now = DateTime.now();
      final fromDate = DateFormat('yyyy-MM-dd').format(dateRange!.start);

      final toDate = DateFormat('yyyy-MM-dd').format(dateRange!.end);

      queryParameters['from_date'] = fromDate;
      queryParameters['to_date'] = toDate;



      final response = await _apiService.get(
        endpoint: '${ApiBath.getrevenue}',
        queryParameters: queryParameters,
      );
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
            double.tryParse(data['total_order_payment_amount'].toString()) ?? 0.00; // Not used in UI
        totalDiscountAmount =
            double.tryParse(data['total_discount_amount'].toString()) ?? 0.00;
        totalAdvanceAmount =
            double.tryParse(data['total_advance_amount'].toString()) ?? 0.00;
        totalOrderBalanceAmount =
            double.tryParse(data['total_order_balance_amount'].toString()) ?? 0.00;
      }
    } catch (error) {
      if (kDebugMode) {
        print('Error fetching revenue: $error');
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  set selectedBranchId(List<String> branchId) {
    _selectedBranchId = branchId;
    fetchRevenue();
  }

  void resetData() {
    totalRevenue = 0.00;
    totalExpense = 0.00;
    totalPurchase = 0.00;
    ProductLoss = 0.00;
    totalStockPurchases = 0.00;
    balance = 0.00;
    refund = 0.00;
    totalpayment = 0.00; // Not used in UI
    totalAdvanceAmount = 0.00;
    totalOrderBalanceAmount=0.00;
    CreditAmount=0.00;
    totalDiscountAmount = 0.00;

    notifyListeners();
  }
}

// Reusable widget for a single metric card that adapts its content
class MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final String? percentage;
  final bool isMobile;

  const MetricCard({ //NOSONAR
    Key? key,
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.isMobile,
    this.percentage,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: Colors.white,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(icon, color: iconColor, size: 24),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '₹ $value',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: isMobile ? 24 : 30,
                  ),
                  maxLines: 1,
                ),
              ),
            ],
          ),
      ),
    );
  }
}

// Main screen widget that adapts dynamically
class RevenueReportNewScreen extends StatefulWidget {
  const RevenueReportNewScreen({super.key});

  @override
  State<RevenueReportNewScreen> createState() => _RevenueReportNewScreenState();
}

class _RevenueReportNewScreenState extends State<RevenueReportNewScreen> {
  ValueNotifier<UserModel?> loginDataNotifier = ValueNotifier(null);


  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  loadInitialData() async {
    loginDataNotifier.value = await SessionStorageService.getUserInfo();
    final notifier = Provider.of<NewRevenueReportNotifier>(context, listen: false);
    final branchId =  loginDataNotifier.value?.branchId.toString();
    notifier.selectedBranchId = [(loginDataNotifier.value?.branchId.toString()) ?? ''];
    await notifier.fetchRevenue();
  }

  Map<String, dynamic> getRevenueData() {
    final notifier = Provider.of<NewRevenueReportNotifier>(context,listen: false);
    return {
      'revenue': {
        'title': 'Revenue'.tr,
        'value': '${notifier.totalRevenue}',
        'icon': Icons.trending_up,
        'iconColor': const Color(0xFF4CAF50),
      },
      'expense': {
        'title': 'Expense'.tr,
        'value':  '${notifier.totalExpense}',
        'icon': Icons.trending_down,
        'iconColor': const Color(0xFFF44336),
      },
      'balance': {
        'title': 'Balance'.tr,
        'value':  '${notifier.balance}',
        'icon': Icons.account_balance,
        'iconColor': const Color(0xFF2196F3),
      },
      'other_metrics': [
        {
          'title': 'Stock Purchase'.tr,
          'value': '${notifier.totalStockPurchases}',
          'icon': Icons.inventory,
          'iconColor': const Color(0xFF3F51B5),
        },
        {
          'title': 'Product Loss'.tr,
          'value':  '${notifier.ProductLoss}',
          'icon': Icons.error,
          'iconColor': const Color(0xFFF44336),
        },
        {
          'title': 'Refund'.tr,
          'value':  '${notifier.refund}',
          'icon': Icons.receipt_long,
          'iconColor': const Color(0xFF4CAF50),
        },
        {
          'title': 'Discount'.tr,
          'value':  '${notifier.totalDiscountAmount}',
          'icon': Icons.discount,
          'iconColor': const Color(0xFFE91E63),
        },
        {
          'title': 'Credit'.tr,
          'value':  '${notifier.CreditAmount}',
          'icon': Icons.credit_card,
          'iconColor': const Color(0xFF673AB7),
        },
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserModel?>(
      valueListenable: loginDataNotifier,
      builder: (context, loginData, child) {
        return Consumer<NewRevenueReportNotifier>(
          builder: (context, notifier, child) {
            return PublicScaffold(
              title: 'Revenue Report'.tr,
              isLoading: notifier.isLoading,
              body: LayoutBuilder(
                builder: (context, constraints) {
                  final isMobile = constraints.maxWidth < 600;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ReusableFilterWidget(
                        type: ReportFilterType.branch,
                        showBranch: (loginData?.employeeRole == 'Admin' ||
                            loginData?.employeeRole == 'Admin 2'),
                        showDateRange: true,
                        showSingleDate: false,
                        showCustomer: false,
                        showItem: false,
                        showEmployee: false,
                        selectedBranchId: notifier.selectedBranchId,
                        selectedDateRange: notifier.dateRange,
                        branchList: const [],
                        employeeList: [],
                        customerList: [],
                        onBranchChanged: (v) => notifier.selectedBranchId = v,
                        onDateRangeChanged: (v) => notifier.dateRange = v!,
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 8 : 16, vertical: 8),
                          children: [
                            isMobile
                                ? _buildMobileMetrics()
                                : _buildTabletMetrics(),
                            SizedBox(height: isMobile ? 24 : 32),
                            Text(
                              'Other Metrics'.tr,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: isMobile ? 18 : 24,
                              ),
                            ),
                            SizedBox(height: isMobile ? 16 : 24),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: isMobile ? 2 : 4,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: isMobile ? 1.5 : 1.2,
                              ),
                              itemCount: getRevenueData()['other_metrics']
                                  .length,
                              itemBuilder: (context, index) {
                                final metric = (getRevenueData()['other_metrics'] as List)[index];
                                return MetricCard(
                                  title: metric['title'],
                                  value: metric['value'],
                                  icon: metric['icon'],
                                  iconColor: metric['iconColor'],
                                  isMobile: isMobile,
                                  key: Key('other-metric-$index'),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMobileMetrics() {
    return Column(
      children: [
        MetricCard(
          title: getRevenueData()['revenue']['title'],
          value: getRevenueData()['revenue']['value'],
          icon: getRevenueData()['revenue']['icon'],
          iconColor: getRevenueData()['revenue']['iconColor'],
          isMobile: true,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: getRevenueData()['expense']['title'],
                value: getRevenueData()['expense']['value'],
                icon: getRevenueData()['expense']['icon'],
                iconColor: getRevenueData()['expense']['iconColor'],
                isMobile: true,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: MetricCard(
                title: getRevenueData()['balance']['title'],
                value: getRevenueData()['balance']['value'],
                icon: getRevenueData()['balance']['icon'],
                iconColor: getRevenueData()['balance']['iconColor'],
                isMobile: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTabletMetrics() {
    return Row(
      children: [
        Expanded(
          child: MetricCard(
            title: 'Total Revenue'.tr,
            value: getRevenueData()['revenue']['value'],
            icon: getRevenueData()['revenue']['icon'],
            iconColor: getRevenueData()['revenue']['iconColor'],
            percentage: getRevenueData()['revenue']['percentage'],
            isMobile: false,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: MetricCard(
            title: 'Total Expense'.tr,
            value: getRevenueData()['expense']['value'],
            icon: getRevenueData()['expense']['icon'],
            iconColor: getRevenueData()['expense']['iconColor'],
            percentage: getRevenueData()['expense']['percentage'],
            isMobile: false,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: MetricCard(
            title: 'Net Balance'.tr,
            value: getRevenueData()['balance']['value'],
            icon: getRevenueData()['balance']['icon'],
            iconColor: getRevenueData()['balance']['iconColor'],
            percentage: getRevenueData()['balance']['percentage'],
            isMobile: false,
          ),
        ),
      ],
    );
  }
}
