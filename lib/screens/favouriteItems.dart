import 'package:flutter/material.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:flutter/foundation.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import '../config/AppColors.dart';
import '../config/apiConfig.dart';
import 'package:provider/provider.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/scannerWidget.dart';
import 'package:pos/config/language_provider.dart';

class FavouriteItemsNotifier with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> favouriteItems = [];
  List<Map<String, dynamic>> _allFavouriteItems = [];
  List<Map<String, dynamic>>  filteredFavouriteItems=[];
  List<Map<String, dynamic>> branches = [];
  String _searchQuery = '';
  bool isLoading = false;
  int? selectedBranchId;
  int? userId;
  Future<void> loadBranches() async {
    try {
      isLoading = true;
      notifyListeners();
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      if (response['success'] == true) {
        branches = List<Map<String, dynamic>>.from(response['data']);
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to load branches',
          type: ToastType.danger,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading branches: $e');
      }
      ToastificationService.showToast(
        description: 'Error loading branches: $e',
        type: ToastType.danger,
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // List<Map<String, dynamic>> get filteredFavouriteItems {
  //   if (_searchQuery.isEmpty) return favouriteItems;
  //
  //   return favouriteItems.where((item) {
  //     final itemName = item['item_name']?.toString().toLowerCase() ?? '';
  //     final categoryName = item['category_name']?.toString().toLowerCase() ?? '';
  //     final sku = item['sku']?.toString() ?? '';
  //     final query = _searchQuery.toLowerCase();
  //
  //     final isNumericQuery = RegExp(r'^\d+$').hasMatch(query);
  //     if (isNumericQuery) {
  //       return sku == query;
  //     } else {
  //       return itemName.contains(query) || categoryName.contains(query);
  //     }
  //   }).toList();
  // }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }
  Future<void> loadFavouriteItems(int branchId) async {
    try {
      isLoading = true;
      selectedBranchId = branchId;
      notifyListeners();
      final params = {
        'branch_id': selectedBranchId,
      };

      final response = await _apiService.get(
        endpoint: ApiBath.FavouriteItemList,
        queryParameters: params,
      );

      if (response['success'] == true) {
        _allFavouriteItems = List<Map<String, dynamic>>.from(response['data']).map((item) {
          return Map<String, dynamic>.from(item)
            ..putIfAbsent('is_favourite', () => "Yes");
        }).toList();

        favouriteItems = _allFavouriteItems;
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to load favourite items',
          type: ToastType.danger,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading favourite items: $e');
      }
      ToastificationService.showToast(
        description: 'Error loading favourite items: $e',
        type: ToastType.danger,
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
  void toggleFavouriteStatus(int index) {
    favouriteItems[index]['is_favourite'] =
    favouriteItems[index]['is_favourite'] == "Yes" ? "No" : "Yes";
    notifyListeners();
  }
  void clearSelectedBranch() {
    selectedBranchId = null;
    notifyListeners();
  }

  Future<void> saveFavourites() async {
    if (selectedBranchId == null) {
      ToastificationService.showToast(
        description: 'Please select a branch first.'.tr,
        type: ToastType.warning,
      );
      return;
    }

    final List<int> selectedItems = favouriteItems
        .where((item) => item['is_favourite'] == "Yes")
        .map((item) => item['item_id'] as int)
        .toList();

    try {
      final response = await _apiService.post(
        endpoint: ApiBath.AddToFavouriteItems,
        data: {
          "items": selectedItems,
          "branch_id": selectedBranchId,
          "user_id": userId
        },
      );

      if (response['success']) {
        ToastificationService.showToast(
description: 'Favourite items saved successfully!'.tr,
          type: ToastType.success,
        );
      } else {
        ToastificationService.showToast(
description: 'Failed to save favourites'.tr + ': ${response['message']}',
          type: ToastType.danger,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error saving favourites: $e');
      }
      ToastificationService.showToast(
        description: 'Error saving favourites: $e',
        type: ToastType.danger,
      );
    }
  }
}

class FavouriteItemsScreen extends StatelessWidget {
  const FavouriteItemsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Load branches when the widget is first built if not already loaded.
    // This is better than initState for StatelessWidget with Provider.
    final provider = Provider.of<FavouriteItemsNotifier>(context, listen: false);
    if (provider.branches.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        provider.loadBranches();
        provider.clearSelectedBranch();
      });
    }

    return Consumer<FavouriteItemsNotifier>(
      builder: (context, provider, child) {
        return PublicScaffold(
          title: 'favourite_items'.tr,
          body: WillPopScope(
            onWillPop: () async {
              if (provider.selectedBranchId != null) {
                provider.clearSelectedBranch();
                return false;
              }
              return true;
            },
            child: provider.selectedBranchId == null
                ? const _BranchList()
                : const _FavouriteItemsView(),
          ),
        );
      },
    );
  }
}

class _BranchList extends StatelessWidget {
  const _BranchList();

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FavouriteItemsNotifier>(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
'Select Branch'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDarkColor,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            itemCount: provider.branches.length,
            itemBuilder: (context, index) {
              final branch = provider.branches[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(branch['branch_name']),
                  leading: const Icon(Icons.store, color: AppColors.primaryDarkColor),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    provider.loadFavouriteItems(branch['branch_id']);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FavouriteItemsView extends StatelessWidget {
  const _FavouriteItemsView();

  Future<void> _onFilteredItemsChanged(BuildContext context, List<Map<String, dynamic>> newFilteredList) async {
    Provider.of<FavouriteItemsNotifier>(context, listen: false).filteredFavouriteItems = newFilteredList;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FavouriteItemsNotifier>(context);

    if (provider.isLoading && provider.favouriteItems.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        SearchWithQRField(
          items: provider.favouriteItems,
          onFiltered: (newList) => _onFilteredItemsChanged(context, newList),
        ),
        Expanded(
          child: provider.filteredFavouriteItems.isEmpty
              ?  NoDataFoundScreen(
                  imagePath: null,
                  title: 'no_favourite_items'.tr,
                  message: 'no_favourite_items_msg'.tr,
                )
              : ListView.builder(
                  itemCount: provider.filteredFavouriteItems.length,
                  itemBuilder: (context, index) {
                    final item = provider.filteredFavouriteItems[index];
                    final originalIndex = provider.favouriteItems.indexWhere((i) => i['item_id'] == item['item_id']);
                    return _FavouriteItemCard(item: item, originalIndex: originalIndex);
                  },
                ),
        ),
        if (provider.favouriteItems.isNotEmpty)
          CommonButton(
            onPressed: provider.saveFavourites,
            text: 'save'.tr,
            backgroundColor: AppColors.primaryDarkColor,
          ),
      ],
    );
  }
}

class _FavouriteItemCard extends StatelessWidget {
  const _FavouriteItemCard({
    required this.item,
    required this.originalIndex,
  });

  final Map<String, dynamic> item;
  final int originalIndex;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FavouriteItemsNotifier>(context, listen: false);
    final imageUrl = item['item_image'] != null
        ? ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + item['item_image']
        : "";

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CustomImageWidget(
                imageUrl: imageUrl,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['item_name'] ?? 'item_name'.tr,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
item['category_name'] ?? 'Category'.tr,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.secondaryDarkColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                if (originalIndex != -1) {
                  provider.toggleFavouriteStatus(originalIndex);
                }
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return ScaleTransition(scale: animation, child: child);
                },
                child: Icon(
                  item['is_favourite'] == "Yes"
                      ? Icons.favorite
                      : Icons.favorite_border,
                  key: ValueKey<String>(item['is_favourite']),
                  color: item['is_favourite'] == "Yes"
                      ? AppColors.dangerColor
                      : AppColors.lightGrey,
                  size: 30,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

























































































































































































































































































































