import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import '../../Services/apiService.dart';
import '../../Services/storageService.dart';
import '../../config/apiConfig.dart';
import 'package:provider/provider.dart';
import '../../widgets/CommonWidget.dart';
import 'package:intl/intl.dart';
import 'package:pos/config/language_provider.dart';

import 'TakeOrderScreen.dart';

class MergedTableReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<dynamic> mergedGroups = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> loadMergedTables() async {
    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      final loginData = await SessionStorageService.getUserInfo();
      final params = {
        'branch_id': loginData?.branchId,
        'status': 'in'
      };

      final response = await _apiService.get(
        endpoint: ApiBath.GetCustomerGroupList,
        queryParameters: params,
      );
      if (response != null && response['success'] == true) {
        final List<dynamic> data = response['data'] ?? [];

        // Sort in descending order
        data.sort((a, b) {
          final DateTime? dateA = DateTime.tryParse(a['in_time']);
          final DateTime? dateB = DateTime.tryParse(b['in_time']);
          if (dateA == null || dateB == null) return 0;
          return dateB.compareTo(dateA);
        });

        mergedGroups = data;
      } else {
        errorMessage = response?['message'] ?? 'Failed to fetch merged tables';
        mergedGroups = [];
      }
    } catch (e) {
      errorMessage = 'Error loading merged tables: ${e.toString()}';
      mergedGroups = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
class MergedTablesScreen extends StatefulWidget {
  const MergedTablesScreen({super.key});

  @override
  State<MergedTablesScreen> createState() => _MergedTablesScreenState();
}
class _MergedTablesScreenState extends State<MergedTablesScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<MergedTableReportNotifier>(context, listen: false)
          .loadMergedTables();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MergedTableReportNotifier>(
      builder: (context, notifier, _) {
        return PublicScaffold(
          title: 'Manage Table Orders',
          body: _buildBody(notifier),
        );
      },
    );
  }

  Widget _buildBody(MergedTableReportNotifier notifier) {
    if (notifier.isLoading && notifier.mergedGroups.isEmpty) {
      return _buildLoadingState();
    }

    if (notifier.errorMessage != null) {
      return _buildErrorState(notifier);
    }

    if (notifier.mergedGroups.isEmpty) {
      return _buildEmptyState(notifier);
    }

    return _buildContent(notifier);
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue)),
          const SizedBox(height: 20),
          Text(
            'Loading merged tables...',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(MergedTableReportNotifier notifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red[400],
              size: 50,
            ),
            const SizedBox(height: 20),
            Text(
              notifier.errorMessage!,
              style: TextStyle(
                color: Colors.red[700],
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => notifier.loadMergedTables(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                elevation: 2,
              ),
              child: const Text(
                'Retry',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(MergedTableReportNotifier notifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.table_restaurant_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 20),
            const Text(
              'No Merged Tables Found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'When tables are merged, they will appear here',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: () => notifier.loadMergedTables(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                elevation: 2,
              ),
              child: const Text(
                'Refresh',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(MergedTableReportNotifier notifier) {
    return Stack(
      children: [
        // Backdrop
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.blue.shade50.withOpacity(0.3),
                Colors.grey.shade100.withOpacity(0.3),
              ],
            ),
          ),
        ),

        RefreshIndicator(
          color: AppColors.primaryDarkColor,
          backgroundColor: Colors.white,
          onRefresh: () => notifier.loadMergedTables(),
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 80),
            itemCount: notifier.mergedGroups.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final group = notifier.mergedGroups[index];
              return _buildMergedGroupCard(group);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMergedGroupCard(Map<String, dynamic> group) {
    final tables = group['tables_data'] as List<dynamic>;

    final tableNames = tables
        .map((table) => (table['table_name'] ?? '').toUpperCase())
        .where((name) => name.isNotEmpty)
        .toList();

    final groupName = group['customer_group_name'] ?? 'Unnamed Group';
    final inTime = DateTime.parse(group['in_time']);
    final formattedTime = DateFormat('hh:mm a, MMM dd').format(inTime.toUtc());

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Combined Table Names and Group Name with styled colors
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${tableNames.join(" + ")}   ',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                TextSpan(
                                  text: '(${groupName})',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blueGrey, // You can also use Colors.grey if preferred
                                  ),
                                ),
                              ],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                        ],
                      ),
                    ),

                    Container(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
                      decoration: BoxDecoration(
                        color: group['status'] == 'IN'
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: group['status'] == 'IN'
                              ? Colors.blue
                              : Colors.orange,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        group['status'] ?? '',
                        style: TextStyle(
                          color: group['status'] == 'IN'
                              ? Colors.green[800]
                              : Colors.orange[900],
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildInfoChip(
                        icon: Icons.people,
                        value: '  ${group['customer_count']}',
                        label: 'Customers',
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 5),
                      _buildInfoChip(
                        icon: Icons.access_time,
                        value: formattedTime,
                        label: 'In Time',
                        color: Colors.purple,
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => TakeOrderScreen(
                                customerGroupId: group['customer_group_id'].toString(),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: Colors.green.shade300,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.2),
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shopping_cart, color: Colors.green,size: 15,),
                              SizedBox(width: 5,height: 22,),
                              Text(
                                'take_order'.tr,
                                style: TextStyle(
                                  color: Colors.green.shade800,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TABLE DETAILS',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                ...tables.map((table) => _buildTableInfo(table)).toList(),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildInfoChip({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 100),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5.8, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: color.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: color.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableInfo(Map<String, dynamic> table) {
    if (table['table_id'] == null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.red.withOpacity(0.2),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red[400], size: 22),
            const SizedBox(width: 12),
            const Text(
              'Table data not available',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    final occupiedSeats = table['occupied_seats']?.join(', ') ?? 'None';
    final totalSeats = table['table_capacity'] ?? 0;
    final occupiedCount = table['total_seats_occupied'] ?? 0;
    final percentage = totalSeats > 0 ? (occupiedCount / totalSeats) : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.black12,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.table_restaurant,
              color: Colors.blue,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (table['table_name']?.toString().toUpperCase() ?? 'UNNAMED TABLE'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),

                const SizedBox(height: 4),
                Text(
                  'Capacity: $totalSeats / Occupied: $occupiedCount',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.black,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (occupiedSeats.isNotEmpty && occupiedSeats != 'None')
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Seat Number: $occupiedSeats',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  value: percentage,
                  backgroundColor: Colors.grey[200],
                  color: percentage >= 0.8 ? Colors.orange : Colors.green,
                  strokeWidth: 6,
                ),
              ),
              Text(
                '$occupiedCount/$totalSeats',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}