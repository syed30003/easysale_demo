
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:pos/config/language_provider.dart';

import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mobile_scanner/mobile_scanner.dart' as scanner;
import 'package:barcode_widget/barcode_widget.dart' as barcode_generator;
import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:mobile_scanner/mobile_scanner.dart' as ms;
import 'package:pos/screens/ThermalPrinterconfigurationScreen.dart';
import 'package:pos/screens/resultPage.dart';
import 'package:pos/widgets/scannerWidget.dart';
import 'package:share_plus/share_plus.dart';
// import 'package:printing/printing.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:barcode_widget/barcode_widget.dart' as bw;
// import 'package:printing/printing.dart';
// import 'package:pdf/widgets.dart' as pw; // ✅ Import PDF package
import 'package:flutter/foundation.dart';
// import 'package:pdf/pdf.dart'; // ✅ Needed for PDF generation
import 'package:path_provider/path_provider.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
// Import your scanner dialog
// Import your scanner dialog file

import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/CategoryScreen.dart';
import 'package:pos/screens/branchesScreen.dart';
import 'package:pos/screens/taxSettingScreen.dart';
import 'package:pos/widgets/CommonWidget.dart';
import '../Providers/HomeProvider.dart';
import '../Providers/excel_download.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/apiConfig.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import 'package:provider/provider.dart';
import '../main.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:image_picker/image_picker.dart';
// import 'package:file_saver/file_saver.dart';

import 'inventoryScreen.dart'; // For picking images

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';

import 'dart:ui' as ui;
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:image/image.dart' as img;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:hive/hive.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class ItemUploadResult {
  final bool success;
  final String message;

  ItemUploadResult({required this.success, required this.message});
}

class ItemNotifier extends ValueNotifier<List<Map<String, dynamic>>> {
  ItemNotifier() : super([]); // Initialize with an empty list
  final ApiService _apiService = ApiService();

  final ValueNotifier<List<Map<String, dynamic>>> _items = ValueNotifier([]);
  List<Map<String, dynamic>> get items => _items.value;

  final ValueNotifier<List<Map<String, dynamic>>> itemWithBranches = ValueNotifier([]);
  final ValueNotifier<List<Map<String, dynamic>>> stockUnitList = ValueNotifier([]);
  final ValueNotifier<List<Map<String, dynamic>>> salesSubCategories = ValueNotifier([]); // ✅ ADDED SUBCATEGORIES LIST  //add this
  final ValueNotifier<List<Map<String, dynamic>>> subCategories = ValueNotifier([]); // ✅ ADDED SUBCATEGORIES LIST  //add this

  Future<void> loadSubCategories(int? categoryId) async {
    try {
      if (categoryId == null) {
        subCategories.value = [];
        return;
      }

      final response = await _apiService.get(
        endpoint: ApiBath.getCategories,
        queryParameters: {
          "category_type": "sub",
          "parent_id": categoryId,
          "main_category_id":categoryId// Filter by parent category  // add this
        },
      );


      if (response['success'] == true && response['data'] != null) {
        subCategories.value = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        if(kDebugMode){
          print('subCategories.value: ${subCategories.value}');
        }
      } else {
        subCategories.value = [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error loading subcategories: $e');
      }
      subCategories.value = [];
    }
  }

  Future<void> loadSubcategoriesForSales(int? categoryId) async {
    try {
      if (categoryId == null) {
        salesSubCategories.value = [];
        return;
      }
      final LoginData = await SessionStorageService.getUserInfo();

      final response = await _apiService.get(
        endpoint: ApiBath.getCategories,
        queryParameters: {
          "category_type": "sub",
          "branchId": LoginData?.branchId,
          "main_category_id":categoryId// Filter by parent category  // add this
        },
      );


      if (response['success'] == true && response['data'] != null) {
        salesSubCategories.value = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } else {
        salesSubCategories.value = [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error loading subcategories: $e');
      }
      salesSubCategories.value = [];
    }
    finally {
      // ValueNotifier notifies automatically
    }
  }

  Future<void> loadItems(int? categoryId) async {
    try {
      final response = await _apiService.get(
          endpoint: '${ApiBath.getItems}',
          queryParameters: {'category_id': categoryId});
      _items.value = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading items: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }

  Future<void> loadStockUnitList() async {
    try {
      final response = await _apiService.get(
        endpoint: '${ApiBath.getStockUnits}',
      );
      stockUnitList.value = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading items: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }

  Future<void> loadItemsWithBranches(int? itemId) async {
    try {
      final response = await _apiService.get(
          endpoint: '${ApiBath.getBranchesWithItem}',
          queryParameters: {"item_id": itemId});
      itemWithBranches.value = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading items: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }

  Future<ItemUploadResult> addMultipleItem(Map<String, dynamic> itemData,
      {BuildContext? context}) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.createMultipleItem,
        data: itemData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Item uploaded successfully'.tr,
          type: ToastType.success,
        );

        await loadItems(null);
        InventoryNotifier notifier = Provider.of<InventoryNotifier>(
            navigatorKey.currentContext!,
            listen: false);
        HomeNotifier homeNotifier = Provider.of<HomeNotifier>(
            navigatorKey.currentContext!,
            listen: false);

        await notifier.loadInventory(navigatorKey.currentContext!);
        await homeNotifier.fetchSalesItems(null);

        return ItemUploadResult(
            success: true, message: 'item_uploaded'.tr);
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
        return ItemUploadResult(
            success: false, message: response['message'] ?? 'Upload failed');
      }
    } catch (e, stackTrace) {
      // ToastificationService.showToast(
      //   description: 'Error adding item: ${e.toString()}',
      //   type: ToastType.danger,
      // );

      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      return ItemUploadResult(
          success: false, message: "Error uploading item: ${e.toString()}");
    }
  }

  // Future<bool> addMultipleItem(Map<String, dynamic> itemData, {BuildContext? context}) async {
  //   try {
  //     final response = await _apiService.post(
  //       endpoint: ApiBath.createMultipleItem,
  //       data: itemData,
  //       isFormData: false,
  //     );
  //
  //     if (response['success'] == true) {
  //       ToastificationService.showToast(
  //         description: 'Item uploaded successfully',
  //         type: ToastType.success,
  //       );
  //
  //       await loadItems(null);
  //       InventoryNotifier notifier = Provider.of<InventoryNotifier>(navigatorKey.currentContext!, listen: false);
  //       HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
  //
  //       await notifier.loadInventory(navigatorKey.currentContext!);
  //       await homeNotifier.loadInventoryListBasedOnCategory(null);
  //
  //       return true;
  //     } else {
  //       ToastificationService.showToast(
  //         description: '${response['message']}',
  //         type: ToastType.warning,
  //       );
  //       return false;
  //     }
  //   } catch (e, stackTrace) {
  //     ToastificationService.showToast(
  //       description: 'Error adding item: ${e.toString()}',
  //       type: ToastType.danger,
  //     );
  //     print('Error: $e');
  //     print('StackTrace: $stackTrace');
  //     return false;
  //   }
  // }

  // Add a new item
  Future<bool> addItem(Map<String, dynamic> itemData,
      {BuildContext? context}) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.createItem,
        data: itemData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Item added successfully'.tr,
          type: ToastType.success,
        );

        await loadItems(null);
        InventoryNotifier notifier = Provider.of<InventoryNotifier>(
            navigatorKey.currentContext!,
            listen: false);
        HomeNotifier homeNotifier = Provider.of<HomeNotifier>(
            navigatorKey.currentContext!,
            listen: false);

        await notifier.loadInventory(navigatorKey.currentContext!);
        await homeNotifier.fetchSalesItems(null);

