
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:pos/Services/toastService.dart';
import 'package:pos/config/AppColors.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/config/AssetsPath.dart';
import 'package:pos/config/language_provider.dart';

import 'package:pos/main.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:intl/intl.dart';
import 'package:pos/widgets/buttonsWidget.dart';
import '../../DataStruncture/LoginData.dart';
import '../../Services/apiService.dart';
import '../../Services/storageService.dart';
import '../../config/apiConfig.dart';
import '../../widgets/FilterWidget.dart';
import 'package:pos/screens/ThermalPrinterconfigurationScreen.dart';
import 'package:printing/printing.dart';
// import 'package:pdf/pdf.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:syncfusion_flutter_datagrid_export/export.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_saver/file_saver.dart';
import '../../widgets/lebelWidget.dart';

class StockTransferReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _historyList = [];
  List<StockTransferItem> transferredItems = [];
  ValueNotifier<DateTime> singleDate = ValueNotifier(DateTime.now());
  final List<Map<String, dynamic>> _cashierList = [];
  final ValueNotifier<bool> isLoading = ValueNotifier(false);
  ValueNotifier<List<String>> selectedBranchId = ValueNotifier([""]);
  ValueNotifier<DateTimeRange> dateRange = ValueNotifier(DateTimeRange(
      start: DateTime(
          DateTime.now().year, DateTime.now().month, DateTime.now().day),
      end: DateTime(
          DateTime.now().year, DateTime.now().month, DateTime.now().day)));

  List<Map<String, dynamic>> get historyList => _historyList;
  List<Map<String, dynamic>> get cashierList => _cashierList;

  // Kept for backward compatibility if needed, but direct .value access is preferred.
  DateTimeRange get dateRangeValue => dateRange.value;
  DateTime get singleDateValue => singleDate.value;

  // Method to update the date range and fetch the report
  void updateDateRange(DateTimeRange range) {
    dateRange.value = range;
    // It's better to call fetchReport from the UI listener to ensure UI and data are in sync.
    // fetchReport();
  }






  // Fetch report

  // Future<void> fetchReport() async {

  //   try {
  //     isLoading.value = true;
  //     if (selectedBranchId.value.isEmpty) return;
  //     _historyList = [];
  //     notifyListeners();

  //     final now = DateTime.now();
  //     final from_date = DateFormat('yyyy-MM-dd').format(singleDate.value);

  //     final to_date = DateFormat('yyyy-MM-dd').format(singleDate.value);
  //     final loginData = await SessionStorageService.getUserInfo();
  //     String? branchId;
  //     if (loginData?.employeeRole == 'Admin' || loginData?.employeeRole == 'Admin 2') {
  //       // For Admin roles, use the selected branches from the UI
  //       branchId = selectedBranchId.value.map((e) => e.toString()).join(',');
  //     } else {
  //       // For non-admin roles, use their specific branch ID
  //       branchId = loginData?.branchId.toString();
  //     }
  //     // final branch_id   = selectedBranchId.map((e) => e.toString()).join(',');

  //     final response = await _apiService.get(
  //       endpoint: ApiBath.getStockTransferHistory,
  //       queryParameters: {
  //         'groupBy': 'item',
  //         'branch_id': branchId,
  //         "from_date": from_date,
  //         "to_date": to_date,
  //       },
  //     );
  //     _historyList =
  //         (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
  //   } catch (e, stackTrace) {

  //     if (kDebugMode) {
  //       print('Error: $e');
  //       print('StackTrace: $stackTrace');
  //     }
  //   } finally {
  //     isLoading.value = false;
  //     notifyListeners();
  //   }
  // }

  Future<void> fetchReport() async {
  try {
    isLoading.value = true;
    print('=== fetchReport called ===');
    print('selectedBranchId: ${selectedBranchId.value}');
    if (selectedBranchId.value.isEmpty) return;
    
    _historyList = [];
    notifyListeners();

    final from_date = DateFormat('yyyy-MM-dd').format(singleDate.value);
    final to_date = DateFormat('yyyy-MM-dd').format(singleDate.value);
    final loginData = await SessionStorageService.getUserInfo();
    
    String? branchId;
    if (loginData?.employeeRole == 'Admin' || 
        loginData?.employeeRole == 'Admin 2') {
      
      // ⬇️ இதை மாத்து - empty check போடு
      final selected = selectedBranchId.value
          .where((e) => e.isNotEmpty)
          .toList();
      
      if (selected.isEmpty) {
        // ALL BRANCHES - branch_id அனுப்பாதே
        branchId = null;
      } else {
        branchId = selected.join(',');
      }
    } else {
      branchId = loginData?.branchId.toString();
    }

    // ⬇️ Query params la null check போடு
    final Map<String, dynamic> queryParams = {
      'groupBy': 'item',
      "from_date": from_date,
      "to_date": to_date,
    };
    
    // branch_id null ஆ இருந்தா add பண்ணாதே
    if (branchId != null && branchId.isNotEmpty) {
      queryParams['branch_id'] = branchId;
    }
   print('branchId being sent: $branchId');
    print('queryParams: $queryParams');
    final response = await _apiService.get(
      endpoint: ApiBath.getStockTransferHistory,
      queryParameters: queryParams,
    );
        print('response data count: ${(response['data'] as List?)?.length}');
    print('response: $response');
    
    _historyList =
        (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
  } catch (e, stackTrace) {
    if (kDebugMode) {
      print('Error: $e');
      print('StackTrace: $stackTrace');
    }
  } finally {
    isLoading.value = false;
    notifyListeners();
  }
}

  Future<void> getTransferedItems({required String soruceBrancId,required String destinationBrancId }) async {

    try {
      if (selectedBranchId.value.isEmpty) return;
      transferredItems = [];
      notifyListeners();
      isLoading.value = true;
      final now = DateTime.now();
      final from_date = DateFormat('yyyy-MM-dd').format(dateRange.value.start);

      final to_date = DateFormat('yyyy-MM-dd').format(dateRange.value.end);
      final response = await _apiService.get(
        endpoint: ApiBath.getStockTransferHistory,
        queryParameters: {
          'groupBy': 'item',
          'source_branch_id': soruceBrancId,
          'destination_branch_id': destinationBrancId,
          "from_date": from_date,
          "to_date": to_date,
        },
      );
      // transferredItems =
      final  responseData =   (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      transferredItems = responseData.map((json) => StockTransferItem.fromJson(json)).toList();
    } catch (e, stackTrace) {

      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      isLoading.value = false;
      notifyListeners();
    }
  }

}
// Assuming you have a model class for your data
class StockTransfer {
  final String sourceBranch;
  final String sourceBranchId;
  final String destinationBranch;
  final String destinationBranchId;
  final DateTime? transferDate;
  final double totalTransferredQuantity;
  final double totalTransferCost;
  final double totalTransferSellingPrice;
  final int totalTransfersCount;

  StockTransfer({
    required this.sourceBranch,
    required this.destinationBranch,
    required this.sourceBranchId,
    required this.destinationBranchId,

     this.transferDate,
    required this.totalTransferredQuantity,
    required this.totalTransferCost,
    required this.totalTransferSellingPrice,
    required this.totalTransfersCount,
  });

  factory StockTransfer.fromJson(Map<String, dynamic> json) {
    return StockTransfer(
      sourceBranch: json['source_branch'],
      destinationBranch: json['destination_branch'],
      sourceBranchId: json['source_branch_id'].toString(),
      destinationBranchId: json['destination_branch_id'].toString(),
      transferDate: json['transfer_date'] !=null ?DateTime.parse(json['transfer_date'] ):null,
      totalTransferredQuantity: double.parse(json['total_transferred_quantity']),
      totalTransferCost: double.parse(json['total_transfer_cost']),
      totalTransferSellingPrice: double.parse(json['total_transfer_selling_price']),
      totalTransfersCount: json['total_transfers_count'],
    );
  }
}
class StockTransferItem {
  final String sourceBranch;
  final String destinationBranch;
  final String itemName;
  // final DateTime transferDate;
  final String totalTransferredQuantity;
  final double totalTransferCost;
  final double totalTransferSellingPrice;
  final int totalTransfersCount;

  StockTransferItem({
    required this.sourceBranch,
    required this.destinationBranch,
    required this.itemName,
    // required this.transferDate,
    required this.totalTransferredQuantity,
    required this.totalTransferCost,
    required this.totalTransferSellingPrice,

    required this.totalTransfersCount,
  });

  factory StockTransferItem.fromJson(Map<String, dynamic> json) {
    return StockTransferItem(
      sourceBranch: json['source_branch'] as String,
      destinationBranch: json['destination_branch'] as String,
      itemName: json['item_name'] as String,
      // transferDate: DateTime.parse(json['transfer_date'] as String),
      totalTransferredQuantity: json['total_transferred_quantity'].toString(),
      totalTransferCost: double.parse(json['total_transfer_cost'] as String),
      totalTransferSellingPrice: double.parse(json['total_transfer_selling_price']),

      totalTransfersCount: json['total_transfers_count'] as int,
    );
  }
}
class StockTransferItem2 {
  final int itemId;
  final int transferId;
  final String sourceBranch;
  final int sourceBranchId;
  final String destinationBranch;
  final int destinationBranchId;
  final String? itemName;
  final num totalTransferredQuantity;
  final double totalTransferCost;
  final double totalTransferSellingPrice;
  final int totalTransfersCount;
  final dynamic createdAt;
  final String? transferType;

  StockTransferItem2({
    required this.itemId,
    required this.transferId,
    required this.sourceBranch,
    required this.sourceBranchId,
    required this.destinationBranch,
    required this.destinationBranchId,
    this.itemName,
    required this.totalTransferredQuantity,
    required this.totalTransferCost,
    required this.totalTransferSellingPrice,
    required this.totalTransfersCount,
    required this.createdAt,
    this.transferType,
  });

  factory StockTransferItem2.fromJson(Map<String, dynamic> json) {
    return StockTransferItem2(
      itemId: json['item_id'] as int,
      transferId: json['transfer_id'] as int,
      sourceBranch: json['source_branch'] as String,
      sourceBranchId: json['source_branch_id'] as int,
      destinationBranch: json['destination_branch'] as String,
      destinationBranchId: json['destination_branch_id'] as int,
      itemName: json['item_name'] as String?,
      totalTransferredQuantity:num.parse (json['total_transferred_quantity'].toString()),
      totalTransferCost: double.parse (json['total_transfer_cost'].toString()),
      totalTransferSellingPrice: double.parse ((json['total_transfer_selling_price'].toString())),
      totalTransfersCount: (json['total_transfers_count'] as num).toInt(),
      createdAt: json['transfer_date'] as String,
      transferType: json['transfer_type'] as String?,
    );
  }
}
class StockTransferListScreen extends StatefulWidget {
  const StockTransferListScreen({super.key});

  @override
  State<StockTransferListScreen> createState() => _StockTransferListScreenState();
}

class _StockTransferListScreenState extends State<StockTransferListScreen> {
  UserModel? loginData;
  bool isLoading = false;
  final GlobalKey<SfDataGridState> _inDataGridKey = GlobalKey<SfDataGridState>();
  final GlobalKey<SfDataGridState> _outDataGridKey = GlobalKey<SfDataGridState>();
  String _selectedTransferType = 'Transfer In';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadInitialData();
    });
  }

  // --- Data Loading and Initialisation ---

  // loadInitialData() async {
  //   setState(() {
  //     this.isLoading = true;
  //   });
  //   loginData = await SessionStorageService.getUserInfo();
  //   final notifier = Provider.of<StockTransferReportNotifier>(context, listen: false);
  //   final branchId = loginData?.branchId.toString();
  //   notifier.selectedBranchId.value = [branchId ?? ''];
  //   await notifier.fetchReport();
  //   setState(() {
  //     this.isLoading = false;
  //   });
  // }
  loadInitialData() async {
  setState(() {
    this.isLoading = true;
  });
  loginData = await SessionStorageService.getUserInfo();
  final notifier = Provider.of<StockTransferReportNotifier>(context, listen: false);
  
  // ⬇️ இதை மாத்து
  if (loginData?.employeeRole == 'Admin' || 
      loginData?.employeeRole == 'Admin 2') {
    // Admin = ALL BRANCHES = empty string
    notifier.selectedBranchId.value = [''];
  } else {
    // Non-admin = their branch
    final branchId = loginData?.branchId.toString() ?? '';
    notifier.selectedBranchId.value = [branchId];
  }
  
  await notifier.fetchReport();
  setState(() {
    this.isLoading = false;
  });
}


  String _getDateInfo() {
    final notifier = Provider.of<StockTransferReportNotifier>(context, listen: false);
    final singleDateValue = notifier.singleDate.value;
    final dateRangeValue = notifier.dateRange.value;

    if (dateRangeValue.start != dateRangeValue.end) {
      final startDate = DateFormat('yyyy-MM-dd').format(dateRangeValue.start);
      final endDate = DateFormat('yyyy-MM-dd').format(dateRangeValue.end);
      return 'Date Range: $startDate to $endDate';
    } else {
      return 'Date: ${DateFormat('yyyy-MM-dd').format(singleDateValue)}';
    }
  }
  Future<void> _exportDataGridToPdf({required GlobalKey<SfDataGridState> key, required String type}) async {
    try {
      final notifier = Provider.of<StockTransferReportNotifier>(context, listen: false);
      final allTransfers = notifier.historyList.map((data) => StockTransferItem2.fromJson(data)).toList();
      final currentTransfers = allTransfers
          .where((t) => (t.transferType?.contains(type) ?? false))
          .toList();

      // --- Empty Data Check ---
      if (currentTransfers.isEmpty) {
        ToastificationService.showAlert('No data found for ${type == 'In' ? 'Transfer In' : 'Transfer Out'} report to export.'.tr, 'No Data'.tr);
        return;
      }
      // 1. Export the grid data to a PdfGrid object
      final PdfGrid grid = key.currentState!.exportToPdfGrid();

      // 2. Create a new document to manually add the header
      final PdfDocument finalDocument = PdfDocument();
      final PdfPage page = finalDocument.pages.add();
      final Size pageSize = page.getClientSize();

      // --- Professional Header Implementation ---
      final String reportTitle = 'Stock Transfer Report - ${type == 'In' ? 'Transfer In' : 'Transfer Out'}';
      final String dateInfo = _getDateInfo();
      double yOffset = 20;

      // A. Draw Title
      page.graphics.drawString(
        reportTitle,
        PdfStandardFont(PdfFontFamily.helvetica, 20, style: PdfFontStyle.bold),
        bounds: Rect.fromLTWH(0, yOffset, pageSize.width, 30),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );
      yOffset += 35;

      // B. Draw Date Info
      page.graphics.drawString(
        dateInfo,
        PdfStandardFont(PdfFontFamily.helvetica, 12),
        bounds: Rect.fromLTWH(0, yOffset, pageSize.width, 20),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );
      yOffset += 25;

      // C. Draw a line separator
      page.graphics.drawLine(
        PdfPen(PdfColor(150, 150, 150), width: 0.5), // Lighter Gray pen
        Offset(0, yOffset),
        Offset(pageSize.width, yOffset),
      );
      yOffset += 5; // Add small spacing after line

      // D. Draw the grid
      grid.draw(
        page: page,
        bounds: Rect.fromLTWH(0, yOffset, pageSize.width, pageSize.height - yOffset),
      );
      // --- End Professional Header Implementation ---

      final List<int> bytes = finalDocument.saveSync();
      finalDocument.dispose(); // Dispose the final document

      await saveAndShowPopup(
          bytes,
          'StockTransferReport_$type.pdf',
          'PDF',
          context
      );
    } catch (e) {
      ToastificationService.showAlert('Failed to export to PDF: $e'.tr, 'Error'.tr);

      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text('Failed to export to PDF: $e')),
      // );
    }
  }
  Future<void> _exportDataGridToExcel({required GlobalKey<SfDataGridState> key, required String type}) async {
    try {
      final notifier = Provider.of<StockTransferReportNotifier>(context, listen: false);
      final allTransfers = notifier.historyList.map((data) => StockTransferItem2.fromJson(data)).toList();
      final currentTransfers = allTransfers
          .where((t) => (t.transferType?.contains(type) ?? false))
          .toList();

      // --- Empty Data Check ---
      if (currentTransfers.isEmpty) {
        ToastificationService.showAlert('No data found for ${type == 'In' ? 'Transfer In' : 'Transfer Out'} report to export.'.tr, 'No Data'.tr);
        return;
      }
      final xlsio.Workbook workbook = key.currentState!.exportToExcelWorkbook();
      final List<int> bytes = workbook.saveAsStream();
      workbook.dispose();

      // Pass bytes, file name, and file type to the common function
      await saveAndShowPopup(
          bytes,
          'StockTransferReport_$type.xlsx',
          'Excel',
          context // Pass context to the new function
      );
    } catch (e,stackTrace) {
      // Note: The actual error handling for saving/popup is now in _saveAndShowPopup,
      // but this catch block is still useful for handling exportToExcelWorkbook() failures.
      if (kDebugMode) {
        print(e);
        print(stackTrace);
      }
      ToastificationService.showAlert('Failed to export to Excel: $e'.tr, 'Error'.tr);
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text('Failed to export to Excel: $e')),
      // );
    }
  }



  Future<void> _exportDataToCsv(List<StockTransferItem2> transfers, String type) async {
    try {
      if (transfers.isEmpty) {
        ToastificationService.showAlert('No data found for ${type == 'In' ? 'Transfer In' : 'Transfer Out'} report to export.'.tr, 'No Data'.tr);
        return;
      }
      List<List<dynamic>> csvData = [
        ['Item'.tr, 'Source Branch'.tr, 'Destination Branch'.tr, 'Quantity'.tr, 'Cost Value'.tr, 'Selling Value'.tr, 'Date'.tr]
      ];

      final grouped = groupBy(transfers, (t) => t.itemId);

      grouped.forEach((itemId, items) {
        double totalCost = 0;
        double totalSellingValue = 0;
        num totalQty = 0;

        for (var t in items) {
          totalCost += t.totalTransferCost;
          totalSellingValue += t.totalTransferSellingPrice;
          totalQty += t.totalTransferredQuantity;

          csvData.add([
            t.itemName ?? '',
            t.sourceBranch,
            t.destinationBranch,
            t.totalTransferredQuantity,
            t.totalTransferCost,
            t.totalTransferSellingPrice,
            t.createdAt,
          ]);
        }
        // Add Subtotal row
        csvData.add([
          'Subtotal'.tr,
          '',
          '',
          totalQty,
          totalCost,
          totalSellingValue,
          '',
        ]);
      });

      String csv = const ListToCsvConverter().convert(csvData);
      final List<int> bytes = utf8.encode(csv); // CSV requires conversion to bytes for file writing

      // Pass bytes, file name, and file type to the common function
      await saveAndShowPopup(
          bytes,
          'StockTransferReport_$type.csv',
          'CSV',
          context // Pass context to the new function
      );
    } catch (e) {
      ToastificationService.showAlert('Failed to export to CSV: $e'.tr, 'Error'.tr);
      // Handle error during CSV generation
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text('Failed to export to CSV: $e')),
      // );
    }
  }


  Widget _buildGroupedTable({
    required String title,
    required List<StockTransferItem2> transfers,
    required GlobalKey<SfDataGridState> key,
  }) {
    if (transfers.isEmpty) return Container();

    final dataSource = StockTransferDataSource(stockTransfers: transfers);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        if (transfers.isEmpty)
           Expanded(
            child: NoDataFoundScreen(
              imagePath: null,
              title: 'no_data_found'.tr,
              message:
                  'no_stock_transfer_records'.tr,
            ),
          ) else
          Expanded(
            child: SfDataGrid(
              key: key,
              frozenColumnsCount: 1,
              source: dataSource,
              allowColumnsResizing: true,
              columnWidthMode: ColumnWidthMode.auto,
              gridLinesVisibility: GridLinesVisibility.both,
              headerGridLinesVisibility: GridLinesVisibility.both,
              columns: <GridColumn>[
              GridColumn(
                  columnWidthMode: ColumnWidthMode.auto,
                  allowSorting: true,
                  width: 150,
                  columnName: 'item_name',
                  label: Container(
                    alignment: Alignment.centerLeft,
                    color: Colors.blue.shade100,
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      'Item'.tr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )),
              GridColumn(
                  columnName: 'source',
                  label: Container(
                    alignment: Alignment.centerLeft,
                    color: Colors.blue.shade100,
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      'Source Branch'.tr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )),
              GridColumn(
                  columnName: 'destination',
                  label: Container(
                    alignment: Alignment.centerLeft,
                    color: Colors.blue.shade100,
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      'Destination Branch'.tr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )),
              GridColumn(
                  columnName: 'qty',
                  label: Container(
                    alignment: Alignment.centerLeft,
                    color: Colors.blue.shade100,
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      'Quantity'.tr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )),
              GridColumn(
                  columnName: 'cost',
                  label: Container(
                    alignment: Alignment.centerLeft,
                    color: Colors.blue.shade100,
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      'Cost Value'.tr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )),
              GridColumn(
                  columnName: 'selling_value',
                  label: Container(
                    alignment: Alignment.centerLeft,
                    color: Colors.blue.shade100,
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      'Selling Value'.tr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )),
              GridColumn(
                  columnName: 'date',
                  label: Container(
                    alignment: Alignment.centerLeft,
                    color: Colors.blue.shade100,
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      'Date'.tr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )),
            ],
            ),
          ),

      ],
    );
  }

