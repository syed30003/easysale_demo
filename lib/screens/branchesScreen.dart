import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/employeeScreen.dart';
import 'package:pos/widgets/CommonWidget.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/apiConfig.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import 'package:flutter/foundation.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pos/config/language_provider.dart';


class BranchNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _branches = [];

  Future<void> loadBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      _branches = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      if (kDebugMode) print('Error: $e');
      if (kDebugMode) print('StackTrace: $stackTrace');
    } finally {
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> get branches => _branches;

  List<Map<String, dynamic>> roles = [];

  Future<void> loadRoles() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getRoles);
      roles = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      if (kDebugMode) print('Error: $e');
      if (kDebugMode) print('StackTrace: $stackTrace');
    } finally {
      notifyListeners();
    }
  }

  Future<void> addBranch(Map<String, dynamic> branchData) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.post(
        endpoint: ApiBath.createBranch,
        data: {...branchData, "user_id": LoginData?.userId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'branch_added_success'.tr,
          type: ToastType.success,
        );
        await loadBranches();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'error_adding_branch'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) print('Error: $e');
      if (kDebugMode) print('StackTrace: $stackTrace');
    }
  }

  Future<void> updateBranch(int branchId, Map<String, dynamic> branchData) async {
    try {
      final response = await _apiService.post(
        endpoint: '${ApiBath.updateBranch}',
        data: branchData,
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'branch_updated_success'.tr,
          type: ToastType.success,
        );
        await loadBranches();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'error_updating_branch'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) print('Error: $e');
      if (kDebugMode) print('StackTrace: $stackTrace');
    }
  }

  Future<void> deleteBranch(int branchId, String branchCode) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      if (LoginData?.branchCode == branchCode) {
        ToastificationService.showToast(
          description: 'cannot_delete_branch'.tr,
          type: ToastType.warning,
        );
        return;
      }
      final response = await _apiService.post(
        endpoint: '${ApiBath.deleteBranch}',
        data: {"branchId": branchId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'branch_deleted_success'.tr,
          type: ToastType.success,
        );
        await loadBranches();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'error_deleting_branch'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) print('Error: $e');
      if (kDebugMode) print('StackTrace: $stackTrace');
    }
  }
}


class BranchesScreen extends StatefulWidget {
  @override
  _BranchesScreenState createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> with WidgetsBindingObserver {
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => loadInit());
    _checkConnectivity();
    loadInit();
  }

  Future<void> loadInit() async {
    BranchNotifier notifier = Provider.of<BranchNotifier>(context, listen: false);
    EmployeeNotifier employeeNotifier = Provider.of<EmployeeNotifier>(context, listen: false);
    setState(() {
      isLoading = true;
    });
    await notifier.loadBranches();
    setState(() {
      isLoading = false;
    });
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

  Future<void> _onConnectivityChanged(List<ConnectivityResult> result) async {
    setState(() {
      isOffline = result == (result.contains(ConnectivityResult.none));
    });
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
    BranchNotifier notifier = Provider.of<BranchNotifier>(context);

    return PublicScaffold(
      isLoading: isLoading,
      title: 'branches'.tr,
      body: Consumer<BranchNotifier>(
        builder: (context, notifier, child) {
          if (notifier.branches.isEmpty) {
            return NoDataFoundScreen(
              imagePath: null,
              title: 'no_branches_title'.tr,
              message: 'add_branch_message'.tr,
            );
          }
          return ListView.builder(
            itemCount: notifier.branches.length,
            itemBuilder: (context, index) {
              final branch = notifier.branches[index];
              return BranchCard(
                branch: branch,
                onEdit: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => BranchForm(branch: branch)),
                  );
                },
                onDelete: () {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return CustomConfirmationDialog(
                        title: 'delete_branch'.tr,
                        content: 'delete_branch_confirm'.tr,
                        confirmText: 'delete'.tr,
                        cancelText: 'cancel'.tr,
                        onConfirm: () async {
                          await notifier.deleteBranch(branch['branch_id'], branch['branch_code']);
                        },
                      );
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
        child: const Icon(Icons.add, color: Colors.black),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BranchForm(branch: null),
            ),
          );
        },
      ),
    );
  }
}


