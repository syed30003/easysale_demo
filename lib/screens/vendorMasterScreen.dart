
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
// Note: Replaced CommonWidget with a more specific VendorListWidget and VendorForm.
import 'package:pos/widgets/CommonWidget.dart';
import 'package:provider/provider.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import '../config/AppColors.dart';
import '../config/apiConfig.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:pos/config/language_provider.dart';


class VendorProviderNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> vendorList = [];
  bool isLoading = false;

  Future<void> listVendors() async {
    try {
      isLoading = true;
      notifyListeners();

      final response = await _apiService.get(endpoint: ApiBath.listVendor);
      vendorList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
description: 'Error fetching vendors'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e\n$stackTrace');
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createVendor(Map<String, dynamic> vendorData) async {
    try {
      isLoading = true;
      notifyListeners();

      final response = await _apiService.post(
        endpoint: ApiBath.createVendor,
        data: vendorData,
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
description: 'Vendor created successfully'.tr,
          type: ToastType.success,
        );
        await listVendors();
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
description: 'Error creating vendor'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e\n$stackTrace');
      }
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateVendor(Map<String, dynamic> vendorData) async {
    try {
      isLoading = true;
      notifyListeners();

      final response = await _apiService.post(
        endpoint: ApiBath.updateVendor,
        data: vendorData,
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
description: 'Vendor updated successfully'.tr,
          type: ToastType.success,
        );
        await listVendors();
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
description: 'Error updating vendor'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e\n$stackTrace');
      }
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

class VendorMasterScreen extends StatefulWidget {
  const VendorMasterScreen({Key? key}) : super(key: key);

  @override
  State<VendorMasterScreen> createState() => _VendorMasterScreenState();
}

// State is managed using ValueNotifiers and Provider, eliminating the need for a StatefulWidget and setState().
class _VendorMasterScreenState extends State<VendorMasterScreen> {
  // Using ValueNotifier for local UI state changes, avoiding setState() and full widget rebuilds.
  final ValueNotifier<bool> _isCreatingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String> _searchQueryNotifier = ValueNotifier<String>('');
  final ValueNotifier<Map<String, dynamic>?> _editingVendorNotifier = ValueNotifier<Map<String, dynamic>?>(null);

  @override
  void initState() {
    super.initState();
    // Load initial data once when the screen is initialized.
    // Using addPostFrameCallback to ensure context is available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    await context.read<VendorProviderNotifier>().listVendors();
  }

  void _toggleForm([Map<String, dynamic>? vendor]) {
    // This now just toggles the form visibility and sets the vendor to edit.
    _editingVendorNotifier.value = vendor;
    _isCreatingNotifier.value = !_isCreatingNotifier.value;
  }

  void _onFormSubmitted(bool success) {
    if (success) {
      _isCreatingNotifier.value = false;
      _editingVendorNotifier.value = null;
    }
  }

  @override
  void dispose() {
    _isCreatingNotifier.dispose();
    _searchQueryNotifier.dispose();
    _editingVendorNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Using ValueListenableBuilder to rebuild only the FAB when its state changes.
    return ValueListenableBuilder<bool>(
      valueListenable: _isCreatingNotifier,
      builder: (context, isCreating, child) {
        return PublicScaffold(
title: 'Vendor Master'.tr,
          // Using a const widget for the FAB.
          floatingActionButton: FloatingActionButton(
            onPressed: () => _toggleForm(),
            backgroundColor: AppColors.secondaryDarkColor,
            // Use a flat color, no shadows by default on FAB.
            child: Icon(isCreating ? Icons.close : Icons.add),
          ),
          body: child!,
        );
      },
      // The body is passed as a child, so it doesn't rebuild when the FAB icon changes.
      child: Padding(
        padding: const EdgeInsets.all(0),
        child: ValueListenableBuilder<bool>(
          valueListenable: _isCreatingNotifier,
          builder: (context, isCreating, _) {
            // Conditionally display the form or the list based on the notifier's value.
            if (isCreating) {
              // The form is now a separate, reusable widget.
              return ValueListenableBuilder<Map<String, dynamic>?>(
                  valueListenable: _editingVendorNotifier,
                  builder: (context, editingVendor, _) {
                    return VendorForm(
                      // Using a Key to reset the form's state when switching between create/edit.
                      key: ValueKey(editingVendor?['vendor_id']),
                      editingVendor: editingVendor,
                      onFormSubmitted: _onFormSubmitted,
                    );
                  }
              );
            } else {
              // The vendor list view is now a separate, reusable widget.
              return VendorListWidget(
                searchQueryNotifier: _searchQueryNotifier,
                onEdit: _toggleForm,
              );
            }
          },
        ),
      ),
    );
  }
}

// --- EXTRACTED WIDGETS ---

// A dedicated widget for displaying the list of vendors.
class VendorListWidget extends StatelessWidget {
  final ValueNotifier<String> searchQueryNotifier;
  final Function(Map<String, dynamic>) onEdit;

  const VendorListWidget({
    Key? key,
    required this.searchQueryNotifier,
    required this.onEdit,
  }) : super(key: key);

  void _showVendorDetailsDialog(BuildContext context, Map<String, dynamic> vendor) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(vendor['vendor_name'] ?? 'Vendor Details'),
          backgroundColor: Colors.white, // Flat color
          content: SingleChildScrollView( // To prevent overflow
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailText(label: 'Company'.tr, value: vendor['company_name']),
                _DetailText(label: 'GST Number'.tr, value: vendor['gst_number']),
                _DetailText(label: 'Mobile'.tr, value: vendor['mobile_number']),
                _DetailText(label: 'Address'.tr, value: vendor['address']),
                _DetailText(label: 'State'.tr, value: vendor['state']),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
child: Text('Close'.tr),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // The SearchField is now part of the list widget.
        SearchField(
hintText: 'Search by vendor name or mobile number'.tr,
          backgroundColor: Colors.white,
          borderColor: Colors.blueGrey,
          borderRadius: 13.0,
          onChanged: (value) => searchQueryNotifier.value = value,
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Consumer<VendorProviderNotifier>(
            builder: (context, vendorProvider, child) {
              if (vendorProvider.isLoading && vendorProvider.vendorList.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              return ValueListenableBuilder<String>(
                valueListenable: searchQueryNotifier,
                builder: (context, searchQuery, child) {
                  // Filtering logic is now encapsulated here.
                  final filteredVendors = searchQuery.isEmpty
                      ? vendorProvider.vendorList
                      : vendorProvider.vendorList.where((vendor) {
                    final vendorName = (vendor['vendor_name'] ?? '').toLowerCase();
                    final mobileNumber = (vendor['mobile_number'] ?? '').toLowerCase();
                    final query = searchQuery.toLowerCase();
                    return vendorName.contains(query) || mobileNumber.contains(query);
                  }).toList();

                  if (filteredVendors.isEmpty) {
                    return  NoDataFoundScreen(
                      imagePath: null,
title: 'Oops! No Vendor Found'.tr,
message: 'Start adding vendors to keep your supplier data organized!'.tr,
                    );
                  }

                  // RefreshIndicator wraps the ListView.builder for pull-to-refresh.
                  return RefreshIndicator(
                    onRefresh: () => vendorProvider.listVendors(),
                    child: ListView.builder(
                      itemCount: filteredVendors.length,
                      itemBuilder: (context, index) {
                        final vendor = filteredVendors[index];
                        // Extracted list item into its own const widget for performance.
                        return _VendorListItem(
                          vendor: vendor,
                          onView: () => _showVendorDetailsDialog(context, vendor),
                          onEdit: () => onEdit(vendor),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// Reusable const widget for the vendor list item.
class _VendorListItem extends StatelessWidget {
  final Map<String, dynamic> vendor;
  final VoidCallback onView;
  final VoidCallback onEdit;

  const _VendorListItem({
    Key? key,
    required this.vendor,
    required this.onView,
    required this.onEdit,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2, // Reduced elevation for a flatter look
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: ListTile(
        title: Text(vendor['vendor_name'] ?? ''),
        subtitle: Text(
"Company".tr + ": ${vendor['company_name'] ?? ''}",
          style: const TextStyle(fontSize: 14, color: Colors.black54),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.visibility, color: Colors.green),
              onPressed: onView,
            ),
            IconButton(
              icon: const Icon(Icons.edit, color: AppColors.primaryDarkColor),
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}

// Reusable const widget for detail text in the dialog.
class _DetailText extends StatelessWidget {
  final String label;
  final String? value;
  const _DetailText({Key? key, required this.label, this.value}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 15),
          children: [
            TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(text: value),
          ]
        )
      ),
    );
  }
}


// --- EXTRACTED FORM WIDGET ---

// The form is now its own StatefulWidget to manage its internal state (controllers, etc.).
class VendorForm extends StatefulWidget {
  final Map<String, dynamic>? editingVendor;
  final Function(bool) onFormSubmitted;

  const VendorForm({
    Key? key,
    this.editingVendor,
    required this.onFormSubmitted,
  }) : super(key: key);

  @override
  State<VendorForm> createState() => _VendorFormState();
}

class _VendorFormState extends State<VendorForm> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService(); // This could be injected via Provider if preferred

  // Controllers are now managed within the form widget's state.
  late final TextEditingController _vendorNameController;
  late final TextEditingController _companyNameController;
  late final TextEditingController _gstNumberController;
  late final TextEditingController _mobileNumberController;
  late final TextEditingController _addressController;

  // State local to the form.
  final ValueNotifier<List<String>> _stateList = ValueNotifier<List<String>>([]);
  final ValueNotifier<bool> _isLoadingStates = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _selectedState = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();

    final vendor = widget.editingVendor;
    _vendorNameController = TextEditingController(text: vendor?['vendor_name'] ?? '');
    _companyNameController = TextEditingController(text: vendor?['company_name'] ?? '');
    _gstNumberController = TextEditingController(text: vendor?['gst_number'] ?? '');
    _mobileNumberController = TextEditingController(text: vendor?['mobile_number'] ?? '');
    _addressController = TextEditingController(text: vendor?['address'] ?? '');
    _selectedState.value = vendor?['state'];

    _getStates();
  }

  @override
  void dispose() {
    // Dispose all controllers and notifiers to prevent memory leaks.
    _vendorNameController.dispose();
    _companyNameController.dispose();
    _gstNumberController.dispose();
    _mobileNumberController.dispose();
    _addressController.dispose();
    _stateList.dispose();
    _isLoadingStates.dispose();
    _selectedState.dispose();
    super.dispose();
  }

  Future<void> _getStates() async {
    _isLoadingStates.value = true;
    try {
      final response = await _apiService.get(endpoint: ApiBath.getStates);
      _stateList.value = (response['data'] as List?)
          ?.map((e) => e['state_name'].toString())
          .toList() ??
          [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
description: 'Failed to fetch states'.tr + ': ${e.toString()}',
          type: ToastType.danger);
      if (kDebugMode) print('getStates error: $e\n$stackTrace');
    } finally {
      _isLoadingStates.value = false;
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final vendorData = {
      if (widget.editingVendor != null) 'vendor_id': widget.editingVendor!['vendor_id'],
      'vendor_name': _vendorNameController.text,
      'company_name': _companyNameController.text,
      'gst_number': _gstNumberController.text,
      'mobile_number': _mobileNumberController.text,
      'address': _addressController.text.isNotEmpty ? _addressController.text : null,
      'state': _selectedState.value,
    };

    final vendorProvider = context.read<VendorProviderNotifier>();
    bool success;
    if (widget.editingVendor != null) {
      success = await vendorProvider.updateVendor(vendorData);
    } else {
      success = await vendorProvider.createVendor(vendorData);
    }

    // Use the callback to notify the parent of the result.
    widget.onFormSubmitted(success);
  }

  @override
  Widget build(BuildContext context) {
    // Using SingleChildScrollView + Padding to prevent overflow and provide spacing.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Using custom const widgets for text fields where possible.
            CustomTextField2(
              controller: _vendorNameController,
              labelText: 'Vendor Name *'.tr,
              validator: (value) => value == null || value.isEmpty ? 'Required'.tr : null,
            ),
            const SizedBox(height: 12),
            CustomTextField2(
              controller: _companyNameController,
              labelText: 'Company Name *'.tr,
              validator: (value) => value == null || value.isEmpty ? 'Required'.tr : null,
            ),
            const SizedBox(height: 12),
            CustomTextField2(
              controller: _mobileNumberController,
              labelText: 'Mobile Number *'.tr,
              keyboardType: TextInputType.phone,
              validator: (value) =>
              value == null || value.isEmpty
                  ?  'Required'.tr
                  : !RegExp(r'^\d{10}$').hasMatch(value)
                  ? 'Mobile number must be 10 digits'.tr
                  : null,
            ),
            const SizedBox(height: 12),
            CustomTextField2(
              controller: _gstNumberController,
              labelText: 'GST Number (Optional)'.tr,
            ),
            const SizedBox(height: 12),
            CustomTextField2(
              controller: _addressController,
              labelText: 'Address (Optional)'.tr,
            ),
            const SizedBox(height: 12),
            // ValueListenableBuilder to only rebuild the dropdown when states are loading/loaded.
            ValueListenableBuilder<bool>(
              valueListenable: _isLoadingStates,
              builder: (context, isLoading, child) {
                if (isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ValueListenableBuilder<List<String>>(
                  valueListenable: _stateList,
                  builder: (context, states, child) {
                    return ValueListenableBuilder<String?>(
                      valueListenable: _selectedState,
                      builder: (context, selected, child) {
                        return DropdownButtonFormField<String>(
                          initialValue: selected,
                          decoration: InputDecoration(
                            labelText: 'State (Optional)'.tr,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          items: states.map((state) => DropdownMenuItem<String>(
                            value: state,
                            child: Text(state),
                          )).toList(),
                          onChanged: (value) => _selectedState.value = value,
                        );
                      },
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 20),
            // Using Consumer to rebuild only the button based on provider's loading state.
            Consumer<VendorProviderNotifier>(
              builder: (context, vendorProvider, child) {
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDarkColor, // Flat color
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: vendorProvider.isLoading ? null : _submitForm,
                  child: vendorProvider.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                        )
: Text(widget.editingVendor != null ? 'Update'.tr : 'Save'.tr),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}