        return true;
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
        return false;
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error adding item: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      return false;
    }
  }

  // Future<void> addItem(Map<String, dynamic> itemData, {BuildContext? context}) async {
  //   try {
  //     final response = await _apiService.post(
  //       endpoint: ApiBath.createItem,
  //       data: itemData,
  //       isFormData: false,
  //     );
  //
  //     if (response['success'] == true) {
  //       ToastificationService.showToast(
  //         description: 'Item added successfully',
  //         type: ToastType.success,
  //       );
  //      await loadItems(null);
  //       InventoryNotifier notifier = Provider.of<InventoryNotifier>(navigatorKey.currentContext!,listen: false);
  //
  //       HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!,listen: false);
  //
  //       await notifier.loadInventory(navigatorKey.currentContext!);
  //       await homeNotifier.loadInventoryListBasedOnCategory(null);
  //     } else {
  //       ToastificationService.showToast(
  //         description: '${response['message']}',
  //         type: ToastType.warning,
  //       );
  //     }
  //   } catch (e, stackTrace) {
  //     ToastificationService.showToast(
  //       description: 'Error adding item: ${e.toString()}',
  //       type: ToastType.danger,
  //     );
  //     print('Error: $e');
  //     print('StackTrace: $stackTrace');
  //   }
  // }
  Future<void> deleteItem(int item_id, int? category_id) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();

      final response = await _apiService.post(
        endpoint: '${ApiBath.deleteItem}',
        data: {"item_id": item_id},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Item deleted successfully'.tr,
          type: ToastType.success,
        );

        await loadItems(null);
        InventoryNotifier notifier = Provider.of<InventoryNotifier>(
            navigatorKey.currentContext!,
            listen: false);

        HomeNotifier homeNotifier = Provider.of<HomeNotifier>(
            navigatorKey.currentContext!,
            listen: false);

        await notifier.loadInventory(navigatorKey.currentContext!);
        await homeNotifier.fetchSalesItems(null);
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error deleting item: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }

  Future<Map<String, dynamic>?> transferStock(
      {required Map<String, dynamic> data}) async {
    try {
      final response = await _apiService.post(
        endpoint:
            '${ApiBath.stockTransfer}', // Update with the correct API endpoint
        data: data,
        // {
        //   "itemId": itemId,
        //   "sourceBranchId": sourceBranchId,
        //   "destinationBranchId": destinationBranchId,
        //   "quantity": quantity,
        //   "reason": reason,
        //   "userId": userId,
        // },
        isFormData: false, // Change this if you are using form data
      );
      if (kDebugMode) {
        print(response);
      }
      if (response != null && response['success'] == true) {
        // ToastificationService.showToast(
        //   description: 'Stock transferred successfully',
        //   type: ToastType.success,
        // );
        await loadItems(null);
        InventoryNotifier notifier = Provider.of<InventoryNotifier>(
            navigatorKey.currentContext!,
            listen: false);

        HomeNotifier homeNotifier = Provider.of<HomeNotifier>(
            navigatorKey.currentContext!,
            listen: false);

        await notifier.loadInventory(navigatorKey.currentContext!);
        await homeNotifier.fetchSalesItems(null);
        // Additional logic to refresh data, if needed
        // await loadStockDetails(); // Replace with relevant function to refresh stock data
      } else {
        // ToastificationService.showToast(
        //   description: '${response['message']}',
        //   type: ToastType.warning,
        // );
      }
      return response;
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error transferring stock: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
    return null;
  }
}


class ItemFormScreen extends StatefulWidget {
  final Map<String, dynamic> item;

  // final int categoryId;

  const ItemFormScreen({
    Key? key,
    required this.item,
    // required this.categoryId,
  }) : super(key: key);

  @override
  _ItemFormScreenState createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final quantityController = TextEditingController();
  final mrpController = TextEditingController();
  final costPriceController = TextEditingController();
  final sellingPriceController = TextEditingController();
  final barcodeController = TextEditingController();
  final expiryDateController = TextEditingController();
  final hsnCodeController = TextEditingController();
  final skuController = TextEditingController();
  DateTime? selectedExpiryDate;
  String selectedCategory = '';

  bool showMoreOptions = false; // ✅ Declare state variable

  // ✅ Store selected expiry date

  String? selectedUnit = "";
  String selectedSubCategory = ''; // ✅ ADDED SUBCATEGORY   //add this line
  String? selectedSoldBy;
  String? selectedTrackStock = 'Y';
  String isEditablePriceWhenSale = "N"; // Default to 'Y' for tracking stock
  String? selectedAvailableAllBranch = 'N';
  String? itemStatus =
      'Active'; // Default to 'Y' for availability in all branches
  File? _selectedImage;
  bool isLoading = false;
  List<Map<String, dynamic>> branchData = [];
  String selectedStockUnit = "";
  String isEnableTax = "N";
  String selectedTaxType = "";
  String? barcodeValue;
  String scannedType = "";
  int min_stock_threshold = 7;
  String? getFormattedExpiryDate() {
    return selectedExpiryDate != null
        ? DateFormat('yyyy-MM-dd').format(selectedExpiryDate!)
        : null;
  }

  final GlobalKey _barcodeKey = GlobalKey(); // Key to capture barcode image

  // String? generatedBarcode;
  bool _isExpanded = false;
  bool isBarcodeEnabled = false;
  Uint8List? barcodeImage; // ✅ Declare barcode image variable
  List<Map<String, String>> stockThresholdItems = [
    {"id": "3", "name": "3"},
    {"id": "5", "name": "5"},
    {"id": "7", "name": "7"},
    {"id": "10", "name": "10"},
  ];

  List<Map<String, dynamic>> tax_type_list = [
    {"id": "Without Tax", "name": 'tax_exclusive'.tr},
    {"id": "Includes Tax", "name": 'tax_inclusive'.tr},
    // {"id": "Zero Rated Tax", "name":"Zero Rated Tax"},
    // {"id": "Exempt Tax", "name":"Exempt Tax"},
  ];
  List<String> selectedTax = []; // Pre-select options by ID
  @override
  void initState() {
    super.initState();

    if (widget.item.isNotEmpty) {
      if (kDebugMode) {
        print(
            " Initial minStockThreshold: $min_stock_threshold"); // Debugging print
        print(widget.item['taxes']);
      }
      min_stock_threshold = widget.item['min_stock_threshold'] ?? 5;
      nameController.text = widget.item['item_name'] ?? '';
      quantityController.text = widget.item['quantity'].toString();
      mrpController.text = widget.item['mrp']?.toString() ?? '';
      skuController.text = widget.item['sku']?.toString() ?? '';
      costPriceController.text = widget.item['cost_price']?.toString() ?? '';
      hsnCodeController.text = widget.item['hsn_code'] ?? '';
      sellingPriceController.text =
          widget.item['selling_price']?.toString() ?? '';
      selectedUnit = widget.item['unit'];
      selectedSoldBy = widget.item['sold_by'];
      selectedTrackStock = widget.item['is_track_stock'];
      itemStatus = widget.item['item_status'];
      // selectedAvailableAllBranch = widget.item['is_available_all_branch'];
      selectedAvailableAllBranch = 'Y';
      selectedCategory = widget.item['category_id'].toString();
      selectedSubCategory = widget.item['subcategory_id']?.toString() ?? ''; // Assign subcategory value
      isEditablePriceWhenSale = widget.item['isEditablePriceWhenSale'] != null
          ? widget.item['isEditablePriceWhenSale']
          : "N";
      selectedStockUnit = widget.item['stockunit_id'] != null
          ? widget.item['stockunit_id'].toString()
          : "";
      isEnableTax = widget.item['taxes'] != null
          ? widget.item['taxes'].length > 0
              ? "Y"
              : "N"
          : "N";
      barcodeController.text =
          widget.item['barcode'] ?? ''; // Prefill barcode if exists
      selectedTaxType =
          widget.item['tax_type'] != null ? widget.item['tax_type'] : "";
      selectedTax =
          widget.item['taxes'] != null && widget.item['taxes'].isNotEmpty
              ? widget.item['taxes']
                  .map<String>((tax) => tax['setting_id'].toString() ?? '')
                  .toList()
              : [];

      if (widget.item.isNotEmpty &&
          widget.item['expiry_date'] != null &&
          widget.item['expiry_date'].toString().isNotEmpty) {
        selectedExpiryDate = DateTime.tryParse(widget.item['expiry_date']);

        expiryDateController.text = selectedExpiryDate != null
            ? "${selectedExpiryDate!.year}-${selectedExpiryDate!.month.toString().padLeft(2, '0')}-${selectedExpiryDate!.day.toString().padLeft(2, '0')}"
            : '';
      } else {
        // ✅ Ensures expiry date remains optional
        selectedExpiryDate = null;
        expiryDateController
            .clear(); // Clears the field instead of setting an empty string
      }

      // ✅ Removed unnecessary closing brace here
    }
    loadInit();

    // After loadInit and after selectedCategory is set, load subcategories for edit mode
     if (selectedCategory.isNotEmpty) {

      _loadSubCategoriesForSelectedCategory();
    }
    // Delay stock check to prevent popups on all screens
  }



 
  // ✅ ADDED: Load subcategories when category changes
  void _loadSubCategoriesForSelectedCategory() async {
    String? initialSubcategoryId = selectedSubCategory.isNotEmpty ? selectedSubCategory : null;
    if (selectedCategory.isNotEmpty) {
      final itemNotifier = Provider.of<ItemNotifier>(context, listen: false);
      await itemNotifier.loadSubCategories(int.tryParse(selectedCategory));

      if(kDebugMode){
        print('itemNotifier.subCategories.value: ${itemNotifier.subCategories.value}');
      }
           if (!mounted) return; // ← ADD
      // After loading, check if the initial subcategory ID is still valid in the new list
      if (initialSubcategoryId != null) {
        bool isSubCategoryValid = itemNotifier.subCategories.value
            .any((sub) => sub['category_id'].toString() == initialSubcategoryId);
        if (!isSubCategoryValid) {
          setState(() => selectedSubCategory = ''); // Reset if not valid
        }
      }
    } else {
      // If no category selected, clear subcategories
      final itemNotifier = Provider.of<ItemNotifier>(context, listen: false);
      itemNotifier.subCategories.value = [];
    }
    // This ensures that either the initial subcategory is retained (if valid)
    // or it's reset if the main category changes.
  }
//end this

  Map<int, bool> selectedBranches = {};


   void dispose() {
    // Fixed controllers — 9 எல்லாம்
    nameController.dispose();
    quantityController.dispose();
    mrpController.dispose();
    costPriceController.dispose();
    sellingPriceController.dispose();
    barcodeController.dispose();
    expiryDateController.dispose();
    hsnCodeController.dispose();
    skuController.dispose();
 
    // Dynamic Map controllers — branch price & quantity
    for (final controller in priceControllers.values) {
      controller.dispose();
    }
    for (final controller in quantityControllers.values) {
      controller.dispose();
    }
 
    super.dispose();
  }
 
 