class BranchCard extends StatelessWidget {
  final Map<String, dynamic> branch;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const BranchCard({
    Key? key,
    required this.branch,
    required this.onEdit,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.secondaryDarkColor,
              child: Text(
                (branch['branch_name']?[0] ?? ''),
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    branch['branch_name'] ?? 'branch_name_placeholder'.tr,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    branch['branch_code'] ?? 'branch_code_placeholder'.tr,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.visibility, color: Colors.blue),
              onPressed: () => _showBranchDetails(context, branch),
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

  void _showBranchDetails(BuildContext context, Map<String, dynamic> branch) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.location_city, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                'branch_details'.tr,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow('branch_name_label'.tr, branch['branch_name']),
                _detailRow('branch_code'.tr, branch['branch_code']),
                _detailRow('mobile'.tr, branch['mobile_number']),
                _detailRow('email'.tr, branch['email_address']),
                _detailRow('address'.tr, branch['branch_address']),
                _detailRow(
                  'customer_need_invoice'.tr,
                  branch['is_customer_need_for_invoice'] == 'Y'
                      ? 'yes'.tr
                      : branch['is_customer_need_for_invoice'] == 'N'
                          ? 'no'.tr
                          : 'na'.tr,
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton.icon(
              icon: const Icon(Icons.close, size: 16),
              label: Text('close'.tr),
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
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
          ),
          Expanded(
            child: Text(
              value ?? 'na'.tr,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}


class BranchForm extends StatefulWidget {
  Map<String, dynamic>? branch = null;

  BranchForm({super.key, this.branch});

  @override
  State<BranchForm> createState() => _BranchFormState();
}

class _BranchFormState extends State<BranchForm> {
  final _formKey = GlobalKey<FormState>();

  TextEditingController nameController = TextEditingController(text: "");
  TextEditingController mobileController = TextEditingController(text: "");
  TextEditingController branchCode = TextEditingController(text: "");
  TextEditingController emailController = TextEditingController(text: "");
  TextEditingController addressController = TextEditingController(text: "");
  String? isNeedCustomerForInvoice = 'N';
  String? branchStatus = 'InActive';
  String? enable_invoice_sharing = 'N';
  String? enable_receipt_print = 'N';
  String? enable_automatic_print = 'N';
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    reset();
  }

  void reset() {
    nameController = TextEditingController(text: widget.branch?['branch_name']);
    mobileController = TextEditingController(text: widget.branch?['mobile_number']);
    branchCode = TextEditingController(text: widget.branch?['branch_code']);
    emailController = TextEditingController(text: widget.branch?['email_address']);
    addressController = TextEditingController(text: widget.branch?['branch_address']);
    isNeedCustomerForInvoice = widget.branch?['is_customer_need_for_invoice'] ?? 'N';
    branchStatus = widget.branch?['branch_status'] ?? 'InActive';
    enable_invoice_sharing = widget.branch?['enable_invoice_sharing'] ?? 'N';
    enable_receipt_print = widget.branch?['enable_receipt_print'] ?? 'N';
    enable_automatic_print = widget.branch?['enable_automatic_print'] ?? 'N';
  }

  // Helper: Yes/No radio row builder
  Widget _buildYesNoRadio({
    required String title,
    required String? groupValue,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['Y', 'N'].map((value) {
            return Row(
              children: [
                Radio<String>(
                  value: value,
                  groupValue: groupValue,
                  onChanged: onChanged,
                ),
                Text(value == 'Y' ? 'yes'.tr : 'no'.tr),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      isLoading: isLoading,
      title: widget.branch == null ? 'create_branch'.tr : 'edit_branch'.tr,
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Branch Name
              CustomTextField2(
                controller: nameController,
                labelText: 'branch_name_required'.tr,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'branch_name_required_err'.tr;
                  }
                  return null;
                },
              ),

              // Branch Code
              CustomTextField2(
                controller: branchCode,
                labelText: 'branch_code_required'.tr,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'branch_code_required_err'.tr;
                  } else if (value.trim().length < 3) {
                    return 'branch_code_min_err'.tr;
                  } else if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value)) {
                    return 'branch_code_alphanumeric_err'.tr;
                  }
                  return null;
                },
                onChanged: (value) {
                  branchCode.text = value.toUpperCase();
                  branchCode.selection = TextSelection.fromPosition(
                    TextPosition(offset: branchCode.text.length),
                  );
                },
              ),

              // Mobile
              CustomTextField2(
                controller: mobileController,
                labelText: 'mobile_optional'.tr,
                keyboardType: TextInputType.phone,
              ),

              // Email
              CustomTextField2(
                controller: emailController,
                labelText: 'email_optional'.tr,
                keyboardType: TextInputType.emailAddress,
              ),

              // Address
              CustomTextField2(
                controller: addressController,
                labelText: 'address_optional'.tr,
              ),

              // Need Customer for Invoice
              _buildYesNoRadio(
                title: 'need_customer_invoice'.tr,
                groupValue: isNeedCustomerForInvoice,
                onChanged: (value) => setState(() => isNeedCustomerForInvoice = value!),
              ),

              // Enable Invoice Sharing
              _buildYesNoRadio(
                title: 'enable_invoice_sharing_label'.tr,
                groupValue: enable_invoice_sharing,
                onChanged: (value) => setState(() => enable_invoice_sharing = value!),
              ),

              // Enable Receipt Print
              _buildYesNoRadio(
                title: 'enable_receipt_print_label'.tr,
                groupValue: enable_receipt_print,
                onChanged: (value) => setState(() => enable_receipt_print = value!),
              ),

              // Enable Automatic Printing
              _buildYesNoRadio(
                title: 'enable_automatic_print_label'.tr,
                groupValue: enable_automatic_print,
                onChanged: (value) => setState(() => enable_automatic_print = value!),
              ),

              // Branch Status
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'branch_status_label'.tr,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ('Active'.tr, 'active'.tr),
                      ('Inactive'.tr, 'inactive'.tr),
                    ].map((entry) {
                      return Row(
                        children: [
                          Radio<String>(
                            value: entry.$1,       // API value மாறாது
                            groupValue: branchStatus,
                            onChanged: (v) => setState(() => branchStatus = v!),
                          ),
                          Text(entry.$2),          // Display text மட்டும் translated
                        ],
                      );
                    }).toList(),
                  ),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SmallButton(
                        text: 'cancel'.tr,
                        onPressed: () => Navigator.of(context).pop(),
                        backgroundColor: AppColors.secondaryDarkColor,
                      ),
                      const SizedBox(width: 16),
                      SmallButton(
                        text: 'save'.tr,
                        backgroundColor: AppColors.successColor,
                        onPressed: () async {
                          if (_formKey.currentState?.validate() ?? false) {
                            setState(() => isLoading = true);

                            final newBranch = {
                              "branchId": widget.branch?['branch_id'],
                              "branch_name": nameController.text,
                              "branch_code": branchCode.text,
                              "mobile_number": mobileController.text,
                              "email_address": emailController.text,
                              "branch_address": addressController.text,
                              "is_customer_need_for_invoice": isNeedCustomerForInvoice,
                              "branch_status": branchStatus,
                              "enable_invoice_sharing": enable_invoice_sharing,
                              "enable_receipt_print": enable_receipt_print,
                              "enable_automatic_print": enable_automatic_print,
                            };

                            BranchNotifier notifier =
                                Provider.of<BranchNotifier>(context, listen: false);

                            if (widget.branch == null) {
                              await notifier.addBranch(newBranch);
                            } else {
                              await notifier.updateBranch(widget.branch?['branch_id'], newBranch);
                            }

                            Navigator.of(context).pop();
                            setState(() => isLoading = false);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}