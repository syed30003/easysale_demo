import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Services/apiService.dart';
import '../../Services/storageService.dart';
import '../../Services/toastService.dart';
import '../../config/AppColors.dart';
import '../../config/apiConfig.dart';
import '../../widgets/CommonWidget.dart';
import '../../widgets/lebelWidget.dart';
import 'package:pos/config/language_provider.dart';

class TableStatusNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> tablesList = [];
  List<Map<String, dynamic>> commonTablesList = [];
  bool isLoading = false;
  bool isLoadingCommon = false;
  Set<SeatKey> selectedSeats = {};
  String selectedTab = 'merge';
  String? selectedBranchId;
  String? selectedWaiterId;

  Future<void> loadTables() async {
    try {
      isLoading = true;
      notifyListeners();
      final loginData = await SessionStorageService.getUserInfo();
      selectedBranchId = loginData?.branchId.toString();
      selectedWaiterId = loginData?.employeeId.toString();
      final params = {
        'branch_id': loginData?.branchId,
        'waiter_id': loginData?.employeeId
      };
      final response = await _apiService.get(
        endpoint: ApiBath.getMyTabelList,
        queryParameters: params,
      );
      tablesList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading tables: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCommonTables() async {
    try {
      isLoadingCommon = true;
      notifyListeners();
      final loginData = await SessionStorageService.getUserInfo();
      final params = {'branch_id': loginData?.branchId};
      final response = await _apiService.get(
        endpoint: ApiBath.getMyTabelList,
        queryParameters: params,
      );
      commonTablesList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading common tables: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      isLoadingCommon = false;
      notifyListeners();
    }
  }

  void setSelectedTab(String tab) {
    selectedTab = tab;
    notifyListeners();
  }

  void toggleSeatSelection(String tableName, int seatNumber, int tableId) {
    final key = SeatKey(tableName, seatNumber, tableId);
    if (selectedSeats.contains(key)) {
      selectedSeats.remove(key);
    } else {
      selectedSeats.add(key);
    }
    notifyListeners();
  }

  void clearSelections() {
    selectedSeats.clear();
    notifyListeners();
  }

  Future<bool> createMergedGroup() async {
    if (selectedSeats.isEmpty) {
      ToastificationService.showToast(
        description: 'select_seat_msg'.tr,
        type: ToastType.warning,
      );
      return false;
    }

    try {
      final loginData = await SessionStorageService.getUserInfo();
      final chairsJson = selectedSeats.map((key) {
        return {
          "seat_id": null,
          "table_id": key.tableId,
          "seat_number": key.seatNumber.toString(),
        };
      }).toList();

      final payload = {
        "customer_group_id": null,
        "reservation_id": null,
        "customer_group_name": "${DateTime.now().millisecondsSinceEpoch}",
        "table_mode": "merge",
        "status": "IN",
        "customer_count": selectedSeats.length,
        "branch_id": loginData?.branchId,
        "user_id": loginData?.userId,
        "in_time": DateTime.now().toString().split('.')[0],
        "out_time": null,
        "chairs_json": chairsJson,
      };

      final response = await _apiService.post(
        endpoint: ApiBath.CreateUpdateTableGroup,
        data: payload,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'tables_merged'.tr,
          type: ToastType.success,
        );
        clearSelections();
        await loadTables();
        await loadCommonTables();
        return true;
      } else {
        throw Exception(response['message'] ?? "Failed to merge tables");
      }
    } catch (e) {
      ToastificationService.showToast(
        description: "Error merging tables: ${e.toString()}",
        type: ToastType.danger,
      );
      return false;
    }
  }
}
class SeatKey {
  final String tableName;
  final int seatNumber;
  final int tableId;

  SeatKey(this.tableName, this.seatNumber, this.tableId);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is SeatKey &&
              runtimeType == other.runtimeType &&
              tableName == other.tableName &&
              seatNumber == other.seatNumber &&
              tableId == other.tableId;

  @override
  int get hashCode => tableName.hashCode ^ seatNumber.hashCode ^ tableId.hashCode;
}
class TableStatusScreen extends StatefulWidget {
  const TableStatusScreen({super.key});

