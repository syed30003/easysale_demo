
import 'dart:async';
import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/Providers/AuthProvider.dart';
import 'package:pos/Providers/HomeProvider.dart';
import 'package:pos/config/AssetsPath.dart';
import 'package:pos/config/apiConfig.dart';
import 'package:pos/config/const.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/screens/inventoryScreen.dart';
import '../Services/apiService.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import '../config/AppColors.dart';
import 'package:pos/config/language_provider.dart';

import '../config/Approutes.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/headerWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/scannerWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:provider/provider.dart';
import '../widgets/CommonWidget.dart';
import 'branchesScreen.dart';
// import 'cardScreen.dart';
import 'cardScreen.dart';
import 'item_Screen.dart';

class StockTransferScreen extends StatefulWidget {
  @override
  _StockTransferScreen createState() => _StockTransferScreen();
}
class _StockTransferScreen extends State<StockTransferScreen> {
  Map<String, dynamic>? selectedBranch;
  List<Map<String,dynamic>> selectedItemsToTransfer=[];
  String selectedFromBranchId='';
  UserModel? loginData = null;
  bool isLoading =false;
  bool isReasonEnabled = false; // Tracks whether the reason and save button are enabled
  List<Map<String,dynamic>> filteredInventoryList =[];
  String combinedSearchQuery = '';
  @override
  void initState() {
    super.initState();
    // Using post-frame callback to safely access context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    setState(() => isLoading = true);

    final userData = await SessionStorageService.getUserInfo();
    if (!mounted) return;
    setState(() {
      loginData = userData;
    });

    final inventoryNotifier = context.read<InventoryNotifier>();

    if (userData?.employeeRole == 'Manager') {

      
      selectedFromBranchId = userData!.branchId.toString();
      await inventoryNotifier.loadInventory(context);
      await _initializeSelectedItems();
    } else {
      await context.read<BranchNotifier>().loadBranches();
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _initializeSelectedItems() async {
    if (loginData == null) await _loadInitialData();
    if (!mounted) return;

    final inventoryNotifier = context.read<InventoryNotifier>();
    List<Map<String, dynamic>> inventoryList =
        loginData?.employeeRole == 'Manager'
            ? inventoryNotifier.inventoryList
            : inventoryNotifier.inventoryListByBranch;

    // selectedFromBranchId = loginData!.branchId.toString();

    final itemsWithQuantity = inventoryList.map((item) {
      return {...item, 'quantity': 0};
    }).toList();

    setState(() {
      selectedItemsToTransfer = itemsWithQuantity;
      filteredInventoryList = itemsWithQuantity
          .where((inventory) => inventory['is_track_stock'] == 'Y')
          .toList();
    });
  }

  Future<void> _handleBranchSelection(Map<String, dynamic>? branch) async {
    if (branch == null) return;

    final loginData = await SessionStorageService.getUserInfo();
    final inventoryNotifier = context.read<InventoryNotifier>();

    setState(() => selectedBranch = branch);

    final itemsToTransfer = selectedItemsToTransfer
        .where((item) => (item['quantity'] ?? 0) > 0)
        .toList();

    if (itemsToTransfer.isNotEmpty) {
      final List<Map<String, dynamic>> updates = itemsToTransfer.map((item) {
        return {
          "itemId": item['item_id'],
          "quantity": item['quantity'],
        };
      }).toList();

      try {
        setState(() => isLoading = true);
        final apiService = ApiService();
        final response = await apiService.post(
          endpoint: ApiBath.bulkStockTransfer,
          data: {
            "sourceBranchId": selectedFromBranchId,
            "destinationBranchId": branch['branch_id'],
            "updates": updates,
            "reason": "Urgent transfer",
            "userId": loginData?.employeeId,
          },
          isFormData: false,
        );
        if (!mounted) return;

        if (response != null && response['success'] == true) {
          ToastificationService.showAlert(
"Stock transfer completed for all items.".tr, "Success!".tr
);

          if (loginData?.employeeRole == 'Manager') {
            await _loadInitialData();
          } else {
            await _loadInitialData();
            await inventoryNotifier.loadInventory(context,
                branchId: int.parse(selectedFromBranchId));
          }
          await _initializeSelectedItems();
        } else {
          final errorMessage =
              response?['message'] ?? "Stock transfer failed. Please try again.";
          ToastificationService.showToast(
            description: errorMessage,
            type: ToastType.warning,
          );
        }
      } catch (e) {
        if (kDebugMode) {
          print("Error during bulk stock transfer: $e");
        }
        ToastificationService.showToast(
          description: "An error occurred during the transfer.",
          type: ToastType.danger,
        );
      } finally {
        if (mounted) {
          setState(() => isLoading = false);
        }
      }
    } else {
      ToastificationService.showToast(
        description: "No items with a quantity greater than zero to transfer.",
        type: ToastType.warning,
      );
    }
  }

  void _onBranchChanged(String? value) async {
    if (value == null || value.isEmpty) {
      setState(() {
        selectedFromBranchId = '';
        filteredInventoryList = [];
        selectedItemsToTransfer = [];
      });
      return;
    }

    setState(() {
      selectedFromBranchId = value;
      isLoading = true;
    });

    try {
      await context
          .read<InventoryNotifier>()
          .loadInventory(context, branchId: int.parse(value));
      await _initializeSelectedItems();
    } catch (e) {
      if (kDebugMode) {
        print("Error on branch change: $e");
      }
      // Optionally show a toast or message
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _onQuantityChanged(int index, num newQuantity) {
    final item = filteredInventoryList[index];
    if (newQuantity >= 0 && newQuantity <= item['stock_quantity']) {
      setState(() {
        item['quantity'] = newQuantity;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newQuantity < 0
                ? 'quantity_negative'.tr
                : "Quantity exceeds available stock (${item['stock_quantity']}).",
          ),
        ),
      );
      }
  }

  @override
  Widget build(BuildContext context) {
    final isEnableTransferButton = selectedItemsToTransfer.any((item) => (item['quantity'] ?? 0) > 0);
    return PublicScaffold(
      title: 'stock_transfer'.tr,
      isLoading: isLoading,
      body: Column(
        children: [
          if(loginData?.employeeRole =='Admin')
            CustomDropdown(
              labelText: 'select_source_branch'.tr,
              value: selectedFromBranchId,
              items:[
                 {"id": "", "name": 'select_source_branch'.tr},
                ...context.watch<BranchNotifier>().branches.map(
                    (role) {
                  return {"id": "${role['branch_id']}", "name": "${role['branch_name']}"
                  };
                },
              ).toList()],
              onChanged: _onBranchChanged,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Branch is required'.tr;
                }
                return null;
              },
            ),
          // Added search fields here
          if((loginData?.employeeRole == 'Admin' && selectedFromBranchId.isNotEmpty) || loginData?.employeeRole == 'Manager') ...[
            SearchWithQRField(
              items: selectedItemsToTransfer.where((inventory) {
                return inventory['is_track_stock'] == 'Y';
              }).toList(),
              onFiltered: (List<Map<String, dynamic>> newFilteredList){
                setState(() {
                  filteredInventoryList = newFilteredList;
                });
              },
            ),
          ],

          Expanded(
            child: (loginData?.employeeRole == 'Admin' && selectedFromBranchId.isNotEmpty) || loginData?.employeeRole == 'Manager'
                ? Builder(
                    builder: (context) {
                      if (filteredInventoryList.isEmpty) {
                        return  NoDataFoundScreen(
                          imagePath: null,
                          title: 'no_stock_available'.tr,
                          message: 'no_stock_transfer_msg'.tr,
                        );
                      }

                      return ListView.builder(
                        itemCount: filteredInventoryList.length,
                        itemBuilder: (context, index) {
                          final item = filteredInventoryList[index];
                          return TransferItemCard(
                            key: ValueKey(item['item_id']), // Add a key for efficiency
                            item: item,
                            onQuantityChanged: (newQuantity) => _onQuantityChanged(index, newQuantity),
                          );
                        },
                      );
                    },
                  )
                : const SizedBox.shrink(), // Use SizedBox.shrink instead of Container()
          ),
          Container(
            padding: const EdgeInsets.all(9.0),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.lightGrey, width: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommonButton(
                  onPressed: isEnableTransferButton
                      ? () async{
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SelectBranchScreen(
                                selectedItems: selectedItemsToTransfer,
                                onBranchSelected: _handleBranchSelection,
                                excludedBranchId: selectedFromBranchId,
                              ),
                            ),
                          );
                        }
                      : null,
                  text: 'transfer'.tr,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}




class TransferItemCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final Function(num) onQuantityChanged;

  const TransferItemCard({
    Key? key,
    required this.item,
    required this.onQuantityChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final quantityController = TextEditingController(text: item['quantity'].toString());

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CustomImageWidget(
                imageUrl: ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath +  ApiConfig.ApiSubPath +'${item['item_image'] ?? ''}',
                width: 40,
                height: 40,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['item_name'],
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['stock_quantity'] > 0
                        ? "Available Stock: ${item['stock_quantity']}"
                        : 'out_of_stock'.tr,
                    style: TextStyle(
                      fontSize: 12,
                      color: item['stock_quantity'] > 0 ? Colors.grey : Colors.red,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, color: Colors.red),
                      onPressed: (item['quantity'] ?? 0) > 0
                          ? () => onQuantityChanged(item['quantity'] - 1)
                          : null,
                    ),
                    if (item['stock_unit_data_type'] == "integer")
                      Container(
                        width: 90,
                        child: IntegerInputField(
                          controller: quantityController,
                          label: "",
                          onSubmit: (amount) async {
                            onQuantityChanged(amount);
                                                    },
                        ),
                      )
                    else
                      Container(
                        width: 90,
                        child: NumericInputField(
                          controller: quantityController,
                          label: "",
                          onSubmit: (amount) async {
                            onQuantityChanged(amount);
                                                    },
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.add, color: Colors.green),
                      onPressed: (item['quantity'] ?? 0) < item['stock_quantity']
                          ? () => onQuantityChanged(item['quantity'] + 1)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SelectBranchScreen extends StatefulWidget {
  final List<Map<String, dynamic>> selectedItems;
  final Function(Map<String, dynamic>?) onBranchSelected;
  final String? excludedBranchId; // Add excluded branch ID as a parameter

  const SelectBranchScreen({
    Key? key,
    required this.selectedItems,
    required this.onBranchSelected,
    this.excludedBranchId, // Nullable parameter
  }) : super(key: key);

  @override
  _SelectBranchScreenState createState() => _SelectBranchScreenState();
}
class _SelectBranchScreenState extends State<SelectBranchScreen> {
  bool isLoading = false;
  TextEditingController searchController = TextEditingController();
  List<Map<String, dynamic>> filteredBranches = [];
  Map<String, dynamic>? selectedBranch;

  @override
  void initState() {
    super.initState();
    _loadBranches();
    searchController.addListener(_filterBranches);
  }

  Future<void> _loadBranches() async {
    final LoginData = await SessionStorageService.getUserInfo();
    BranchNotifier notifier = Provider.of<BranchNotifier>(context, listen: false);

    setState(() {
      isLoading = true;
    });

    await notifier.loadBranches();

    final excludedBranchId = widget.excludedBranchId ?? LoginData?.branchId; // Use provided ID or default to user's branch

    setState(() {
      isLoading = false;
      filteredBranches = notifier.branches
          .where((branch) => branch['branch_id'] != int.parse(excludedBranchId.toString())) // Exclude the provided branch ID
          .toList();
    });
  }



  Future<void> _filterBranches() async {
    final LoginData = await SessionStorageService.getUserInfo();

    final query = searchController.text.toLowerCase();
    BranchNotifier notifier = Provider.of<BranchNotifier>(context, listen: false);
    // final excludedBranchId = widget.excludedBranchId; // Use the excluded branch ID
    final excludedBranchId = widget.excludedBranchId ?? LoginData?.branchId; // Use provided ID or default to user's branch

    setState(() {
      filteredBranches = notifier.branches
          .where((branch) =>
      branch['branch_id'] != int.parse(excludedBranchId.toString()) && // Exclude provided branch ID
          ((branch['branch_name'] ?? '').toLowerCase().contains(query) ||
              (branch['branch_code'] ?? '').toLowerCase().contains(query)))
          .toList();
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: 'select_branch_transfer'.tr,
      isOfflineScreen: true,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Search Field
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextField(
                controller: searchController,
                decoration: InputDecoration(
                  labelText: 'search_branch'.tr,
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),

            // Branch List with fixed height
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                // height: double.minPositive, // You can adjust this height
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredBranches.isEmpty
                    ?  Center(child: Text('no_branches_found'.tr))
                    : Column(
                  children: List.generate(
                    filteredBranches.length,
                        (index) {
                      final branch = filteredBranches[index];
                      return RadioListTile<Map<String, dynamic>>(
                        value: branch,
                        groupValue: selectedBranch,
                        onChanged: (value) {
                          setState(() {
                            selectedBranch = value;
                          });
                        },
                        title: Text(branch['branch_name'] ?? 'branch_name_label'.tr),
                        subtitle: Text(branch['branch_code'] ?? 'branch_code'.tr),
                      );
                    },
                  ),
                )

              ),
            ),

            const SizedBox(height: 12),

            // Selected Items Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // const Text(
                  //   "Transferring items",
                  //   style: TextStyle(
                  //     fontSize: 20,
                  //     fontWeight: FontWeight.bold,
                  //     color: Colors.black,
                  //   ),
                  // ),
                  // const SizedBox(height: 12),

                  // Show Total Count
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
"No. of items to transfer".tr + ": ${widget.selectedItems.where((item) => (item['quantity'] ?? 0) > 0).length}",
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // List of Adjustments (quantity > 0 only)
                  ...widget.selectedItems
                      .where((item) => (item['quantity'] ?? 0) > 0)
                      .map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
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
                  )),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Continue Button
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: CommonButton(
                onPressed: selectedBranch == null || isLoading
                    ? null
                    : () async {
                  setState(() {
                    isLoading = true;
                  });
                  await widget.onBranchSelected(selectedBranch!);
                  setState(() {
                    isLoading = false;
                  });
                  Navigator.pop(context);
                },
                text: isLoading ? 'transferring'.tr : 'confirm_transfer'.tr,
              ),
            ),
          ],
        ),
      ),
    );
  }

// Widget build(BuildContext context) {
  //   return PublicScaffold(
  //     title: 'select_branch_transfer'.tr,
  //     isOfflineScreen: true,
  //     body:SingleChildScrollView(child:
  //     Column(
  //       children: [
  //         // Search Field
  //         Padding(
  //           padding: const EdgeInsets.all(8.0),
  //           child: TextField(
  //             controller: searchController,
  //             decoration: InputDecoration(
  //               labelText: 'search_branch'.tr,
  //               prefixIcon: const Icon(Icons.search),
  //               border: OutlineInputBorder(
  //                 borderRadius: BorderRadius.circular(8),
  //               ),
  //             ),
  //           ),
  //         ),
  //         // Branch List
  //         Expanded(
  //           child: isLoading
  //               ? const Center(child: CircularProgressIndicator())
  //               : filteredBranches.isEmpty
  //               ? const Center(child: Text('no_branches_found'.tr))
  //               : ListView.builder(
  //             physics: ScrollPhysics,
  //             itemCount: filteredBranches.length,
  //             itemBuilder: (context, index) {
  //               final branch = filteredBranches[index];
  //               return RadioListTile<Map<String, dynamic>>(
  //                 value: branch,
  //                 groupValue: selectedBranch,
  //                 onChanged: (value) {
  //                   setState(() {
  //                     selectedBranch = value;
  //                   });
  //                 },
  //                 title: Text(branch['branch_name'] ?? 'branch_name_label'.tr),
  //                 subtitle: Text(branch['branch_code'] ?? 'branch_code'.tr),
  //               );
  //             },
  //           ),
  //         ),
  //         Column(
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             const Text(
  //               "Selected Items",
  //               style: TextStyle(
  //                 fontSize: 20,
  //                 fontWeight: FontWeight.bold,
  //                 color: Colors.black,
  //               ),
  //             ),
  //             const SizedBox(height: 12),
  //
  //             // Show Total Count
  //             Container(
  //               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  //               decoration: BoxDecoration(
  //                 color: Colors.grey.shade200,
  //                 borderRadius: BorderRadius.circular(8),
  //               ),
  //               child: Text(
  //                 "Total: ${widget.selectedItems.length} items",
  //                 style: const TextStyle(
  //                   fontSize: 14,
  //                   fontWeight: FontWeight.w500,
  //                   color: Colors.black87,
  //                 ),
  //               ),
  //             ),
  //
  //             const SizedBox(height: 12),
  //
  //             // List of Adjustments
  //             ...widget.selectedItems.map((item) => Padding(
  //               padding: const EdgeInsets.symmetric(vertical: 8),
  //               child: Row(
  //                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //                 children: [
  //                   Expanded(
  //                     child: Text(
  //                       item['item_name'],
  //                       style: const TextStyle(
  //                         fontSize: 17,
  //                         color: Colors.black87,
  //                       ),
  //                       overflow: TextOverflow.ellipsis,
  //                     ),
  //                   ),
  //                   Text(
  //                     "-${item['quantity']} ${item['stock_unit'] ?? 'units'}",
  //                     style: TextStyle(
  //                       fontSize: 15,
  //                       fontWeight: FontWeight.w600,
  //                       color: Colors.red.shade600,
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             )),
  //           ],
  //         ),
  //         // Continue Button
  //         Padding(
  //           padding: const EdgeInsets.all(8.0),
  //           child: CommonButton(
  //             onPressed: selectedBranch == null || isLoading
  //                 ? null // Disable the button if no branch is selected or loading
  //                 : () async {
  //               setState(() {
  //                 isLoading = true;
  //               });
  //               await widget.onBranchSelected(selectedBranch!); // Pass the selected branch
  //               setState(() {
  //                 isLoading = false;
  //               });
  //               Navigator.pop(context); // Close the screen
  //             },
  //             text: isLoading ? 'transferring'.tr : "Transfer Stock",
  //           ),
  //         ),
  //       ],
  //     ),)
  //   );
  // }
}