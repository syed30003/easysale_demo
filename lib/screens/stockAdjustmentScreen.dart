
import 'dart:convert';
import '../DataStruncture/LoginData.dart';
import '../Providers/HomeProvider.dart';
import '../Services/connectivityService.dart';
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
import 'package:pos/config/language_provider.dart';

import 'package:flutter/foundation.dart';
import '../widgets/textBoxWidget.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../Services/toastService.dart';
import 'branchesScreen.dart';
import 'inventoryScreen.dart';
class StockAdjustmentScreen extends StatefulWidget {
  @override
  _StockAdjustmentScreenState createState() => _StockAdjustmentScreenState();
}

class _StockAdjustmentScreenState extends State<StockAdjustmentScreen>
    with WidgetsBindingObserver {
  bool isLoading = false;
  UserModel? loginData;
  String selectedFromBranchId = '';
  List<Map<String, dynamic>> selectedItems = [];
  final ConnectivityService _connectivityService = ConnectivityService();
  bool isOffline = false;
  List<Map<String,dynamic>> filteredInventoryList =[];
  String combinedSearchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadInit();
    _checkConnectivity();
  }

  Future<void> loadInit() async {
    final LoginData = await SessionStorageService.getUserInfo();
    setState(() => loginData = LoginData);

    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context, listen: false);
    await branchNotifier.loadBranches();
    selectedFromBranchId=loginData!.branchId.toString();
    setState(() => isLoading = true);
    // await notifier.loadInventory(context);
    final notifier = Provider.of<InventoryNotifier>(context, listen: false);
    await notifier.loadInventory(context,branchId: int.parse(selectedFromBranchId));
    final defaultFilter = loginData?.employeeRole == 'Admin' && selectedFromBranchId.isNotEmpty
        ? notifier.inventoryListByBranch
        : notifier.inventoryList.where((inventory) {
      return inventory['is_track_stock'] == 'Y'  && inventory['stock_quantity'] > 0;
    }).toList();

    setState(() {
      filteredInventoryList = defaultFilter;
      isLoading = false;
    });
    setState(() => isLoading = false);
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

  Future<void> _checkConnectivity() async {
    final result = await _connectivityService.checkConnectivity();
    setState(() => isOffline = result == ConnectivityResult.none);
  }

  void _startListening() {
    _connectivityService.startListening(onConnectivityChanged: _onConnectivityChanged);
  }

  void _stopListening() {
    _connectivityService.stopListening();
  }

  Future<void> _onConnectivityChanged(List<ConnectivityResult> result) async {
    setState(() => isOffline = result.contains(ConnectivityResult.none));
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
    final notifier = Provider.of<InventoryNotifier>(context);
    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context);

    return PublicScaffold(
      isLoading: isLoading,
      title: 'remove_stock'.tr,
      body: Column(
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
                  selectedItems.clear();
                });

                if (value!.isNotEmpty) {
                  await notifier.loadInventory(context, branchId: int.parse(value));
                }

                setState(() => isLoading = false);
              },
              validator: (value) {
                if (value == null || value.isEmpty) return 'Branch is required'.tr;
                return null;
              },
            ),

          if ((loginData?.employeeRole == 'Admin' && selectedFromBranchId.isNotEmpty) || loginData?.employeeRole == 'Manager')
            SearchWithQRField(
              items: loginData?.employeeRole == 'Admin' && selectedFromBranchId.isNotEmpty
                  ? notifier.inventoryListByBranch
                  : notifier.inventoryList.where((inventory) {
                return inventory['is_track_stock'] == 'Y' && inventory['stock_quantity'] > 0;
              }).toList(),
              onFiltered: (List<Map<String, dynamic>> newFilteredList)async{
                // setState(() {
                setState(() {
                  filteredInventoryList = newFilteredList;
                });
                // });
              },
            ),
            // SearchField(
            //   hintText: "Search by item or category or SKU",
            //   backgroundColor: Colors.white,
            //   borderColor: Colors.blueGrey,
            //   borderRadius: 13.0,
            //   onChanged: (value) {
            //     setState(() {
            //       combinedSearchQuery = value.toLowerCase();
            //     });
            //   },
            // ),

          if ((loginData?.employeeRole == 'Admin' && selectedFromBranchId.isNotEmpty) || loginData?.employeeRole == 'Manager')
            Expanded(
              child: Builder(
                builder: (context) {
                  // final inventoryList = loginData?.employeeRole == 'Admin'
                  //     ? notifier.inventoryListByBranch
                  //     : notifier.inventoryList;
                  //
                  // final filteredInventoryList = inventoryList
                  //     .where((inventory) => inventory['is_track_stock'] == 'Y' && inventory['stock_quantity'] > 0)
                  //     .where((inventory) {
                  //   final query = combinedSearchQuery;
                  //   if (query.isEmpty) return true;
                  //
                  //   final isNumericQuery = RegExp(r'^\d+$').hasMatch(query);
                  //   if (isNumericQuery) {
                  //     final sku = (inventory['sku'] ?? '').toString();
                  //     return sku == query;
                  //   } else {
                  //     final itemName = (inventory['item_name'] ?? '').toString().toLowerCase();
                  //     final categoryName = (inventory['category_name'] ?? '').toString().toLowerCase();
                  //     return itemName.contains(query) || categoryName.contains(query);
                  //   }
                  // })
                  //     .toList();

                  if (filteredInventoryList.isEmpty) {
                    return NoDataFoundScreen(
                      imagePath: null,
                      title: 'no_stock_found'.tr,
                      message: 'add_stock_msg'.tr,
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

                      return StockAdjustmentCard(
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

          if (selectedItems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: CommonButton(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BulkStockAdjustmentScreen(
                        selectedItems: selectedItems,
                        branchId: int.parse(selectedFromBranchId),
                      ),
                    ),
                  );

                  if (result != null && result['success'] == true) {
                    // Reload data while maintaining branch selection
                    setState(() {
                      isLoading = true;
                      selectedItems.clear();
                    });

                    final notifier = Provider.of<InventoryNotifier>(context, listen: false);
                    await notifier.loadInventory(context, branchId: int.parse(selectedFromBranchId));

                    setState(() => isLoading = false);
                  }
                },
text: "Adjust Stock".tr + " (${selectedItems.length} ${'items'.tr})",
              ),
            ),
        ],
      ),
    );
  }
}

