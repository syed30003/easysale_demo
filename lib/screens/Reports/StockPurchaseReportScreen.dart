
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/Services/toastService.dart';
import 'package:pos/screens/Reports/StockTranferReport.dart';
import 'package:intl/intl.dart';
import '../../DataStruncture/LoginData.dart';
import '../../Services/apiService.dart';
import '../../Services/storageService.dart';
import '../../config/apiConfig.dart';
import '../../widgets/FilterWidget.dart';
import 'package:provider/provider.dart';
import 'package:pos/config/language_provider.dart';

// import 'package:pdf/widgets.dart' as pw;
// import 'package:pdf/pdf.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:collection/collection.dart';
import 'package:syncfusion_flutter_datagrid_export/export.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;

import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:csv/csv.dart';
import '../../widgets/lebelWidget.dart';

// The following imports must be present at the top of your file:
// import 'dart:async';
// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'package:provider/provider.dart';
// import 'package:flutter/services.dart';
// import 'package:syncfusion_flutter_datagrid/datagrid.dart';
// import 'package:collection/collection.dart';
// import 'package:syncfusion_flutter_datagrid_export/export.dart';
// import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
// import 'package:open_filex/open_filex.dart';
// import 'package:share_plus/share_plus.dart';
// import 'package:syncfusion_flutter_pdf/pdf.dart';
// import 'package:csv/csv.dart';
// import 'package:file_saver/file_saver.dart';
//
// You also need to define or import these external dependencies:
// class UserModel { final int? branchId; final String? employeeRole; UserModel({this.branchId, this.employeeRole}); }
// class SessionStorageService { static Future<UserModel?> getUserInfo() async => UserModel(branchId: 1, employeeRole: 'Admin'); }
// class ApiService { Future<Map<String, dynamic>> get({required String endpoint, required Map<String, dynamic> queryParameters}) async => {'data': []}; }
// class ApiBath { static const String getStockPurchaseReport = 'stock/purchase/report'; }
// enum ReportFilterType { branch, dateRange, singleDate, customer, item, employee, vendor }
// class ReusableFilterWidget extends StatelessWidget { ReusableFilterWidget({required ReportFilterType type, required bool showBranch, required bool showDateRange, required bool showSingleDate, required bool showCustomer, required bool showItem, required bool showEmployee, required List<String> selectedBranchId, required List<String> selectedVendorId, required DateTimeRange selectedDateRange, required bool showVendor, required List<dynamic> branchList, required List<dynamic> employeeList, required List<dynamic> customerList, required Function(List<String>) onBranchChanged, required Function(DateTimeRange?) onDateRangeChanged}); @override Widget build(BuildContext context) => Container(padding: EdgeInsets.all(10), child: Text("Filter Widget Placeholder")); }
// class NoDataFoundScreen extends StatelessWidget { NoDataFoundScreen({required String? imagePath, required String title, required String message}); @override Widget build(BuildContext context) => const Center(child: Text('no_data_found'.tr)); }
// class ToastificationService { static void showAlert(String message, String title) { print("$title: $message"); } }

// Placeholder for LoginData (as it's used in the original code for checking role)
UserModel? loginData;

// --- StockPurchaseItem Model (Reiterated for completeness) ---
class StockPurchaseItem {
  final dynamic groupId;
  final dynamic vendorId;
  final dynamic vendorName;
  final dynamic vendorCompanyName;
  final dynamic vendorAddress;
  final dynamic vendorGstNumber;
  final dynamic vendorState;
  final dynamic branchName;
  final dynamic purchaseDateTime;
  final dynamic itemId;
  final dynamic itemName;
  final dynamic sku;
  final dynamic barcode;
  final num purchasedStock;
  final double unitCostPrice;
  final double sellingPrice;
  final double totalCostPrice;