   Future<void> loadInit() async {
    final BranchNotifier notifier =
        Provider.of<BranchNotifier>(context, listen: false);
    final ItemNotifier itemNotifier =
        Provider.of<ItemNotifier>(context, listen: false);
    final CategoryNotifier categoryNotifier =
        Provider.of<CategoryNotifier>(context, listen: false);
    final TaxNotifier taxNotifier =
        Provider.of<TaxNotifier>(context, listen: false);
 
    setState(() {
      isLoading = true;
    });
 
    await notifier.loadBranches();
    if (!mounted) return; // ← ADD
 
    await categoryNotifier.loadCategories();
    if (!mounted) return; // ← ADD
 
    await itemNotifier.loadStockUnitList();
    if (!mounted) return; // ← ADD
 
    await taxNotifier.loadTaxMaster();
    if (!mounted) return; // ← ADD
 
    await itemNotifier.loadItemsWithBranches(widget.item['item_id']);
    if (!mounted) return; // ← ADD
 
    branchData = widget.item.isNotEmpty
        ? itemNotifier.itemWithBranches.value.map((data) {
            bool isSelected = data['availability_status'] == "Available";
            selectedBranches[data['branch_id']] = isSelected;
            return {
              "branch_id": data['branch_id'],
              "branch_name": data['branch_name'],
              "branch_price":
                  data['branch_price'] ?? sellingPriceController.text ?? '0',
              "stock_quantity": data['stock_quantity'] ?? 0,
              "availability_status": data['availability_status'],
              "isSelected": isSelected,
            };
          }).toList()
        : notifier.branches.map((data) {
            bool isSelected = selectedAvailableAllBranch == 'Y';
            selectedBranches[data['branch_id']] = isSelected;
            return {
              "branch_id": data['branch_id'],
              "branch_name": data['branch_name'],
              "branch_price": sellingPriceController.text.isEmpty
                  ? '0'
                  : sellingPriceController.text,
              "stock_quantity": 0,
              "availability_status": isSelected ? "Available" : "Unavailable",
              "isSelected": isSelected,
            };
          }).toList();
 
    // Initialize price and quantity controllers
    for (var branch in branchData) {
      priceControllers[branch['branch_id']] = TextEditingController(
        text: branch['branch_price'].toString(),
      );
      quantityControllers[branch['branch_id']] = TextEditingController(
        text: branch['stock_quantity'].toString(),
      );
    }
 
    if (!mounted) return; // ← ADD (final check before setState)
    setState(() {
      isLoading = false;
    });
    updateAllAvailableCheckbox();
  }
 

  // branchData = [
  //   {"branch_id": 1, "branch_name": "Branch 1", "branch_price": 180, "stock_quantity": 50},
  //   {"branch_id": 2, "branch_name": "Branch 2", "branch_price": 200, "stock_quantity": 60},
  //   {"branch_id": 3, "branch_name": "Branch 3", "branch_price": 190, "stock_quantity": 40},
  // ];
  Map<int, TextEditingController> priceControllers = {};
  Map<int, TextEditingController> quantityControllers = {};
  List<Map<String, dynamic>> getSelectedBranches() {
    return branchData
        .where((branch) => selectedBranches[branch['branch_id']] == true)
        .map((branch) => {
              "branch_id": branch['branch_id'],
              "branch_price": branch['branch_price'],
              "stock_quantity": branch['stock_quantity'],
              'branch_name': branch['branch_name']
            })
        .toList();
  }

  void checkStockThreshold(int branchId) {
    int stockQty =
        int.tryParse(quantityControllers[branchId]?.text ?? '0') ?? 0;

    if (kDebugMode) {
      print(
          "🔍 Checking stock: Branch $branchId, Stock = $stockQty, Threshold = $min_stock_threshold");
    }
    if (stockQty <= min_stock_threshold) {
      showStockAlert(branchId, stockQty);
    }
  }

  void saveItem() {
    Map<String, dynamic> itemData = {
      "item_name": nameController.text,
      "quantity": int.tryParse(quantityController.text) ?? 0,
      "min_stock_threshold": min_stock_threshold,
      "expiry_Date": selectedExpiryDate, // ✅ Save updated value
    };

    if (kDebugMode) {
      print(
          " Loaded min_stock_threshold from API: ${widget.item['min_stock_threshold']}");
      print("Current min_stock_threshold in UI: $min_stock_threshold");
    }
  }

  void showStockAlert(int branchId, int stockQty) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("⚠️ Low Stock Alert".tr),
        content: Text(
          "Stock for Branch ID: $branchId is low!\n\nCurrent Stock: $stockQty\nThreshold: $min_stock_threshold",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('ok'.tr),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> itemData = [];
  Future<void> pickAndReadExcel() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );

    if (result != null && result.files.isNotEmpty) {
      final fileBytes = result.files.first.bytes;
      final excel = Excel.decodeBytes(fileBytes!);

      final sheet = excel.tables[excel.tables.keys.first];
      final rows = sheet?.rows;

      if (rows != null && rows.length > 1) {
        final headers =
            rows[0].map((cell) => cell?.value.toString().trim()).toList();

        for (int i = 1; i < rows.length; i++) {
          final row = rows[i];
          Map<String, dynamic> rowData = {};
          for (int j = 0; j < headers.length; j++) {
            final key = headers[j];
            final value = row[j]?.value;
            rowData[key ?? ''] = value;
          }
          itemData.add(rowData);
        }

        if (kDebugMode) {
          print("Parsed Excel: ${jsonEncode(itemData)}");
        }
        setState(() {});
      }
    }
  }
  // Future<void> downloadExcelTemplate() async {
  //   // Step 1: Ask for permissions
  //   if (await _requestStoragePermission()) {
  //     final url = 'https://your-api.com/item/sample-template'; // Your actual API
  //
  //     try {
  //       final response = await http.get(Uri.parse(url));
  //
  //       if (response.statusCode == 200) {
  //         Uint8List bytes = response.bodyBytes;
  //
  //         final fileName = 'item_template.xlsx';
  //
  //         await FileSaver.instance.saveFile(
  //           name: fileName,
  //           bytes: bytes,
  //           ext: 'xlsx',
  //           mimeType: MimeType.MICROSOFTEXCEL,
  //         );
  //
  //         print('✅ File saved to Downloads.');
  //       } else {
  //         print('❌ Failed to download file. Status: ${response.statusCode}');
  //       }
  //     } catch (e) {
  //       print('❌ Error while downloading: $e');
  //     }
  //   } else {
  //     print('❌ Storage permission denied');
  //   }
  // }
  // Future<bool> _requestStoragePermission() async {
  //   if (await Permission.storage.request().isGranted) {
  //     return true;
  //   }
  //
  //   if (await Permission.manageExternalStorage.isGranted) {
  //     return true;
  //   }
  //
  //   var result = await [
  //     Permission.storage,
  //     Permission.manageExternalStorage
  //   ].request();
  //
  //   return result.values.every((status) => status.isGranted);
  // }

  void updateTableCheckboxes(bool isSelected) {
    setState(() {
      selectedAvailableAllBranch = isSelected ? 'Y' : 'N';
      selectedBranches = {
        for (var branch in branchData) branch['branch_id']: isSelected,
      };
    });
  }

  void updateAllAvailableCheckbox() {
    setState(() {
      selectedAvailableAllBranch =
          selectedBranches.values.every((isSelected) => isSelected) ? 'Y' : 'N';
    });
  }

  // void generateBarcode() {
  //   if (!isBarcodeEnabled) return; // Ensure barcode is enabled
  //
  //   setState(() {
  //     generatedBarcode = barcodeController.text.isNotEmpty
  //         ? barcodeController.text
  //         : DateTime.now().millisecondsSinceEpoch.toString(); // Generate unique barcode if empty
  //   });
  // }
  Future<void> _openScanner(BuildContext context) async {
    final box = Hive.box('settingsBox');
    final scannerType = box.get('scanner_type', defaultValue: 'camera');

    final scannedBarcode = await showDialog<String>(
      context: context,
      builder: (_) => CommonBarcodeScannerDialog(scannerType: scannerType),
    );

    if (scannedBarcode != null && scannedBarcode.isNotEmpty) {
      if (kDebugMode) {
        print("Scanned barcode: $scannedBarcode");
      }
      setState(() {
        barcodeController.text = scannedBarcode; // ✅ Save scanned value
        this.scannedType = scannedType;
      });
      // Call your _handleBarcode(scannedBarcode) logic here
    }
  }

  // void _openScanner() async {
  //   try {
  //     final result = await showDialog<Map<String, String>>(
  //       context: context,
  //       builder: (context) => BarcodeScannerDialog(),
  //     );
  //
  //     if (result != null) {
  //       String scannedValue = result['value'] ?? '';
  //       String scannedType = result['type'] ?? 'barcode';
  //
  //       if (scannedType == 'qr') {
  //         // Show error message if the scanned type is QR code
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           SnackBar(
  //             content: Text(
  //               'Error: Only barcodes are allowed, QR codes are not supported!',
  //               style: TextStyle(color: Colors.white), // Ensure text is readable
  //             ),
  //             backgroundColor: Colors.red, // 🔴 Change background color to red
  //             behavior: SnackBarBehavior.floating, // Optional: makes it look better
  //           ),
  //         );
  //       } else if (scannedValue.isNotEmpty) {
  //         setState(() {
  //           barcodeController.text = scannedValue; // ✅ Save scanned value
  //           this.scannedType = scannedType;
  //         });
  //       }
  //     }
  //   } catch (e) {
  //     print("Error scanning barcode: $e"); // ✅ Debugging message in case of error
  //   }
  // }

  Future<void> _shareBarcodeImage() async {
    try {
      // Get the render object of the barcode widget
      RenderRepaintBoundary boundary = _barcodeKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;

      // Convert it to an image
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      // Save the image to temporary storage
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/barcode.png');
      await file.writeAsBytes(pngBytes);

      // Share the saved image
      await Share.shareXFiles([XFile(file.path)], text: 'Scanned Barcode');
    } catch (e) {
      if (kDebugMode) {
        print("Error capturing barcode image: $e");
      }
    }
  }

  Future<void> printBarcodeAsBytes(
      BuildContext context, GlobalKey barcodeKey) async {
    try {
      // Step 1: Capture widget
      RenderRepaintBoundary boundary = barcodeKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      // Step 2: Convert to ESC/POS image
      final decodedImg = img.decodeImage(pngBytes);
      if (decodedImg == null) {
        throw Exception("Failed to decode barcode image.");
      }

      final profile = await CapabilityProfile.load();
      final generator =
          Generator(PaperSize.mm58, profile); // Use mm80 for bigger printers
      List<int> bytes = [];

      bytes += generator.image(decodedImg);
      bytes += generator.feed(2);
      bytes += generator.cut();

      // Step 3: Send to your Bluetooth print handler
      await PrintService.printReceiptBluetooth2(context, bytes);
    } catch (e) {
      if (kDebugMode) {
        print("Error printing barcode as bytes: $e");
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error printing barcode: $e")),
      );
    }
  }

  void _generateBarcode() {
    final random = Random();
    String newBarcode =
        List.generate(12, (index) => random.nextInt(10).toString()).join();

    setState(() {
      barcodeController.text = newBarcode;
      scannedType = 'barcode'; // Default to barcode
    });
  }

  void scanBarcode() async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => BarcodeScannerDialog(),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        barcodeController.text = result; // Auto-fill the barcode field
      });
    }
  }

  Future<void> _selectExpiryDate(BuildContext context) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedExpiryDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );

    if (pickedDate != null) {
      setState(() {
        selectedExpiryDate = pickedDate;
        expiryDateController.text = DateFormat('yyyy-MM-dd').format(pickedDate);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImagePicker _picker = ImagePicker();
    final CategoryNotifier categoryNotifier =
        Provider.of<CategoryNotifier>(context);
    final ItemNotifier itemNotifier = Provider.of<ItemNotifier>(context);
    final TaxNotifier taxNotifier = Provider.of<TaxNotifier>(
      context,
    );

    return PublicScaffold(
        action: SmallButton(
          onPressed: () async {
            setState(() {
              isLoading = true;
            });
            if (_formKey.currentState?.validate() ?? false) {
              // Check for required dropdown selections
              if (selectedTrackStock == null || selectedTrackStock!.isEmpty) {
                ToastificationService.showToast(
                  description: 'Please select whether to track stock.'.tr,
                  type: ToastType.warning,
                );
                setState(() {
                  isLoading = false;
                });
                return;
              }

              // if (selectedSoldBy == null || selectedSoldBy!.isEmpty) {
              //   ToastificationService.showToast(
              //     description: 'Please select "Sold By" option.',
              //     type: ToastType.warning,
              //   );
              //   setState(() {
              //     isLoading = false;
              //   });
              //   return;
              // }

              // Parse the price inputs
              final double mrp = double.tryParse(mrpController.text) ?? 0;
              final double costPrice =
                  double.tryParse(costPriceController.text) ?? 0;
              final double sellingPrice =
                  double.tryParse(sellingPriceController.text) ?? 0;
              // Validate price relationships
              if (mrp < costPrice) {
                ToastificationService.showToast(
                  description:
                      'MRP Price must be greater than or equal to the Cost Price.'.tr,
                  type: ToastType.warning,
                );
                setState(() {
                  isLoading = false;
                });
                return;
              }

              // if (sellingPrice > mrp) {
              //   ToastificationService.showToast(
              //     description: 'Selling Price cannot be greater than or equal to MRP.',
              //     type: ToastType.warning,
              //   );
              //   setState(() {
              //     isLoading = false;
              //   });
              //   return;
              // }
              //
              // if (sellingPrice < costPrice) {
              //   ToastificationService.showToast(
              //     description: 'Selling Price must be greater than or equal to the Cost Price.',
              //     type: ToastType.warning,
              //   );
              //   setState(() {
              //     isLoading = false;
              //   });
              //   return;
              // }
              setState(() {
                isLoading = false;
              });
              final selectedBranches = getSelectedBranches();
              for (final branch in selectedBranches) {
                // final branchPrice = branch['branch_price'] ?? 0;
                final double branchPrice =
                    double.tryParse(branch['branch_price'].toString() ?? '0') ??
                        0;
                if (branchPrice < costPrice) {
                  ToastificationService.showToast(
                    description:
                        '${branch['branch_name']}: Branch price cannot be less than the Cost Price.'.tr,
                    type: ToastType.warning,
                  );
                  setState(() {
                    isLoading = false;
                  });
                  return;
                }
                if (branchPrice > mrp) {
                  ToastificationService.showToast(
                    description:
                        '${branch['branch_name']}: Branch price cannot be greater than the MRP.'.tr,
                    type: ToastType.warning,
                  );
                  setState(() {
                    isLoading = false;
                  });
                  return;
                }
              }

              List<Map<String, dynamic>> itemTaxArray = taxNotifier
                  .taxMasterList
                  .where((item) =>
                      selectedTax.contains(item['setting_id'].toString()))
                  .map((item) => {
                        'setting_id': item['setting_id'] ?? '',
                        'tax_name': item['tax_name'] ?? ''
                      })
                  .toList();
// Add this to convert to List
              if (isEnableTax == "Y") {
                if (itemTaxArray.isEmpty) {
                  // Show alert or snackbar if no tax is selected
                  ScaffoldMessenger.of(context).showSnackBar(
                     SnackBar(
                      content: Text('select_at_least_one_tax'.tr),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return; // Stop further execution if validation fails
                }
              }
              setState(() {
                isLoading = false;
              });
              setState(() {
                isLoading = true;
              });
              final newItem = {
                "item_name": nameController.text,
                "category_id": selectedCategory,
                "subcategory_id": selectedSubCategory.isNotEmpty ? selectedSubCategory : null, //add this line // ✅ ADD SUBCATEGORY

                "hsn_code": hsnCodeController.text,
                // "quantity": int.parse(quantityController.text),
                // "unit": selectedUnit,
                "mrp": mrp,
                "cost_price": costPrice,
                // "selling_price": sellingPrice,
                'stockunit_id': selectedStockUnit,
                "sku": skuController.text,
                'tax_type': isEnableTax == "Y" ? selectedTaxType : "",
                'isEditablePriceWhenSale': isEditablePriceWhenSale,
                // "sold_by": selectedSoldBy,
                "is_track_stock": selectedTrackStock,
                "is_available_all_branch": selectedAvailableAllBranch,
                "item_status": itemStatus,
                "image_base64": _selectedImage != null
                    ? base64Encode(await _selectedImage!.readAsBytes())
                    : null,
                "inventory": getSelectedBranches(),
                "barcode": barcodeController.text.isEmpty
                    ? null
                    : barcodeController.text,
                'item_tax': isEnableTax == "Y" ? itemTaxArray : [],
                "min_stock_threshold": min_stock_threshold,
                "expiry_date": expiryDateController.text.isNotEmpty
                    ? expiryDateController.text
                    : null,
              };
              if (kDebugMode) {
                print(newItem);
              }

              // Perform add or update action
              final itemNotifier =
                  Provider.of<ItemNotifier>(context, listen: false);
              if (widget.item.isEmpty) {
                final res = await itemNotifier.addItem(newItem);
                if (res == true) {
                  Navigator.of(context).pop();
                }
              } else {
                newItem['item_id'] =
                    widget.item['item_id']; // If editing, pass the ID
                final res = await itemNotifier.addItem(newItem);
                if (res == true) {
                  Navigator.of(context).pop();
                }
              }

              setState(() {
                isLoading = false;
              });

              // Close the form page
            } else {
              ToastificationService.showToast(
                description: 'Please check the form. Some fields are missing.'.tr,
                type: ToastType.warning,
              );
            }
            setState(() {
              isLoading = false;
            });
          },
          text: '${widget.item.isEmpty ? 'add_item'.tr : 'save'.tr}',
        ),
        // ),
        isLoading: isLoading,
        title: widget.item.isEmpty ? 'add_item'.tr : 'edit_item'.tr,
        body: SingleChildScrollView(
          // padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(children: [
              CustomDropdown(
                labelText: 'select_category'.tr,
                value: selectedCategory,
                items: [
                  {"id": "", "name": 'select_category'.tr},
                  ...(categoryNotifier.masterCategoryList).map(
                    (category) {
                      return {
                        "id": "${category['category_id']}",
                        "name": "${category['category_name']}"
                      };
                    },
                  ).toList()
                ],
                onChanged: (value) {
                  setState(() {
                    selectedCategory = value!;
                    selectedSubCategory = ''; // Reset subcategory when main category changes
                  });
                  _loadSubCategoriesForSelectedCategory(); // ✅ Load subcategories
                },
                // onChanged: (value) {
                //   setState(() {
                //     selectedCategory = value!;
                //   });
                // },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Category is required'.tr;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // ✅ SUBCATEGORY DROPDOWN (SHOWS ONLY WHEN MAIN CATEGORY HAS SUBCATEGORIES)
              if (selectedCategory.isNotEmpty && itemNotifier.subCategories.value.isNotEmpty) ...[
                CustomDropdown(
                  labelText: 'select_subcategory'.tr,
                  value: selectedSubCategory,
                  items: [
                     {"id": "", "name": 'select_subcategory'.tr},
                    ...itemNotifier.subCategories.value.map((subCategory) {
                      return {
                        "id": "${subCategory['category_id']}",
                        "name": "${subCategory['category_name']}"
                      };
                    }).toList()
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedSubCategory = value ?? '';
                    });
                  },
                ),
                const SizedBox(height: 16),
              ],

              CustomTextField2(
                controller: nameController,
                labelText: 'item_name'.tr,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Item name is required'.tr;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField2(
                controller: hsnCodeController,
                labelText: 'hsn_code_optional'.tr,
                keyboardType: TextInputType.text,
                textCapitalization: TextCapitalization.characters,
              ),

              const SizedBox(height: 16),

              CustomDropdown(
                labelText: 'select_unit'.tr,
                value: selectedStockUnit,
                items: [
                   {"id": "", "name": 'select_unit'.tr},
                  ...itemNotifier.stockUnitList.value.map(
                    (category) {
                      return {
                        "id": "${category['unit_id']}",
                        "name":
                            "${category['stock_unit_name']} (${category['stock_unit']})"
                      };
                    },
                  ).toList()
                ],
                onChanged: (value) {
                  setState(() {
                    selectedStockUnit = value!;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Category is required'.tr;
                  }
                  return null;
                },
              ),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField2(
                      controller: mrpController,
                      keyboardType: TextInputType.number,
                      labelText: 'mrp'.tr,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'MRP is required'.tr;
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10), // Add spacing between fields
                  Expanded(
                    child: CustomTextField2(
                      controller: costPriceController,
                      keyboardType: TextInputType.number,
                      labelText: 'cost_price'.tr,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Cost price is required'.tr;
                        }
                        return null;
                      },
                    ),
                  ),
                  // const SizedBox(width: 10), // Add spacing between fields
                  // Expanded(
                  //   child: CustomTextField2(
                  //     keyboardType : TextInputType.number,
                  //     controller: sellingPriceController,
                  //     labelText: "Selling Price",
                  //     validator: (value) {
                  //       if (value == null || value.isEmpty) {
                  //         return 'Selling price is required';
                  //       }
                  //       return null;
                  //     },
                  //   ),
                  // ),
                ],
              ),

              const SizedBox(height: 16),
              YesNoSwitch(
                yesText: "Active".tr,
                noText: "Inactive".tr,
                title: "Item Status".tr,
                value: itemStatus == "Active",
                onChanged: (value) {
                  setState(() {
                    itemStatus = value == true ? "Active" : "Inactive";
                  });
                  if (kDebugMode) {
                    print("Track Stock is ${value ? 'Yes' : 'No'}");
                  }
                },
              ),

              const SizedBox(height: 16),

              YesNoSwitch(
                yesText: "Yes".tr,
                noText: "No".tr,
                title: "Track Stock".tr,
                value: selectedTrackStock == "Y",
                onChanged: (value) {
                  setState(() {
                    selectedTrackStock = value == true ? "Y" : "N";
                  });
                  if (kDebugMode) {
                    print("Track Stock is ${value ? 'Yes' : 'No'}");
                  }
                },
              ),
              const SizedBox(height: 16),
              YesNoSwitch(
                yesText: "Yes".tr,
                noText: "No".tr,
                title: "Editable Price When Sale".tr,
                value: isEditablePriceWhenSale == "Y",
                onChanged: (value) {
                  setState(() {
                    isEditablePriceWhenSale = value == true ? "Y" : "N";
                  });
                  if (kDebugMode) {
                    print("Editable Price When Sale is ${value ? 'Yes' : 'No'}");
                  }
                },
              ),

              const SizedBox(height: 16),
              YesNoSwitch(
                yesText: "Yes".tr,
                noText: "No".tr,
                title: "Enable Tax".tr,
                value: isEnableTax == "Y",
                onChanged: (value) {
                  setState(() {
                    isEnableTax = value == true ? "Y" : "N";
                    if (isEnableTax == "N") {
                      setState(() {
                        selectedTaxType = "";
                        selectedTax = [];
                      });
                    }
                  });
                  if (kDebugMode) {
                    print("Editable Price When Sale is ${value ? 'Yes' : 'No'}");
                  }
                },
              ),
              if (isEnableTax == "Y") ...[
                const SizedBox(height: 16),
                CustomDropdown(
                  labelText: "Tax type".tr,
                  value: selectedTaxType ?? '',
                  items: [
                    {"id": "", "name": "Select tax type".tr},
                    ...(tax_type_list).map(
                      (category) {
                        return {
                          "id": "${category['id']}",
                          "name": "${category['name']}"
                        };
                      },
                    ).toList()
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedTaxType = value!;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Tax type is required'.tr;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomMultiSelectDropdown(
                  labelText: "Tax".tr,
                  items: [
                    ...(taxNotifier.taxMasterList).map((category) {
                      String taxName = category['tax_name'];
                      String settingId = category['setting_id'].toString();

                      // Collect all selected tax names
                      List selectedTaxNames = selectedTax
                          .map((selectedId) {
                            var selectedItem =
                                taxNotifier.taxMasterList.firstWhere(
                              (item) =>
                                  item['setting_id'].toString() == selectedId,
                              orElse: () => {},
                            );
                            return selectedItem['tax_name'];
                          })
                          .where((name) => name != null)
                          .toList();

                      // Check if this tax name is already selected
                      bool isDisabled = false;
                      if (selectedTaxNames.contains(taxName)) {
                        // If this name is selected, disable other variants of the same name
                        isDisabled = !selectedTax.contains(settingId);
                      }

                      // Debugging output
                      if (kDebugMode) {
                        print(
                            "Tax: $taxName (${category['percentage']}%) isDisabled: $isDisabled");
                      }
                      // Return the item map with the disabled status as a String
                      return {
                        "id": settingId,
                        "name": "$taxName ${category['percentage']}%",
                        "disabled": isDisabled ? "true" : "false"
                      };
                    }).toList()
                  ],
                  selectedValues: selectedTax, // Pre-select options by ID
                  onChanged: (selectedIds) {
                    setState(() {
                      selectedTax = selectedIds;
                    });
                    if (kDebugMode) {
                      print("Selected IDs: $selectedIds");
                    }
                  },
                  //            validator: (value){

                  searchableDropdown: false,
                ),
              ],

              const SizedBox(height: 16),
              CustomImagePicker(
                imageUrl: widget.item['item_image'] != null
                    ? ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + widget.item['item_image']
                    : null, // Use this to load an existing image
                onImageSelected: (File? image) {
                  setState(() {
                    _selectedImage = image;
                  });
                },
              ),

              const SizedBox(height: 16),
              Card(
                  color: Colors.white,
                  // elevation: 5,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  child: Column(children: [
                    ListTile(
                      title: Text(
                        showMoreOptions ? "More - ".tr : "More + ".tr,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      trailing: Icon(
                        showMoreOptions ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.primaryDarkColor, // Matches the theme
                      ),
                      onTap: () {
                        setState(() {
                          showMoreOptions = !showMoreOptions;
                        });
                      },
                      tileColor: Colors.white,
                    ),
                    if (showMoreOptions)
                      Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                     Text(
  "Minimum Stock Alert".tr,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(
                                        height:
                                            8), // ✅ Adds spacing between label and dropdown
                                    CustomDropdown(
                                      labelText: "Minimum Stock Alert".tr,
                                      value: min_stock_threshold.toString(), // ✅ Allow null values
                                      items: stockThresholdItems,
                                      onChanged: (selectedValue) {
                                        if (selectedValue != null) {
                                          setState(() {
                                            min_stock_threshold = int.parse(
                                                selectedValue); // ✅ Update selected value
                                          });
                                          if (kDebugMode) {
                                            print(
                                                "✅ Selected min_stock_threshold: $min_stock_threshold");
                                          }
                                        }
                                      },
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 16),
                                     Text(
  "Barcode(Optional)".tr,
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    TextFormField(
                                      controller: barcodeController,
                                      decoration: InputDecoration(
                                        labelText: "Scan or Enter Barcode".tr,
                                        suffixIcon: TextButton(
                                          // icon: Icon(Icons.qr_code_scanner),
                                          onPressed: () async {
                                            await _openScanner(context);
                                          },
                                          child: Text(
                                              'Scan'.tr), // ✅ Working scanner function
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text("Do you need a new barcode?".tr),
                                            SizedBox(width: 8),
                                            GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  barcodeController
                                                      .text = DateTime
                                                          .now()
                                                      .millisecondsSinceEpoch
                                                      .toString();
                                                  // isBarcodeEnabled = true;
                                                });
                                              },
                                              child: Text(
                                                "Generate Barcode".tr,
                                                style: TextStyle(
                                                  color: Colors.blue,
                                                  decoration:
                                                      TextDecoration.underline,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        // if (isBarcodeEnabled && barcodeValue != null) ...[
                                        //   SizedBox(height: 16),
                                        //   barcode_widget.BarcodeWidget(
                                        //     key: _barcodeKey,
                                        //     barcode: barcode_widget.Barcode.code128(),
                                        //     data: barcodeValue!,
                                        //     width: 200,
                                        //     height: 80,
                                        //   ),
                                        //   SizedBox(height: 8),
                                        //   Text("Barcode: $barcodeValue"),
                                        //   TextButton(
                                        //     onPressed: () {
                                        //       setState(() {
                                        //         isBarcodeEnabled = false;
                                        //         barcodeValue = null;
                                        //       });
                                        //     },
                                        //     child: Text(
                                        //       "Remove Barcode",
                                        //       style: TextStyle(color: Colors.red),
                                        //     ),
                                        //   ),
                                        // ],
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    if (barcodeController.text.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            RepaintBoundary(
                                              key:
                                                  _barcodeKey, // Attach RepaintBoundary key
                                              child: Container(
                                                color: Colors
                                                    .white, // Ensures proper contrast
                                                padding: const EdgeInsets.all(
                                                    8), // Adds spacing around barcode
                                                child: Column(
                                                  children: [
                                                    bw.BarcodeWidget(
                                                      barcode: bw.Barcode
                                                          .code128(), // Only barcode, no QR
                                                      data: barcodeController
                                                          .text,
                                                      width: 200,
                                                      height: 100,
                                                      backgroundColor:
                                                          Colors.white,
                                                      color: Colors.black,
                                                      drawText: false,
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      barcodeController
                                                          .text, // Show barcode value below
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Column(
                                              children: [
                                                ElevatedButton.icon(
                                                  onPressed: _shareBarcodeImage,
                                                  icon: const Icon(Icons.share,
                                                      size: 18,
                                                      color: Colors.white),
                                                  label: Text("Share".tr,
                                                      style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.white)),
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    backgroundColor: AppColors
                                                        .primaryDarkColor,
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        vertical: 6,
                                                        horizontal: 10),
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                ElevatedButton.icon(
                                                  onPressed: () =>
                                                      printBarcodeAsBytes(
                                                          context, _barcodeKey),
                                                  icon: const Icon(Icons.print,
                                                      size: 18,
                                                      color: Colors.white),
                                                  label: Text("Print".tr,
                                                      style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.white)),
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    backgroundColor: AppColors
                                                        .primaryDarkColor,
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        vertical: 6,
                                                        horizontal: 10),
                                                  ),
                                                ),
                                              ],
                                            ), // Adds space between barcode and button
                                            // ElevatedButton.icon(
                                            //   onPressed: _shareBarcodeImage, // Share barcode image
                                            //   icon: const Icon(Icons.share, color: Colors.white),
                                            //   label: const Text("", style: TextStyle(color: Colors.white,fontSize: 10)),
                                            //   style: ElevatedButton.styleFrom(
                                            //     backgroundColor: AppColors.primaryDarkColor,
                                            //     padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                                            //   ),
                                            // ),
                                          ],
                                        ),
                                      ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                         Text(
  "Expiry Date(Optional)".tr,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(
                                            height:
                                                8), // ✅ Adds spacing between label and input field
                                        TextFormField(
                                          controller: expiryDateController,
                                          readOnly: true,
                                          decoration: InputDecoration(
                                            labelText:
                                                "Expiry Date ".tr, // ✅ Clearly marked as optional
                                            border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8)),
                                            suffixIcon: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  icon: Icon(
                                                      Icons.calendar_today,
                                                      color: AppColors
                                                          .primaryDarkColor), // ✅ Blue icon
                                                  onPressed: () =>
                                                      _selectExpiryDate(
                                                          context),
                                                ),
                                                if (expiryDateController.text
                                                    .isNotEmpty) // ✅ Show clear button only when a date is selected
                                                  IconButton(
                                                    icon: Icon(Icons.clear,
                                                        color: Colors
                                                            .red), // ❌ Red clear icon
                                                    onPressed: () {
                                                      setState(() {
                                                        expiryDateController
                                                            .clear();
                                                        selectedExpiryDate =
                                                            null;
                                                      });
                                                    },
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  ],
                                ),
                                const SizedBox(height: 16),
                                CustomTextField2(
                                  keyboardType: TextInputType.text,
                                  controller: skuController,
                                  labelText: "SKU (Optional)".tr,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  validator: (value) {
                                    // if (value == null || value.isEmpty) {
                                    //   return 'Selling price is required';
                                    // }
                                    return null;
                                  },
                                ),
                              ]))
                  ])),
              const SizedBox(height: 16),
              // Available in all branches ChoiceChips
              CustomCheckboxTile(
                title: "Available in All Branches".tr,
                value: selectedAvailableAllBranch == 'Y',
                onChanged: (newValue) {
                  updateTableCheckboxes(newValue ?? false);
                  // setState(() {
                  //   selectedAvailableAllBranch = newValue ? 'Y' : 'N';
                  // });
                  if (kDebugMode) {
                    print(
                        "Available in All Branches: $selectedAvailableAllBranch");
                  }
                },
                activeColor: Colors.green,
              ),

              const SizedBox(height: 16),

              LayoutBuilder(builder: (context, constraints) {
                // If screen width is small, we'll make the table horizontally scrollable
                return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: [
                        DataColumn(label: Text('Shop'.tr)),
                        DataColumn(label: Text('Price'.tr)),
                        // DataColumn(label: Text('Qty')),
                        DataColumn(label: Text('Select'.tr)),
                      ],
                      rows: branchData.map((branch) {
                        return DataRow(
                          cells: [
                            DataCell(Text(branch['branch_name'])),
                            DataCell(
                              Container(
                                width: constraints.maxWidth *
                                    0.2, // Adjust width based on screen size
                                child: TextField(
                                  controller:
                                      priceControllers[branch['branch_id']],
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    hintText: "Enter price".tr,
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  onChanged: (value) {
                                    // Update price in branch data when the value changes
                                    setState(() {
                                      branch['branch_price'] =
                                          double.tryParse(value) ??
                                              branch['branch_price'];
                                    });
                                  },
                                ),
                              ),
                            ),
                            // DataCell(
                            //   Container(
                            //     width: constraints.maxWidth * 0.2, // Adjust width based on screen size
                            //     child: TextField(
                            //       controller: quantityControllers[branch['branch_id']],
                            //       keyboardType: TextInputType.number,
                            //       decoration: InputDecoration(
                            //         hintText: "Enter quantity",
                            //         border: OutlineInputBorder(),
                            //         isDense: true,
                            //       ),
                            //       onChanged: (value) {
                            //         // Update quantity in branch data when the value changes
                            //         setState(() {
                            //           branch['stock_quantity'] = int.tryParse(value) ?? branch['stock_quantity'];
                            //         });
                            //       },
                            //     ),
                            //   ),
                            // ),
                            DataCell(
                              Checkbox(
                                value: selectedBranches[branch['branch_id']] ??
                                    false,
                                onChanged: (bool? value) {
                                  setState(() {
                                    selectedBranches[branch['branch_id']] =
                                        value!;
                                  });
                                  updateAllAvailableCheckbox();
                                },
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ));
              }),
            ]),
          ),
        ));
  }
}