  @override
  State<TableStatusScreen> createState() => _TableStatusScreenState();
}
class _TableStatusScreenState extends State<TableStatusScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = context.read<TableStatusNotifier>();
      notifier.loadTables();
      notifier.loadCommonTables();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TableStatusNotifier>(
      builder: (context, notifier, _) {
        return PublicScaffold(
          isLoading: notifier.isLoading || notifier.isLoadingCommon,
          title: notifier.selectedTab == 'merge' ? 'my_tables'.tr : 'all_tables'.tr,
          body: Column(
            children: [
              _buildTabHeader(notifier),
              Expanded(
                child: notifier.selectedTab == 'merge'
                    ? _buildMergeView(context, notifier)
                    : _buildCommonView(context, notifier),
              ),
              _buildFooter(context, notifier),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabHeader(TableStatusNotifier notifier) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 0, horizontal: 1),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: notifier.selectedTab == 'merge'
                    ? AppColors.primaryDarkColor
                    : Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => notifier.setSelectedTab('merge'),
              child: Text(
                'my_tables'.tr,
                style: TextStyle(
                  color: notifier.selectedTab == 'merge'
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),
          ),
          Expanded(
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: notifier.selectedTab == 'common'
                    ? AppColors.primaryDarkColor
                    : Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => notifier.setSelectedTab('common'),
              child: Text(
                'all_tables'.tr,
                style: TextStyle(
                  color: notifier.selectedTab == 'common'
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMergeView(BuildContext context, TableStatusNotifier notifier) {
    if (notifier.isLoading) return Center(child: CircularProgressIndicator());
    if (notifier.tablesList.isEmpty) {
      return NoDataFoundScreen(
        imagePath: null,
        title: 'no_tables_available'.tr,
        message: 'no_tables_assigned'.tr,
      );
    }
    return RefreshIndicator(
      onRefresh: () => notifier.loadTables(),
      child: ListView.builder(
        padding: EdgeInsets.all(8),
        itemCount: notifier.tablesList.length,
        itemBuilder: (context, index) {
          return _buildTableCard(notifier.tablesList[index], context, notifier);
        },
      ),
    );
  }

  Widget _buildCommonView(BuildContext context, TableStatusNotifier notifier) {
    if (notifier.isLoadingCommon && notifier.commonTablesList.isEmpty) {
      return Center(child: CircularProgressIndicator());
    }
    if (notifier.commonTablesList.isEmpty) {
      return NoDataFoundScreen(
        imagePath: null,
        title: 'no_tables_available'.tr,
        message: 'no_tables_branch'.tr,
      );
    }
    return RefreshIndicator(
      onRefresh: () => notifier.loadCommonTables(),
      child: ListView.builder(
        padding: EdgeInsets.all(8),
        itemCount: notifier.commonTablesList.length,
        itemBuilder: (context, index) {
          return _buildTableCard(notifier.commonTablesList[index], context, notifier);
        },
      ),
    );
  }

  Widget _buildTableCard(
      Map<String, dynamic> table,
      BuildContext context,
      TableStatusNotifier notifier,
      ) {
    final tableName = table['table_name']?.toString().toUpperCase() ?? 'na'.tr;
    final capacity = (table['table_capacity'] as int?) ?? 0;
    final occupiedSeats = (table['occupied_seat_numbers'] as List<dynamic>?)
        ?.map((e) => int.tryParse(e.toString()) ?? 0)
        .where((num) => num > 0)
        .toSet() ?? <int>{};
    final reservedSeats = (table['reserved_seat_numbers'] as List<dynamic>?)
        ?.map((e) => int.tryParse(e.toString()) ?? 0)
        .where((num) => num > 0)
        .toSet() ?? <int>{};
    final tableId = (table['table_id'] as int?) ?? 0;
    final available = capacity - occupiedSeats.length - reservedSeats.length;
    final percentageAvailable = capacity > 0 ? (available / capacity) : 0;

    return Card(
      margin: EdgeInsets.symmetric(vertical: 5, horizontal: 0),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tableName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Capacity: $capacity',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black,
                        fontWeight: FontWeight.bold
                      ),
                    ),
                  ],
                ),
                Chip(
                  backgroundColor: percentageAvailable > 0.5
                      ? Colors.green[100]
                      : percentageAvailable > 0.2
                      ? Colors.orange[100]
                      : Colors.red[100],
                  label: Text(
                    '${(percentageAvailable * 100).toStringAsFixed(0)}% Free',
                    style: TextStyle(
                      color: percentageAvailable > 0.5
                          ? Colors.green[800]
                          : percentageAvailable > 0.2
                          ? Colors.orange[800]
                          : Colors.red[800],
                    ),
                  ),
                ),
              ],
            ),
            Divider(thickness: 1),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(capacity, (index) {
                final seatNumber = index + 1;
                final isOccupied = occupiedSeats.contains(seatNumber);
                final isReserved = reservedSeats.contains(seatNumber);
                final isSelected = notifier.selectedSeats
                    .contains(SeatKey(tableName, seatNumber, tableId));

                Color seatColor;
                if (isOccupied) {
                  seatColor = Colors.red;
                } else if (isReserved) {
                  seatColor = Colors.orange;
                } else if (isSelected) {
                  seatColor = Colors.blue;
                } else {
                  seatColor = Colors.green;
                }

                return GestureDetector(
                  onTap: () {
                    if (!isOccupied && !isReserved) {
                      notifier.toggleSeatSelection(tableName, seatNumber, tableId);
                    }
                  },
                  child: Tooltip(
                    message: isOccupied
                        ? 'Occupied'
                        : isReserved
                        ? 'Reserved'
                        : 'available'.tr,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: seatColor,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: Colors.white, width: 2)
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          seatNumber.toString(),
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatusIndicator('available'.tr, Colors.green),
                _buildStatusIndicator('Occupied', Colors.red),
                _buildStatusIndicator('Reserved', Colors.orange),
                _buildStatusIndicator('Selected', Colors.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIndicator(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context, TableStatusNotifier notifier) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primaryDarkColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.clear, color: Colors.white),
                onPressed: notifier.selectedSeats.isNotEmpty
                    ? () => notifier.clearSelections()
                    : null,
              ),
              if (notifier.selectedSeats.isNotEmpty)
                Text(
                  '${notifier.selectedSeats.length} selected',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: notifier.selectedSeats.isNotEmpty
                ? () async {
              final success = await notifier.createMergedGroup();
              print('Merge response: $success');
              if (success) {
                // Optional: Navigate or perform other actions
              }
            }
                : null,
            icon: Icon(Icons.merge, color: Colors.white),
            label: Text(
              notifier.selectedSeats.length > 1 ? 'Merge' : 'continue_label'.tr,
              style: TextStyle(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDarkColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: Colors.white,
                  width: 1,
                ),
              ),
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            ),
          ),
        ],
      ),
    );
  }
}