class StockAdjustmentCard extends StatefulWidget {
  final Map<String, dynamic> inventory;
  final num initialQuantity;
  final Function(num quantity) onQuantityChanged;

  const StockAdjustmentCard({
    Key? key,
    required this.inventory,
    this.initialQuantity = 0,
    required this.onQuantityChanged,
  }) : super(key: key);

  @override
  _StockAdjustmentCardState createState() => _StockAdjustmentCardState();
}

class _StockAdjustmentCardState extends State<StockAdjustmentCard> {
  late TextEditingController quantityController;
  late num quantity;

  @override
  void initState() {
    super.initState();
    quantity = widget.initialQuantity;
    quantityController = TextEditingController(text: quantity.toString());
  }

  @override
  void didUpdateWidget(covariant StockAdjustmentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuantity != widget.initialQuantity) {
      quantity = widget.initialQuantity;
      quantityController.text = quantity.toString();
    }
  }

  void updateQuantity(num newQuantity) {
    if (newQuantity > widget.inventory['stock_quantity']) {
      return;
    }
    if (newQuantity < 0) {
      setState(() {
        quantity = 0;
        quantityController.text = "0";
      });
      return;
    }

    setState(() {
      quantity = newQuantity;
      quantityController.text = quantity.toString();
    });

    widget.onQuantityChanged(quantity);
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
                  ? '${ApiConfig.ApiBaseURL}${ApiConfig.ApiSubPath}${widget.inventory['item_image']}'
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
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                _buildDetailText(
                    'available'.tr,
                    "${widget.inventory['stock_quantity']} ${widget.inventory['stock_unit'] ?? 'units'}"
                ),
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

              // Container(
              //   width: 60,
              //   child: IntegerInputField(
              //     controller: quantityController,
              //     label: "",
              //     onSubmit: (amount) => updateQuantity(amount ?? 0),
              //   ),
              // ),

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
            TextSpan(
                text: "$label: ",
                style: const TextStyle(fontWeight: FontWeight.bold)
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class BulkStockAdjustmentScreen extends StatefulWidget {
  final List<Map<String, dynamic>> selectedItems;
  final int branchId;

  const BulkStockAdjustmentScreen({
    Key? key,
    required this.selectedItems,
    required this.branchId,
  }) : super(key: key);

  @override
  _BulkStockAdjustmentScreenState createState() => _BulkStockAdjustmentScreenState();
}

class _BulkStockAdjustmentScreenState extends State<BulkStockAdjustmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final reasonController = TextEditingController();
  bool isLoading = false;

  final reasonMenus = [
    // {"id": "damage", "name": "Damage"},
    {"id": "stock_take", "name": 'stock_take'.tr},
    {"id": "loss", "name": 'loss'.tr},
    // {"id": "other", "name": "Other"},
  ];

  Future<void> submitBulkAdjustment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final loginData = await SessionStorageService.getUserInfo();
      final requestData = {
        "userId": loginData?.userId,
        "company_key": loginData?.companyId,
        "branch_id": widget.branchId,
        "log_type": "adjustment",
        "reason": reasonController.text,
        "items": widget.selectedItems.map((item) => ({
          "item_id": item['item_id'],
          "stock_quantity": item['quantity'],
        })).toList(),
      };

      final response = await ApiService().post(
        endpoint: ApiBath.bulkUpdateInventory,
        data: requestData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
description: 'Stock Removed successfully'.tr,
          type: ToastType.success,
        );

        // Return success status to previous screen
        Navigator.pop(context, {
          'branchId': widget.branchId.toString(),
          'success': true,
        });
      } else {
        ToastificationService.showToast(
description: response['message'] ?? 'Failed to adjust stock'.tr,
          type: ToastType.warning,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error during bulk stock adjustment: $e');
      }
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
      isLoading: isLoading,
      title: 'remove_stock'.tr,
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: CustomCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                       Text(
                        'selected_items'.tr,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildTotalItemsBadge(widget.selectedItems.length),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.builder(
                          itemCount: widget.selectedItems.length,
                          itemBuilder: (context, index) {
                            final item = widget.selectedItems[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item['item_name'],
                                      style: const TextStyle(
                                        fontSize: 17,
                                        color: Colors.black87,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    "-${item['quantity']} ${item['stock_unit'] ?? 'units'}",
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.red.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
              ),
            ),

            const SizedBox(height: 20),

            // Reason Selection
            CustomDropdown(
              labelText: 'select_reason'.tr,
              value: reasonController.text.isEmpty ? null : reasonController.text,
              items: reasonMenus,
              onChanged: (value) => setState(() => reasonController.text = value!),
              validator: (value) {
                if (value == null || value.isEmpty) return 'please_select_reason'.tr;
                return null;
              },
            ),

            const SizedBox(height: 24),

            // Submit Button
            CommonButton(
              onPressed: submitBulkAdjustment,
              text: 'continue_label'.tr,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalItemsBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        "Total".tr + ": $count ${'items'.tr}",
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      ),
    );
  }
}

class CustomCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const CustomCard({super.key, required this.child, this.padding = const EdgeInsets.all(12)});
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0, // Flat design
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}