class ItemsScreen extends StatefulWidget {
  // final int categoryId;
  // final String categoryName;

  const ItemsScreen({
    Key? key,
    // required this.categoryId,
    // required this.categoryName,
  }) : super(key: key);

  @override
  _ItemsScreenState createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> with WidgetsBindingObserver {
  bool isLoading = false;
  String _searchQuery = '';
  List<Map<String, dynamic>> filteredItems = [];
  List<Map<String, dynamic>> itemData = [];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadItems();
    _checkConnectivity();
  }

  Future<void> loadItems() async {
    setState(() {
      isLoading = true;
    });
    final itemNotifier = Provider.of<ItemNotifier>(context, listen: false);
    await itemNotifier.loadItems(null);
    if (!mounted) return;
    setState(() {
      filteredItems = itemNotifier.items;
      isLoading = false;
    });
  }

  final ConnectivityService _connectivityService = ConnectivityService();
  bool isOffline = false;

  Future<void> showExportOptions(BuildContext context) async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Wrap(
        children: [
          ListTile(
            leading: Icon(Icons.grid_on),
            title: Text('Export items as .xlsx'.tr),
            onTap: () async {
              setState(() {
                isLoading = true;
              });
              await ExcelDownloader.downloadAndShareExcel(
                context,
                '${ApiBath.exportItems}',
                'item_data',
              );
              Navigator.pop(ctx);
              setState(() {
                isLoading = false;
              });
              // ExcelDownloader.downloadFile(context, 'xlsx');
            },
          ),
          ListTile(
            leading: Icon(Icons.table_chart),
            title: Text('Export items as .csv'.tr),
            onTap: () async {
              setState(() {
                isLoading = true;
              });
              await ExcelDownloader.downloadCsvWithOptions(
                context,
                '${ApiBath.exportItems}',
                'item_data',
              );
              Navigator.pop(ctx);
              setState(() {
                isLoading = false;
              });
              // ExcelDownloader.downloadFile(context, 'csv');
            },
          ),
          ListTile(
            leading: Icon(Icons.folder_zip_outlined),
            title: Text('Export images as .zip'.tr),
            onTap: () async {
              setState(() {
                isLoading = true;
              });
              await ExcelDownloader.downloadZip(
                context,
                '${ApiBath.getItemImagesZipFile}',
                'item_images',
              );
              Navigator.pop(ctx);
              setState(() {
                isLoading = false;
              });
              // ExcelDownloader.downloadFile(context, 'csv');
            },
          ),

          // ListTile(
          //   leading: Icon(Icons.picture_as_pdf),
          //   title: Text('Export as .pdf'),
          //   onTap: () {
          //     Navigator.pop(ctx);
          //     ExcelDownloader.downloadFile(context, 'pdf');
          //   },
          // ),
        ],
      ),
    );
  }

  Future<void> pickAndReadExcel() async {
    itemData = [];
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      withData: true, // make sure it reads into memory
    );

    if (result == null ||
        (result.files.single.bytes == null &&
            result.files.single.path == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ No file selected or the file is unreadable".tr)),
      );
      return;
    }
    // final result = await FilePicker.platform.pickFiles(
    //   type: FileType.custom,
    //   allowedExtensions: ['xlsx'],
    // );
    // if (result != null && result.files.single.bytes != null) {
    //   final fileBytes = result.files.single.bytes!;
    //   final excel = Excel.decodeBytes(fileBytes);
    //   // proceed to use `excel`
    // } else {
    //   print("❌ No file selected or file is empty");
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     SnackBar(content: Text("No file selected or the file is unreadable")),
    //   );
    // }
    // return;
    if (result.files.isNotEmpty) {
      final fileBytes = result.files.first.bytes;
      final excel = Excel.decodeBytes(fileBytes!);

      final sheet = excel.tables[excel.tables.keys.first];
      final rows = sheet?.rows;

      if (rows != null && rows.length > 1) {
        final headers =
            rows[0].map((cell) => cell?.value.toString().trim()).toList();
        for (int i = 1; i < rows.length; i++) {
          final row = rows[i];
          Map<String, dynamic> rowData = {};

          for (int j = 0; j < headers.length; j++) {
            final key = headers[j];
            final cell = row[j];

            dynamic value;
            if (cell == null || cell.value == null) {
              value = null;
            } else if (cell.value is String ||
                cell.value is int ||
                cell.value is double ||
                cell.value is bool) {
              value = cell.value;
            } else {
              value = cell.value.toString(); // fallback: convert to string
            }

            rowData[key ?? ''] = value;
          }

          itemData.add(rowData);
        }

        // for (int i = 1; i < rows.length; i++) {
        //   final row = rows[i];
        //   Map<String, dynamic> rowData = {};
        //   for (int j = 0; j < headers.length; j++) {
        //     final key = headers[j];
        //     final value = row[j]?.value;
        //     rowData[key ?? ''] = value;
        //   }
        //   itemData.add(rowData);
        // }
        if (kDebugMode) {
          print(itemData);
        }
        final itemNotifier = Provider.of<ItemNotifier>(context, listen: false);
        final res = await itemNotifier.addMultipleItem({'item_data': itemData});
        if (res == true) {
          // Navigator.of(context).pop();
        }
        // print("Parsed Excel: ${jsonEncode(itemData)}");
        setState(() {});
      }
    }
  }

  /// Check the current connectivity
  Future<void> _checkConnectivity() async {
    final result = await _connectivityService.checkConnectivity();
     if (!mounted) return;
    setState(() {
      isOffline = result == ConnectivityResult.none;
    });
  }

  /// Start listening when the screen is active
  void _startListening() {
    _connectivityService.startListening(
        onConnectivityChanged: _onConnectivityChanged);
  }

  /// Stop listening when the screen is inactive
  void _stopListening() {
    _connectivityService.stopListening();
  }

  /// Handle connectivity changes
  Future<void> _onConnectivityChanged(List<ConnectivityResult> result) async {
    if (!mounted) return;
    setState(() {
      isOffline = result == (result.contains(ConnectivityResult.none));
    });
    // await loadInit();
  }

  Future<void> _onFilteredItemsChanged(
      List<Map<String, dynamic>> newFilteredList) async {
    setState(() {
      filteredItems = newFilteredList;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startListening();
  }

  @override
  Widget build(BuildContext context) {
    final itemNotifier = Provider.of<ItemNotifier>(context);
    // final filteredItems = _searchQuery.isEmpty //
    //     ? itemNotifier.items
    //     : (RegExp(r'^\d+$').hasMatch(_searchQuery)
    //     ? itemNotifier.items.where((item) {
    //   final sku = (item['sku'] ?? '').toString();
    //   return sku == _searchQuery;
    // }).toList()
    //     : itemNotifier.items.where((item) {
    //   final itemName = (item['item_name'] ?? '').toString().toLowerCase();
    //   final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
    //   return itemName.contains(_searchQuery.toLowerCase()) || categoryName.contains(_searchQuery.toLowerCase());
    // }).toList());

    return PublicScaffold(
      isLoading: isLoading,
      title: "Items".tr,
      action: Theme(
          data: Theme.of(context).copyWith(
            popupMenuTheme: PopupMenuThemeData(
              color: Colors.white, // Your desired background color
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          child: PopupMenuButton<int>(
            icon: Icon(Icons.menu, color: AppColors.secondaryDarkColor),
            onSelected: (value) async {
              switch (value) {
                case 0:
                  setState(() => isLoading = true);
                  await showExportOptions(context);
                  setState(() => isLoading = false);
                  break;
                case 1:
                  setState(() => isLoading = true);
                  await ExcelDownloader.downloadAndShareExcel(
                    context,
                    '${ApiBath.getItemsSampleTemplate}',
                    'sample_template',
                  );
                  setState(() => isLoading = false);
                  break;
                case 2:
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    builder: (_) => ImportExcelBottomSheet(),
                  );
                  break;
                case 3:
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MultiImageUpload()),
                  );
                  break;
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
              PopupMenuItem<int>(
                value: 0,
                child: ListTile(
                  leading: Icon(
                    Icons.file_download,
                    color: AppColors.primaryDarkColor,
                  ),
                  title: Text('Export'.tr),
                ),
              ),
              PopupMenuItem<int>(
                value: 1,
                child: ListTile(
                  leading: Icon(
                    Icons.file_download,
                    color: AppColors.primaryDarkColor,
                  ),
                  title: Text('Download Sample Template'.tr),
                ),
              ),
              PopupMenuItem<int>(
                value: 2,
                child: ListTile(
                  leading: Icon(
                    Icons.file_upload_outlined,
                    color: AppColors.primaryDarkColor,
                  ),
                  title: Text('Import Excel'.tr),
                ),
              ),
              PopupMenuItem<int>(
                value: 3,
                child: ListTile(
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primaryDarkColor,
                  ),
                  title: Text('Upload Images'.tr),
                ),
              ),
            ],
          )),
      body: Column(
        children: [

          SearchWithQRField(
            items: itemNotifier.items,
            onFiltered: _onFilteredItemsChanged,
          ),

          Expanded(
            child: filteredItems.isNotEmpty
                ? ListView.builder(
                    itemExtent: 110, // Improves scrolling performance for fixed-height items
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return ItemCard(
                        item: item,
                        onEdit: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ItemFormScreen(
                                item: item,
                              ),
                            ),
                          );
                        },
                        onDelete: () async {
                          showDialog(
                            context: context,
                            builder: (context) {
                              return CustomConfirmationDialog(
                                title: 'Delete Item'.tr,
                                content:
                                    'Are you sure you want to delete this item?'.tr,
                                confirmText: 'Delete'.tr,
                                cancelText: 'Cancel'.tr,
                                onConfirm: () async {
                                  setState(() {
                                    isLoading = true;
                                  });
                                  await itemNotifier.deleteItem(
                                      item['item_id'], null);
                                  setState(() {
                                    isLoading = false;
                                  });
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  )
                : NoDataFoundScreen(
                    imagePath: null,
                    title: "No Items Found".tr,
                    message: "Start adding items to manage your inventory.".tr,
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.secondaryDarkColor,
        child: Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ItemFormScreen(
                item: {},
              ),
            ),
          );
        },
      ),
    );
  }
}

class ItemCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ItemCard({
    Key? key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
  }) : super(key: key);

  void _showItemDetails(BuildContext context, Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.info, color: Colors.blueAccent),
              const SizedBox(width: 8),
              const Text(
                "Item Details",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow("Name".tr, item['item_name']),
                _detailRow("Category".tr, item['category_name']),
                _detailRow("HSN Code".tr, item['hsn_code']),
                _detailRow('mrp'.tr, 'Rs ${item['mrp'] ?? '0.00'}'),
                _detailRow('cost_price'.tr, 'Rs ${item['cost_price'] ?? '0.00'}'),
                // _detailRow("Selling Price", 'Rs ${item['selling_price'] ?? '0.00'}'),
                _detailRow("Sold By".tr, item['sold_by']),
                _detailRow("Track Stock".tr,
                    item['is_track_stock'] == "Y" ? "Yes".tr : "No".tr),
              ],
            ),
          ),
          actions: [
            ElevatedButton.icon(
              icon: const Icon(Icons.close, size: 16),
              label: Text("Close".tr),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$label: ",
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.black87),
          ),
          Expanded(
            child: Text(
              value ?? "N/A",
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            // Item Image
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CustomImageWidget(
                imageUrl: item['item_image'] != null
                    ? ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath +  item['item_image']
                    : "",
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                // errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 60),
              ),
            ),
            const SizedBox(width: 8),

            // Item Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['item_name'] ?? 'Item Name',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['category_name'] ?? 'Category',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Action Buttons (View, Edit, Delete)
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.visibility, color: Colors.blue),
                  onPressed: () => _showItemDetails(context, item),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.green),
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ImportExcelBottomSheet extends StatefulWidget {
  @override
  _ImportExcelBottomSheetState createState() => _ImportExcelBottomSheetState();
}

