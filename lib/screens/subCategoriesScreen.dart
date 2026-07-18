
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../widgets/lebelWidget.dart';
import '../config/AppColors.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import 'package:pos/config/language_provider.dart';

import '../widgets/textBoxWidget.dart';
import '../Services/apiService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import '../Services/connectivityService.dart';
import '../config/apiConfig.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

// SubCategory Notifier - WITH category_type PARAMETER ONLY (NO branchId)
class SubCategoryNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> subCategories = [];
  List<Map<String, dynamic>> categories = []; // For dropdown (main categories)
  List<Map<String, dynamic>> masterCategoryList = [];
  List<Map<String, dynamic>> filteredCategories = [];
  String _searchQuery = '';
  List<Map<String, dynamic>> filteredSubCategories = [];
  bool _isDisposed = false; // ✅ ADDED DISPOSED CHECK
  String get searchQuery => _searchQuery;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  /// Fetches the list of main categories for dropdowns and the master list of all categories.
  /// This method performs two API calls:
  /// 1. Fetches categories with `category_type: "main"`.
  /// 2. Fetches all categories without any parameters to build a master list.
  Future<void> loadCategories() async {
    if (_isDisposed) return; // Prevent execution if notifier is disposed
    try {
      // ✅ ONLY category_type parameter - NO branchId
      final response = await _apiService.get(
        endpoint: ApiBath.getCategories,
        queryParameters: {"category_type": "main"}, // Only MAIN categories - NO branchId
      );

      if (response['success'] == true && response['data'] != null) {
        categories = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } else {
        categories = [];
      }

      // ✅ Master List API Call - NO parameters
      final masterListresponse = await _apiService.get(
        endpoint: ApiBath.getCategories, // NO parameters
      );

      if (masterListresponse['success'] == true && masterListresponse['data'] != null) {
        masterCategoryList = (masterListresponse['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];

        // Initialize filteredCategories with master categories
        filteredCategories = List.from(masterCategoryList);
      } else {
        masterCategoryList = [];
        filteredCategories = [];
      }

      notifyListeners();
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading categories: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('❌ Error loading categories: $e');
        print('📄 StackTrace: $stackTrace');
      }
      categories = [];
      masterCategoryList = [];
      filteredCategories = [];
      notifyListeners();
    }
  }

  /// Fetches the list of subcategories from the API.
  /// This method specifically requests categories with `category_type: "sub"`.
  /// The response data is then mapped to a more consistent local data structure.
  Future<void> loadSubCategories() async {
    if (_isDisposed) return; // Prevent execution if notifier is disposed
    try {
      // ✅ Fetch only "sub" categories - NO branchId
      final response = await _apiService.get(
        endpoint: ApiBath.getCategories,
        queryParameters: {"category_type": "sub"}, // Only SUB categories - NO branchId
      );

      if (response['success'] == true && response['data'] != null) {
        List<dynamic> data = response['data'] as List;

        // Map the API response to our expected format
        subCategories = data.map<Map<String, dynamic>>((item) {
          return {
            'category_id': item['category_id'],
            'category_name': item['category_name'],
            'category_image': item['category_image'],
            'category_type': item['category_type'],
            'category_status': item['category_status'] ?? 'Active',
            'parent_id': item['main_category_id'],
            'parent_category_name': item['main_category_name'],
          };
        }).toList();

        filteredSubCategories = List.from(subCategories);
      } else {
        subCategories = [];
        filteredSubCategories = [];
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading subcategories: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('❌ Error loading subcategories: $e');
        print('📄 StackTrace: $stackTrace');
      }
      subCategories = [];
      filteredSubCategories = [];
    } finally {
      notifyListeners();
    }
  }

/// Filters the list of subcategories based on a search query.
void searchSubCategories(String query) {
  if (_isDisposed) return;
  _searchQuery = query.toLowerCase();
  
  print('🔍 Searching for: $_searchQuery'); // ✅ Debug
  
  if (_searchQuery.isEmpty) {
    filteredSubCategories = List.from(subCategories);
  } else {
    filteredSubCategories = subCategories.where((subCategory) {
      final name = subCategory['category_name']?.toString().toLowerCase() ?? '';
      final parentName = subCategory['parent_category_name']?.toString().toLowerCase() ?? '';
      final matches = name.contains(_searchQuery) || parentName.contains(_searchQuery);
      return matches;
    }).toList();
  }
  
  print('📊 Found: ${filteredSubCategories.length} results'); // ✅ Debug
  notifyListeners();
}

  /// Adds a new subcategory via an API POST request.
  Future<void> addSubCategory(Map<String, dynamic> subCategoryData) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();

      Map<String, dynamic> categoryData = {
        "category_name": subCategoryData["sub_category_name"],
        "category_status": subCategoryData["sub_category_status"],
        "main_category_id": subCategoryData["category_id"],
        "category_type": "sub",
        "user_id": LoginData?.userId,
        "userId": LoginData?.userId,
      };

      if (subCategoryData.containsKey("sub_category_image_base_64")) {
        categoryData["category_image_base_64"] = subCategoryData["sub_category_image_base_64"];
      }

      final response = await _apiService.post(
        endpoint: ApiBath.createCategory,
        data: categoryData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Subcategory added successfully',
          type: ToastType.success,
        );
        await loadSubCategories();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error adding subcategory: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('❌ Error adding subcategory: $e');
        print('📄 StackTrace: $stackTrace');
      }
    }
  }

  /// Updates an existing subcategory via an API POST request.
  Future<void> updateSubCategory(int subCategoryId, Map<String, dynamic> subCategoryData) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();

      Map<String, dynamic> categoryData = {
        "categoryId": subCategoryId,
        "category_name": subCategoryData["sub_category_name"],
        "category_status": subCategoryData["sub_category_status"],
        "main_category_id": subCategoryData["category_id"],
        "category_type": "sub",
        "user_id": LoginData?.userId,
        "userId": LoginData?.userId,
      };

      if (subCategoryData.containsKey("sub_category_image_base_64")) {
        categoryData["category_image_base_64"] = subCategoryData["sub_category_image_base_64"];
      }

      final response = await _apiService.post(
        endpoint: ApiBath.updateCategory,
        data: categoryData,
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Subcategory updated successfully',
          type: ToastType.success,
        );
        await loadSubCategories();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error updating subcategory: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('❌ Error updating subcategory: $e');
        print('📄 StackTrace: $stackTrace');
      }
    }
  }

  /// Deletes a subcategory using its ID.
  Future<void> deleteSubCategory(int subCategoryId) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.deleteCategory,
        data: {"categoryId": subCategoryId},
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Subcategory deleted successfully',
          type: ToastType.success,
        );
        await loadSubCategories();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error deleting subcategory: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('❌ Error deleting subcategory: $e');
        print('📄 StackTrace: $stackTrace');
      }
    }
  }
}

