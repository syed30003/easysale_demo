
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:pos/widgets/lebelWidget.dart';
import 'package:provider/provider.dart';
import '../../Services/apiService.dart';
import '../../config/apiConfig.dart';
import 'package:flutter/foundation.dart';
import '../../widgets/FilterWidget.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/Services/storageService.dart';
import 'package:pos/config/language_provider.dart';

// Add these imports at the top of your file
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:syncfusion_flutter_datagrid_export/export.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:file_saver/file_saver.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:csv/csv.dart';
import 'dart:typed_data'; // Add this for Uint8List
import 'package:pos/main.dart'; // Add this for navigatorKey
import 'dart:convert';

import '../companyinfo.dart';
import '../employeeScreen.dart';
import 'StockTranferReport.dart'; // Add this for utf8

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
// NOTE: ApiService, ApiBath, DateFormat, etc., are assumed to be defined elsewhere.

class SalesAnalyticsNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool isLoading = false;
  // Internal filter storage
  List<String> _branchIds = [];
  List<String> _employeeIds = [];
  List<String> _customerIds = [];
  List<String> _itemIds = [];
  List<String> _categoryIds = [];
  List<Map<String, dynamic>> _salesList = [];
  List<Map<String, dynamic>> _tableHeader = [];
  List<Map<String, dynamic>> _totalSummary = [];
  List<Map<String, dynamic>> item_list = [];
  List<Map<String, dynamic>> category_list = [];
  String selectedPeriod = "daily"; // daily | weekly | monthly | yearly
  List<dynamic> chartData = [];
  String _groupBy = 'daily';

  DateTime? _singleDate;
  // DateTimeRange? _dateRange;
  DateTimeRange _dateRange = DateTimeRange(
    start:
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
    end:
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
  );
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

  // Report data
  // List<Map<String, dynamic>> summary = [];
  // List<Map<String, dynamic>> data = [];
  Future<void> loadItemList({String? category_id}) async {
    try {
      final response = await _apiService.get(
          endpoint: ApiBath.get_item_list,
          queryParameters: {"category_id": category_id});
      item_list =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  // Fetch report
  Future<void> fetchReport() async {
    isLoading = true;
    notifyListeners();

    try {
      // Convert selected lists into comma-separated strings
      final branch_id = branchIds.map((e) => e.toString()).join(',');
      final cashier_id = employeeIds.map((e) => e.toString()).join(',');
      final category_id = categoryIds.map((e) => e.toString()).join(',');
      final item_id = itemIds.map((e) => e.toString()).join(',');
      final customer_id = customerIds.map((e) => e.toString()).join(',');

      // Handle date range (default to current date if null)
      final now = DateTime.now();
      final from_date = dateRange.start != null
          ? DateFormat('yyyy-MM-dd').format(dateRange.start)
          : DateFormat('yyyy-MM-dd').format(now);
      final to_date = dateRange.end != null
          ? DateFormat('yyyy-MM-dd').format(dateRange.end)
          : DateFormat('yyyy-MM-dd').format(now);

      // Call API with all filters
      final response = await _apiService.get(
        endpoint: ApiBath.SalesAnalyticsSummary,
        queryParameters: {
          "from_date": dateRange.start ?? singleDate,
          "to_date": dateRange.start ?? singleDate,
          "grouby": groupBy,
          "branch_id": branch_id,
          "employee_id": cashier_id,
          "category_id": category_id,
          "item_id": item_id,
          "customer_id": customer_id,
          "from_date": from_date,
          "to_date": to_date,
        },
      );

      // Parse API data
      final data = response['data'] ?? {};
      chartData =
          (data['chartData'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      // _totalSummary      = (data['summary'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      _salesList = (data['raw'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      // chartData =(data['chartData'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      if (kDebugMode) {
        print(data);
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print("Error fetching report: $e");
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

class SalesReport2Notifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool isLoading = false;
  String _viewMode = 'summary'; // or 'datewise'

  // Internal filter storage (IDs)
  List<String> _branchIds = [""];
  List<String> _employeeIds = [""];
  List<String> _customerIds = [""];
  List<String> _itemIds = [""];
  List<String> _categoryIds = [""];
  List<String> _priceMasterIds = [""];

  // New properties to store the full list data (ID and Name) for PDF lookup
  List<Map<String, dynamic>> _fullBranchList = [];
  List<Map<String, dynamic>> _fullEmployeeList = [];
  List<Map<String, dynamic>> _fullCustomerList = [];
  List<Map<String, dynamic>> _fullItemList = [];
  List<Map<String, dynamic>> _fullCategoryList = [];
  List<Map<String, dynamic>> _fullPriceMasterList = [];

  List<Map<String, dynamic>> _salesList = [];
  List<Map<String, dynamic>> _tableHeader = [];
  List<Map<String, dynamic>> _totalSummary = [];
  List<Map<String, dynamic>> chartData = [];
  List<Map<String, dynamic>> item_list = [];
  List<Map<String, dynamic>> category_list = [];
  List<Map<String, dynamic>> priceMasterList = [];

  bool isItemSorts = false;
  bool isBranchSorts = true;
  bool isCategorySorts = false;
  bool isEmployeeSorts = false;
  bool isCustomerSort = false;
  bool isPriceSort = false;

  String _groupBy = 'branch';
  DateTime? _singleDate;
  DateTimeRange _dateRange = DateTimeRange(
    start:
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
    end:
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
  );

  // GETTERS (IDs)
  List<String> get branchIds => _branchIds;
  List<String> get employeeIds => _employeeIds;
  String get groupBy => _groupBy;
  List<String> get customerIds => _customerIds;
  List<String> get priceMasterIds => _priceMasterIds;

  List<String> get itemIds => _itemIds;
  List<String> get categoryIds => _categoryIds;
  List<Map<String, dynamic>> get salesList => _salesList;
  List<Map<String, dynamic>> get totalSummary => _totalSummary;
  List<Map<String, dynamic>> get tableHeader => _tableHeader;
  DateTime? get singleDate => _singleDate;
  DateTimeRange get dateRange => _dateRange;
  String get viewMode => _viewMode;

  // GETTERS (Full Lists)
  List<Map<String, dynamic>> get fullBranchList => _fullBranchList;
  List<Map<String, dynamic>> get fullEmployeeList => _fullEmployeeList;
  List<Map<String, dynamic>> get fullCustomerList => _fullCustomerList;
  List<Map<String, dynamic>> get fullItemList => _fullItemList;
  List<Map<String, dynamic>> get fullCategoryList => _fullCategoryList;

  List<Map<String, dynamic>> get fullPriceMasterList => _fullPriceMasterList;

  // SETTERS (IDs)
  set branchIds(List<String> ids) {
    _branchIds = ids;
    fetchReport();
  }

  set groupBy(String ids) {
    _groupBy = ids;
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

  set priceMasterIds(List<String> ids) {
    _priceMasterIds = ids;
    fetchReport();
  }

  set dateRange(DateTimeRange range) {
    _dateRange = range;
    fetchReport();
  }

  set viewMode(String data) {
    _viewMode = data;
    fetchReport();
  }

  // SETTERS (Full Lists - no fetchReport needed)
  set fullBranchList(List<Map<String, dynamic>> list) {
    _fullBranchList = list;
  }

  set fullEmployeeList(List<Map<String, dynamic>> list) {
    _fullEmployeeList = list;
  }

  set fullCustomerList(List<Map<String, dynamic>> list) {
    _fullCustomerList = list;
  }

  set fullItemList(List<Map<String, dynamic>> list) {
    _fullItemList = list;
  }

  set fullCategoryList(List<Map<String, dynamic>> list) {
    _fullCategoryList = list;
  }

  set fullPriceMasterList(List<Map<String, dynamic>> list) {
    _fullPriceMasterList = list;
  }

  Future<void> loadItemList({String? category_id}) async {
    try {
      final response = await _apiService.get(
          endpoint: ApiBath.get_item_list,
          queryParameters: {"category_id": category_id});
      item_list =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      // Also update the full list used for PDF lookup
      _fullItemList = item_list
          .map((item) => {
                'id': item['item_id'].toString(),
                'name': item['item_name'].toString(),
              })
          .toList();
      _fullCategoryList = (response['data'] as List?)
              ?.cast<Map<String, dynamic>>()
              .map((item) => {
                    'id': item['category_id'].toString(),
                    'name': item['category_name'].toString(),
                  })
              .toSet()
              .toList() ??
          []; // Use toSet() to get unique categories
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  // Fetch report
  Future<void> fetchReport() async {
    print('🚀 fetchReport CALLED - groupBy: $_groupBy');
    // notifyListeners();
    try {
      isLoading = true;

      final branch_id = branchIds.map((e) => e.toString()).join(',');
      final cashier_id = employeeIds.map((e) => e.toString()).join(',');
      final category_id = categoryIds.map((e) => e.toString()).join(',');
      final item_id = itemIds.map((e) => e.toString()).join(',');
      final customer_id = customerIds.map((e) => e.toString()).join(',');
      final price_master_id = priceMasterIds.map((e) => e.toString()).join(',');

      final now = DateTime.now();
      final from_date = DateFormat('yyyy-MM-dd').format(dateRange.start);
      final to_date = DateFormat('yyyy-MM-dd').format(dateRange.end);

      final response = await _apiService.get(
        endpoint: ApiBath.SalesProfitSummary,
        queryParameters: {
          "from_date": from_date, // Fixed typo in key: "from_date"
          "to_date": to_date, // Fixed typo in key: "to_date"
          "grouby": groupBy,
          "branch_id": branch_id,
          "employee_id": cashier_id,
          "category_id": category_id,
          "item_id": item_id,
          "customer_id": customer_id,
          "price_master_id": price_master_id,
          "view_mode": viewMode,
        },
      );

      final data = response['data'] ?? {};
      _tableHeader =
          (data['headers'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      _totalSummary =
          (data['summary'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      _salesList = (data['raw'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      chartData =
          (data['chartData'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('🔍 CHART DATA: $chartData');
        print("Error fetching report: $e");
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // Helper function for local name lookup
  List<String> _getNamesForIds({
    required List<String> ids,
    required List<Map<String, dynamic>> fullList,
    required String idKey,
    required String nameKey,
  }) {
    // If no specific filter is set, assume 'All'
    if (ids.isEmpty || (ids.length == 1 && ids.first.isEmpty)) {
      return ['all'.tr];
    }

    // Look up names in the full list
    final selectedNames = fullList
        .where((item) => ids.contains(item[idKey].toString()))
        .map((item) => item[nameKey].toString().toUpperCase())
        .toSet() // Use Set to handle duplicate names if IDs are same
        .toList();

    return selectedNames.isNotEmpty ? selectedNames : ['all'.tr];
  }

  List<String> _getLabels(String groupBy, Map<String, dynamic> e) {
    switch (groupBy) {
      case 'item_price':
        return [
          e['item_name']?.toString() ?? '',
          e['price_master_name']?.toString() ?? ''
        ];
      case 'price_branch':
      case 'branch_price':
        return [
          e['price_master_name']?.toString() ?? '',
          e['branch_name']?.toString() ?? ''
        ];
      case 'customer_items':
        return [
          e['customer_name']?.toString() ?? '',
          e['item_name']?.toString() ?? ''
        ];
      case 'item-customer':
        return [
          e['customer_name']?.toString() ?? '',
          // e['item_name']?.toString() ?? ''
        ];
      case 'item-employee':
        return [
          e['employee_name']?.toString() ?? '',
          // e['item_name']?.toString() ?? ''
        ];
      case 'branch':
        return [e['branch_name']?.toString() ?? ''];
      case 'employee':
        return [e['employee_name']?.toString() ?? ''];
      case 'customer':
        return [e['customer_name']?.toString() ?? ''];
      case 'price':
        return [e['price_master_name']?.toString() ?? ''];
      case 'item':
        return [e['item_name']?.toString() ?? ''];
      case 'category':
        return [e['category_name']?.toString() ?? ''];
      case 'invoice':
        return [
          e['invoice_number']?.toString() ?? e['label']?.toString() ?? ''
        ];
      default:
        return [e['label']?.toString() ?? ''];
    }
  }

// --- UPDATED exportPdf Function ---
  Future<void> exportPdf(BuildContext context) async {
    // --- Validate data ---
    if (chartData.isEmpty) return;
    final String groupBy = _groupBy;
    final bool isDatewise = viewMode == 'datewise';

    final loginData = await SessionStorageService.getUserInfo();
    final isManager = loginData?.employeeRole == 'Manager';

    // Determine if profit column is available to be selected.
    final bool profitAvailable = !isManager &&
        tableHeader.any((header) => header['key'] == 'gross_profit');

    // --- 1. Build list of available columns for the selection dialog ---
    List<String> availableColumns =
        _buildTableHeaders(groupBy, profitAvailable, isDatewise: isDatewise);

    // --- 2. Show column selection dialog ---
    final selectedColumns = await showDialog<List<String>>(
      barrierDismissible: false,
      context: context, // Pass the correct context
      builder: (BuildContext dialogContext) {
        // The `selected` list needs to be declared outside the builder of StatefulBuilder
        // so that it persists across setState calls.
        final selected = List<String>.from(availableColumns);

        // Use a StatefulWidget to manage the state of checkboxes
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
title: Text('Select Columns to Export'.tr),
              content: SingleChildScrollView(
                child: ListBody(
                  children: availableColumns.map((column) {
                    return CheckboxListTile(
                      title: Text(column),
                      value: selected.contains(column),
                      onChanged: (bool? value) {
                        setState(() {
                          if (value == true) {
                            if (!selected.contains(column)) {
                              selected.add(column);
                            }
                          } else {
                            selected.remove(column);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: <Widget>[
                TextButton(
child: Text('Cancel'.tr),
                  onPressed: () {
                    Navigator.of(dialogContext)
                        .pop(null); // Return null on cancel
                  },
                ),
                ElevatedButton(
                  child: Text('Export'.tr),
                  onPressed: () {
                    Navigator.of(dialogContext)
                        .pop(selected); // Return the list of selected columns
                  },
                ),
              ],
            );
          },
        );
      },
    );

    // --- 3. Check if user cancelled the dialog ---
    if (selectedColumns == null || selectedColumns.isEmpty) {
      return; // User cancelled or selected no columns
    }

    // --- Get Company Info ---
    final companyInfo =
        Provider.of<CompanyInfoNotifier>(context, listen: false).companyInfo;
    final companyName = (companyInfo.value['company_name'] ?? 'Your Company')
        .toString()
        .toUpperCase();
    final companyPAN = companyInfo.value['pan_number'] ?? '';
    final companyAddress = companyInfo.value['company_address'] ?? '';
    final companyContact = companyInfo.value['company_mobile_number'] ?? '';
    final companyGST = companyInfo.value['gst_number'] ?? '';

    // --- Filter Name Lookups ---
    final selectedBranchNames = _getNamesForIds(
        ids: _branchIds,
        fullList: _fullBranchList,
        idKey: 'id',
        nameKey: 'name');
    final selectedEmployeeNames = _getNamesForIds(
        ids: _employeeIds,
        fullList: _fullEmployeeList,
        idKey: 'id',
        nameKey: 'name');
    final selectedCustomerNames = _getNamesForIds(
        ids: _customerIds,
        fullList: _fullCustomerList,
        idKey: 'id',
        nameKey: 'name');
    final selectedItemNames = _getNamesForIds(
        ids: _itemIds, fullList: _fullItemList, idKey: 'id', nameKey: 'name');
    final selectedCategoryNames = _getNamesForIds(
        ids: _categoryIds,
        fullList: _fullCategoryList,
        idKey: 'id',
        nameKey: 'name');
    final selectedPriceNames = _getNamesForIds(
        ids: _priceMasterIds,
        fullList: _fullPriceMasterList,
        idKey: 'id',
        nameKey: 'name');

    // --- Core setup ---
    final String formattedDateRange =
        '${DateFormat('dd-MMM-yyyy').format(_dateRange.start)} to ${DateFormat('dd-MMM-yyyy').format(_dateRange.end)}';
    final String groupByLabel = groupBy[0].toUpperCase() +
        groupBy.substring(1).replaceAll('-', ' & ').replaceAll('_', ' - ');

    // --- Build Table Header Dynamically ---
    final List<String> tableHeaders =
        List.from(selectedColumns); // Use the user-selected columns

    // --- Build Table Data ---
    double totalQty = 0, totalSale = 0, totalProfit = 0;

    List<List<dynamic>> tableData = [];
    if (!isDatewise) {
      // Original logic for summary view
      tableData = chartData.map((e) {
        final qty =
            double.tryParse(e['total_quantity']?.toString() ?? '0') ?? 0;
        final sale = double.tryParse(e['gross_sale']?.toString() ?? '0') ?? 0;
        final profit =
            double.tryParse(e['gross_profit']?.toString() ?? '0') ?? 0;

        totalQty += qty;
        totalSale += sale;
        totalProfit += profit;

       final allValues = {
  ..._getLabelsAsMap(groupBy, e),
  'Total Qty'.tr: qty.toStringAsFixed(0),
  'Total Sale'.tr: sale.toStringAsFixed(2),
  'Total Profit'.tr: profit.toStringAsFixed(2),
};

        return tableHeaders.map((header) => allValues[header] ?? '').toList();
      }).toList();
    } else {
      // New logic for date-wise view with daily totals
      String? currentDate;
      double dailyTotalSale = 0.0;

      for (int i = 0; i < chartData.length; i++) {
        final e = chartData[i];
        final String invoiceDate = e['invoice_date']?.toString() ?? '';

        if (currentDate != null && currentDate != invoiceDate) {
          // Add the total row for the previous date
          List<dynamic> totalRow = List.filled(tableHeaders.length, '');
          totalRow[0] = pw.Text('Total for $currentDate',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold));
          int saleIndex = tableHeaders.indexOf('Total Sale');
          if (saleIndex != -1) {
            totalRow[saleIndex] = pw.Text(dailyTotalSale.toStringAsFixed(2),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold));
          }
          tableData.add(totalRow);
          dailyTotalSale = 0.0; // Reset for the new date
        }
        currentDate = invoiceDate;

        final sale = double.tryParse(e['gross_sale']?.toString() ?? '0') ?? 0;
        dailyTotalSale += sale;
        totalSale += sale; // Add to grand total
final allValues = {
  'Date'.tr: e['invoice_date'],
  ..._getLabelsAsMap(groupBy, e),
  'Total Qty'.tr:
      (double.tryParse(e['total_quantity']?.toString() ?? '0') ?? 0)
          .toStringAsFixed(0),
  'Total Sale'.tr: sale.toStringAsFixed(2),
  'Total Profit'.tr:
      (double.tryParse(e['gross_profit']?.toString() ?? '0') ?? 0)
          .toStringAsFixed(2),
};
        tableData.add(
            tableHeaders.map((header) => allValues[header] ?? '').toList());

        // Add the final total row after the last item
        if (i == chartData.length - 1) {
          List<dynamic> totalRow = List.filled(tableHeaders.length, '');
          totalRow[0] = pw.Text('Total for $currentDate',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold));
          int saleIndex = tableHeaders.indexOf('Total Sale');
          if (saleIndex != -1) {
            totalRow[saleIndex] = pw.Text(dailyTotalSale.toStringAsFixed(2),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold));
          }
          tableData.add(totalRow);
        }
      }
    }

    // --- Summary Box ---
    final summaryData = [
      {'title': 'Total Sales'.tr, 'value': totalSale.toStringAsFixed(2)},
      if (selectedColumns.contains('Total Profit'))
        {'title': 'Total Profit'.tr, 'value': totalProfit.toStringAsFixed(2)},
    ];

    // --- Column Layouts ---
    final columnWidths = _getColumnWidths(tableHeaders);
    final cellAlignments = _getCellAlignments(tableHeaders);

    // --- Generate PDF ---
    final pdf = pw.Document();
    const int maxRowsPerBatch = 300; // adjust depending on your content
    // final pdf = pw.Document();

    for (int i = 0; i < tableData.length; i += maxRowsPerBatch) {
      final batchRows = tableData.sublist(
        i,
        (i + maxRowsPerBatch > tableData.length)
            ? tableData.length
            : i + maxRowsPerBatch,
      );

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(25),
          header: (context) {
            // --- Professional Header for Each Page ---
            return pw.Column(children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    flex: 3,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          companyName,
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 16,
                            color: PdfColors.blueGrey800,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        if (companyAddress.isNotEmpty)
                          pw.Text(companyAddress,
                              style: const pw.TextStyle(
                                  fontSize: 9, color: PdfColors.grey700),
                              maxLines: 3),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 20),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        if (companyContact.isNotEmpty)
                          pw.Text('Ph: $companyContact',
                              style: const pw.TextStyle(fontSize: 9)),
                        if (companyGST.isNotEmpty)
                          pw.Text('GSTIN: $companyGST',
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 9)),
                        if (companyPAN.isNotEmpty)
                          pw.Text('PAN: $companyPAN',
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 9)),
                        pw.Text(
                            'Printed: ${DateFormat('dd-MM-yyyy hh:mm a').format(DateTime.now())}',
                            style: const pw.TextStyle(fontSize: 9)),
                      ],
                    ),
                  )
                ],
              ),
              pw.Divider(thickness: 1.5, color: PdfColors.black),
              pw.SizedBox(height: 5),
            ]);
          },
          build: (context) => [
            _buildTitle(groupByLabel, selectedColumns.contains('Total Profit')),
            pw.SizedBox(height: 7),

         // Line around 900-920
_buildFilterSummary(
  title: '',
  filters: {
    'Date Range'.tr: formattedDateRange,  // 👈 Date Range
    'Branch'.tr: selectedBranchNames.join(', '),  // 👈 Branch
    'Employee'.tr: selectedEmployeeNames.join(', '),  // 👈 Employee
    'Customer'.tr: selectedCustomerNames.join(', '),
    'Category'.tr: selectedCategoryNames.join(', '),
    'Item'.tr: selectedItemNames.join(', '),  // 👈 Item
    'Price': selectedPriceNames.join(', '),
  },
),
            pw.SizedBox(height: 7),

            pw.Text('Overall Summary:',
                style:
                    pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
            pw.SizedBox(height: 4),
            _buildSummaryTable(summaryData),
            pw.SizedBox(height: 10),

            pw.Text('Detailed Data:',
                style:
                    pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
            pw.SizedBox(height: 4),
            // _buildTitle(groupByLabel, selectedColumns.contains('Total Profit')),
            // pw.SizedBox(height: 10),

            pw.Table.fromTextArray(
              headers: tableHeaders,
              data: batchRows,
              border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey400),
              headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                  fontSize: 10),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellPadding: const pw.EdgeInsets.all(5),
              cellAlignments: cellAlignments,
              cellStyle: const pw.TextStyle(fontSize: 9),
              columnWidths: columnWidths,
            ),
          ],
        ),
      );
    }
    await saveAndShowPopup(
        await pdf.save(),
        'sales_report_${DateFormat('yyyyMMdd').format(DateTime.now())}',
        'PDF',
        context);
    // await Printing.sharePdf(
    //   bytes: await pdf.save(),
    //   filename: 'sales_report_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf',
    // );
  }

// ==================== Helper Functions ====================

// 1️⃣ Dynamic Header Builder
  List<String> _buildTableHeaders(String groupBy, bool includeProfit,
      {bool isDatewise = false}) {
    final headers = <String>[];

    if (isDatewise) {
      headers.add('Date');
    }

    switch (groupBy) {
     case 'item_price':
  headers.addAll(['Item Name'.tr, 'Price List'.tr]);
  break;
case 'price_branch':
case 'branch_price':
  headers.addAll(['Price List'.tr, 'Branch Name'.tr]);
  break;
case 'item-customer':
  headers.addAll(['Customer Name'.tr]);
  break;
case 'customer_items':
  headers.addAll(['Customer Name'.tr, 'Item Name'.tr]);
  break;
case 'item-employee':
  headers.addAll(['Staff Name'.tr]);
  break;
case 'customer':
  headers.add('Customer Name'.tr);
  break;
case 'employee':
  headers.add('Staff Name'.tr);
  break;
case 'branch':
  headers.add('Branch Name'.tr);
  break;
case 'price':
  headers.add('Price List'.tr);
  break;
case 'item':
  headers.add('Item Name'.tr);
  break;
case 'category':
  headers.add('Category Name'.tr);
  break;
      // Fallback for any unexpected groupBy value
      default:
        // Capitalize the first letter and replace underscores/hyphens for a clean label
        final cleanLabel = groupBy.isNotEmpty
            ? (groupBy[0].toUpperCase() + groupBy.substring(1))
                .replaceAll('_', ' - ')
                .replaceAll('-', ' & ')
            : 'Entity';
        headers.add(cleanLabel);
    }

if (_hasQuantityColumn(groupBy)) headers.add('Total Qty'.tr);
headers.add('Total Sale'.tr);
if (includeProfit) headers.add('Total Profit'.tr);

    return headers;
  }

// New helper to get labels as a map of {Header: Value}
  Map<String, String> _getLabelsAsMap(String groupBy, Map<String, dynamic> e) {
    switch (groupBy) {
      case 'item_price':
        return {
          'Item Name': e['item_name']?.toString() ?? '',
          'Price List': e['price_master_name']?.toString() ?? ''
        };
      case 'price_branch':
      case 'branch_price':
        return {
          'Price List': e['price_master_name']?.toString() ?? '',
          'Branch Name': e['branch_name']?.toString() ?? ''
        };
      case 'customer_items':
        return {
          'Customer Name': e['customer_name']?.toString() ?? '',
          'Item Name': e['item_name']?.toString() ?? ''
        };
      case 'item-customer':
        return {'Customer Name': e['customer_name']?.toString() ?? ''};
      case 'item-employee':
        return {'Staff Name': e['employee_name']?.toString() ?? ''};
      case 'branch':
        return {'Branch Name': e['branch_name']?.toString() ?? ''};
      case 'employee':
        return {'Staff Name': e['employee_name']?.toString() ?? ''};
      case 'customer':
        return {'Customer Name': e['customer_name']?.toString() ?? ''};
      case 'price':
        return {'Price List': e['price_master_name']?.toString() ?? ''};
      case 'item':
        return {'Item Name': e['item_name']?.toString() ?? ''};
      case 'category':
        return {'Category Name': e['category_name']?.toString() ?? ''};
      case 'invoice':
        return {
          'Invoice':
              e['invoice_number']?.toString() ?? e['label']?.toString() ?? ''
        };
      default:
        final cleanLabel = groupBy[0].toUpperCase() + groupBy.substring(1);
        return {cleanLabel: e['label']?.toString() ?? ''};
    }
  }

// 2️⃣ Quantity Column Logic
  bool _hasQuantityColumn(String groupBy) {
    const groupsWithQty = [
      'category',
      'item',
      'customer',
      'item-customer',
      'item-employee',
      'item_price',
      'customer_items',
    ];
    return groupsWithQty.contains(groupBy);
  }

// 3️⃣ Column Width Configuration
  Map<int, pw.TableColumnWidth> _getColumnWidths(List<String> headers) {
    final widths = <int, pw.TableColumnWidth>{};
    final count = headers.length;

    widths[0] = const pw.FlexColumnWidth(2.0);
    if (count > 1)
      widths[1] = count > 2
          ? const pw.FlexColumnWidth(1.0)
          : const pw.FlexColumnWidth(2.0);
    for (int i = 2; i < count; i++) {
      widths[i] = const pw.FlexColumnWidth(1.0);
    }

    return widths;
  }

// 4️⃣ Cell Alignment Configuration
  Map<int, pw.Alignment> _getCellAlignments(List<String> headers) {
    final alignments = <int, pw.Alignment>{
      for (int i = 0; i < headers.length; i++) i: pw.Alignment.centerRight,
    };
    alignments[0] = pw.Alignment.centerLeft;
    if (headers.length > 3) alignments[1] = pw.Alignment.centerLeft;
    return alignments;
  }

// 5️⃣ Title Builder
  pw.Widget _buildTitle(String groupByLabel, bool includeProfit) {
    return pw.Center(
      child: pw.Text(
        'Sales Report',
        // ' by $groupByLabel ${includeProfit ? '(Including Profit)' : '(Excluding Profit)'}',
        style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

// 6️⃣ Filter Summary
  pw.Widget _buildFilterSummary(
      {required String title, required Map<String, String> filters}) {
    final activeFilters =
        filters.entries.where((e) => e.value != 'All' && e.value.isNotEmpty);
    if (activeFilters.isEmpty) return pw.SizedBox.shrink();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          pw.Text(title,
              style:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
        pw.SizedBox(height: 5),
        ...activeFilters.map((entry) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.RichText(
                text: pw.TextSpan(
                  children: [
                    pw.TextSpan(
                        text: '${entry.key}: ',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.TextSpan(text: entry.value),
                  ],
                ),
              ),
            )),
      ],
    );
  }

// 7️⃣ Summary Table
  pw.Widget _buildSummaryTable(List<Map<String, dynamic>> data) {
    return pw.Container(
      decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300, width: 0.5)),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: data.map((item) {
          final value = double.tryParse(item['value']?.toString() ?? '0.00')
                  ?.toStringAsFixed(2) ??
              '0.00';
          return pw.Expanded(
            child: pw.Padding(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: pw.Column(
                children: [
                  pw.Text(
                    item['title'].toString(),
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blueGrey700,
                      fontSize: 10,
                    ),
                  ),
                  pw.Text(value, style: const pw.TextStyle(fontSize: 12)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// NOTE: Provider, PublicScaffold, FancySyncfusionPieChart, SalesCard, FixedColumnDataTable,
//       BeautifulLabelWidget, ProfessionalGroupByCardSelector are assumed to be defined elsewhere.

class SalesSummaryScreen extends StatefulWidget {
  const SalesSummaryScreen({super.key});
  @override
  State<SalesSummaryScreen> createState() => _SalesSummaryScreenState();
}

class _SalesSummaryScreenState extends State<SalesSummaryScreen>
    with SingleTickerProviderStateMixin {
  bool _showSummary = false;
  UserModel? loginData;

  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  loadInitialData() async {
    loginData = await SessionStorageService.getUserInfo();
    final salesReport2Notifier =
        Provider.of<SalesReport2Notifier>(context, listen: false);

    await salesReport2Notifier.fetchReport();
    final companyInfoNotifier =
        Provider.of<CompanyInfoNotifier>(context, listen: false);
    await companyInfoNotifier.loadCompanyInfo();
    if (mounted) setState(() {});
  }

 final List<Map<String, dynamic>> options = [
  {'id': 'branch', 'name': 'Branch'.tr, 'icon': Icons.apartment},
  {'id': 'employee', 'name': 'Employee'.tr, 'icon': Icons.person_outline},
  {'id': 'item', 'name': 'Item'.tr, 'icon': Icons.shopping_bag_outlined},
  {'id': 'category', 'name': 'Category'.tr, 'icon': Icons.grid_view},
  {'id': 'customer', 'name': 'Customer'.tr, 'icon': Icons.people_outline},
  {'id': 'invoice', 'name': 'Invoice'.tr, 'icon': Icons.receipt},
  {'id': 'item-customer', 'name': 'Item-Customer'.tr, 'icon': Icons.handshake},
  {'id': 'customer_items', 'name': 'Customer-items'.tr, 'icon': Icons.handshake},
  {'id': 'item-employee', 'name': 'Item-Employee'.tr, 'icon': Icons.person_add_alt_1},
  {'id': 'price', 'name': 'Price'.tr, 'icon': Icons.attach_money},
  {'id': 'price_branch', 'name': 'Branch-Price'.tr, 'icon': Icons.store},
  {'id': 'item_price', 'name': 'Price-items'.tr, 'icon': Icons.shopping_bag},
];

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<SalesReport2Notifier>();
    final isManager = loginData?.employeeRole == 'Manager';

    final String groupBy = notifier.groupBy;
    final List<String> headers = [];
    final bool isDatewise = notifier.viewMode == 'datewise';

    if (isDatewise) {
      headers.add('Date');
    }

// Determine the primary label headers
// Determine the primary label headers
switch (groupBy) {
  case 'item_price':
    headers.addAll(['Item Name'.tr, 'Price List'.tr]);
    break;
  case 'price_branch':
  case 'branch_price':
    headers.addAll(['Price List'.tr, 'Branch Name'.tr]);
    break;
  case 'item-customer':
    headers.addAll(['Customer Name'.tr]);
    break;
  case 'customer_items':
    headers.addAll(['Customer Name'.tr, 'Item Name'.tr]);
    break;
  case 'item-employee':
    headers.addAll(['Staff Name'.tr]);
    break;
  case 'customer':
    headers.add('Customer Name'.tr);
    break;
  case 'employee':
    headers.add('Staff Name'.tr);
    break;
  case 'branch':
    headers.add('Branch Name'.tr);
    break;
  case 'price':
    headers.add('Price List'.tr);
    break;
  case 'item':
    headers.add('Item Name'.tr);
    break;
  case 'category':
    headers.add('Category Name'.tr);
    break;
  case 'invoice':
    headers.add('Invoice'.tr);
    break;
  default:
    headers.add('Entity'.tr);
}

// Conditional 'Total Qty' header
if ([
  'category',
  'item',
  'customer',
  'item-customer',
  'item-employee',
  'item_price',
  'customer_items'
].contains(groupBy)) {
  headers.add('Total Qty'.tr);
}

// Fixed Metric Headers
headers.add('Total Sale'.tr);
if (!isManager) headers.add('Total Profit'.tr);

// 2. DYNAMIC DATA MAPPING
final List<List<String>> data = notifier.chartData.map((e) {
  final List<String> row = [];
  // Add Date (Conditional)
  if (isDatewise) {
    row.add(e['invoice_date']);
  }

  // Add Label(s)
  row.addAll(notifier._getLabels(groupBy, e));

  // Add Total Qty (Conditional)
  if ([
    'category',
    'item',
    'customer',
    'item-customer',
    'item-employee',
    'item_price',
    'customer_items'
  ].contains(groupBy)) {
    row.add(e['total_quantity'].toString());
  }
 
  // Add Sale and Profit
  row.add((double.tryParse(e['gross_sale'].toString()) ?? 0.0).toStringAsFixed(2));
  if (!isManager) {
    row.add((double.tryParse(e['gross_profit'].toString()) ?? 0.0).toStringAsFixed(2));
  }
 
  return row;
}).toList();
// ... rest of your widget code that uses `headers` and `data`
    // final List<String> headers = [
    //   notifier.groupBy == 'customer' ||  notifier.groupBy == 'item-customer' ?
    //   'Customer':notifier.groupBy == 'item-employee' ? 'Staff' : notifier.groupBy == 'item' ? 'Item' :'Category',
    //   if(notifier.groupBy == 'category' || notifier.groupBy == 'item' || notifier.groupBy == 'customer' || notifier.groupBy == 'item-customer' || notifier.groupBy == 'item-employee')
    //     'Total Qty',
    //   'Total Sale', 'Total Profit'];
    // final List<List<String>> data = notifier.chartData.map((e) {
    //   return [
    //     e['label'].toString(),
    //     if(notifier.groupBy == 'category' || notifier.groupBy == 'item' || notifier.groupBy == 'customer' || notifier.groupBy == 'item-customer' || notifier.groupBy == 'item-employee')
    //       e['total_quantity'].toString(),
    //
    //     (double.tryParse(e['gross_sale'].toString()) ?? 0.0).toStringAsFixed(2),
    //     (double.tryParse(e['gross_profit'].toString()) ?? 0.0).toStringAsFixed(2),
    //
    //   ];
    // }).toList();
    return PublicScaffold(
      title: 'sales_report'.tr,
      isLoading: notifier.isLoading,
      // ✅ ADDED PDF EXPORT BUTTON,
      action: Column(children: [
        if (!notifier.isLoading && notifier.chartData.isNotEmpty)
          // The IconButton remains the same:
          IconButton(
            icon: const Icon(
              Icons.picture_as_pdf,
              color: Colors.white,
            ),
            onPressed: () => notifier.exportPdf(context),
tooltip: 'Export as PDF'.tr,
          ),
        // In SalesSummaryScreenState's build method:
        //   IconButton(
        //     icon: const Icon(Icons.picture_as_pdf),
        //     onPressed: () {
        //       // Show dialog to ask about profit inclusion
        //       showDialog(
        //         context: context,
        //         builder: (BuildContext dialogContext) {
        //           return AlertDialog(
        //             title: const Text('Export PDF'),
        //             content: const Text('Do you want to include profit data in the report?'),
        //             actions: <Widget>[
        //               TextButton(
        //                 child: const Text('Exclude Profit'),
        //                 onPressed: () {
        //                   Navigator.of(dialogContext).pop();
        //                   notifier.exportPdf(context, includeProfit: false);
        //                 },
        //               ),
        //               ElevatedButton(
        //                 child: const Text('Include Profit'),
        //                 onPressed: () {
        //                   Navigator.of(dialogContext).pop();
        //                   notifier.exportPdf(context, includeProfit: true);
        //                 },
        //               ),
        //             ],
        //           );
        //         },
        //       );
        //     },
        //     tooltip: 'Export as PDF',
        //   ),
      ]),
      body: Stack(
        children: [
          Column(
            children: [
              // Sticky Filter Bar
              Container(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
BeautifulLabelWidget(text: 'Sales By: '.tr),
                      ProfessionalGroupByCardSelector(
                          selectedItems: notifier.groupBy,
                          onChanged: (id) {
                            notifier.groupBy = id ?? 'branch';
                            setState(() {
                              // Reset all filter IDs when changing group-by
                              notifier.branchIds = [''];
                              notifier.categoryIds = [''];
                              notifier.customerIds = [''];
                              notifier.itemIds = [''];
                              notifier.employeeIds = [''];
                              notifier.viewMode = "summary";
                              notifier.priceMasterIds = [''];
                              // Update sorting flags (Your existing logic)
                              if (notifier.groupBy == 'branch') {
                                notifier.isBranchSorts = true;
                                notifier.isCategorySorts = false;
                                notifier.isEmployeeSorts = false;
                                notifier.isCustomerSort = false;
                                notifier.isItemSorts = false;
                                notifier.isPriceSort = false;
                              }
                              // ... (rest of the sorting flag updates)
                              if (notifier.groupBy == 'item-employee') {
                                notifier.isBranchSorts = true;
                                notifier.isCategorySorts = false;
                                notifier.isEmployeeSorts = true;
                                notifier.isCustomerSort = false;
                                notifier.isPriceSort = false;
                                notifier.isItemSorts = true;
                              }
                              if (notifier.groupBy == 'customer_items') {
                                notifier.isBranchSorts = true;
                                notifier.isCategorySorts = false;
                                notifier.isEmployeeSorts = true;
                                notifier.isCustomerSort = false;
                                notifier.isPriceSort = false;
                                notifier.isItemSorts = true;
                              }
                              if (notifier.groupBy == 'item-customer') {
                                notifier.isBranchSorts = true;
                                notifier.isCategorySorts = false;
                                notifier.isEmployeeSorts = false;
                                notifier.isPriceSort = false;

                                notifier.isCustomerSort =
                                    true; // Should be true if customer is part of the filter
                                notifier.isItemSorts = true;
                              }
                              if (notifier.groupBy == 'item') {
                                notifier.isBranchSorts = true;
                                notifier.isItemSorts = true;
                                notifier.isCategorySorts = false;
                                notifier.isPriceSort = false;
                                notifier.isEmployeeSorts = true;

                                // notifier.isEmployeeSorts = false;
                                notifier.isCustomerSort = false;
                              }
                              if (notifier.groupBy == 'category') {
                                notifier.isBranchSorts = true;
                                notifier.isCategorySorts =
                                    true; // Should be true if category is part of the filter
                                notifier.isEmployeeSorts = false;
                                notifier.isCustomerSort = false;
                                notifier.isPriceSort = false;

                                notifier.isItemSorts = false;
                              }
                              if (notifier.groupBy == 'customer') {
                                notifier.isBranchSorts = true;
                                notifier.isCustomerSort =
                                    true; // Should be true if customer is part of the filter
                                notifier.isCategorySorts = false;
                                notifier.isEmployeeSorts = false;
                                notifier.isPriceSort = false;

                                notifier.isItemSorts = false;
                              }
                              if (notifier.groupBy == 'employee') {
                                notifier.isBranchSorts = true;
                                notifier.isEmployeeSorts =
                                    true; // Should be true if employee is part of the filter
                                notifier.isCategorySorts = false;
                                notifier.isCustomerSort = false;
                                notifier.isItemSorts = false;
                                notifier.isPriceSort = false;
                              }
                              if (notifier.groupBy == 'price') {
                                notifier.isBranchSorts = true;
                                notifier.isEmployeeSorts =
                                    true; // Should be true if employee is part of the filter
                                notifier.isPriceSort = true;
                              }
                              if (notifier.groupBy == 'price_branch') {
                                notifier.isBranchSorts = true;
                                notifier.isEmployeeSorts =
                                    true; // Should be true if employee is part of the filter
                                notifier.isPriceSort = true;
                              }
                              if (notifier.groupBy == 'item_price') {
                                notifier.isBranchSorts = true;
                                notifier.isItemSorts = true;

                                notifier.isEmployeeSorts =
                                    true; // Should be true if employee is part of the filter
                                notifier.isPriceSort = true;
                              }
                            });
                          },
                          options: options),
                      ReusableFilterWidget(
                        type: ReportFilterType
                            .branch, // Assuming you have an enum for this
                        showBranch: notifier.isBranchSorts,
                        showEmployee: notifier.isEmployeeSorts,
                        showCustomer: notifier.isCustomerSort,
                        showSingleDate: false,
                        showDateRange: true,
                        showItem: notifier.isItemSorts,
                        showPrice: notifier.isPriceSort,
                        showCategory: notifier.isCategorySorts,
                        selectedBranchId: notifier.branchIds,
                        selectedEmployeeId: notifier.employeeIds,
                        selectedCustomerId: notifier.customerIds,
                        selectedCategoryId: notifier.categoryIds,
                        selectedItemId: notifier.itemIds,
                        selectedPriceId: notifier.priceMasterIds,
                        selectedDate: notifier.singleDate,
                        selectedDateRange: notifier.dateRange,
                        branchList: [],
                        employeeList: [],
                        customerList: [],
                        // resultList: notifier.salesList,

                        // Callbacks for ID changes
                        onBranchChanged: (v) => notifier.branchIds = v,
                        onEmployeeChanged: (v) => notifier.employeeIds = v,
                        onCustomerChanged: (v) => notifier.customerIds = v,
                        onDateChanged: (d) => notifier.singleDate = d,
                        onItemChanged: (v) => notifier.itemIds = v,
                        onCategoryChanged: (v) => notifier.categoryIds = v,
                        onDateRangeChanged: (v) => notifier.dateRange = v!,
                        onPriceChanged: (v) => notifier.priceMasterIds = v,

                        // ✅ CALLBACKS TO POPULATE FULL LISTS FOR PDF LOOKUP
                        onBranchListLoaded: (list) =>
                            notifier.fullBranchList = list,
                        onEmployeeListLoaded: (list) =>
                            notifier.fullEmployeeList = list,
                        onCustomerListLoaded: (list) =>
                            notifier.fullCustomerList = list,
                        onItemListLoaded: (list) =>
                            notifier.fullItemList = list,
                        onCategoryListLoaded: (list) =>
                            notifier.fullCategoryList = list,
                        onPriceListLoaded: (list) =>
                            notifier.fullPriceMasterList = list,
                      ),
                      if ((notifier.groupBy != 'employee' &&
                          notifier.groupBy != 'branch'))
                        ToggleButtons(
                          // borderRadius: BorderRadius.circular(8),
                          fillColor: AppColors.primarylight.withOpacity(0.2),
                          selectedColor: AppColors.primaryDarkColor,
                          color: Colors.grey[700],
                          borderColor: Colors.grey.shade400,
                          selectedBorderColor: AppColors.primaryDarkColor,
                          isSelected: [
                            notifier.viewMode == 'summary',
                            notifier.viewMode == 'datewise'
                          ],
                          onPressed: (index) {
                            notifier.viewMode =
                                index == 0 ? 'summary' : 'datewise';
                          },
                          children:  [
                             Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              child: Text('Summary-wise'.tr),
                            ),
                             Padding(
                              padding:  EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
child: Text('Date-wise'.tr),
                            ),
                          ],
                        )
                    ],
                  ),
                ),
              ),

              SizedBox(
                height: 10,
              ),
              Expanded(
                  child: notifier.isLoading
                      ? const SizedBox()
                      : notifier.chartData.isEmpty
                          ? Center(
                              child: Text(
                                'no_data_date_range'.tr,
                                style:
                                    TextStyle(fontSize: 16, color: Colors.grey),
                              ),
                            )
                          : (notifier.groupBy == 'employee' ||
                                  notifier.groupBy == 'branch')
                              ? SingleChildScrollView(
                                  child: Column(
                                    children: [
                                      // Pie Chart from notifier.chartData
                                      FancySyncfusionPieChart(
                                          chartData: notifier.chartData),
                                      if (notifier.groupBy == 'employee' ||
                                          notifier.groupBy == 'branch')
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12),
                                          child: Column(
                                            children: [
                                              InkWell(
                                                onTap: () {
                                                  setState(() => _showSummary =
                                                      !_showSummary);
                                                },
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Text(
                                                      'summary'.tr,
                                                      style: TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    Icon(
                                                      _showSummary
                                                          ? Icons.expand_less
                                                          : Icons.expand_more,
                                                      color: Colors.grey[700],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              AnimatedCrossFade(
                                                duration: const Duration(
                                                    milliseconds: 400),
                                                crossFadeState: _showSummary
                                                    ? CrossFadeState.showFirst
                                                    : CrossFadeState.showSecond,
                                                firstChild: Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          top: 12),
                                                  child: GridView.builder(
                                                    shrinkWrap: true,
                                                    physics:
                                                        const NeverScrollableScrollPhysics(),
                                                    gridDelegate:
                                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                                      crossAxisCount: 2,
                                                      crossAxisSpacing: 12,
                                                      mainAxisSpacing: 12,
                                                      childAspectRatio: 1.6,
                                                    ),
                                                    itemCount: notifier
                                                        .totalSummary.length,
                                                    itemBuilder:
                                                        (context, index) {
                                                      final item = notifier
                                                          .totalSummary[index];
                                                      return _SummaryCard(
                                                        // Assume _SummaryCard is defined
                                                        title: item['title'],
                                                        value: item['value']
                                                            .toString(),
                                                      );
                                                    },
                                                  ),
                                                ),
                                                secondChild:
                                                    const SizedBox.shrink(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      const Divider(thickness: 1),
                                      // Data List
                                      ListView.separated(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: notifier.chartData.length,
                                        separatorBuilder: (_, __) =>
                                            const Divider(height: 1),
                                        itemBuilder: (context, index) {
                                          final row = notifier.chartData[index];
                                          return SalesCard(
                                              data: row,
                                              isManager:
                                                  isManager); // Assume SalesCard is defined
                                        },
                                      )
                                    ],
                                  ),
                                )
                              : Align(
                                  alignment: Alignment.center,
                                  child: FixedColumnDataTable(
                                      headers: headers, data: data))),
            ],
          ),
          // Loading Overlay
          if (notifier.isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SalesCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final bool isManager;

  const SalesCard({Key? key, required this.data, this.isManager = false})
      : super(key: key);

  @override
  State<SalesCard> createState() => _SalesCardState();
}

class _SalesCardState extends State<SalesCard> {
  bool isExpanded = false;

  @override
  Widget build(BuildContext context) {
    print('🔍 RAW DATA: ${widget.data}');

    final notifier = context.watch<SalesReport2Notifier>();
    final isTablet = MediaQuery.of(context).size.width > 600;
    final label = notifier.groupBy == 'branch'
        ? widget.data['branch_name']
        : notifier.groupBy == 'employee'
            ? widget.data['employee_name']
            : notifier.groupBy == 'customer'
                ? widget.data['customer_name']
                : notifier.groupBy == 'item'
                    ? widget.data['item_name']
                    : notifier.groupBy == 'category'
                        ? widget.data['category_name']
                        : '';

    // ? widget.data['item_name']
    // : widget.data['category_name']?.toString().isNotEmpty == true
    // ? widget.data['category_name']
    // : widget.data['branch_name']?.toString().isNotEmpty == true
    // ? widget.data['branch_name']
    // : widget.data['employee_name']?.toString().isNotEmpty == true
    // ? widget.data['employee_name']
    // : widget.data['customer_name'] ?? '';

    final totalCashCollected = (widget.data['cash_collected_direct'] ?? 0) +
        (widget.data['cash_collected_credit'] ?? 0) +
        (widget.data['cash_collected_orders'] ?? 0);

    final totalUpiCollected = (widget.data['upi_collected_direct'] ?? 0) +
        (widget.data['upi_collected_credit'] ?? 0) +
        (widget.data['upi_collected_orders'] ?? 0);
    final totalRefund =
        (widget.data['cash_refund'] ?? 0) + (widget.data['upi_refund'] ?? 0);
    final totalCollected = totalCashCollected + totalUpiCollected;

    final totalInvoices = widget.data['total_invoices'] ?? 0;
    final totalSales = widget.data['total_sales'] ?? 0;
    final grossSale = widget.data['gross_sale'] ?? 0;
    final grossProfit = widget.data['gross_profit'] ?? 0;
    final discount = widget.data['total_discount'] ?? 0;
    final refund =
        (widget.data['cash_refund'] ?? 0) + (widget.data['upi_refund'] ?? 0);
    final totalTax = widget.data['total_tax'] ?? 0;
    final creditGiven = widget.data['credit_given'] ?? 0;

// Derived
    final netSale = grossSale - refund;
    final netProfit = grossProfit - discount;

// Credit
    final cashCredit = widget.data['cash_collected_credit'] ?? 0;
    final upiCredit = widget.data['upi_collected_credit'] ?? 0;
    final totalCreditCollected = cashCredit + upiCredit;

// Direct
    final cashDirect = widget.data['cash_collected_direct'] ?? 0;
    final upiDirect = widget.data['upi_collected_direct'] ?? 0;
    final totalDirectCollected = cashDirect + upiDirect;

// Orders
    final cashOrders = widget.data['cash_collected_orders'] ?? 0;
    final upiOrders = widget.data['upi_collected_orders'] ?? 0;

// Totals
    final totalCash = cashCredit + cashDirect;
    final totalUpi = upiCredit + upiDirect;

    return Card(
      elevation: 8,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          // ---------- HEADER ----------
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryDarkColor, Colors.black87],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (notifier.groupBy == 'branch' ||
                    notifier.groupBy == 'employee' ||
                    notifier.groupBy == 'customer')
                  Chip(
                    backgroundColor: Colors.white.withOpacity(0.2),
                    label: Text(
                      "Invoices: ${widget.data['total_invoices'] ?? 0}",
                      style: const TextStyle(
                          color: Colors.black, fontWeight: FontWeight.w600),
                    ),
                  )
              ],
            ),
          ),

          // ---------- BODY ----------
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // GRID of Metrics
                GridView.count(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  crossAxisCount: isTablet ? 3 : 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: isTablet ? 3 : 2.4,
                  children: [
                    if (notifier.groupBy == 'branch' ||
                        notifier.groupBy == 'employee' ||
                        notifier.groupBy == 'invoice') ...[
                      _metricTile(
                          Icons.shopping_cart, 'total_sales'.tr, totalSales),
                      if (totalTax > 0)
                        _metricTile(
                            Icons.receipt_long, 'total_tax'.tr, totalTax),
                      _metricTile(
                          Icons.discount, 'discount_amount'.tr, discount),
                      _metricTile(
                          Icons.attach_money, 'gross_sale'.tr, grossSale),
                      _metricTile(
                          Icons.inventory, 'cogs'.tr, widget.data['cogs']),
                      if (!widget.isManager)
                        _metricTile(
                            Icons.trending_up, 'gross_profit'.tr, grossProfit,
                            isPositive: true),
                      // if (refund > 0) _metricTile(Icons.refresh, "Refund Amount", refund),
                      // _metricTile(Icons.attach_money, "Net Sale", netSale),
                      // _metricTile(Icons.trending_up, "Net Profit", netProfit, isPositive: true),

                      _metricTile(
                          Icons.credit_card, 'credit_given'.tr, creditGiven),
                      //    _metricTile(Icons.shopping_cart, 'total_sales'.tr,
                      //     widget.data['total_sales']),
                      // _metricTile(Icons.attach_money, 'gross_sale'.tr,
                      //     widget.data['gross_sale']),
                      // _metricTile(Icons.inventory, 'cogs'.tr, widget.data['cogs']),
                      // _metricTile(Icons.trending_up, 'gross_profit'.tr,
                      //     widget.data['gross_profit'],
                      //     isPositive: true),
                      // if (notifier.groupBy == 'branch' ||
                      //     notifier.groupBy == 'employee'
                      //     ) ...[
                      //   _metricTile(Icons.discount, "Discount",
                      //       widget.data['total_discount']),
                      //   _metricTile(Icons.receipt_long, "Tax",
                      //       widget.data['total_tax']),
                      //   _metricTile(Icons.credit_card, 'credit_given'.tr,
                      //       widget.data['credit_given']),
                      //
                      // ]]
                    ] else ...[
                      _metricTile(Icons.attach_money, 'total_sale'.tr,
                          widget.data['gross_sale']),
                      if (!widget.isManager)
                        _metricTile(Icons.trending_up, 'profit'.tr,
                            widget.data['gross_profit']),
                    ]
                  ].whereType<Widget>().toList(),
                ),

                // ---------- TOTAL COLLECTED ----------
                if (notifier.groupBy == 'branch' ||
                    notifier.groupBy == 'employee' ||
                    notifier.groupBy == 'invoice') ...[
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(16),
                      // border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
"Total Collected".tr + ": ₹${totalCollected.toStringAsFixed(2)}",
                            style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.green)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
"Cash".tr + ": ₹${totalCashCollected.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87)),
                            ),
                            Expanded(
                              child: Text(
"UPI".tr + ": ₹${totalUpiCollected.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87)),
                            ),
                            if (totalRefund != 0)
                              Expanded(
                                  child: Text(
"Refund".tr + ": ₹${totalRefund.toStringAsFixed(2)}",
                                      style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black87))),
                          ],
                        )
                      ],
                    ),
                  ),
                ],

                // ---------- BREAKDOWN ----------
                if (notifier.groupBy == 'branch' ||
                    notifier.groupBy == 'employee' ||
                    notifier.groupBy == 'invoice') ...[
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => setState(() => isExpanded = !isExpanded),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('collection_breakdown'.tr,
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        Icon(isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down),
                      ],
                    ),
                  ),
                  AnimatedCrossFade(
                    firstChild: const SizedBox.shrink(),
                    secondChild: Column(
                      children: [
                        // const SizedBox(height: 12),
                        // SizedBox(
                        //   height: 180,
                        //   child: SfCircularChart(
                        //     margin: EdgeInsets.zero,
                        //     legend: Legend(
                        //       isVisible: true,
                        //       position: LegendPosition.right,
                        //       overflowMode: LegendItemOverflowMode.wrap,
                        //       textStyle: const TextStyle(fontSize: 12),
                        //     ),
                        //     series: <CircularSeries>[
                        //       DoughnutSeries<_ChartData, String>(
                        //         dataSource: [
                        //           _ChartData("Cash",
                        //               totalCashCollected.toDouble()),
                        //           _ChartData(
                        //               "UPI", totalUpiCollected.toDouble()),
                        //           _ChartData(
                        //               "Refund", totalRefund.toDouble()),
                        //         ],
                        //         xValueMapper: (_ChartData d, _) => d.category,
                        //         yValueMapper: (_ChartData d, _) => d.value,
                        //         radius: '90%',
                        //         innerRadius: '65%',
                        //         dataLabelSettings: const DataLabelSettings(
                        //           isVisible: true,
                        //           labelPosition: ChartDataLabelPosition.outside,
                        //           useSeriesColor: true,
                        //         ),
                        //       )
                        //     ],
                        //   ),
                        // ),
                        // const Divider(height: 16),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.blueGrey.shade50,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // const Text('collection_breakdown'.tr,
                              //     style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              // const SizedBox(height: 10),

                              // Credit
                         _paymentRow("Cash Collected (Credit)".tr, cashCredit, icon: Icons.money),
_paymentRow("UPI Collected (Credit)".tr, upiCredit, icon: Icons.payment),
_paymentRow("Total Credit Collected".tr, totalCreditCollected, icon: Icons.summarize),


                              const Divider(),

                              // Direct
                          _paymentRow("Cash Collected (Direct)".tr, cashDirect, icon: Icons.money),
_paymentRow("UPI Collected (Direct)".tr, upiDirect, icon: Icons.payment),
_paymentRow("Total Direct Collected".tr, totalDirectCollected, icon: Icons.summarize),


                              const Divider(),

                              // Totals
                          _paymentRow("Total Cash".tr, totalCash, icon: Icons.money),
_paymentRow("Total UPI".tr, totalUpi, icon: Icons.payment),

                              if (cashOrders > 0 || upiOrders > 0)
                                const Divider(),

                              // Orders (only if applicable)
                         if (cashOrders > 0)
  _paymentRow("Cash Collected (Orders)".tr, cashOrders, icon: Icons.money),
if (upiOrders > 0)
  _paymentRow("UPI Collected (Orders)".tr, upiOrders, icon: Icons.payment),
                            ],
                          ),
                        ),

                        // _paymentRow("Cash (Direct)",
                        //     widget.data['cash_collected_direct'],
                        //     icon: Icons.money),
                        // _paymentRow("UPI (Direct)",
                        //     widget.data['upi_collected_direct'],
                        //     icon: Icons.payment),
                        // _paymentRow("Cash (Credit)",
                        //     widget.data['cash_collected_credit'],
                        //     icon: Icons.money),
                        // _paymentRow("UPI (Credit)",
                        //     widget.data['upi_collected_credit'],
                        //     icon: Icons.payment),
                        // _paymentRow("Cash (Orders)",
                        //     widget.data['cash_collected_orders'],
                        //     icon: Icons.money),
                        // _paymentRow("UPI (Orders)",
                        //     widget.data['upi_collected_orders'],
                        //     icon: Icons.payment),
                        // _paymentRow("Cash (Refund)",
                        //     widget.data['cash_refund'],
                        //     icon: Icons.payment),
                        // _paymentRow("UPI (Refund)",
                        //     widget.data['upi_refund'],
                        //     icon: Icons.payment),
                      ],
                    ),
                    crossFadeState: isExpanded
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 300),
                  ),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _metricTile(IconData icon, String title, dynamic value,
      {String suffix = "", bool isPositive = false}) {
    final numVal =
        (value is num) ? value : double.tryParse(value?.toString() ?? "0") ?? 0;
    if (numVal <= 0) return null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 5,
              offset: const Offset(1, 2))
        ],
      ),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Icon(icon,
              color:
                  isPositive ? Colors.green.shade600 : Colors.indigo.shade700,
              size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                Text(
                  "${numVal.toStringAsFixed(2)}$suffix",
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isPositive ? Colors.green : Colors.black87),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _paymentRow(String title, dynamic value, {IconData? icon}) {
    final numVal =
        (value is num) ? value : double.tryParse(value?.toString() ?? "0") ?? 0;
    // if (numVal <= 0) return Container();

    return ListTile(
      dense: true,
      leading:
          icon != null ? Icon(icon, size: 20, color: Colors.blueGrey) : null,
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: Text("₹${numVal.toStringAsFixed(2)}",
          style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;

  const _SummaryCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [AppColors.primaryDarkColor, AppColors.primarylight]),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: const Offset(2, 3),
          )
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class FancySyncfusionPieChart extends StatelessWidget {
  final List<Map<String, dynamic>> chartData;

  const FancySyncfusionPieChart({super.key, required this.chartData});

  @override
  Widget build(BuildContext context) {
    // final double rowHeight=64;

    double total =
        chartData.fold(0, (sum, item) => sum + (item['total_sales'] ?? 0));

    // sort descending so biggest is top
    final sorted = List<Map<String, dynamic>>.from(chartData)
      ..sort(
          (a, b) => (b['total_sales'] ?? 0).compareTo(a['total_sales'] ?? 0));

    // height: number of rows * rowHeight, clamp to reasonable min/max
    // final chartHeight = (sorted.length * rowHeight).clamp(160.0, 1200.0);
    return Column(
      children: [
        SfCircularChart(
          title: ChartTitle(
text: 'Sales Distribution'.tr,
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          legend: Legend(
            isVisible: true,
            position: LegendPosition.bottom,
            overflowMode: LegendItemOverflowMode.wrap,
            textStyle: const TextStyle(fontSize: 12),
          ),
          tooltipBehavior:
              TooltipBehavior(enable: true, format: 'point.x: ₹point.y'),
          series: <PieSeries<Map<String, dynamic>, String>>[
            PieSeries<Map<String, dynamic>, String>(
              dataSource: sorted,
              xValueMapper: (data, _) => data['label'],
              yValueMapper: (data, _) => data['total_sales'],
              explode: true,
              explodeIndex: 0,
              dataLabelMapper: (data, _) {
                double percent = ((data['total_sales'] ?? 0) / total * 100);
                return "${percent.toStringAsFixed(1)}% (₹${data['total_sales']})";
              },
              dataLabelSettings: DataLabelSettings(
                isVisible: true,
                labelPosition: ChartDataLabelPosition.outside,
                connectorLineSettings: const ConnectorLineSettings(
                  type: ConnectorType.curve,
                  length: '15%',
                  width: 1,
                ),
                textStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
                useSeriesColor: true, // Use the slice color for label text
              ),
            ),
          ],
        )

        //
      ],
    );
  }
}

class ExpandableLegend extends StatefulWidget {
  final List<Map<String, dynamic>> chartData;
  const ExpandableLegend({super.key, required this.chartData});

  @override
  State<ExpandableLegend> createState() => _ExpandableLegendState();
}

class _ExpandableLegendState extends State<ExpandableLegend> {
  bool isExpanded = false;
  final int maxVisible = 4; // show first 4 by default

  @override
  Widget build(BuildContext context) {
    final displayData = isExpanded
        ? widget.chartData
        : widget.chartData.take(maxVisible).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: List.generate(displayData.length, (index) {
            final data = displayData[index];
            String inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹')
                .format(data['total_sales']);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors
                        .primaries[index % Colors.primaries.length].shade400,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "${data['label']} ($inr)",
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            );
          }),
        ),
        if (widget.chartData.length > maxVisible)
          TextButton.icon(
            icon: Icon(isExpanded
                ? Icons.keyboard_arrow_up
                : Icons.keyboard_arrow_down),
            label: Text(isExpanded ? "Show Less".tr : "Show More".tr),
            onPressed: () {
              setState(() {
                isExpanded = !isExpanded;
              });
            },
          ),
      ],
    );
  }
}

class SalesAnalyticsReportScreen extends StatefulWidget {
  @override
  State<SalesAnalyticsReportScreen> createState() =>
      _SalesAnalyticsReportScreenState();
}

class _SalesAnalyticsReportScreenState
    extends State<SalesAnalyticsReportScreen> {
  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  loadInitialData() async {
    final salesReport2Notifier =
        Provider.of<SalesAnalyticsNotifier>(context, listen: false);
    await salesReport2Notifier.fetchReport();
  }

  String _formatLabel(String isoDate) {
    try {
      // return isoDate;
      final date = DateTime.parse(isoDate);
      return DateFormat('dd MMM').format(date);
    } catch (_) {
      return isoDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<SalesAnalyticsNotifier>();
    String? _lastLabel; // To store last shown label

    return PublicScaffold(
      title: "Sales Analytics".tr,
      body: Column(
        children: [
          Material(
            elevation: 4,
            shadowColor: Colors.black26,
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  CustomDropdownFilter(
                    labelText: "Group By".tr,
                    value: '${notifier.groupBy}',
                    items: [
// Change to:
{'id': 'hourly', 'name': 'Hourly'.tr},
{'id': 'daily', 'name': 'Daily'.tr},
{'id': 'weekly', 'name': 'Weekly'.tr},
{'id': 'monthly', 'name': 'Monthly'.tr},
{'id': 'yearly', 'name': 'Yearly'.tr},                    ],
                    enableSearch: false,
                    enableImages: false,
                    onChanged: (id) {
                      notifier.groupBy = id ?? 'daily';
                    },
                  ),
                  const SizedBox(width: 8),
                  ReusableFilterWidget(
                    type: ReportFilterType.branch,
                    showBranch: true,
                    showEmployee: true,
                    showCustomer: true,
                    showSingleDate: false,
                    showDateRange: true,
                    showItem: true,
                    showCategory: true,
                    selectedBranchId: notifier.branchIds,
                    selectedEmployeeId: notifier.employeeIds,
                    selectedCustomerId: notifier.customerIds,
                    selectedCategoryId: notifier.categoryIds,
                    selectedItemId: notifier.itemIds,
                    selectedDate: notifier.singleDate,
                    selectedDateRange: notifier.dateRange,
                    branchList: [],
                    employeeList: [],
                    customerList: [],
                    // resultList: notifier.salesList,
                    onBranchChanged: (v) => notifier.branchIds = v,
                    onEmployeeChanged: (v) => notifier.employeeIds = v,
                    onCustomerChanged: (v) => notifier.customerIds = v,
                    onDateChanged: (d) => notifier.singleDate = d,
                    onItemChanged: (v) => notifier.itemIds = v,
                    onCategoryChanged: (v) => notifier.categoryIds = v,
                    onDateRangeChanged: (v) => notifier.dateRange = v!,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 10),
          Expanded(
            child: notifier.isLoading
                ? Center(child: CircularProgressIndicator())
                : notifier.chartData.isEmpty
                    ? Center(child: Text("No data found".tr))
                    : Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: notifier.chartData.length *
                                60, // Each point ~60px
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, num value, Color color) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        // border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value.toStringAsFixed(2),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