class _ImportExcelBottomSheetState extends State<ImportExcelBottomSheet> {
  List<Map<String, dynamic>> itemData = [];
  String? fileName;
  bool isLoading = false;

  Future<void> pickAndReadExcel() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      withData: true,
    );

    setState(() => isLoading = true);
    try {
      if (result == null || result.files.single.bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ No file selected or unreadable.".tr)),
        );
        return;
      }

      fileName = result.files.single.name;

      final excel = Excel.decodeBytes(result.files.single.bytes!);
      final sheet = excel.tables[excel.tables.keys.first];
      final rows = sheet?.rows;

      if (rows != null && rows.length > 1) {
        final headers =
            rows[0].map((cell) => cell?.value.toString().trim()).toList();

        for (int i = 1; i < rows.length; i++) {
          final row = rows[i];
          Map<String, dynamic> rowData = {};

          for (int j = 0; j < headers.length; j++) {
            final key = headers[j];
            final cell = row[j];

            dynamic value = (cell == null || cell.value == null)
                ? null
                : (cell.value is String ||
                        cell.value is int ||
                        cell.value is double ||
                        cell.value is bool)
                    ? cell.value
                    : cell.value.toString();

            rowData[key ?? ''] = value;
          }

          itemData.add(rowData);
        }

        setState(() {}); // update UI to show file selected
      }
    } catch (e) {
      setState(() => isLoading = false);
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text("⚠️ Error occurred: $e")),
      // );
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> importData() async {
    if (itemData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ No data to import".tr)),
      );
      return;
    }
    setState(() => isLoading = true);
    try {
      final itemNotifier = Provider.of<ItemNotifier>(context, listen: false);
      final result =
          await itemNotifier.addMultipleItem({'item_data': itemData});

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultMessageScreen(
            message: result.message,
            type: result.success ? MessageType.success : MessageType.error,
          ),
        ),
      );

      // final res = await itemNotifier.addMultipleItem({'item_data': itemData});
      // if (res == true) {
      //   Navigator.of(context).pop(); // Close bottom sheet
      // }
    } catch (e) {
      setState(() => isLoading = false);
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text("⚠️ Error occurred: $e")),
      // );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding:
              MediaQuery.of(context).viewInsets.add(const EdgeInsets.all(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "📂 Import Excel",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ExcelPickerButton(onTap: pickAndReadExcel),
              if (fileName != null) ...[
                const SizedBox(height: 8),
                Text("✅ Selected: $fileName"),
                const SizedBox(height: 16),
                CustomButtonWithIcon(
                  onPressed: importData,
                  icon: Icons.upload,
                  label: "Import".tr,
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
        if (isLoading)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.3),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    LinearProgressIndicator(
                      minHeight: 6,
                      backgroundColor: Colors.white30,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFF27AE60)),
                    ),
                    SizedBox(height: 16),
                    Text(
                      "Uploading items...",
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // @override
  // Widget build(BuildContext context) {
  //   return Container(
  //     width: double.infinity,
  //     padding: MediaQuery.of(context).viewInsets.add(EdgeInsets.all(16)),
  //     child: Column(
  //       mainAxisSize: MainAxisSize.min,
  //       children: [
  //         Text("📂 Import Excel", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
  //         SizedBox(height: 16),
  //         ExcelPickerButton(onTap: pickAndReadExcel),
  //
  //         // ElevatedButton.icon(
  //         //   onPressed: pickAndReadExcel,
  //         //   icon: Icon(Icons.file_open),
  //         //   label: Text("Choose Excel File"),
  //         // ),
  //         if (fileName != null) ...[
  //           SizedBox(height: 8),
  //           Text("✅ Selected: $fileName"),
  //           SizedBox(height: 16),
  //           CustomButtonWithIcon(
  //             onPressed: importData,
  //             icon: Icons.upload,
  //             label: "Import",
  //             // style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryDarkColor),
  //           ),
  //         ],
  //         SizedBox(height: 16),
  //       ],
  //     ),
  //   );
  // }
}

// import 'package:flutter/material.dart';

class ExcelPickerButton extends StatelessWidget {
  final VoidCallback onTap;
  const ExcelPickerButton({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, 2),
            )
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.file_upload_outlined, color: AppColors.primaryDarkColor),
            const SizedBox(width: 8),
            Text(
              "Choose Excel File".tr,
              style: const TextStyle(
                color: AppColors.primaryDarkColor,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BarcodeScannerDialog extends StatefulWidget {
  @override
  _BarcodeScannerDialogState createState() => _BarcodeScannerDialogState();
}

class _BarcodeScannerDialogState extends State<BarcodeScannerDialog> {
  late ms.MobileScannerController controller;
  bool isScanning = true; // Prevent duplicate scans
  bool isFlashOn = false; // Flashlight state
  bool isBackCamera = true; // Camera toggle state

  @override
  void initState() {
    super.initState();
    controller = ms.MobileScannerController(
      detectionTimeoutMs: 500, // Adjust scan timing if needed
    );
  }

  @override
  void dispose() {
    controller.dispose(); // Properly dispose scanner
    super.dispose();
  }

  void _onBarcodeDetected(ms.BarcodeCapture capture) {
    if (!isScanning) return; // Ignore duplicate scans

    final List<ms.Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final ms.Barcode scannedBarcode = barcodes.first;
      final String? scannedValue = scannedBarcode.rawValue;

      if (scannedValue != null) {
        setState(() => isScanning = false); // Prevent multiple scans

        // ✅ Determine whether it's a barcode or QR code
        final bool isQRCode = scannedBarcode.format == ms.BarcodeFormat.qrCode;

        if (kDebugMode) {
          print(
              "Scanned Value: $scannedValue, Type: ${isQRCode ? 'QR' : 'Barcode'}");
        }
        // ✅ Stop scanning only after successful scan
        controller.stop();

        Navigator.pop(context,
            {'value': scannedValue, 'type': isQRCode ? 'qr' : 'barcode'});
      }
    }
  }

  void _toggleFlash() {
    setState(() {
      isFlashOn = !isFlashOn;
      controller.toggleTorch();
    });
  }

  void _switchCamera() {
    setState(() {
      isBackCamera = !isBackCamera;
      controller.switchCamera();
    });
  }

  // ✅ Function to pick image from gallery and scan barcode
  Future<void> _pickImageAndScan() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

   if (image != null) {
  try {
    BarcodeCapture? result = await controller.analyzeImage(image.path);
    if (result != null && result.barcodes.isNotEmpty) {
      _onBarcodeDetected(result); // Pass result directly
    } else {
      throw Exception("No barcode detected.");
    }
  } catch (e) {
        if (kDebugMode) {
          print("Error scanning barcode from image: $e");
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("No barcode found in the image".tr)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              "Scan Barcode ".tr,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),

          SizedBox(
            width: 250,
            height: 250,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ms.MobileScanner(
                controller: controller,
                onDetect: _onBarcodeDetected,
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ✅ Flash & Camera Switch Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: Icon(isFlashOn ? Icons.flash_on : Icons.flash_off),
                onPressed: _toggleFlash,
              ),
              const SizedBox(width: 20),
              IconButton(
                icon:
                    Icon(isBackCamera ? Icons.camera_rear : Icons.camera_front),
                onPressed: _switchCamera,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ✅ Upload from Gallery Button
          TextButton.icon(
            onPressed: _pickImageAndScan,
            icon: Icon(Icons.photo_library),
            label: Text("Upload from Gallery".tr),
          ),

          TextButton(
            onPressed: () {
              controller.stop();
              Navigator.pop(context);
            },
            child: Text("Close".tr, style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}