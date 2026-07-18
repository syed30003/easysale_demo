
import 'dart:convert';
import '../DataStruncture/LoginData.dart';
import '../Providers/HomeProvider.dart';
import '../Services/connectivityService.dart';
import 'package:flutter/foundation.dart';
import '../Services/storageService.dart';
import '../config/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import '../config/apiConfig.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/scannerWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../Services/toastService.dart';
import 'Reports/StockPurchaseReportScreen.dart';
import 'branchesScreen.dart';
import 'package:pos/config/language_provider.dart';

import 'expense_payment_screen.dart';
class InventoryNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> inventoryList = [];
  List<Map<String, dynamic>> inventoryListByBranch = [];
  List<Map<String, dynamic>> loadInventoryListBasedOnCategory = [];
  Future<void> updateDefaultPrice(BuildContext context,List<Map<String,dynamic>> priceData,{int? branchId}) async {
    try {
      // inventoryListByBranch=[];
      // inventoryList=[];
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.post(endpoint: ApiBath.setDefaultPrice,queryParameters: {

      },data: {"userId": LoginData?.userId, "priceData":priceData});
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Price updated successfully',
          type: ToastType.success,
        );

      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
      // if(branchId !=null) {
      //   inventoryListByBranch =
      //       (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      // }
      // else {
      //   inventoryList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      // }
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

  Future<void> loadInventory(BuildContext context, {int? branchId}) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.get(
        endpoint: ApiBath.getInventoryItems2,
        queryParameters: {'branchId': branchId ?? LoginData?.branchId},
      );

      // if (branchId != null) {
        inventoryListByBranch = (response['data'] as List?)
            ?.cast<Map<String, dynamic>>() ??
            [];
      // } else {
        inventoryList = (response['data'] as List?)
            ?.cast<Map<String, dynamic>>() ??
            [];
      // }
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
class InventoryScreen extends StatefulWidget {
  final String add_stock_type;

  const InventoryScreen({
    Key? key,
    required this.add_stock_type,
  }) : super(key: key);

  @override
  _InventoryScreenState createState() => _InventoryScreenState();
}
class _InventoryScreenState extends State<InventoryScreen>
    with WidgetsBindingObserver {
  bool isLoading = false;
  UserModel? loginData;
  String selectedFromBranchId = '';
  List<Map<String, dynamic>> selectedItems = [];
  List<Map<String, dynamic>> filteredInventoryList = [];
  String combinedSearchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadInit();
  }

  Future<void> loadInit() async {
    final LoginData = await SessionStorageService.getUserInfo();
    setState(() {
      loginData = LoginData;
    });

    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context, listen: false);
    await branchNotifier.loadBranches();

    final notifier = Provider.of<InventoryNotifier>(context, listen: false);
    selectedFromBranchId=loginData!.branchId.toString();
    setState(() => isLoading = true);
    await notifier.loadInventory(context,branchId:int.parse(selectedFromBranchId) );
    final defaultFilter = loginData?.employeeRole == 'Admin' &&
        selectedFromBranchId.isNotEmpty
        ? notifier.inventoryListByBranch
        : notifier.inventoryList.where((inventory) {
      return inventory['is_track_stock'] == 'Y';
    }).toList();

    setState(() {
      isLoading = false;
      filteredInventoryList = defaultFilter;
      selectedItems.clear(); // Ensure selectedItems is cleared again to reset quantities
    });
  }

  void _updateSelectedItem(Map<String, dynamic> item, num quantity) {
    setState(() {
      final existingIndex = selectedItems.indexWhere((i) => i['item_id'] == item['item_id']);

      if (existingIndex >= 0) {
        if (quantity > 0) {
          selectedItems[existingIndex]['quantity'] = quantity;
        } else {
          selectedItems.removeAt(existingIndex);
        }
      } else if (quantity > 0) {
        selectedItems.add({
          ...item,
          'quantity': quantity,
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<InventoryNotifier>(context);
    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context);
   double initialGrandTotal = selectedItems.fold(0.0, (sum, item) {
      // final costPrice = (item['cost_price'] as num?)?.toDouble() ?? 0.0;
      // final quantity = (item['quantity'] as num).toDouble();
      final costPrice = (double.parse(item['cost_price'].toString()));
      final quantity = (num.parse(item['quantity'] .toString())).toDouble();
      return sum + (costPrice * quantity);
    });
    return PublicScaffold(
      isLoading: isLoading,
title: widget.add_stock_type == 'stock_initialization' 
    ? 'initial_stock_entry'.tr 
    : 'Stock Purchase'.tr,      body: Column(
        children: [
          if (loginData?.employeeRole == 'Admin')
            CustomDropdown(
              labelText: 'select_branch'.tr,
              value: selectedFromBranchId,
              items: [
                {"id": "", "name": 'select_branch'.tr},
                ...(branchNotifier.branches).map(
                      (role) => {"id": "${role['branch_id']}", "name": "${role['branch_name']}"},
                ).toList(),
              ],
              onChanged: (value) async {
                setState(() {
                  selectedFromBranchId = value!;
                  isLoading = true;
                  selectedItems.clear(); // Clear selections when branch changes
                });

                if (value!.isNotEmpty) {
                  await notifier.loadInventory(context, branchId: int.parse(value));
                }

                setState(() => isLoading = false);
              },
            ),

          if ((loginData?.employeeRole == 'Admin' && selectedFromBranchId.isNotEmpty) || loginData?.employeeRole == 'Manager') ...[
            // Padding(
            //   padding: const EdgeInsets.all(1.0),
            //   child: SearchField(
            //     hintText: 'search_by_item_category_sku'.tr,
            //     backgroundColor: Colors.white,
            //     borderColor: Colors.blueGrey,
            //     borderRadius: 13.0,
            //     onChanged: (value) {
            //       setState(() {
            //         combinedSearchQuery = value.toLowerCase();
            //       });
            //     },
            //   ),
            // ),
            SearchWithQRField(
              items: loginData?.employeeRole == 'Admin' &&
                  selectedFromBranchId.isNotEmpty
                  ? notifier.inventoryListByBranch
                  : notifier.inventoryList.where((inventory) {
                return inventory['is_track_stock'] == 'Y';
              }).toList(),
              onFiltered: (List<Map<String, dynamic>> newFilteredList)async{
                setState(() {
                  filteredInventoryList = newFilteredList;
                });
              },
            ),
            Expanded(
              child: Builder(
                builder: (context) {
                  // final inventoryList = loginData?.employeeRole == 'Admin'
                  //     ? notifier.inventoryListByBranch
                  //     : notifier.inventoryList;
                  //
                  // final filteredInventoryList = inventoryList
                  //     .where((inventory) {
                  //   if (inventory['is_track_stock'] != 'Y') return false;
                  //   if (combinedSearchQuery.isEmpty) return true;
                  //
                  //   final query = combinedSearchQuery.toLowerCase();
                  //   final isNumericQuery = RegExp(r'^\d+$').hasMatch(combinedSearchQuery);
                  //
                  //   if (isNumericQuery) {
                  //     final sku = inventory['sku']?.toString() ?? '';
                  //     return sku == combinedSearchQuery;
                  //   } else {
                  //     final itemName = inventory['item_name']?.toString().toLowerCase() ?? '';
                  //     final categoryName = inventory['category_name']?.toString().toLowerCase() ?? '';
                  //     return itemName.contains(query) || categoryName.contains(query);
                  //   }
                  // }).toList();

                  if (filteredInventoryList.isEmpty) {
                    return NoDataFoundScreen(
                      imagePath: null,
                      title: 'no_inventory_found'.tr,
                      message: 'add_stock_track_msg'.tr,
                    );
                  }

                  return ListView.builder(
                    itemCount: filteredInventoryList.length,
                    itemBuilder: (context, index) {
                      final inventory = filteredInventoryList[index];
                      final selectedItem = selectedItems.firstWhere(
                            (item) => item['item_id'] == inventory['item_id'],
                        orElse: () => {'quantity': 0},
                      );

                      return InventoryCard(
                        inventory: inventory,
                        initialQuantity: selectedItem['quantity'],
                        onQuantityChanged: (quantity) {
                          _updateSelectedItem(inventory, quantity);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],

          if (selectedItems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child:
              CommonButton(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BulkUpdateScreen(
                        add_stock_type: widget.add_stock_type == 'stock_initialization'
                            ? 'stock_initialization'
                            : 'purchase',
                        selectedItems: selectedItems,
                        branchId: int.parse(selectedFromBranchId),
                      ),
                    ),
                  );

                  if (result != null && result['success'] == true) {
                    setState(() {
                      isLoading = true;
                      selectedItems.clear(); // Clear selected items after update
                    });

                    final notifier = Provider.of<InventoryNotifier>(context, listen: false);
                    await notifier.loadInventory(context, branchId: int.parse(selectedFromBranchId));

                    setState(() {
                      isLoading = false;
                      selectedItems.clear();
                    });
                  }
                },
                text: widget.add_stock_type == 'stock_initialization'
                    ?"Update Stock".tr + " (${selectedItems.length} ${'items'.tr})"
                    : "Continue Purchase".tr + " (${selectedItems.length} ${'items'.tr})",
              ),

// In InventoryScreen class - modify the navigation to BulkUpdateScreen and handle the result
//               CommonButton(
//                 onPressed: () async {
//                   final result = await Navigator.push(
//                     context,
//                       // stock_initialization purchase
//                     MaterialPageRoute(
//                       builder: (context) => BulkUpdateScreen(
//                         add_stock_type:   widget.add_stock_type == 'stock_initialization' ? 'stock_initialization': 'purchase',
//                         selectedItems: selectedItems,
//                         branchId: int.parse(selectedFromBranchId),
//                       ),
//                     ),
//                   );
//
//                   if (result != null && result['success'] == true) {
//                     // Reload data but maintain the selected branch
//                     setState(() {
//                       isLoading = true;
//                       selectedItems.clear(); // Clear selected items after update
//                     });
//
//                     final notifier = Provider.of<InventoryNotifier>(context, listen: false);
//                     await notifier.loadInventory(context, branchId: int.parse(selectedFromBranchId));
//
//                     setState(() {
//                       isLoading = false;
//                       selectedItems.clear(); // Ensure selectedItems is cleared again to reset quantities
//                     });
//                   }
//                 },
//                 text: "Update Stock (${selectedItems.length} items)",
//               ),
            ),
        ],
      ),
    );
  }
}
class InventoryCard extends StatefulWidget {
  final Map<String, dynamic> inventory;
  final num initialQuantity;
  final Function(num quantity) onQuantityChanged;

  const InventoryCard({
    Key? key,
    required this.inventory,
    this.initialQuantity = 0,
    required this.onQuantityChanged,
  }) : super(key: key);

  @override
  _InventoryCardState createState() => _InventoryCardState();
}
class _InventoryCardState extends State<InventoryCard> {
  late TextEditingController quantityController;
  late num quantity;

  @override
  void initState() {
    super.initState();
    quantity = widget.initialQuantity;
    quantityController = TextEditingController(text: quantity.toString());
  }

  @override
  void didUpdateWidget(covariant InventoryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuantity != widget.initialQuantity) {
      quantity = widget.initialQuantity;
      quantityController.text = quantity.toString();
    }
  }

  // void updateQuantity(int newQuantity) {
  //   if (newQuantity < 0 || newQuantity > widget.inventory['stock_quantity']) {
  //     return;
  //   }
  //
  //   setState(() {
  //     quantity = newQuantity;
  //     quantityController.text = quantity.toString();
  //   });
  //
  //   widget.onQuantityChanged(quantity);
  // }
  void updateQuantity(num newQuantity) {

    if (newQuantity < 0) {
      setState(() {
        quantity = 0;
        quantityController.text = "0";
      });
      return;
    }
    // if (newQuantity > 0) {
    setState(() {
      quantity = newQuantity;
      quantityController.text = quantity.toString();
    });

    widget.onQuantityChanged(quantity);
    // }
  }
  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: CustomImageWidget(
              height: 50,
              width: 50,
              fit: BoxFit.cover,
              imageUrl: widget.inventory['item_image'] != null
                  ? '${ApiConfig.ApiBaseURL+ ApiConfig.ApiSubPath + widget.inventory['item_image']}'
                  : '',
            ),
          ),
          const SizedBox(width: 16),

          // Item Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.inventory['item_name'] ?? 'item_name'.tr,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
_buildDetailText("Available".tr, "${widget.inventory['stock_quantity']} ${widget.inventory['stock_unit'] ?? 'units'.tr}"),
              ],
            ),
          ),

          // Quantity Controls
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove, color: Colors.red),
                onPressed: () => updateQuantity(quantity - 1),
              ),

              if (widget.inventory['stock_unit_data_type'] == "integer")
                Container(
                  width: 90,
                  child: IntegerInputField(
                    controller: quantityController,
                    label: "",
                    onSubmit: (amount) => updateQuantity(amount ?? 0),
                  ),
                )
              else
                Container(
                  width: 90,
                  child: NumericInputField(
                    controller: quantityController,
                    label: "",
                    onSubmit: (amount) => updateQuantity(amount ?? 0),
                  ),
                ),

              IconButton(
                icon: const Icon(Icons.add, color: Colors.green),
                onPressed: () => updateQuantity(quantity + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailText(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 14, color: Colors.black),
          children: [
            TextSpan(text: "$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}


class UpdateInventoryScreen extends StatefulWidget {
  final Map<String, dynamic> inventory;
  const UpdateInventoryScreen({Key? key, required this.inventory}) : super(key: key);

  @override
  _UpdateInventoryScreenState createState() => _UpdateInventoryScreenState();
}
class _UpdateInventoryScreenState extends State<UpdateInventoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final existingStockController = TextEditingController();
  final stockQuantityController = TextEditingController();
  final purchasePriceController = TextEditingController();
  final reasonController = TextEditingController();
  final vendorController = TextEditingController();
  final branchPriceController = TextEditingController();
  final reasonMenus = [
    {"id": "purchase", "name": 'stock_purchase'.tr},
    {"id": "stock_initialization", "name": 'initial_stock_entry'.tr},
    // {"id": "sale_return", "name": "Return from Customer"},
  ];
  List<Map<String, dynamic>> vendorList = [];
  String? initialStockQuantity;
  bool isLoading = false;
  bool isLoadingVendors = false; // Loading state for vendors

  String combinedSearchQuery = '';
  List<Map<String, dynamic>> inventoryList = [];
  List<Map<String, dynamic>> filteredInventoryList = [];

  @override
  void initState() {
    super.initState();
    stockQuantityController.text = '';
    existingStockController.text = widget.inventory['stock_quantity'].toString();
    purchasePriceController.text = widget.inventory['cost_price'].toString();
    initialStockQuantity = widget.inventory['stock_quantity'].toString();
    branchPriceController.text = widget.inventory['branch_price'].toString();
    // Fetch vendors on initialization
    fetchVendors();
    loadInventory();
  }

  Future<void> loadInventory() async {
    setState(() {
      isLoading = true;
    });
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await ApiService().get(
        endpoint: ApiBath.getInventoryItems2,
        queryParameters: {'branchId': LoginData?.branchId},
      );
      if (response['success'] == true) {
        inventoryList = (response['data'] as List).cast<Map<String, dynamic>>();
        filterInventory();
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to load inventory',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading inventory: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void filterInventory() {
    setState(() {
      filteredInventoryList = inventoryList.where((inventory) {
        final itemName = inventory['item_name']?.toString().toLowerCase() ?? '';
        final categoryName = inventory['category_name']?.toString().toLowerCase() ?? '';
        final query = combinedSearchQuery.toLowerCase();
        return inventory['is_track_stock'] == 'Y' &&
            (query.isEmpty || itemName.contains(query) || categoryName.contains(query));
      }).toList();
    });
  }

  String getReasonNameById(String id) {
    final reason = reasonMenus.firstWhere((element) => element["id"] == id, orElse: () => {"name": 'unknown_reason'.tr});
    return reason["name"]!;
  }

  Future<void> fetchVendors() async {
    setState(() => isLoadingVendors = true);
    try {
      final response = await ApiService().get(endpoint: ApiBath.listVendor);
      if (response['success'] == true) {
        final vendorsResponse = response['data'] as List<dynamic>;
        setState(() {
          vendorList = vendorsResponse.cast<Map<String, dynamic>>(); // vendorList with API data
        });
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to fetch vendors',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      setState(() => isLoadingVendors = false);
    }
  }

  Future<void> updateInventory() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    final addedStock = int.parse(stockQuantityController.text);
    final totalStock = int.parse(initialStockQuantity ?? "0") + addedStock;
    final purchasePrice = double.tryParse(purchasePriceController.text) ?? 0.0;
    final updatedStockQuantity = int.parse(initialStockQuantity ?? "0") + addedStock;
    final updateData = {
      "inventoryId": widget.inventory['inventory_id'],
      "stockQuantity": updatedStockQuantity,
      "branchPrice": double.parse(branchPriceController.text),
      "stockType": "in",
      "logType": "${reasonController.text}",
      "reason": getReasonNameById("${reasonController.text}"),
      "purchased_amount": purchasePrice,
      "vendor_id": vendorController.text,
    };

    try {
      final response = await ApiService().post(
        endpoint: ApiBath.updateInventory,
        data: updateData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Inventory updated successfully',
          type: ToastType.success,
        );
        InventoryNotifier notifier = Provider.of<InventoryNotifier>(context, listen: false);
        HomeNotifier homeNotifier = Provider.of<HomeNotifier>(context, listen: false);
        await notifier.loadInventory(context);
        await homeNotifier.fetchSalesItems(null);
        final loginData = await SessionStorageService.getUserInfo();
        if (loginData?.employeeRole == 'Admin') {
          await notifier.loadInventory(context, branchId: widget.inventory['branch_id']);
        }
        Navigator.pop(context);
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to update inventory',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      isLoading: isLoading || isLoadingVendors,
      title: 'update_inventory'.tr,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // CustomTextField2(
                //   controller: existingStockController,
                //   labelText: "Existing Stock",
                //   readOnly: true,
                //   keyboardType: TextInputType.number,
                // ),
                // const SizedBox(height: 16),
                // CustomTextField2(
                //   controller: stockQuantityController,
                //   keyboardType: TextInputType.number,
                //   labelText: "Adding Stock",
                //   validator: (value) {
                //     if (value == null || value.isEmpty) return 'required'.tr;
                //     if (double.tryParse(value) == null) return "Invalid number";
                //     return null;
                //   },
                // ),
                //sconst SizedBox(height: 16),
                CustomDropdown(
                  labelText: 'reason'.tr,
                  value: reasonController.text.isEmpty ? null : reasonController.text,
                  items: reasonMenus,
                  onChanged: (value) {
                    setState(() {
                      reasonController.text = value!;
                      if (reasonController.text != "purchase") {
                        vendorController.clear();
                        purchasePriceController.clear();
                      } else {
                        purchasePriceController.text = widget.inventory['cost_price'].toString();
                      }
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'reason_required'.tr;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                if (reasonController.text == "purchase")
                  CustomDropdown(
                    labelText: 'select_vendor'.tr,
                    value: vendorController.text.isEmpty ? null : vendorController.text,
                    items: isLoadingVendors
                        ? []
                        : [
                      {'id': ""},
                      {"name": 'select_vendor'.tr},
                      ...vendorList.map((vendor) {
                        return {
                          'id': vendor['vendor_id'].toString(),
                          'name': vendor['vendor_name'].toString(),
                        };
                      }).toList(),
                    ],
                    onChanged: (value) => setState(() => vendorController.text = value!),
                    validator: (value) {
                      if (reasonController.text == "purchase" && (value == null || value.isEmpty)) {
                        return 'vendor_required'.tr;
                      }
                      return null;
                    },
                  ),
                if (reasonController.text == "purchase")
                  const SizedBox(height: 16),
                if (reasonController.text == "purchase")
                  CustomTextField2(
                    controller: purchasePriceController,
                    keyboardType: TextInputType.number,
                    labelText: 'purchase_price'.tr,
                    validator: (value) {
                      if (reasonController.text == "purchase") {
                        if (value == null || value.isEmpty) return 'required'.tr;
                        if (double.tryParse(value) == null) return 'invalid_price'.tr;
                      }
                      return null;
                    },
                  ),
                if (reasonController.text == "purchase")
                  const SizedBox(height: 24),
                CommonButton(
                  onPressed: updateInventory,
text: "Save".tr,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
class BulkUpdateScreen extends StatefulWidget {
  final List<Map<String, dynamic>> selectedItems;
  final int branchId;
  final String add_stock_type;

  const BulkUpdateScreen({
    super.key,
    required this.selectedItems,
    required this.branchId,
    required this.add_stock_type,
  });

  @override
  _BulkUpdateScreenState createState() => _BulkUpdateScreenState();
}

class _BulkUpdateScreenState extends State<BulkUpdateScreen> {
  final _formKey = GlobalKey<FormState>();
  final vendorController = TextEditingController();
  final paidAmountController = TextEditingController();
  final paymentRemarksController = TextEditingController();

  // State Variables
  double _grandTotal = 0.0;
  double _currentPaidAmount = 0.0; // Track for real-time validation check
  String? _selectedPaymentType;
  bool isLoading = false;
  List<Map<String, dynamic>> vendorList = [];


  @override
  void initState() {
    super.initState();
    _calculateGrandTotal();
    if (widget.add_stock_type == "purchase") {
      // Use a single loading state for both vendors and payment methods
      _loadInitialData();
    }
    // Listen to changes in paid amount for real-time validation
    paidAmountController.addListener(_updatePaidAmountState);
  }

  @override
  void dispose() {
    paidAmountController.removeListener(_updatePaidAmountState);
    vendorController.dispose();
    paidAmountController.dispose();
    paymentRemarksController.dispose();
    super.dispose();
  }

  void _updatePaidAmountState() {
    // This method updates the state when the text field changes
    final newAmount = double.tryParse(paidAmountController.text) ?? 0.0;
    if (_currentPaidAmount != newAmount) {
      // Use setState only if the value actually changed to prevent excessive rebuilds
      setState(() {
        _currentPaidAmount = newAmount;
      });
    }
  }

  void _calculateGrandTotal() {
    _grandTotal = widget.selectedItems.fold(0.0, (sum, item) {
      final costPrice = double.tryParse(item['cost_price']?.toString() ?? '0.0') ?? 0.0;
      final quantity = double.tryParse(item['quantity']?.toString() ?? '0.0') ?? 0.0;
      return sum + (costPrice * quantity);
    });

    // Set paid amount to grand total initially, as usually the full amount is paid
    paidAmountController.text = _grandTotal.toStringAsFixed(2);
    _currentPaidAmount = _grandTotal;
  }

  Future<void> _loadInitialData() async {
    setState(() => isLoading = true); // Use main loading flag

    try {
      // 1. Load Vendors
      final vendorResponse = await ApiService().get(endpoint: ApiBath.listVendor);
      if (vendorResponse['success'] == true) {
        vendorList = (vendorResponse['data'] as List).cast<Map<String, dynamic>>();
      }

      // 2. Load Payment Methods using Provider
      if (mounted) {
        final paymentNotifier = Provider.of<PaymentReportNotifier>(context, listen: false);
        await paymentNotifier.loadPaymentMethods();
      }

    } catch (e) {
      ToastificationService.showToast(
        description: 'Failed to load initial data (Vendors/Payment Methods)',
        type: ToastType.danger,
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  String? _validatePaidAmount(String? value) {
    // if (value == null || value.isEmpty) return "Paid amount is required";
    if (value == null || value.isEmpty) return null;
    final amount = double.tryParse(value);
    if (amount == null || amount < 0) return "Invalid numerical amount".tr;

    // The key professional validation: Paid amount cannot exceed Grand Total
    if (amount > _grandTotal) {
      return "Paid amount (₹${amount.toStringAsFixed(2)}) cannot be greater than the Grand Total (₹${_grandTotal.toStringAsFixed(2)})";
    }

    return null;
  }


  Future<void> submitBulkUpdate() async {
    // Manually trigger validation checks
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);

    try {
      final loginData = await SessionStorageService.getUserInfo();

      // Recalculate paid amount from the controller text just before submission
      final paidAmount = double.tryParse(paidAmountController.text) ?? 0.0;

      // Construct payment details conditionally and robustly
      final bool isPurchase = widget.add_stock_type == "purchase";
      final bool requiresPaymentDetails = isPurchase && paidAmount > 0;

      final paymentDetails = requiresPaymentDetails
          ? {
        "paid_amount": paidAmount,
        "payment_method": _selectedPaymentType,
        "payment_remarks": paymentRemarksController.text.trim().isNotEmpty
            ? paymentRemarksController.text
            : null,
      }
          : {};

      Map<String, dynamic> requestData = {
        "vendor_id": isPurchase ? (int.tryParse(vendorController.text) ?? null) : null,
        "purchased_amount": isPurchase ? _grandTotal : 0.0,
        "userId": loginData?.userId,
        "company_key": loginData?.companyId,
        "branch_id": widget.branchId,
        "log_type": widget.add_stock_type,
        "reason": widget.add_stock_type,
        ...paymentDetails,
        "items": widget.selectedItems.map((item) => ({
          "item_id": item['item_id'],
          "stock_quantity": item['quantity'],
          // Optionally include cost price at the time of purchase for better tracking
          "cost_price": double.tryParse(item['cost_price']?.toString() ?? '0.0') ?? 0.0,
        })).toList(),
      };

      final response = await ApiService().post(
        endpoint: ApiBath.bulkUpdateInventory,
        data: requestData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
description: 'Stock updated successfully!'.tr,
          type: ToastType.success,
        );

        if (mounted) {
          // Use Future.microtask for clean Provider usage post-build/async
          Future.microtask(() async {
            final notifier = Provider.of<InventoryNotifier>(context, listen: false);
            await notifier.loadInventory(context, branchId: widget.branchId);

            Navigator.pop(context, {
              'branchId': widget.branchId.toString(),
              'success': true,
            });
          });
        }
      } else {
        ToastificationService.showToast(
          description: response['message'] ??  'Failed to update stock. Please check details.'.tr,
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
description: 'Critical Error'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Check if both vendors and payment methods are loaded before proceeding in purchase flow
    bool isDataReady = widget.add_stock_type != "purchase" || !isLoading;

    return PublicScaffold(
      isLoading: isLoading,
title: "Add Stock".tr + ": ${widget.add_stock_type == 'purchase' ? 'Purchase Order'.tr : 'Stock Initialization'.tr}",
      body: !isDataReady
          ? const Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
       child: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // --- 1. Selected Items Summary ---
            _buildSelectedItemsSummary(),

            const SizedBox(height: 24),
            // --- 2. Purchase-Specific Fields ---
            if (widget.add_stock_type == "purchase") ...[
              _buildVendorSelection(),
              const SizedBox(height: 16),
              _buildGrandTotalDisplay(),
              const SizedBox(height: 24),
              _buildPaymentSection(),
            ],

            const SizedBox(height: 32),
            // --- 3. Submit Button ---
            CommonButton(
              onPressed: submitBulkUpdate,
text: "Confirm & Update Stock".tr,
            ),
          ],
        ),
      ),
          ),
    );
  }

  // --- UI Builder Methods ---

  Widget _buildSelectedItemsSummary() {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             Text(
             "Items for Bulk Update".tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDarkColor,
              ),
            ),
            const Divider(height: 20, thickness: 1.5, color: Colors.black12),
            ...widget.selectedItems.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item['item_name'],
                      style: const TextStyle(fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    "${item['quantity']} ${item['stock_unit'] ?? 'Units'}",
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDarkColor,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildVendorSelection() {
    return CustomDropdown(
      labelText: 'select_vendor'.tr,
      value: vendorController.text.isEmpty ? null : vendorController.text,
      items: vendorList.map((vendor) => {
        "id": vendor['vendor_id'].toString(),
        "name": vendor['vendor_name'].toString(),
      }).toList(),
      onChanged: (value) => setState(() => vendorController.text = value!),
      validator: (value) {
        if (value == null || value.isEmpty) {
return "Please select a vendor for this purchase".tr;
        }
        return null;
      },
    );
  }

  Widget _buildGrandTotalDisplay() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryDarkColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primaryDarkColor, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
           Text(
            "PURCHASE GRAND TOTAL".tr,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDarkColor,
            ),
          ),
          Text(
            "₹ ${_grandTotal.toStringAsFixed(2)}",
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.successColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSection() {
    // Check state variable updated via listener
    final bool isPaid = _currentPaidAmount > 0;
    // Get payment methods from provider
    final paymentNotifier = Provider.of<PaymentReportNotifier>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         Text(
          "Payment Details".tr,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.primaryDarkColor),
        ),
        const Divider(),

        // Paid Amount
        CustomTextField2(
          controller: paidAmountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
labelText: "Paid Amount (Can be optional)".tr,
          onChanged: (value) {
            // Rebuilds the section to show/hide payment details and re-run validation
            // The listener ( _updatePaidAmountState ) already handles the setState
          },
          validator: _validatePaidAmount,
        ),

        // Conditional Payment Details
        if (isPaid) ...[
          const SizedBox(height: 16),
          // Payment Type
          CustomDropdown(
labelText: "Payment Type".tr,
            value: _selectedPaymentType,
            items: paymentNotifier.paymentMethods.map((method) => {
              "id": method['value'].toString(),
              "name": method['name'].toString(),
            }).toList(),
            onChanged: (value) => setState(() => _selectedPaymentType = value!),
            validator: (value) {
              if (isPaid && (value == null || value.isEmpty)) {
return "Please select a payment method".tr;
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          // Payment Remarks
          CustomTextField2(
            controller: paymentRemarksController,
            keyboardType: TextInputType.text,
labelText: "Payment Remarks (e.g., Cheque No, Ref ID)".tr,
          ),
        ],
      ],
    );
  }
}

class InventoryReadNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> inventoryList = [];
  List<Map<String,dynamic>> inventoryListByBranch =[];
  List<Map<String, dynamic>> loadInventoryListBasedOnCategory = [];

  // Load inventory list
  Future<void> loadInventory(BuildContext context, {int? branchId}) async {
    try {
      // inventoryListByBranch=[];
      // inventoryList=[];
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.get(endpoint: ApiBath.getInventoryItems2,queryParameters: {
        'branchId':branchId ?? LoginData?.branchId
      });

      // if(branchId !=null) {
      //   inventoryListByBranch =
      //       (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      // }
      // else {
        inventoryList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      // }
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
class InventoryManagementScreen extends StatefulWidget {
  @override
  _InventoryManagementScreenState createState() => _InventoryManagementScreenState();
}
class _InventoryManagementScreenState extends State<InventoryManagementScreen>
    with WidgetsBindingObserver {
  final ValueNotifier<bool> _isLoading = ValueNotifier(false);
  UserModel? _loginData;
  late String _selectedFromBranchId;
  final ValueNotifier<List<Map<String, dynamic>>> _filteredInventoryList = ValueNotifier([]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadInit();
    _checkConnectivity();
  }

  Future<void> loadInit() async {
    _loginData = await SessionStorageService.getUserInfo();
    _selectedFromBranchId = _loginData?.branchId.toString() ?? '';
    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context,listen: false);
    await branchNotifier.loadBranches();

    final notifier = Provider.of<InventoryNotifier>(context, listen: false);
    _isLoading.value = true;
    await notifier.loadInventory(context,branchId: int.parse(_selectedFromBranchId));

    final defaultFilter =  notifier.inventoryList.where((inventory) {
      return inventory['is_track_stock'] == 'Y';
    }).toList();

    _filteredInventoryList.value = defaultFilter;
    _isLoading.value = false;
}
  final ConnectivityService _connectivityService = ConnectivityService();
  bool isOffline = false;



  Future<void> _checkConnectivity() async {
    final result = await _connectivityService.checkConnectivity();
    setState(() {
      isOffline = result == ConnectivityResult.none;
    });
  }

  void _startListening() {
    _connectivityService.startListening(onConnectivityChanged: _onConnectivityChanged);
  }
  void _stopListening() {
    _connectivityService.stopListening();
  }

  Future<void> _onConnectivityChanged(List<ConnectivityResult>  result) async{
    setState(() {
      isOffline = result == (result.contains(ConnectivityResult.none));
    });
    // await loadInit();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startListening();
  }

  @override
  void dispose() {
    _stopListening();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    // Updated class name
    final notifier = Provider.of<InventoryNotifier>(context);
    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context);

    return PublicScaffold(
        isLoading: _isLoading.value,
title: "Inventory".tr,
        body: Column(
          children: [
            if (_loginData?.employeeRole == 'Admin')
              CustomDropdown(
                labelText: 'select_branch'.tr,
                value: _selectedFromBranchId,
                items: [
                  {"id": "", "name": 'select_branch'.tr},
                  ...(branchNotifier.branches).map(
                        (role) => {"id": "${role['branch_id']}", "name": "${role['branch_name']}"},
                  ).toList(),
                ],
                onChanged: (value) async {
                  setState(() {
                    _selectedFromBranchId = value!;
                    _isLoading.value = true;
                  });
                  if (value!.isNotEmpty) {
                    await notifier.loadInventory(context, branchId: int.parse(value));
                  }
                  setState(() { // Keep this for UI updates related to the dropdown's value
                    _selectedFromBranchId = value;
                    _isLoading.value = false;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
return 'Branch is required'.tr;
                  }
                  return null;
                },
              ),

            if (_selectedFromBranchId.isNotEmpty) ...[
              SearchWithQRField(
                items: _loginData?.employeeRole == 'Admin' && _selectedFromBranchId.isNotEmpty
                    ? notifier.inventoryListByBranch
                    : notifier.inventoryList.where((inventory) {
                  return inventory['is_track_stock'] == 'Y';
                }).toList(),
                onFiltered: (List<Map<String, dynamic>> newFilteredList) async {
                  setState(() {
                    _filteredInventoryList.value = newFilteredList;
                  });
                },
              ),
              // Padding(
              //   padding: const EdgeInsets.all(1.0),
              //   child: SearchField(
              //     hintText: 'Search by Item or Category or Sku',
              //     backgroundColor: Colors.white,
              //     borderColor: Colors.blueGrey,
              //     borderRadius: 13.0,
              //     onChanged: (value) {
              //       setState(() {
              //         combinedSearchQuery = value.toLowerCase();
              //       });
              //     },
              //   ),
              // ),

              Expanded(
                child: ValueListenableBuilder<List<Map<String, dynamic>>>(
                  valueListenable: _filteredInventoryList,
                  builder: (context, filteredList, child) {
                    // final inventoryList = _loginData?.employeeRole == 'Admin' &&
                    //     _selectedFromBranchId.isNotEmpty
                    //     ? notifier.inventoryListByBranch
                    //     : notifier.inventoryList;
                    //
                    // final filteredInventoryList = inventoryList.where((inventory) {
                    //   if (inventory['is_track_stock'] != 'Y') return false;
                    //   if (combinedSearchQuery.isEmpty) return true;
                    //
                    //   final query = combinedSearchQuery.toLowerCase();
                    //   final isNumericQuery = RegExp(r'^\d+$').hasMatch(combinedSearchQuery);
                    //
                    //   if (isNumericQuery) {
                    //     final sku = inventory['sku']?.toString() ?? '';
                    //     return sku == combinedSearchQuery; // Exact match for SKU
                    //   } else {
                    //     final itemName =
                    //         inventory['item_name']?.toString().toLowerCase() ?? '';
                    //     final categoryName =
                    //         inventory['category_name']?.toString().toLowerCase() ?? '';
                    //     return itemName.contains(query) || categoryName.contains(query);
                    //   }
                    // }).toList();

                    if (filteredList.isEmpty) {
                      return  NoDataFoundScreen(
                        imagePath: null, // You can provide a path if you have an image
                        title: 'no_inventory_found'.tr,
message: "Your inventory is currently empty. Add items to get started.".tr,
                      );
                    }

                    return ListView.builder(
                      itemCount: filteredList.length,
                      itemBuilder: (context, index) {
                        final inventory = filteredList[index];
                        return InventoryItemCard(
                          inventory: inventory,
                        );
                      },
                    );
                  }
                ),
              )

            ],

          ],
        ),
    );
  }
}
class InventoryItemCard extends StatelessWidget {
  final Map<String, dynamic> inventory;

  const InventoryItemCard({
    Key? key,
    required this.inventory,
    // Removed required this.onUpdate,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {

    return CustomCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: CustomImageWidget(
              height: 50,
              width: 50,
              fit: BoxFit.cover, imageUrl: inventory['item_image']!=null ?  '${ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + inventory['item_image'] ?? ''}' : '',
            ),
          ),
          const SizedBox(width: 16),
          // Item Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Item Name
                Text(
                  inventory['item_name'] ?? 'item_name'.tr,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                // Inventory Details
_buildDetailText("Stock Quantity".tr, inventory['stock_quantity'].toString()),
                // _buildDetailText("Branch Price", inventory['branch_price'].toString()),
                // _buildDetailText("Selling Price", inventory['selling_price'].toString()),
                // _buildDetailText("MRP", inventory['mrp'].toString()),
                // _buildDetailText("Cost Price", inventory['cost_price'].toString()),
              ],
            ),
          ),
          // Removed Edit Button IconButton
        ],
      ),
    );
  }

  Widget _buildDetailText(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 14, color: Colors.black),
          children: [
            TextSpan(
              text: "$label: ",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(
              text: value,
            ),
          ],
        ),
      ),
    );
  }
}

