import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/widgets/CommonWidget.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/apiConfig.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pos/config/language_provider.dart';

class TaxNotifier extends ChangeNotifier {
  // TaxNotifier(ApiService apiService) : super(apiService);

  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> taxMasterList = [];
  Future<void> loadTaxMaster() async {
    try {

      final response = await _apiService.get(endpoint: ApiBath.getTaxMasterList);
      taxMasterList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading Taxes: ${e.toString()}',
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
  List<Map<String, dynamic>> taxNameList = [];
  Future<void> loadTaxNames() async {

    try {
      final response = await _apiService.get(endpoint: ApiBath.getTaxNameList); // Ensure you have the correct endpoint for roles
      taxNameList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading roles: ${e.toString()}',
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
  Future<void> addTaxMaster(Map<String, dynamic> createData) async {
    try {
      final LoginData=await SessionStorageService.getUserInfo();
      final response = await _apiService.post(
          endpoint: ApiBath.createTaxMasterName,
          data: {...createData, "user_id":LoginData?.userId },
          isFormData: false
      );
      if (response['success'] ==true) {
        ToastificationService.showToast(
          description: 'Tax added successfully',
          type: ToastType.success,
        );
        await loadTaxMaster();
        await loadTaxNames();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error adding Tax: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }
  Future<void> updateTaxMaster(dynamic id, Map<String, dynamic> createData) async {
    try {
      final response = await _apiService.post(
          endpoint: '${ApiBath.updateTaxMasterName}',
          data: createData,
          isFormData: false

      );
      if (response['success'] ==true) {
        ToastificationService.showToast(
          description: 'Tax updated successfully',
          type: ToastType.success,
        );
        await loadTaxMaster();
        await loadTaxNames();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error updating Tax: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }


  Future<void> deleteTaxMaster(int TaxId) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();

      final response = await _apiService.post(
          endpoint: '${ApiBath.deleteTaxMasterName}',
          data: {"setting_id":TaxId},
          isFormData: false
      );
      if (response['success'] ==true) {
        ToastificationService.showToast(
          description: 'Tax deleted successfully',
          type: ToastType.success,
        );
        await  loadTaxMaster();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error deleting Tax: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }

}

class TaxSettingScreen extends StatefulWidget {
  @override
  _TaxSettingScreenState createState() => _TaxSettingScreenState();
}

class _TaxSettingScreenState extends State<TaxSettingScreen> with WidgetsBindingObserver {
  // late TaxNotifier TaxNotifier;
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(false);
  // final TaxNotifier TaxNotifier = TaxNotifier();

  @override
  void initState() {
    super.initState();
    // TaxNotifier.loadTaxes();
    WidgetsBinding.instance.addObserver(this);

    // Check initial connectivity
    _checkConnectivity();
    loadInit();
  }
  Future<void> loadInit()async{
    TaxNotifier notifier = Provider.of<TaxNotifier>(context,listen: false);
    _isLoading.value = true;
    await notifier.loadTaxMaster();
    await notifier.loadTaxNames();
    _isLoading.value = false;

  }




  final ConnectivityService _connectivityService = ConnectivityService();
  bool isOffline = false;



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
    _isLoading.dispose();
    _stopListening();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    TaxNotifier notifier = Provider.of<TaxNotifier>(context);

    return ValueListenableBuilder<bool>(
      valueListenable: _isLoading,
      builder: (context, isLoading, child) {
        return PublicScaffold(
            isLoading: isLoading,
            title: 'taxes'.tr,
            body:
            // Return a placeholder if disposed or null.
            ListView.builder(
              itemCount: notifier.taxMasterList.length,
              itemBuilder: (context, index) {
                final tax = notifier.taxMasterList[index];
                return TaxSettingCard(
                  tax: tax,
                  onEdit: () {
                    _showTaxDialog(context, tax);
                  },
                  onDelete: () {
                    showDialog(
                      context: context,
                      builder: (context) {
                        return CustomConfirmationDialog(
                          title: 'delete_tax'.tr,
                          content: 'Are you sure you want to delete this Tax?',
                          confirmText: 'delete'.tr,
                          cancelText: 'Cancel'.tr,
                          onConfirm: () async {
                            _isLoading.value = true;
                            await notifier.deleteTaxMaster(tax['setting_id']);
                            _isLoading.value = false;
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
            floatingActionButton: FloatingActionButton(
              backgroundColor: AppColors.secondaryDarkColor,
              child: const Icon(Icons.add, color: Colors.white),
              onPressed: () => _showTaxDialog(context, {}),
            ));
          },
    );
  }

  Future<void> _showTaxDialog(BuildContext context, Map<String, dynamic> Tax) async {
    final _formKey = GlobalKey<FormState>();
    TaxNotifier taxNotifier = Provider.of<TaxNotifier>(context,listen: false);

    final taxpercentageController = TextEditingController(text: Tax['percentage']);
    String selectedTaxId =Tax['tax_name']  !=null ? Tax['tax_name'].toString():"";

    // Content Widget for the Dialog
    final content = StatefulBuilder(
      builder: (context, setState) {
        return Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomDropdownWithDialog(
                customOptionLabel: 'Enter New Tax Name',
                labelText: "",
                value: selectedTaxId,
                items:[ {"id": "", "name": 'select_tax'.tr
                },... (taxNotifier.taxNameList).map(
                      (role) {
                    return {"id": "${role['tax_name']}", "name": "${role['tax_name']}"
                    };
                  },
                )].toList(),
                onChanged: (value) {
                  setState(() {
                    selectedTaxId = value ?? '';
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select or enter a value';
                  }
                  return null;
                },
              ),


            CustomTextField2(
              controller: taxpercentageController,
              labelText: 'percentage'.tr,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Percentage is required';
                } else if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(value)) {
                  return 'Enter a percentage number';
                }
                return null;
              },
            ),


              // Radio button for Need Customer for Invoice



            ],
          ),
        );
      },
    );

    // Actions
    final actions = [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child:  Text('cancel'.tr),
      ),
      SmallButton(
        onPressed: () async {
          TaxNotifier notifier = Provider.of<TaxNotifier>(context, listen: false);

          if (_formKey.currentState?.validate() ?? false) {
            // Set loading state
            _isLoading.value = true;
            final newTax = {
              "tax_master_setting_id":Tax['setting_id'],
              "tax_name": selectedTaxId,
              "percentage":taxpercentageController.text
              // "Tax_name": nameController.text,
              // "mobile_number": mobileController.text,
              // "email_address": emailController.text,
              // "Tax_address": addressController.text,
              // "is_customer_need_for_invoice": isNeedCustomerForInvoice,
              // "Tax_status": TaxStatus,
              // "enable_invoice_sharing":enable_invoice_sharing,
              // "enable_receipt_print":enable_receipt_print,
              // "enable_automatic_print":enable_automatic_print

            };

            if (Tax.isEmpty) {
              await notifier.addTaxMaster(newTax);
            } else {
              await notifier.updateTaxMaster(Tax['tax_name'], newTax);
            }

            Navigator.of(context).pop();

            _isLoading.value = false;          }
        },
        text: 'save'.tr,
        backgroundColor: AppColors.successColor,
      ),
    ];

    // Show CustomDialog
    showDialog(
      context: context,
      builder: (context) {
        return CustomDialog(
          title: Tax.isEmpty ? 'add_tax'.tr : 'edit_tax'.tr,
          content: content,
          actions: actions,
        );
      },
    );
  }
}


class TaxSettingCard extends StatelessWidget {
  final Map<String, dynamic> tax;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TaxSettingCard({
    Key? key,
    required this.tax,
    required this.onEdit,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, // Flat color
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: Row(
        children: [
          // Placeholder for Tax image or icon
          CircleAvatar(
            backgroundColor: Colors.blueGrey.shade100,
            child: Text(
              (tax['tax_name']?[0] ?? 'T').toUpperCase(),
              style: const TextStyle(color: AppColors.lightGrey, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 16),

          // Tax details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tax['tax_name'] ?? 'tax_name'.tr,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${tax['percentage'] ?? '0'}%',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),

          // Action Buttons (View, Edit, Delete)
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.green),
                visualDensity: VisualDensity.compact,
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }


}



class TaxCreateUpdateScreen extends StatefulWidget {
  final Map<String, dynamic>? tax;
  TaxCreateUpdateScreen({this.tax});

  @override
  _TaxCreateUpdateScreenState createState() => _TaxCreateUpdateScreenState();
}

class _TaxCreateUpdateScreenState extends State<TaxCreateUpdateScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _taxNameController = TextEditingController();
  final TextEditingController _percentageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.tax != null) {
      _taxNameController.text = widget.tax!['tax_name'];
      _percentageController.text = widget.tax!['percentage'];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.tax == null ? 'Create Tax' : 'Update Tax')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _taxNameController,
                decoration: InputDecoration(labelText: 'tax_name'.tr),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter tax name';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _percentageController,
                decoration: InputDecoration(labelText: 'percentage_label'.tr),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter percentage';
                  }
                  return null;
                },
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    if (widget.tax == null) {
                      // Call create API
                    } else {
                      // Call update API
                    }
                  }
                },
                child: Text(widget.tax == null ? 'Create' : 'Update'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