  StockPurchaseItem({
    required this.groupId,
    required this.vendorId,
    required this.vendorName,
    required this.vendorCompanyName,
    required this.vendorAddress,
    required this.vendorGstNumber,
    required this.vendorState,
    required this.branchName,
    required this.purchaseDateTime,
    required this.itemId,
    required this.itemName,
    required this.sku,
    required this.barcode,
    required this.purchasedStock,
    required this.unitCostPrice,
    required this.sellingPrice,
    required this.totalCostPrice,
  });
  static double _safeDoubleParse(dynamic value) {
    if (value == null) return 0.0;

    // Safely cast to string and remove leading/trailing whitespace
    final String strValue = value.toString().trim();
    if (strValue.isEmpty) return 0.0;

    // Use tryParse for safe conversion, defaulting to 0.0 on failure
    return double.tryParse(strValue) ?? 0.0;
  }

  factory StockPurchaseItem.fromJson(Map<String, dynamic> json) {
    return StockPurchaseItem(
      groupId: json['group_id'] as int,
      vendorId: json['vendor_id'] as int,
      vendorName: json['vendor_name'] ?? '',
      vendorCompanyName: json['vendor_company_name'] ?? '',
      vendorAddress: json['vendor_address'] ?? '',
      vendorGstNumber: json['vendor_gst_number'] ?? '',
      vendorState: json['vendor_state'] ?? '',
      branchName: json['branch_name'] ?? '',
      purchaseDateTime: json['purchase_datetime'],
      itemId: json['item_id'] as int,
      itemName: json['item_name'] ?? '',
      sku: json['sku'] ?? '',
      barcode: json['barcode'] ?? '',
      purchasedStock: json['purchased_stock'] as num,
      unitCostPrice: _safeDoubleParse(json['unit_cost_price']),
      sellingPrice: _safeDoubleParse(json['selling_price']),
      totalCostPrice: _safeDoubleParse(json['total_cost_price']),
    );
  }
}

