

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart'; // Import for kDebugMode
import 'package:pos/widgets/CommonWidget.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/AppColors.dart';
import '../Services/toastService.dart';
import '../Services/apiService.dart';
import '../config/apiConfig.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:image_picker/image_picker.dart'; // For picking images
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pos/config/language_provider.dart';

class CategoryNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> masterCategoryList = [];
  final ValueNotifier<String> searchQuery = ValueNotifier<String>('');
  final ValueNotifier<List<Map<String, dynamic>>> filteredCategories = ValueNotifier<List<Map<String, dynamic>>>([]);

  Future<void> loadCategories() async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.get(
          endpoint: ApiBath.getCategories,
          queryParameters: {"branchId": LoginData?.branchId});
      categories = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      final masterListresponse = await _apiService.get(endpoint: ApiBath.getCategories);
      masterCategoryList = (masterListresponse['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      // Initialize filteredCategories with all categories
      _filterList();
    } catch (e, stackTrace) {
      ToastificationService.showToast(
description: 'Error loading categories'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        // ignore: avoid_print
        print('Error loading categories: $e');
        // ignore: avoid_print
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  void searchCategories(String query) {
    searchQuery.value = query.toLowerCase();
    _filterList();
  }

  void _filterList() {
    if (searchQuery.value.isEmpty) {
      // When search is empty, show all categories
      filteredCategories.value = List.from(masterCategoryList);
    } else {
      // Filter categories based on search query
      filteredCategories.value = masterCategoryList.where((category) {
        final name = category['category_name']?.toString().toLowerCase() ?? '';
        return name.contains(searchQuery.value);
      }).toList();
    }
  }

  Future<void> addCategory(Map<String, dynamic> categoryData) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.createCategory,
        data: categoryData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Category added successfully'.tr,
          type: ToastType.success,
        );
        await loadCategories();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
description: 'Error adding category'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        // ignore: avoid_print
        print('Error adding category: $e');
        // ignore: avoid_print
        print('StackTrace: $stackTrace');
      }
    }
  }

  Future<void> updateCategory(int categoryId, Map<String, dynamic> categoryData) async {
    try {
      final response = await _apiService.post(
        endpoint: '${ApiBath.updateCategory}',
        data: categoryData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Category updated successfully'.tr,
          type: ToastType.success,
        );
        await loadCategories();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
description: 'Error updating category'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        // ignore: avoid_print
        print('Error updating category: $e');
        // ignore: avoid_print
        print('StackTrace: $stackTrace');
      }
    }
  }

  Future<void> deleteCategory(int categoryId) async {
    try {
      final response = await _apiService.post(
        endpoint: '${ApiBath.deleteCategory}',
        data: {"categoryId": categoryId},
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Category deleted successfully'.tr,
          type: ToastType.success,
        );
        await loadCategories();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
description: 'Error deleting category'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        // ignore: avoid_printF
        // ignore: avoid_print
        print('StackTrace: $stackTrace');
      }
    }
  }
}

class CategoriesScreen extends StatefulWidget {
  @override
  _CategoriesScreenState createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> with WidgetsBindingObserver {
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(false);
  final ConnectivityService _connectivityService = ConnectivityService();
  bool isOffline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadInit();
    _checkConnectivity(); // Check initial connectivity
  }

  Future<void> loadInit() async {
    CategoryNotifier notifier = Provider.of<CategoryNotifier>(context,listen: false);
    _isLoading.value = true;
    await notifier.loadCategories();
    _isLoading.value = false;
  }

  /// Check the current connectivity
  Future<void> _checkConnectivity() async {
    final result = await _connectivityService.checkConnectivity();
    setState(() {
      isOffline = result == ConnectivityResult.none;
    });
  }

  /// Start listening when the screen is active
  void _startListening() {
    _connectivityService.startListening(onConnectivityChanged: _onConnectivityChanged);
  }
  
  /// Stop listening when the screen is inactive
  void _stopListening() {
    _connectivityService.stopListening();
  }

  /// Handle connectivity changes
  Future<void> _onConnectivityChanged(List<ConnectivityResult> result) async {
    setState(() {
      isOffline = result == (result.contains(ConnectivityResult.none));
    });
    // await loadInit();
  }
  
  @override
  void dispose() {
    _stopListening();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startListening();
  }
  