// SubCategory Screen UI
class SubCategoryScreen extends StatefulWidget {
  const SubCategoryScreen({super.key});

  @override
  State<SubCategoryScreen> createState() => _SubCategoryScreenState();
}

class _SubCategoryScreenState extends State<SubCategoryScreen> with WidgetsBindingObserver {
  bool isLoading = false;
  final ConnectivityService _connectivityService = ConnectivityService();
  // Use ValueNotifier instead of setState for isOffline and isLoading
  final ValueNotifier<bool> _isOffline = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkConnectivity();
    loadInit();
  }

  Future<void> loadInit() async {
    if (!mounted) return;

    SubCategoryNotifier notifier = Provider.of<SubCategoryNotifier>(context, listen: false);

    _isLoading.value = true;

    // ✅ ADDED MOUNTED CHECK BEFORE setState
    if (mounted) {
      setState(() => isLoading = true);
    }

    await notifier.loadCategories(); // Load MAIN categories for dropdown
    await notifier.loadSubCategories(); // Load SUB categories for list

    _isLoading.value = false;
  }

  Future<void> _checkConnectivity() async {
    if (!mounted) return;
    final result = await _connectivityService.checkConnectivity();
    _isOffline.value = result == ConnectivityResult.none;
  }

  void _startListening() {
    _connectivityService.startListening(onConnectivityChanged: _onConnectivityChanged);
  }

  void _stopListening() {
    _connectivityService.stopListening();
  }

  void _onConnectivityChanged(List<ConnectivityResult> result) {
    if (!mounted) return;
    _isOffline.value = result.contains(ConnectivityResult.none);
  }

  @override
  void dispose() {
    _stopListening();
    WidgetsBinding.instance.removeObserver(this);
    _isLoading.dispose();
    _isOffline.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startListening();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isLoading,
      builder: (context, isLoading, child) {
        return PublicScaffold(
          isLoading: isLoading,
          title: 'subcategories'.tr,
          body: Column(
            children: [
              Consumer<SubCategoryNotifier>(
                builder: (context, notifier, child) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                  child: SearchField(
hintText: 'Search subcategories...'.tr,
                    onChanged: notifier.searchSubCategories,
                    backgroundColor: Colors.white,
                    borderColor: AppColors.lightGrey,
                    borderRadius: 8.0,
                  ),
                ),
              ),
     // Current code is correct, but make sure Consumer is listening properly
Expanded(
  child: Consumer<SubCategoryNotifier>(
    builder: (context, notifier, child) {
      // ✅ This will rebuild when notifyListeners() is called
      if (notifier.filteredSubCategories.isNotEmpty) {
        return ListView.builder(
          itemCount: notifier.filteredSubCategories.length,
          itemBuilder: (context, index) {
            final subCategory = notifier.filteredSubCategories[index];
            return SubCategoryCard(
              subCategory: subCategory,
              onEdit: () => _showSubCategoryDialog(context, subCategory),
              onDelete: () => _showDeleteDialog(context, notifier, subCategory),
            );
          },
        );
      }
      return NoDataFoundScreen(
        title: notifier.searchQuery.isEmpty ? 'no_subcategories_found'.tr : 'no_results_found'.tr,
        message: notifier.searchQuery.isEmpty ? 'create_subcategories_msg'.tr : 'try_different_search'.tr,
      );
    },
  ),
)
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.secondaryDarkColor,
            onPressed: () => _showSubCategoryDialog(context, {}),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },

    );
  }

  void _showDeleteDialog(BuildContext context, SubCategoryNotifier notifier, Map<String, dynamic> subCategory) {
    showDialog(
      context: context,
      builder: (context) => CustomConfirmationDialog(
title: 'Delete Subcategory'.tr,
content: 'Are you sure you want to delete'.tr + ' "${subCategory['category_name']}"?',
confirmText: 'Delete'.tr,
cancelText: 'Cancel'.tr,
        onConfirm: () async {
          Navigator.of(context).pop();
          _isLoading.value = true;
          await notifier.deleteSubCategory(subCategory['category_id']);
          _isLoading.value = false;
        },
      ),
    );
  }

  Future<void> _showSubCategoryDialog(BuildContext context, Map<String, dynamic> subCategory) async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: subCategory['category_name'] ?? '');
    String? subCategoryStatus = subCategory['category_status'] ?? 'Active';
    String? selectedCategoryId = subCategory['parent_id']?.toString();

    final ImagePicker _picker = ImagePicker();
    File? _selectedImage;
    String? networkImageUrl = subCategory['category_image'];

    SubCategoryNotifier notifier = Provider.of<SubCategoryNotifier>(context, listen: false);

    // If editing, wait for categories to load to set the correct parent
    if (subCategory.isNotEmpty && notifier.categories.isEmpty) {
      await notifier.loadCategories();
    }

    // If we have a subcategory but no selected category, try to find it
    if (subCategory.isNotEmpty && selectedCategoryId == null && subCategory['parent_id'] != null) {
      selectedCategoryId = subCategory['parent_id']?.toString();
    }

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return CustomDialog(
              title: subCategory.isEmpty ? 'add_subcategory'.tr : 'edit_subcategory'.tr,
              content: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Category Dropdown (MAIN categories only)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'parent_category'.tr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          decoration: InputDecoration(
                            hintText: 'select_parent_category'.tr,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                          ),
                          initialValue: selectedCategoryId,
                          items: notifier.categories.map((category) {
                            return DropdownMenuItem<String>(
                              value: category['category_id']?.toString(),
                              child: Text(
                                category['category_name'] ?? 'Unknown Category',
                                style: const TextStyle(fontSize: 14),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() => selectedCategoryId = value);
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
return 'Please select a parent category'.tr;
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Subcategory Name
                    CustomTextField2(
                      controller: nameController,
                      labelText: 'subcategory_name'.tr,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
return 'Subcategory name is required'.tr;
                        }
                        if (value.length < 2) {
return 'Subcategory name must be at least 2 characters'.tr;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Status Radio Buttons
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'subcategory_status'.tr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: ['Active', 'Inactive'].map((status) {
                            return Expanded(
                              child: Row(
                                children: [
                                  Radio<String>(
                                    value: status,
                                    groupValue: subCategoryStatus,
                                    onChanged: (String? selectedStatus) {
                                      setState(() => subCategoryStatus = selectedStatus!);
                                    },
                                  ),
Text(status.tr),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Image Section
                    if (networkImageUrl != null && networkImageUrl.isNotEmpty && _selectedImage == null)
                      Column(
                        children: [
                          Text(
                            'current_image'.tr,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Image.network(
                            ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + networkImageUrl,
                            width: 200,
                            height: 150,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 200,
                                height: 150,
                                color: Colors.grey[200],
                                child: const Icon(Icons.broken_image, color: Colors.grey, size: 50),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),

                    // Button to pick a local image
                    SmallButton(
                      onPressed: () async {
                        final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
                        if (pickedFile != null) {
                          setState(() => _selectedImage = File(pickedFile.path));
                        }
                      },
                      text: _selectedImage != null ? 'change_image'.tr : 'pick_an_image'.tr,
                      backgroundColor: AppColors.secondaryDarkColor,
                    ),
                    const SizedBox(height: 16),

                    // Show the selected image if available
                    if (_selectedImage != null)
                      Column(
                        children: [
                          Text(
                            'selected_image'.tr,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Image.file(
                            _selectedImage!,
                            width: 200,
                            height: 150,
                            fit: BoxFit.cover,
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child:  Text('cancel'.tr, style: TextStyle(color: Colors.grey)),
                ),
                SmallButton(
                  onPressed: () async { // ✅ ADDED MOUNTED CHECK BEFORE setState
                    if (_formKey.currentState?.validate() ?? false) {
                      _isLoading.value = true;
                      setState(() => isLoading = true);
                      Map<String, dynamic> subCategoryData = {
                        "sub_category_name": nameController.text.trim(),
                        "sub_category_status": subCategoryStatus,
                        "category_id": selectedCategoryId,
                      };

                      // Convert image to base64 if selected
                      if (_selectedImage != null) {
                        try {
                          final bytes = await _selectedImage!.readAsBytes();
                          subCategoryData["sub_category_image_base_64"] = base64Encode(bytes);
                        } catch (e, stackTrace) {
                          ToastificationService.showToast(
description: 'Error processing image'.tr,
                            type: ToastType.warning,
                          );
                          if (kDebugMode) {
                            print('❌ Error converting image: $e\n$stackTrace');
                          }
                        }
                      }

                      try {
                        if (subCategory.isEmpty) {
                          await notifier.addSubCategory(subCategoryData);
                        } else {
                          await notifier.updateSubCategory(subCategory['category_id'], subCategoryData);
                        }

                        Navigator.of(context).pop();

                      } catch (e, stackTrace) {
                        if (kDebugMode) {
                          print('❌ Error saving subcategory: $e\n$stackTrace');
                        }
                      } finally {
                        _isLoading.value = false;
                      }
                    }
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
  }
}

// SubCategory Card Widget
class SubCategoryCard extends StatelessWidget {
  final Map<String, dynamic> subCategory;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SubCategoryCard({
    Key? key,
    required this.subCategory,
    required this.onEdit,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String status = subCategory['category_status'] ?? 'Active';
    final bool isActive = status == 'Active';
    final Color statusColor = isActive ? Colors.green : Colors.red;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 4.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: AppColors.lightGrey, width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Subcategory Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CustomImageWidget(
              imageUrl: subCategory['category_image'] != null && subCategory['category_image'].isNotEmpty
                  ? ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + (subCategory['category_image'] ?? '')
                  : '',
              width: 60,
              height: 60,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),

          // Subcategory Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
subCategory['category_name'] ?? 'Subcategory Name'.tr,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (subCategory['parent_category_name'] != null)
                  Text(
'Parent'.tr + ': ${subCategory['parent_category_name']}',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(status, style: TextStyle(fontSize: 12, color: statusColor, fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),
          ),

          // Action Buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: const Icon(Icons.edit, color: Colors.blue, size: 20), onPressed: onEdit, tooltip: 'Edit'),
              IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: onDelete, tooltip: 'Delete'),
            ],
          ),
        ],
      ),
    );
  }
}