// --- UI Building Blocks ---


  Widget _buildExportHeaderRow() {
    // Determine the current type based on the selected transfer type
    final String currentType = _selectedTransferType.contains('In') ? 'In' : 'Out';
    final GlobalKey<SfDataGridState> currentKey = currentType == 'In' ? _inDataGridKey : _outDataGridKey;
    final String currentTransfersType = currentType == 'In' ? 'Transfer In' : 'Transfer Out';

    // Get the transfer lists for CSV export
    final notifier = Provider.of<StockTransferReportNotifier>(context, listen: false);
    final allTransfers = notifier.historyList.map((data) => StockTransferItem2.fromJson(data)).toList();
    final currentTransfers = allTransfers
        .where((t) => (t.transferType?.contains(currentType) ?? false))
        .toList();

    return Container(
      color: Colors.white, // Use white or a very light color
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            'Export As: '.tr,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(width: 10),

          // Excel Export Button
          TextButton.icon(
            onPressed: () => _exportDataGridToExcel(key: currentKey, type: currentType),
            icon: const Icon(Icons.description, size: 18, color: Colors.green),
            label: Text('Excel'.tr, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
          const SizedBox(width: 5),

          // PDF Export Button
          TextButton.icon(
            onPressed: () => _exportDataGridToPdf(key: currentKey, type: currentType),
            icon: const Icon(Icons.picture_as_pdf, size: 18, color: Colors.red),
            label: Text('PDF'.tr, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
          const SizedBox(width: 5),

          // CSV Export Button
          TextButton.icon(
            onPressed: () => _exportDataToCsv(currentTransfers, currentType),
            icon: const Icon(Icons.save, size: 18, color: Colors.blue),
            label: Text('CSV'.tr, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w600)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Consumer<StockTransferReportNotifier>(
      builder: (context, notifier, child) {
        final transfers = notifier.historyList.map((data) => StockTransferItem2.fromJson(data)).toList();
        // final transfersIn = transfers.where((t) => t.transferType == 'Transfer In').toList();
        // final transfersOut = transfers.where((t) => t.transferType == 'Transfer Out').toList();
           final isAllBranches = notifier.selectedBranchId.value.isEmpty || 
                      notifier.selectedBranchId.value.every((e) => e.isEmpty);

final transfersIn = isAllBranches
    ? transfers.where((t) => 
        t.transferType == 'Transfer In' || t.transferType == 'Unknown'
      ).toList()
    : transfers.where((t) => t.transferType == 'Transfer In').toList();

final transfersOut = isAllBranches
    ? transfers.where((t) => 
        t.transferType == 'Transfer Out' || t.transferType == 'Unknown'
      ).toList()
    : transfers.where((t) => t.transferType == 'Transfer Out').toList();
        final List<String> transferTypes = ['Transfer In'.tr, 'Transfer Out'.tr];
        final selectedIndex = transferTypes.indexOf(_selectedTransferType);

        return ValueListenableBuilder<bool>(
          valueListenable: notifier.isLoading,
          builder: (context, isLoadingValue, child) {
            return PublicScaffold(
              isLoading: isLoadingValue || isLoading,
              title: 'Stock Transfers'.tr,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  // 1. Filter Widget
                  ValueListenableBuilder<List<String>>(
                      valueListenable: notifier.selectedBranchId,
                      builder: (context, selectedBranchId, _) {
                        return ValueListenableBuilder<DateTime>(
                            valueListenable: notifier.singleDate,
                            builder: (context, selectedDate, _) {
                              return ReusableFilterWidget(
                                type: ReportFilterType.branch,
                                showBranch: loginData?.employeeRole == 'Admin' ||
                                    loginData?.employeeRole == 'Admin 2',
                                showDateRange: false,
                                showSingleDate: true,
                                showCustomer: false,
                                showItem: false,
                                showEmployee: false,
                                selectedBranchId: selectedBranchId,
                                selectedDate: selectedDate,
                                branchList: const [],
                                employeeList: const [],
                                customerList: const [],
                                onBranchChanged: (v) {
                                  notifier.selectedBranchId.value = v;
                                  notifier.fetchReport();
                                },
                                onDateChanged: (v) {
                                  notifier.singleDate.value = v;
                                  notifier.fetchReport();
                                },
                              );
                            });
                      }),

                  // 2. Export Header Row
                  _buildExportHeaderRow(),

                  // --- Horizontal Divider ---
                  const Divider(height: 1, color: AppColors.darkGray),

                  // 3. Segmented Control (Transfer Type)
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: ToggleButtons(
                      isSelected: [selectedIndex == 0, selectedIndex == 1],
                      onPressed: (int index) {
                        setState(() {
                          _selectedTransferType = transferTypes[index];
                        });
                      },
                      borderRadius: BorderRadius.circular(8.0),
                      selectedColor: Colors.white,
                      color: Colors.blueGrey,
                      fillColor: Colors.blueGrey.shade700,
                      borderColor: Colors.blueGrey,
                      selectedBorderColor: Colors.blueGrey.shade700,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(transferTypes[0], style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(transferTypes[1], style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1, color: AppColors.darkGray),

                  // 4. Data Grid
                  if (_selectedTransferType == 'Transfer In'.tr)
                    Expanded(
                      child: _buildGroupedTable(
                        title: 'Transfer In Report',
                        transfers: transfersIn,
                        key: _inDataGridKey,
                      ),
                    ),

                  if (_selectedTransferType == 'Transfer Out'.tr)
                    Expanded(
                        child: _buildGroupedTable(
                          title: 'Transfer Out Report',
                          transfers: transfersOut,
                          key: _outDataGridKey,
                        )),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/*
                  // 4. Data Grid (Takes up remaining height, scrollable)
                  Expanded(
                    child: Column(
              children: [
                if (_selectedTransferType == 'Transfer In')
                  Expanded(
                    child: _buildGroupedTable(
                      title: 'Transfer In Report',
                      transfers: transfersIn,
                      key: _inDataGridKey,
                    ),
                  ),

                if (_selectedTransferType == 'Transfer Out')
                  Expanded(
                      child: _buildGroupedTable(
                        title: 'Transfer Out Report',
                        transfers: transfersOut,
                        key: _outDataGridKey,
                      )
                  ),
              ],
            ),
                  ),
 */

// The StockTransferDataSource remains mostly the same, but is included for completeness.
class StockTransferDataSource extends DataGridSource {
  final List<StockTransferItem2> _transfers;
  List<DataGridRow> _dataGridRows = [];

  StockTransferDataSource({required List<StockTransferItem2> stockTransfers})
      : _transfers = stockTransfers {
    _buildDataGridRows();
  }
  void _buildDataGridRows() {
    _dataGridRows = [];
    // Assuming 'groupBy' is a utility function that groups the list '_transfers' by 'itemId'.
    final grouped = groupBy(_transfers, (t) => t.itemId);

    double grandTotalCost = 0;
    double grandTotalSellingValue = 0;
    num grandTotalQty = 0;

    grouped.forEach((itemId, items) {
      double totalCost = 0;
      double totalSellingValue = 0;
      num totalQty = 0;

      // Add individual transfer records
      for (final t in items) {
        totalCost += t.totalTransferCost;
        totalSellingValue += t.totalTransferSellingPrice;
        totalQty += t.totalTransferredQuantity;

        // Format individual cost and selling value to String with 2 decimal places
        final costString = t.totalTransferCost.toStringAsFixed(2);
        final sellingValueString = t.totalTransferSellingPrice.toStringAsFixed(2);

        _dataGridRows.add(DataGridRow(cells: [
          DataGridCell<String>(columnName: 'item_name', value: t.itemName,
          ),
          DataGridCell<String>(columnName: 'source', value: t.sourceBranch),
          DataGridCell<String>(columnName: 'destination', value: t.destinationBranch),
          DataGridCell<num>(columnName: 'qty', value: t.totalTransferredQuantity),
          // Changed type to <String> and used formatted string
          DataGridCell<String>(columnName: 'cost', value: costString),
          // Changed type to <String> and used formatted string
          DataGridCell<String>(columnName: 'selling_value', value: sellingValueString),
          DataGridCell<String>(columnName: 'date', value: t.createdAt),
        ]));
      }

      // Add subtotal row
      // Format subtotal cost and selling value to String with 2 decimal places
      final subTotalCostString = totalCost.toStringAsFixed(2);
      final subTotalSellingValueString = totalSellingValue.toStringAsFixed(2);

      _dataGridRows.add(DataGridRow(cells: [
        DataGridCell<String>(columnName: 'item_name', value: 'Subtotal'.tr),
        DataGridCell<String>(columnName: 'source', value: ''),
        DataGridCell<String>(columnName: 'destination', value: ''),
        DataGridCell<num>(columnName: 'qty', value: totalQty),
        // Changed type to <String> and used formatted string
        DataGridCell<String>(columnName: 'cost', value: subTotalCostString),
        // Changed type to <String> and used formatted string
        DataGridCell<String>(columnName: 'selling_value', value: subTotalSellingValueString),
        DataGridCell<String>(columnName: 'date', value: ''),
      ]));

      grandTotalCost += totalCost;
      grandTotalSellingValue += totalSellingValue;
      grandTotalQty += totalQty;
    });

    // Add Grand Total row at the end
    if (_transfers.isNotEmpty) {
      // Format Grand Total cost and selling value to String with 2 decimal places
      final grandTotalCostString = grandTotalCost.toStringAsFixed(2);
      final grandTotalSellingValueString = grandTotalSellingValue.toStringAsFixed(2);

      _dataGridRows.add(DataGridRow(cells: [
        DataGridCell<String>(columnName: 'item_name', value: 'GRAND TOTAL'.tr),
        DataGridCell<String>(columnName: 'source', value: ''),
        DataGridCell<String>(columnName: 'destination', value: ''),
        DataGridCell<num>(columnName: 'qty', value: grandTotalQty),
        // Changed type to <String> and used formatted string
        DataGridCell<String>(columnName: 'cost', value: grandTotalCostString),
        // Changed type to <String> and used formatted string
        DataGridCell<String>(columnName: 'selling_value', value: grandTotalSellingValueString),
        DataGridCell<String>(columnName: 'date', value: ''),
      ]));
    }
  }


  @override
  List<DataGridRow> get rows => _dataGridRows;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    final String firstCellValue = row.getCells()[0].value.toString();
    final bool isSubtotal = firstCellValue == 'Subtotal'.tr;
    final bool isGrandTotal = firstCellValue == 'GRAND TOTAL'.tr;

    Color? backgroundColor;
    FontWeight fontWeight = FontWeight.normal;
    Color textColor = Colors.black;

    if (isGrandTotal) {
      backgroundColor = Colors.green[100];
      fontWeight = FontWeight.w900;
      textColor = Colors.green[900]!;
    } else if (isSubtotal) {
      backgroundColor = Colors.blue[50];
      fontWeight = FontWeight.bold;
      textColor = Colors.blueGrey[900]!;
    }

    return DataGridRowAdapter(
      cells: row.getCells().map<Widget>((cell) {
        return Container(
          color: backgroundColor,
          padding: const EdgeInsets.all(8.0),
          alignment: Alignment.centerLeft,
            child: Text(
              cell.value.toString(),
              style: TextStyle(
                fontWeight: fontWeight,
                color: textColor,
              ),
              overflow: TextOverflow.visible, // allow full text
              softWrap: true,
            )

          // child: Text(
          //   cell.value.toString(),
          //   style: TextStyle(
          //     fontWeight: fontWeight,
          //     color: textColor,
          //   ),
          // ),
        );
      }).toList(),
    );
  }
}














Future<void> saveAndShowPopup(
    List<int> bytes,
    String fileName,
    String fileType,
    BuildContext context,
    ) async {
  try {
    // 1. Use FileSaver to save the file and get the saved path
    // The mimeType should be determined by the fileType (e.g., 'application/vnd.ms-excel', 'application/pdf', 'text/csv')
    String mimeType;
    if (fileType == 'Excel') {
      mimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'; // .xlsx
    } else if (fileType == 'PDF') {
      mimeType = 'application/pdf';
    } else { // CSV
      mimeType = 'text/csv';
    }

    // Use FileSaver.instance.saveFile for web/desktop download experience and mobile save/share prep
    // Note: The fileSaverResult might be null on web if the user cancels the download dialog.
    final String? fileSaverResult = await FileSaver.instance.saveFile(
      name: fileName,
      bytes: Uint8List.fromList(bytes),
      ext: fileType.toLowerCase(), // 'xlsx', 'pdf', or 'csv'
      mimeType: MimeType.values.firstWhere((e) => e.toString().endsWith('.$mimeType.split(/)[1]'), orElse: () => MimeType.other),
      // Use mimeType based on fileType
    );

    // If saving was successful and we got a path (usually true on mobile/desktop)
    if (fileSaverResult != null) {
      // Show the popup with the path for opening and sharing
      await showDownloadSuccessPopup(fileSaverResult, fileName, fileType);
    } else {
      // Handle case where save dialog was canceled (e.g., on Web)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File download canceled or failed.'.tr)),
      );
    }

  } catch (e, stackTrace) {
    if (kDebugMode) {
      print(e);
      print(stackTrace);
    }
    // Use the passed context to show the snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed to export to $fileType: $e'.tr)),
    );
  }
}
Future<void> showDownloadSuccessPopup(String filePath, String fileName, String fileType) async
{
  await showDialog(
    context: navigatorKey.currentContext!,
    builder: (BuildContext context) {
      // 🎨 Professional Blue/Green for success
      final Color successColor = Colors.teal.shade600;

      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
        elevation: 10,
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min, // Make the column size itself to its children
            children: [
              // 1. Icon
              Icon(
                Icons.check_circle_outline,
                color: successColor,
                size: 50,
              ),
              const SizedBox(height: 16),

              // 2. Title
              Text(
                'Download Completed Successfully!'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: successColor,
                ),
              ),

              const SizedBox(height: 12),

              // 3. Content
              Text(
                'The $fileType report has been generated and saved to your device.'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),

              const SizedBox(height: 24),

              // 4. Action Buttons (Row)
              Wrap(
                spacing: 10.0, // horizontal spacing
                runSpacing: 10.0, // vertical spacing
                alignment: WrapAlignment.center,
                children: <Widget>[
                  // Close Button
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey.shade600,
                    ),
                    child: Text('CLOSE'.tr),
                  ),

                  // Open File Button
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      OpenFilex.open(filePath);
                    },
                    icon: const Icon(Icons.folder_open, size: 18, color: Colors.white),
                    label: Text('OPEN FILE'.tr),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700, // Use a standard primary color
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 5,
                    ),
                  ),

                  // Share File Button (NEW)
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(context).pop(); // Keep popup open while sharing is initiated
                      try {
                        Share.shareXFiles(
                          [XFile(filePath)],
                          text: 'Here is the CSV file: $fileName.csv',
                        );
                        // await FileSaver.instance.shareFile(
                        //   filePath,
                        //   fileName: fileName,
                        //   // mimeType: MimeType.text, // MimeType can be automatically inferred by the file extension if not provided
                        // );
                      } catch (e) {
                        ToastificationService.showAlert('Failed to share file: $e'.tr, 'Failed!'.tr);
                        // ScaffoldMessenger.of(context).showSnackBar(
                        //   SnackBar(content: Text('Failed to share file: $e')),
                        // );
                      }
                    },
                    icon: Icon(Icons.share, size: 18, color: successColor),
                    label: Text('SHARE'.tr),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: successColor,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      side: BorderSide(color: successColor),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}