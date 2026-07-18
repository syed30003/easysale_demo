import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:provider/provider.dart';
import '../../DataStruncture/LoginData.dart';
import '../../Services/apiService.dart';
import '../../Services/storageService.dart';
import '../../config/apiConfig.dart';
import '../../widgets/FilterWidget.dart';
import '../../widgets/buttonsWidget.dart';
import '../../widgets/scannerWidget.dart';
import '../branchesScreen.dart';
import 'package:pos/Services/toastService.dart'; // Assuming this exists for ToastService
import 'package:pos/config/AppColors.dart';
import 'package:pos/config/language_provider.dart';
// Assuming this exists for PublicScaffold
class BranchItemNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _originalItems = [];
  bool _isSaving = false;
  List<String> _selectedBranchId = [""];
  List<String> _selectedItemId = [""];
  List<Map<String, dynamic>> filteredInventoryList = [];
  bool _hasChanges = false;

  final Map<String, TextEditingController> _quantityControllers = {};
  final Map<String, TextEditingController> _priceControllers = {};

  // Getters
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  List<Map<String, dynamic>> get items => _items;
  List<String> get selectedBranchId => _selectedBranchId;
  List<String> get selectedItemId => _selectedItemId;

  // Setter for selectedBranchId that triggers a data fetch.

  set selectedItemId(List<String> itemId) {
    _selectedItemId = itemId;
    fetchBranchItems();
  }

  void setHasChanges(bool value) {
    if (_hasChanges != value) {
      _hasChanges = value;
      notifyListeners();
    }
  }

  void setSelectedBranchId(List<String> branchId) {
    _selectedBranchId = branchId;
    fetchBranchItems();
  }

  void disposeControllers() {
    _quantityControllers.forEach((key, controller) => controller.dispose());
    _priceControllers.forEach((key, controller) => controller.dispose());
    _quantityControllers.clear();
    _priceControllers.clear();
  }
  /// Calculates the state of the "select all" checkbox.
  /// Returns `true` if all items are assigned, `false` if none are, and `null` otherwise.
  bool? get isAllSelected {
    if (filteredInventoryList.isEmpty) return false;
    final assignedCount = filteredInventoryList.where((item) => item['isAssigned'] == true).length;
    if (assignedCount == filteredInventoryList.length) {
      return true;
    } else if (assignedCount == 0) {
      return false;
    }
    return null; // Indeterminate state
  }

  /// Toggles the 'isAssigned' status for all items and handles indeterminate state.
  void toggleSelectAll(bool? value) {
    if (value == null) {
      // If the user taps the indeterminate checkbox, select all.
      value = true;
    }

    for (var item in filteredInventoryList) {
      item['isAssigned'] = value;
      // Also update the price if an item is being assigned for the first time
      if (value == true) {
        final currentBranchId = _selectedBranchId.isNotEmpty ? _selectedBranchId.first : '';
        final compositeKey = '${item['item_id']}_$currentBranchId';
        final currentPrice = double.tryParse(_priceControllers[compositeKey]?.text ?? '0.0') ?? 0.0;
        if (currentPrice <= 0) {
          final mrp = double.tryParse(item['mrp']?.toString() ?? '0.0') ?? 0.0;
          _priceControllers[compositeKey]?.text = mrp.toStringAsFixed(2);
        }
      }
    }
    setHasChanges(true);
  }
  // Fetches items for the selected branch from the API.
  Future<void> fetchBranchItems() async {
    try {
      _isLoading = true;
      final loginData = await SessionStorageService.getUserInfo();
      String? branchId;
      if (loginData?.employeeRole == 'Admin' || loginData?.employeeRole == 'Admin 2') {
        branchId = selectedBranchId.map((e) => e.toString()).join(',');
      } else {
        branchId = loginData?.branchId.toString();
      }

      if (branchId != null && branchId.isEmpty) {
        _selectedBranchId = [loginData?.branchId.toString() ?? ''];
        branchId = loginData?.branchId.toString();
      }

      final response = await _apiService.get(
        endpoint: ApiBath.getBranchItems,
        queryParameters: {
          'branch_id': _selectedBranchId,
        },
      );

      List<Map<String, dynamic>> rawItems =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      _items = rawItems.map((item) {
        final isAssigned = item['inventory_id'] != null && item['inventory_status'] == 'A';
        return {
          ...item,
          'isAssigned': isAssigned,
          'stockQuantity': int.tryParse(item['stock_quantity']?.toString() ?? '0') ?? 0,
          'branchPrice': double.tryParse(item['branch_price']?.toString() ?? '0') ?? 0.0,
        };
      }).toList();

      // Creates a deep copy of the items from the API.
      // This helps in detecting changes made in the UI.
      _originalItems = _items.map((item) => Map<String, dynamic>.from(item)).toList();
      filteredInventoryList = _items.map((item) => Map<String, dynamic>.from(item)).toList();

      disposeControllers();
      // Use a composite key for controllers to handle multiple branches correctly.
      final currentBranchId = _selectedBranchId.isNotEmpty ? _selectedBranchId.first : '';
      for (var item in _items) {
        final compositeKey = '${item['item_id']}_$currentBranchId';
        _quantityControllers[compositeKey] = TextEditingController(text: item['stockQuantity'].toString());
        _priceControllers[compositeKey] = TextEditingController(text: item['branchPrice'].toStringAsFixed(2));
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Saves the updated item assignments and stock quantities to the backend.
  Future<void> saveUpdates() async {
    if (_selectedBranchId.isEmpty) {
      ToastificationService.showAlert('Please select a branch first.'.tr, '');
      return;
    }
    _isSaving = true;
    notifyListeners();

    // Use the current branch ID to get values from the correct controllers.
    final currentBranchId = _selectedBranchId.first;

    try {
      final loginData = await SessionStorageService.getUserInfo();
      final companyKey = loginData?.companyId;
      final userId = loginData?.employeeId;

      final List<Map<String, dynamic>> changedItems = [];

      for (var item in filteredInventoryList) {
        // Use the correct composite key here to match the one used to create controllers.
        final compositeKey = '${item['item_id']}_$currentBranchId';
        // Finds the original item from the deep copy.
        final originalItem = _originalItems.firstWhere(
              (original) => original['item_id'] == item['item_id'],
          orElse: () => {},
        );

        final originalIsAssigned = originalItem['isAssigned'] as bool? ?? false;
        final originalStockQuantity = originalItem['stockQuantity'] as int? ?? 0;
        final originalBranchPrice = originalItem['branchPrice'] as double? ?? 0.0;

        // Get current values from controllers
        final currentStockQuantity = int.tryParse(_quantityControllers[compositeKey]?.text ?? '0') ?? 0;
        final currentBranchPrice = double.tryParse(_priceControllers[compositeKey]?.text ?? '0.0') ?? 0.0;

        // Check for changes
        // Now, compare the updated item from the UI with the original.
        final hasAssignmentChanged = item['isAssigned'] != originalIsAssigned;
        final hasStockQuantityChanged = currentStockQuantity != originalStockQuantity;
        final hasBranchPriceChanged = currentBranchPrice != originalBranchPrice;

        if (hasAssignmentChanged || hasStockQuantityChanged || hasBranchPriceChanged) {
          // Perform price validation before adding to the changed items list
          if (item['isAssigned']) {
            final cost = double.tryParse(item['cost_price']?.toString() ?? '0.0') ?? 0.0;
            final mrp = double.tryParse(item['mrp']?.toString() ?? '0.0') ?? 0.0;

            if (currentBranchPrice < cost) {
         ToastificationService.showAlert(
  'Selling Price for'.tr + ' ${item['item_name']} ' + 'must be greater than its Cost.'.tr,
  'Validation Error'.tr,
);

              _isSaving = false;
              notifyListeners();
              return;
            }

            if (currentBranchPrice > mrp) {
             ToastificationService.showAlert(
  'Branch Selling Price for'.tr + ' ${item['item_name']} ' + 'must be less than or equal to its MRP.'.tr,
  'Validation Error'.tr,
);
              _isSaving = false;
              notifyListeners();
              return;
            }
          }

          // Add the updated item to the list of changed items
          changedItems.add({
            'itemId': item['item_id'],
            'isAssigned': item['isAssigned'],
            'stockQuantity': currentStockQuantity,
            'branchPrice': currentBranchPrice,
            'inventoryId': item['inventory_id'],
          });
        }
      }

      if (changedItems.isEmpty) {
ToastificationService.showAlert('No changes to save.'.tr, 'Info'.tr);
        _isSaving = false;
        notifyListeners();
        return;
      }

      final response = await _apiService.post(
        endpoint: ApiBath.assignItemForBranch,
        data: {
          'branch_id': currentBranchId,
          'company_key': companyKey,
          'userId': userId,
          'updates': changedItems,
        },
        isFormData: false,
      );

      if (response['success'] == true) {
        setHasChanges(false);
ToastificationService.showAlert('Changes saved successfully!'.tr, 'Success'.tr);
        await fetchBranchItems();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, errorStack) {
      if (kDebugMode) {
        print('Save Error: $e');
        print(errorStack);
      }
ToastificationService.showAlert('Error saving updates.'.tr, e.toString());
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

class BranchItemScreen extends StatefulWidget {
  const BranchItemScreen({super.key});

  @override
  State<BranchItemScreen> createState() => _BranchItemScreenState();
}

class _BranchItemScreenState extends State<BranchItemScreen> {
  UserModel? loginData;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final loginInfo = await SessionStorageService.getUserInfo();
    setState(() {
      loginData = loginInfo;
    });

    final branchNotifier = Provider.of<BranchNotifier>(context, listen: false);
    final itemNotifier = Provider.of<BranchItemNotifier>(context, listen: false);

    branchNotifier.loadBranches();
    await itemNotifier.fetchBranchItems();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BranchItemNotifier>(
      builder: (context, notifier, child) {
        // Use a safe access for the current branch ID

        return PublicScaffold(
title: 'Branch Item Assignment'.tr,
          body: notifier.isLoading
              ? const Center(child: LoaderWidget())
              : Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Branch selection dropdown
                _buildFilterWidget(notifier),
                const SizedBox(height: 16),
                SearchWithQRField(
                  items: notifier.items,
                  onFiltered: (List<Map<String, dynamic>> newFilteredList) {
                    notifier.filteredInventoryList = newFilteredList;
                    notifier.notifyListeners();
                  },
                ),
                const SizedBox(height: 16),
                // New: Select All Checkbox
                CheckboxListTile(
title: Text('Select/Deselect All'.tr),
                  value: notifier.isAllSelected,
                  tristate: true,
                  onChanged: notifier.toggleSelectAll,
                  activeColor: AppColors.primaryDarkColor,
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 8),
                // Item list
                Expanded(
                  child: notifier.filteredInventoryList.isEmpty
                      ?  Center(child: Text("No items found".tr))

                      : ListView.builder(
                          itemCount: notifier.filteredInventoryList.length,
                          itemBuilder: (context, index) {
                            final item = notifier.filteredInventoryList[index];
                            return ItemCard(
                              item: item,
                              notifier: notifier,
                              index: index,
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),
                // Save button, only visible if changes are made
                if (notifier._hasChanges)
                  SizedBox(
                    width: double.infinity,
                    child: CustomButton2(
                      onTap: notifier.saveUpdates,
text: 'Save Changes'.tr,
loadingText: 'Saving...'.tr,
                      isLoading: notifier.isSaving,
                      buttonColor: AppColors.successColor,
                      icon: Icons.save,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterWidget(BranchItemNotifier notifier) {
    // Using a ValueListenableBuilder would be even better if loginData could be a ValueNotifier,
    // but for now, this check is fine as it's only built once.
    final bool isAdmin = loginData?.employeeRole == 'Admin' || loginData?.employeeRole == 'Admin 2';
    if (!isAdmin) {
      return const SizedBox.shrink(); // Non-admins don't need the branch filter
    }
    return ReusableFilterWidget(
                  type: ReportFilterType.branch,
      showBranch: true,
                  showAllBranch: false,
                  showDateRange: false,
                  showSingleDate: false,
                  showCustomer: false,
                  showItem: false,
                  showEmployee: false,
                  branchList: [],
                  employeeList: [],
                  customerList: [],
                  selectedBranchId: notifier.selectedBranchId,
      onBranchChanged: (v) => notifier.setSelectedBranchId(v),
    );
  }
}

class ItemCard extends StatelessWidget {
  const ItemCard({
    Key? key,
    required this.item,
    required this.notifier,
    required this.index,
  }) : super(key: key);

  final Map<String, dynamic> item;
  final BranchItemNotifier notifier;
  final int index;

  @override
  Widget build(BuildContext context) {
    final currentBranchId = notifier.selectedBranchId.isNotEmpty ? notifier.selectedBranchId.first : '';
    final String itemId = item['item_id'].toString();
    final String compositeKey = '${itemId}_$currentBranchId';

    return Card( // This was missing the closing parenthesis and had extra content after it.
        elevation: 2,
        margin: const EdgeInsets.symmetric(vertical: 6),
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item['item_name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDarkColor,
                      fontSize: 16,
                    ),
                  ),
                ),
                Checkbox(
                  value: item['isAssigned'],
                  activeColor: AppColors.primaryDarkColor,
                  onChanged: (bool? value) {
                    notifier.filteredInventoryList[index]['isAssigned'] = value!;
                    if (value == true) {
                      final currentPrice = double.tryParse(notifier._priceControllers[compositeKey]?.text ?? '0.0') ?? 0.0;
                      if (currentPrice <= 0) {
                        final mrp = double.tryParse(item['mrp']?.toString() ?? '0.0') ?? 0.0;
                        notifier._priceControllers[compositeKey]?.text = mrp.toStringAsFixed(2);
                      }
                    }
                    notifier.setHasChanges(true);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
'Cost'.tr + ': ₹${double.parse(item['cost_price'] ?? '0.0').toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ),
                Expanded(
                  child: Text(
'MRP'.tr + ': ₹${double.parse(item['mrp'] ?? '0.0').toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ),
              ],
            ),
            if (item['isAssigned']) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: item['stock_unit_data_type'] == "integer"
                        ? IntegerInputField(
                            controller: notifier._quantityControllers[compositeKey],
label: "Current Stock".tr,
                            onSubmit: (value) => notifier.setHasChanges(true),
                          )
                        : NumericInputField(
                            controller: notifier._quantityControllers[compositeKey],
label: "Current Stock".tr,
                            onSubmit: (value) => notifier.setHasChanges(true),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      decoration:  InputDecoration(
labelText: 'Branch Selling Price'.tr,
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      controller: notifier._priceControllers[compositeKey],
                      onChanged: (value) => notifier.setHasChanges(true),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}


//       }