  @override
  Widget build(BuildContext context) {
    CategoryNotifier notifier = Provider.of<CategoryNotifier>(context);
    return ValueListenableBuilder<bool>(
      valueListenable: _isLoading,
      builder: (context, isLoading, child) {
        return PublicScaffold(
          isLoading: isLoading,
          title: 'categories'.tr,
          body: Column(
            children: [
              SearchField(
                hintText: 'Search categories...'.tr,
                onChanged: (query) => notifier.searchCategories(query),
                backgroundColor: Colors.white,
                borderColor: Colors.blueGrey,
                borderRadius: 12.0,
              ),
              Expanded(
                child: ValueListenableBuilder<List<Map<String, dynamic>>>(
                  valueListenable: notifier.filteredCategories,
                  builder: (context, filteredList, child) {
                    return filteredList.isNotEmpty
                        ? ListView.builder(
                            itemCount: filteredList.length,
                            itemBuilder: (context, index) {
                              final category = filteredList[index];
                              return CategoryCard(
                                category: category,
                                onEdit: () => _showCategoryDialog(context, category),
                                onDelete: () async {
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      return CustomConfirmationDialog(
                                        title: 'Delete Category'.tr,
                                        content: 'Are you sure you want to delete this category?'.tr,
                                        confirmText: 'Delete'.tr,
                                        cancelText: 'Cancel'.tr,
                                        onConfirm: () async {
                                          _isLoading.value = true;
                                          await notifier.deleteCategory(category['category_id']);
                                          _isLoading.value = false;
                                        },
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          )
                        : ValueListenableBuilder<String>(
                            valueListenable: notifier.searchQuery,
                            builder: (context, searchQuery, _) => NoDataFoundScreen(
                              imagePath: null,
                              title: searchQuery.isEmpty ? 'no_categories_found'.tr : 'no_results_found'.tr,
                              message: searchQuery.isEmpty ? 'create_categories_msg'.tr : 'try_different_search'.tr,
                            ),
                          );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.secondaryDarkColor,
            child: const Icon(Icons.add, color: Colors.white),
            onPressed: () => _showCategoryDialog(context, {}),
          ),
        );
      },
    );
  }

  // Show the Add/Edit category dialog
// Show the Add/Edit category dialog
Future<void> _showCategoryDialog(BuildContext context, Map<String, dynamic> category) async {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(text: category['category_name']);
  
  // ✅ Store English value for API
  String? categoryStatus = category['category_status'] ?? 'Active';

  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  String? networkImageUrl = category['category_image'];
  CategoryNotifier notifier = Provider.of<CategoryNotifier>(context, listen: false);
  
  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return CustomDialog(
            title: category.isEmpty ? 'add_category'.tr : 'edit_category'.tr,
            content: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomTextField2(
                    controller: nameController,
                    labelText: 'category_name'.tr,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Category name is required'.tr;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Category Status:".tr),
                      const SizedBox(height: 8),
                      // ✅ Radio buttons - Value English, Display Tamil
                      Row(
                        children: [
                          Row(
                            children: [
                              Radio<String>(
                                value: 'Active',  // ✅ Always "Active" (English) for API
                                groupValue: categoryStatus,
                                onChanged: (String? selectedStatus) {
                                  setState(() {
                                    categoryStatus = selectedStatus!;
                                  });
                                },
                              ),
                              Text('Active'.tr),  // ✅ UI shows "செயலில்" in Tamil
                            ],
                          ),
                          const SizedBox(width: 20),
                          Row(
                            children: [
                              Radio<String>(
                                value: 'Inactive',  // ✅ Always "Inactive" (English) for API
                                groupValue: categoryStatus,
                                onChanged: (String? selectedStatus) {
                                  setState(() {
                                    categoryStatus = selectedStatus!;
                                  });
                                },
                              ),
                              Text('Inactive'.tr),  // ✅ UI shows "செயலற்று" in Tamil
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (networkImageUrl != null && _selectedImage == null)
                    Image.network(
                      ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + networkImageUrl,
                      width: 200,
                      fit: BoxFit.cover,
                    ),
                  const SizedBox(height: 16),
                  SmallButton(
                    onPressed: () async {
                      final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
                      if (pickedFile != null) {
                        setState(() {
                          _selectedImage = File(pickedFile.path);
                        });
                      }
                    },
                    text: 'pick_an_image'.tr,
                    backgroundColor: AppColors.secondaryDarkColor,
                  ),
                  const SizedBox(height: 16),
                  if (_selectedImage != null)
                    Image.file(_selectedImage!, width: 200, fit: BoxFit.cover),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('cancel'.tr),
              ),
              SmallButton(
                onPressed: () async {
                  _isLoading.value = true;
                  if (_formKey.currentState?.validate() ?? false) {
                    // ✅ Get user data
                    final userData = await SessionStorageService.getUserInfo();
                    
                    final Map<String, dynamic> newCategory = {};
                    
                    // ✅ Remove categoryId for add (only for update)
                    if (category.isNotEmpty) {
                      newCategory["category_id"] = category['category_id'];
                    }
                    
                    newCategory["category_name"] = nameController.text;
                    newCategory["category_status"] = categoryStatus;  // ✅ "Active" or "Inactive" (English)
                    
                    // ✅ Add user_id
                    if (userData?.userId != null) {
                      newCategory["user_id"] = userData!.userId;
                    }

                    if (_selectedImage != null) {
                      final bytes = await _selectedImage!.readAsBytes();
                      final base64Image = base64Encode(bytes);
                      newCategory["category_image_base_64"] = base64Image;
                    }

                    if (category.isEmpty) {
                      await notifier.addCategory(newCategory);
                    } else {
                      await notifier.updateCategory(category['category_id'], newCategory);
                    }

                    Navigator.of(context).pop();
                    setState(() {
                      _selectedImage = null;
                    });
                  }
                  _isLoading.value = false;
                },
                text: 'save'.tr,
                backgroundColor: AppColors.successColor,
              ),
            ],
          );
        },
      );
    },
  );
}}

class CategoryCard extends StatelessWidget {
  final Map<String, dynamic> category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const CategoryCard({
    super.key,
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CustomImageWidget(
                imageUrl: ApiConfig.ApiBaseURL +
                    ApiConfig.ApiSubPath +
                    (category['category_image'] ?? ''),
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category['category_name'] ?? 'Category Name'.tr,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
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
      ),
    );
  }
}