// --- StockPurchaseReportNotifier (Reiterated for completeness) ---
class StockPurchaseReportNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> _purchaseList = [];
  bool isLoading = false;

  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime.now(),
    end: DateTime.now(),
  );

  List<String> _selectedBranchId = [""];
  List<String> _selectedVendorId = [''];

  List<Map<String, dynamic>> get purchaseList => _purchaseList;
  DateTimeRange get dateRange => _dateRange;
  List<String> get selectedBranchId => _selectedBranchId;
  List<String> get selectedVendorId => _selectedVendorId;

  // Added a getter to return parsed data as list of StockPurchaseItem
  List<StockPurchaseItem> get parsedItems {
    return _purchaseList.map((json) => StockPurchaseItem.fromJson(json)).toList();
  }

  set selectedBranchId(List<String> value) {
    _selectedBranchId = value;
    fetchReport();
  }

  set selectedVendorId(List<String> value) {
    _selectedVendorId = value;
    fetchReport();
  }

  set dateRange(DateTimeRange value) {
    _dateRange = value;
    fetchReport();
  }

  Future<void> fetchReport() async {
    try {
      isLoading = true;
      notifyListeners();

      final fromDate = DateFormat('yyyy-MM-dd').format(_dateRange.start);
      final toDate = DateFormat('yyyy-MM-dd').format(_dateRange.end);
      String? branchId;
      String vendorId  = selectedVendorId.map((e) => e.toString()).join(',');
      if (loginData?.employeeRole == 'Admin' || loginData?.employeeRole == 'Admin 2') {
        // For Admin roles, use the selected branches from the UI
        branchId = selectedBranchId.map((e) => e.toString()).join(',');
      } else {
        // For non-admin roles, use their specific branch ID
        branchId = loginData?.branchId.toString();
      }
      final response = await _apiService.get(
        endpoint: ApiBath.getStockPurchaseReport,
        queryParameters: {
          // "company_id": SessionStorageService.companyKey,
          "branch_id": branchId,
          "from_date": fromDate,
          "to_date": toDate,
          if (_selectedVendorId.isNotEmpty && _selectedVendorId.first.isNotEmpty) "vendor_id": vendorId,
        },
      );

      _purchaseList =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, st) {
      if (kDebugMode) {
        // The following print statements are for debugging in development mode only.
        // They will not be present in production builds.
        print("Error loading purchase report: $e");
        print(st);
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}


// Assuming StockPurchaseItem class is available in this scope.

class StockPurchaseDataSource extends DataGridSource {
  final List<StockPurchaseItem> _items;
  List<DataGridRow> _rows = [];

  StockPurchaseDataSource({required List<StockPurchaseItem> items}) : _items = items {
    _buildRows();
  }

  void _buildRows() {
    _rows = [];

    // 💡 CHANGE: Grouping the items by 'itemId' instead of 'groupId'
    final grouped = groupBy(_items, (StockPurchaseItem e) => e.itemId);

    double grandTotalCost = 0;
    num grandTotalQty = 0;

    // Iterate through the groups, where each group is an itemId
    grouped.forEach((itemId, groupItems) {
      double subtotalCost = 0;
      num subtotalQty = 0;

      // The item name and SKU will be the same for all items in this group
      final String itemName = groupItems.first.itemName;
      final int currentItemId = itemId as int;

      // 1. Add all individual data rows for the current item
      for (var item in groupItems) {
        subtotalCost += item.totalCostPrice;
        subtotalQty += item.purchasedStock;

        // Data Row for individual item transaction
        // NOTE: If you group by Item, individual rows will show the transaction details (vendor, date)
        _rows.add(DataGridRow(cells: [
          DataGridCell(columnName: 'Item', value: item.itemName),
          DataGridCell(columnName: 'Branch', value: item.branchName),
          DataGridCell(columnName: 'Vendor', value: item.vendorName),
          DataGridCell(columnName: 'Qty', value: item.purchasedStock),
          DataGridCell(columnName: 'Unit Cost', value: item.unitCostPrice),
          DataGridCell(columnName: 'Total Cost', value: item.totalCostPrice),
          DataGridCell(columnName: 'Purchase Date', value: item.purchaseDateTime),
        ]));
      }

      // 2. Add Subtotal Row for the current Item ID
      _rows.add(DataGridRow(cells: [
        // Using the itemId in the identifier for the subtotal row
        DataGridCell(columnName: 'Item', value: 'Subtotal'.tr),
        DataGridCell(columnName: 'Branch', value: ''),
        // Display the Item Name here for clarity in the subtotal row
        DataGridCell(columnName: 'Vendor', value: 'Total for $itemName'),
        DataGridCell(columnName: 'Qty', value: subtotalQty),
        DataGridCell(columnName: 'Unit Cost', value: ''),
        DataGridCell(columnName: 'Total Cost', value: subtotalCost),
        DataGridCell(columnName: 'Purchase Date', value: ''),
      ]));

      grandTotalCost += subtotalCost;
      grandTotalQty += subtotalQty;
    });

    // 3. Add Grand Total Row (remains the same)
    _rows.add(DataGridRow(cells: [
      DataGridCell(columnName: 'Item', value: 'GRAND TOTAL'.tr),
      DataGridCell(columnName: 'Branch', value: ''),
      DataGridCell(columnName: 'Vendor', value: ''),
      DataGridCell(columnName: 'Qty', value: grandTotalQty),
      DataGridCell(columnName: 'Unit Cost', value: ''),
      DataGridCell(columnName: 'Total Cost', value: grandTotalCost),
      DataGridCell(columnName: 'Purchase Date', value: ''),
    ]));
  }

  @override
  List<DataGridRow> get rows => _rows;

  @override
  // ... (omitted parts of StockPurchaseDataSource)

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    // Check if it's a Subtotal or Grand Total row based on the special prefix
    final vendorValue = row.getCells()[0].value.toString();
    final isSubtotal = vendorValue.startsWith('Subtotal'.tr);
    final isGrandTotal = vendorValue.startsWith('GRAND TOTAL'.tr);

    // Set row color and text style based on row type
    Color rowColor = isGrandTotal
        ? Colors.blue.shade100 // Light blue for Grand Total
        : isSubtotal
        ? Colors.yellow.shade100 // Light yellow for Subtotal
        : Colors.white;

    final cellStyle = TextStyle(
      fontWeight: isSubtotal || isGrandTotal ? FontWeight.bold : FontWeight.normal,
      color: isGrandTotal ? Colors.blue.shade900 : Colors.black,
    );

    // Helper to format currency and date
    final currencyFormat = NumberFormat('#,##0.00');
    final displayDateFormat = DateFormat('dd-MM-yyyy hh:mm a');

    return DataGridRowAdapter(
      color: rowColor,
      cells: row.getCells().map<Widget>((dataGridCell) {
        final Alignment alignment;
        String formattedValue;

        switch (dataGridCell.columnName) {
          case 'Vendor':
            alignment = isSubtotal || isGrandTotal ? Alignment.center : Alignment.centerLeft;
            formattedValue = isSubtotal ? 'Subtotal'.tr : isGrandTotal ? 'GRAND TOTAL'.tr : dataGridCell.value.toString();
            break;
          case 'Item':
            alignment = Alignment.centerLeft;
            formattedValue = isSubtotal ? dataGridCell.value.toString() : dataGridCell.value.toString();
            break;
          case 'Qty':
            alignment = Alignment.centerRight;
            formattedValue = (dataGridCell.value is num) ? dataGridCell.value.toString() : '';
            break;

          case 'Unit Cost':
          case 'Total Cost':
            alignment = Alignment.centerRight;
            formattedValue = (dataGridCell.value is double) ? currencyFormat.format(dataGridCell.value) : '';
            break;

          case 'Purchase Date':
            alignment = Alignment.center;
            final dateValue = dataGridCell.value;
            if (dateValue is String && dateValue.isNotEmpty) {
              try {
                // Try parsing the date string here to format it for display.
                final DateTime parsedDate = DateTime.tryParse(dateValue) ?? displayDateFormat.parse(dateValue);
                formattedValue = displayDateFormat.format(parsedDate);
              } catch (_) {
                formattedValue = dateValue; // Fallback to raw string
              }
            } else {
              formattedValue = '';
            }
            break;

          default:
            alignment = Alignment.centerLeft;
            formattedValue = dataGridCell.value.toString();
            break;
        }

        return Container(
          padding: const EdgeInsets.all(8.0),
          alignment: alignment,
          child: Text(
            formattedValue,
            style: cellStyle,
            softWrap: true,
            maxLines: null,
          ),
        );
      }).toList(),
    );
  }
}



String _getDateInfo(DateTimeRange? dateRange) {
  if (dateRange != null) {
    final startDate = DateFormat('yyyy-MM-dd').format(dateRange.start);
    final endDate = DateFormat('yyyy-MM-dd').format(dateRange.end);
    if (startDate == endDate) {
      return 'Date: $startDate';
    }
    return 'Date Range: $startDate to $endDate';
  } else {
    return 'Date: All Time';
  }
}
class StockPurchaseReportNewScreen extends StatefulWidget {
  const StockPurchaseReportNewScreen({super.key});


  @override
  State<StockPurchaseReportNewScreen> createState() => _StockPurchaseReportNewScreenState();
}

class _StockPurchaseReportNewScreenState extends State<StockPurchaseReportNewScreen> {
  final GlobalKey<SfDataGridState> _dataGridKey = GlobalKey<SfDataGridState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  // --- Data Loading ---
  _loadInitialData() async {
    loginData = await SessionStorageService.getUserInfo();
    final notifier = Provider.of<StockPurchaseReportNotifier>(context, listen: false);
    final branchId = loginData?.branchId.toString();

    // Set initial filters and fetch report
    if (branchId != null) {
      notifier.selectedBranchId = [branchId];
    } else {
      notifier.fetchReport();
    }
  }

  // --- Export Functions ---
// Ensure you have these imports:
// import 'package:syncfusion_flutter_pdf/pdf.dart';
// import 'package:syncfusion_flutter_datagrid/datagrid.dart';
// import 'package:syncfusion_flutter_datagrid_export/export.dart';

  // Future<void> _exportDataGridToPdf() async {
  //   final notifier = Provider.of<StockPurchaseReportNotifier>(context, listen: false);
  //   if (notifier.parsedItems.isEmpty) {
  //     ToastificationService.showAlert('No data found to export.', 'No Data');
  //     return;
  //   }
  //
  //   try {
  //     setState(() {
  //       notifier.isLoading=true;
  //     });
  //     // 1. Get the PDF Grid representation
  //     final PdfGrid grid = _dataGridKey.currentState!.exportToPdfGrid();
  //     grid.repeatHeader = true;
  //
  //     // 2. Setup the Document and Header Template
  //     final PdfDocument finalDocument = PdfDocument();
  //
  //     final String reportTitle = 'Stock Purchase Report';
  //     final String dateInfo = _getDateInfo(notifier.dateRange);
  //
  //     const double headerHeight = 70.0;
  //
  //     // Create the template for the top of every page
  //     final PdfPageTemplateElement header = PdfPageTemplateElement(
  //         const Rect.fromLTWH(0, 0, 515, headerHeight));
  //
  //     // Draw Header Logic into the template
  //     header.graphics.drawString(
  //       reportTitle,
  //       PdfStandardFont(PdfFontFamily.helvetica, 20, style: PdfFontStyle.bold),
  //       bounds: const Rect.fromLTWH(0, 5, 515, 30),
  //       format: PdfStringFormat(alignment: PdfTextAlignment.center),
  //     );
  //
  //     header.graphics.drawString(
  //       dateInfo,
  //       PdfStandardFont(PdfFontFamily.helvetica, 12),
  //       bounds: const Rect.fromLTWH(0, 40, 515, 20),
  //       format: PdfStringFormat(alignment: PdfTextAlignment.center),
  //     );
  //
  //     header.graphics.drawLine(
  //       PdfPen(PdfColor(150, 150, 150), width: 0.5),
  //       const Offset(0, headerHeight - 5),
  //       const Offset(515, headerHeight - 5),
  //     );
  //
  //     // 3. Apply the header to the document and set margins
  //     finalDocument.pageSettings.setMargins(0);
  //     finalDocument.template.top = header;
  //
  //     // Define the initial drawing bounds (full page minus header height)
  //     final Rect initialBounds = Rect.fromLTWH(
  //         0,
  //         headerHeight,
  //         finalDocument.pageSettings.size.width,
  //         finalDocument.pageSettings.size.height - headerHeight
  //     );
  //
  //     // 4. Use the .draw method and handle multi-page layout results
  //     // The .draw method now returns a layout result object.
  //     PdfLayoutResult? result = grid.draw(
  //       page: finalDocument.pages.add(),
  //       bounds: initialBounds,
  //     );
  //
  //     // Paginate until the layout result is null (meaning all rows have been drawn)
  //     while (result?.page != null && result?.bounds !=null) {
  //       // Add a new page
  //       PdfPage newPage = finalDocument.pages.add();
  //
  //       // Draw the remaining grid content on the new page, starting below the header area
  //       result = grid.draw(
  //         page: newPage,
  //         bounds: Rect.fromLTWH(
  //             0,
  //             headerHeight,
  //             finalDocument.pageSettings.size.width,
  //             finalDocument.pageSettings.size.height - headerHeight
  //         ),
  //       );
  //     }
  //
  //     // 5. Save and dispose
  //     final List<int> bytes = finalDocument.saveSync();
  //     finalDocument.dispose();
  //
  //     await saveAndShowPopup(bytes, 'StockPurchaseReport', 'PDF', context);
  //
  //   } catch (e) {
  //     ToastificationService.showAlert('Failed to export to PDF: $e', 'Error');
  //   }
  //   finally {
  //     setState(() {
  //       notifier.isLoading=true;
  //     });
  //   }
  // }
  Future<void> _exportDataGridToPdf() async {
    final notifier = Provider.of<StockPurchaseReportNotifier>(context, listen: false);
    if (notifier.parsedItems.isEmpty) {
      ToastificationService.showAlert('No data found to export.'.tr, 'No Data'.tr);
      return;
    }

    try {
      final PdfGrid grid = _dataGridKey.currentState!.exportToPdfGrid();
      final PdfDocument finalDocument = PdfDocument();
      final PdfPage page = finalDocument.pages.add();
      final Size pageSize = page.getClientSize();

      final String reportTitle = 'Stock Purchase Report';
      final String dateInfo = _getDateInfo(notifier.dateRange);
      double yOffset = 20;

      // Header drawing logic
      page.graphics.drawString(
        reportTitle,
        PdfStandardFont(PdfFontFamily.helvetica, 20, style: PdfFontStyle.bold),
        bounds: Rect.fromLTWH(0, yOffset, pageSize.width, 30),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );
      yOffset += 35;

      page.graphics.drawString(
        dateInfo,
        PdfStandardFont(PdfFontFamily.helvetica, 12),
        bounds: Rect.fromLTWH(0, yOffset, pageSize.width, 20),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );
      yOffset += 25;

      page.graphics.drawLine(
        PdfPen(PdfColor(150, 150, 150), width: 0.5),
        Offset(0, yOffset),
        Offset(pageSize.width, yOffset),
      );
      yOffset += 5;

      // Draw the grid
      grid.draw(
        page: page,
        bounds: Rect.fromLTWH(0, yOffset, pageSize.width, pageSize.height - yOffset),
      );

      final List<int> bytes = finalDocument.saveSync();
      finalDocument.dispose();

      await saveAndShowPopup(bytes, 'StockPurchaseReport.pdf', 'PDF', context);

    } catch (e) {
      ToastificationService.showAlert('Failed to export to PDF: $e'.tr, 'Error'.tr);
    }
  }

  Future<void> _exportDataGridToExcel() async {

    final notifier = Provider.of<StockPurchaseReportNotifier>(context, listen: false);
    if (notifier.parsedItems.isEmpty) {
      ToastificationService.showAlert('No data found to export.'.tr, 'No Data'.tr);
      return;
    }

    try {
      setState(() {
        notifier.isLoading=true;
      });
      final xlsio.Workbook workbook = _dataGridKey.currentState!.exportToExcelWorkbook();
      final List<int> bytes = workbook.saveAsStream();
      workbook.dispose();

      await saveAndShowPopup(bytes, 'StockPurchaseReport', 'XLSX', context);
    } catch (e) {
      ToastificationService.showAlert('Failed to export to Excel: $e'.tr, 'Error'.tr);
    }

    finally{
      setState(() {
        notifier.isLoading=false;
      });
    }
  }

  Future<void> _exportDataToCsv(List<StockPurchaseItem> items) async {
    if (items.isEmpty) {
      ToastificationService.showAlert('No data found to export.'.tr, 'No Data'.tr);
      return;
    }

    try {
      List<List<dynamic>> csvData = [
        ['Vendor'.tr, 'Branch'.tr, 'Item'.tr, 'Qty'.tr, 'Unit Cost'.tr, 'Total Cost'.tr, 'Purchase Date'.tr]
      ];

      final grouped = groupBy(items, (t) => t.groupId);

      grouped.forEach((groupId, groupItems) {
        double subtotalCost = 0;
        num subtotalQty = 0;

        for (var item in groupItems) {
          subtotalCost += item.totalCostPrice;
          subtotalQty += item.purchasedStock;

          csvData.add([
            item.vendorName,
            item.branchName,
            item.itemName,
            item.purchasedStock,
            item.unitCostPrice,
            item.totalCostPrice,
            item.purchaseDateTime,
          ]);
        }
        // Subtotal row
        csvData.add([
          'Subtotal'.tr,
          '',
          '',
          subtotalQty,
          '',
          subtotalCost,
          '',
        ]);
      });

      String csv = const ListToCsvConverter().convert(csvData);
      final List<int> bytes = utf8.encode(csv);


      await saveAndShowPopup(bytes, 'StockPurchaseReport', 'CSV', context);
    } catch (e) {
      ToastificationService.showAlert('Failed to export to CSV: $e'.tr, 'Error'.tr);
    }
  }

  // --- UI Building Blocks ---

  Widget _buildExportHeaderRow(List<StockPurchaseItem> currentItems) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('Export As: '.tr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(width: 10),

          // Excel Export Button
          TextButton.icon(
            onPressed: _exportDataGridToExcel,
            icon: const Icon(Icons.description, size: 18, color: Colors.green),
            label: Text('Excel'.tr, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
          const SizedBox(width: 5),

          // PDF Export Button
          TextButton.icon(
            onPressed: _exportDataGridToPdf,
            icon: const Icon(Icons.picture_as_pdf, size: 18, color: Colors.red),
            label: Text('PDF'.tr, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
          const SizedBox(width: 5),

          // CSV Export Button
          TextButton.icon(
            onPressed: () => _exportDataToCsv(currentItems),
            icon: const Icon(Icons.save, size: 18, color: Colors.blue),
            label: Text('CSV'.tr, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w600)),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<StockPurchaseReportNotifier>(context);
    final items = notifier.parsedItems;
    final bool isAdmin = loginData?.employeeRole == 'Admin' ||
        loginData?.employeeRole == 'Admin 2';

    return Scaffold(
      appBar: AppBar(title: Text('stock_purchase_report'.tr)),
      body: Column(
        children: [
          // 🟢 Filters
          ReusableFilterWidget(
            // Only show branch filter if the logged-in user is an Admin
            type: ReportFilterType.branch,
            showBranch: isAdmin,
            showDateRange: true,
            showSingleDate: false,
            showCustomer: false,
            showItem: false,
            showEmployee: false,
            showVendor: true,
            selectedBranchId: notifier.selectedBranchId,
            selectedVendorId: notifier.selectedVendorId,
            selectedDateRange: notifier.dateRange,
            branchList: const [],
            employeeList: const [],
            customerList: const [],
            onBranchChanged: (v) => notifier.selectedBranchId = v,
            onDateRangeChanged: (v) => notifier.dateRange = v!,
            // This needs to be present in the ReusableFilterWidget definition
            onVendorChanged: (v) => notifier.selectedVendorId = v,
          ),

          // 🟢 Export Header
          _buildExportHeaderRow(items),

          // 🟢 Data Grid
          Expanded(
            child: notifier.isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                ? Center(
              child: NoDataFoundScreen(
                imagePath: null,
                title: 'no_data_found'.tr,
                message: 'no_stock_purchase_records'.tr,
              ),
            )
                : SfDataGrid(
              key: _dataGridKey,
              source: StockPurchaseDataSource(items: items),
              frozenColumnsCount: 1,
              allowColumnsResizing: true,
              columnWidthMode: ColumnWidthMode.auto,
              gridLinesVisibility: GridLinesVisibility.both,
              headerGridLinesVisibility: GridLinesVisibility.both,
              columns: <GridColumn>[
                GridColumn(
                  columnName: 'Item',
                  label: const _GridHeaderLabel(
                      label: 'Item', alignment: Alignment.centerLeft),
                ),
                GridColumn(
                  columnName: 'Branch',
                  label: const _GridHeaderLabel(
                      label: 'Branch', alignment: Alignment.centerLeft),
                ),
                GridColumn(
                  columnName: 'Vendor',
                  label: const _GridHeaderLabel(
                      label: 'Vendor', alignment: Alignment.centerLeft),
                ),
                GridColumn(
                  columnName: 'Qty',
                  label: const _GridHeaderLabel(
                      label: 'Qty', alignment: Alignment.centerRight),
                ),
                GridColumn(
                  columnName: 'Unit Cost',
                  label: const _GridHeaderLabel(
                      label: 'Unit Cost', alignment: Alignment.centerRight),
                ),
                GridColumn(
                  columnName: 'Total Cost',
                  label: const _GridHeaderLabel(
                      label: 'Total Cost', alignment: Alignment.centerRight),
                ),
                GridColumn(
                  columnName: 'Purchase Date',
                  label: const _GridHeaderLabel(
                      label: 'Purchase Date', alignment: Alignment.center),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A stateless widget for rendering data grid headers to improve performance.
class _GridHeaderLabel extends StatelessWidget {
  const _GridHeaderLabel({required this.label, required this.alignment});

  final String label;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      color: Colors.blue.shade100,
      padding: const EdgeInsets.all(8.0),
      child: Text(label.tr, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}