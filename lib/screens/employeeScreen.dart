import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/widgets/CommonWidget.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/apiConfig.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import 'package:provider/provider.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'branchesScreen.dart';
import 'package:pos/config/language_provider.dart';

class EmployeeNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> employees = [];
  List<Map<String, dynamic>> roles = [];

  Future<void> loadEmployees() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getEmployee);
      employees = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
       description: '${'error_loading_employees'.tr}: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        // ignore: avoid_print
        print('Error: $e');
        // ignore: avoid_print
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  Future<bool> addEmployee(Map<String, dynamic> employeeData) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.post(
        endpoint: ApiBath.createEmployee,
        data: {...employeeData, "user_id": LoginData?.userId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
       description: 'employee_added_success'.tr,
          type: ToastType.success,
        );
        await loadEmployees();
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
       description: '${'error_adding_employee'.tr}: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        // ignore: avoid_print
        print('Error: $e');
        // ignore: avoid_print
        print('StackTrace: $stackTrace');
      }
      return false;
    }
  }

  Future<bool> updateEmployee(int employeeId, Map<String, dynamic> employeeData) async {
    try {
      final response = await _apiService.post(
        endpoint: '${ApiBath.updateEmployee}',
        data: employeeData,
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
         description: 'employee_updated_success'.tr,
          type: ToastType.success,
        );
        await loadEmployees();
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
       description: '${'error_updating_employee'.tr}: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        // ignore: avoid_print
        print('Error: $e');
        // ignore: avoid_print
        print('StackTrace: $stackTrace');
      }
      return false;
    }
  }

  Future<void> deleteEmployee(int employeeId) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
     if (LoginData?.employeeId.toString() == employeeId.toString()) {
        ToastificationService.showToast(
          description: 'cannot_delete_employee'.tr,
          type: ToastType.warning,
        );
        return;
      }
       print('🗑️ Delete request data: {"employee_id": $employeeId}');
    print('🗑️ Delete endpoint: ${ApiBath.deleteEmployee}');
      final response = await _apiService.post(
        endpoint: '${ApiBath.deleteEmployee}',
       // data: {"id": employeeId},
       data: {"employee_id": employeeId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'employee_deleted_success'.tr,
          type: ToastType.success,
        );
        loadEmployees();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
      description: '${'error_deleting_employee'.tr}: ${e.toString()}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        // ignore: avoid_print
        print('Error: $e');
        // ignore: avoid_print
        print('StackTrace: $stackTrace');
      }
    }
  }
}
class EmployeesScreen extends StatefulWidget {
  @override
  _EmployeesScreenState createState() => _EmployeesScreenState();
}
class _EmployeesScreenState extends State<EmployeesScreen> with WidgetsBindingObserver {
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadInit();
    _checkConnectivity();
  }

  Future<void> loadInit() async {
    EmployeeNotifier employeeNotifier = Provider.of<EmployeeNotifier>(context, listen: false);
    setState(() {
      isLoading = true;
    });
    await employeeNotifier.loadEmployees();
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
      isOffline = result.contains(ConnectivityResult.none);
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
    EmployeeNotifier employeeNotifier = Provider.of<EmployeeNotifier>(context);
    return PublicScaffold(
      isLoading: isLoading,
      title: 'employees'.tr,
      body: employeeNotifier.employees.isNotEmpty
          ? ListView.builder(
        itemCount: employeeNotifier.employees.length,
        itemBuilder: (context, index) {
          final employee = employeeNotifier.employees[index];
          return EmployeeCard(
            employee: employee,
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EmployeeForm(employee: employee),
                ),
              );
            },
            onDelete: () {
              showDialog(
                context: context,
                builder: (context) {
                  return CustomConfirmationDialog(
                   title: 'delete_employee'.tr,
content: 'delete_employee_confirm'.tr,
confirmText: 'delete'.tr,
cancelText: 'cancel'.tr,
                    onConfirm: () async {
                      setState(() {
                        isLoading = true;
                      });
                      await employeeNotifier.deleteEmployee(
  int.tryParse(employee['employee_id'].toString()) ?? 0
);                      setState(() {
                        isLoading = false;
                      });
                    },
                  );
                },
              );
            },
            onView: () {
              _showEmployeeDetails(context, employee);
            },
          );
        },
      )
          : NoDataFoundScreen(
        imagePath: null,
        title: 'no_employees_added'.tr,
        message: 'add_employees_msg'.tr,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryDarkColor,
        child: Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EmployeeForm(employee: null),
            ),
          );
        },
      ),
    );
  }

  void _showEmployeeDetails(BuildContext context, Map<String, dynamic> employee) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.person, color: AppColors.primaryDarkColor),
              const SizedBox(width: 8),
               Text('employee_details'.tr, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow('name'.tr, employee['employee_name']),
                _detailRow('code'.tr, employee['employee_code']),
                _detailRow('mobile'.tr, employee['mobile_number']),
                _detailRow('email'.tr, employee['email_address']),
_detailRow('address'.tr, employee['employee_address']),
                _detailRow('status'.tr, employee['employee_status']),
                _detailRow('branch'.tr, employee['branch_name']),
                _detailRow('role_label'.tr, employee['role_name']),
                _detailRow('user_name'.tr, employee['username']),
                _detailRow('safety_pin'.tr, employee['safety_pin']),
              ],
            ),
          ),
          actions: [
            ElevatedButton.icon(
              icon: const Icon(Icons.close, size: 16),
              label:  Text('close'.tr),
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
              value ?? 'not_available'.tr,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}
class EmployeeCard extends StatelessWidget {
  final Map<String, dynamic> employee;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onView;

  const EmployeeCard({
    Key? key,
    required this.employee,
    required this.onEdit,
    required this.onDelete,
    required this.onView,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.blueGrey,
              child: Text(
                (employee['employee_name']?[0] ?? ''),
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (employee['employee_name'] ?? 'employee_name'.tr),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (employee['role_name'] ?? 'role_label'.tr) + ' - ' + employee['employee_code'],
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.visibility, color: Colors.blue),
                  onPressed: onView,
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
          ],
        ),
      ),
    );
  }
}
class EmployeeForm extends StatefulWidget {
  final Map<String, dynamic>? employee;
  const EmployeeForm({super.key, this.employee});

  @override
  State<EmployeeForm> createState() => _EmployeeFormState();
}
class _EmployeeFormState extends State<EmployeeForm> {
  late final GlobalKey<FormState> _formKey;
  late final TextEditingController _nameController;
  late final TextEditingController _safetyPinController;
  late final TextEditingController _userNameController;
  late final ValueNotifier<String> _selectedStatus;
  late final ValueNotifier<String> _locationTrackingStatus;
  late final ValueNotifier<String?> _selectedRoleId;
  late final ValueNotifier<String?> _selectedBranchId;
  late final ValueNotifier<bool> _isLoading;

  @override
  void initState() {
    super.initState();
    _formKey = GlobalKey<FormState>();
    _nameController = TextEditingController();
    _safetyPinController = TextEditingController();
    _userNameController = TextEditingController();
    _selectedStatus = ValueNotifier<String>('Active'.tr);
    _locationTrackingStatus = ValueNotifier<String>('N');
    _selectedRoleId = ValueNotifier<String?>(null);
    _selectedBranchId = ValueNotifier<String?>(null);
    _isLoading = ValueNotifier<bool>(false);

    reset();
    loadStart();
  }

  void reset() {
    _nameController.text = widget.employee?['employee_name'] ?? '';
    _userNameController.text = widget.employee?['username'] ?? '';
    _safetyPinController.text = widget.employee?['safety_pin'] ?? '';
    _selectedStatus.value = widget.employee?['employee_status'] ?? 'Active'.tr;
    _selectedRoleId.value = widget.employee?['role_id']?.toString();
    _selectedBranchId.value = widget.employee?['branch_id']?.toString();
    _locationTrackingStatus.value = widget.employee?['is_tracking_location']?.toString() ?? 'N';
  }

  void loadStart() async {
    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context, listen: false);
    await Future.wait([
      branchNotifier.loadRoles(),
      branchNotifier.loadBranches(),
    ]);
  }

  bool _isSequential(String pin) {
    List<String> sequentialPins = [
      '1234', '2345', '3456', '4567', '5678', '6789', '7890', '0987', '9876', '8765',
      '7654', '6543', '5432', '4321'
    ];
    return sequentialPins.contains(pin);
  }
  @override
  void dispose() {
    _nameController.dispose();
    _safetyPinController.dispose();
    _userNameController.dispose();
    _selectedStatus.dispose();
    _locationTrackingStatus.dispose();
    _selectedRoleId.dispose();
    _selectedBranchId.dispose();
    _isLoading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context);
    return ValueListenableBuilder<bool>(
        valueListenable: _isLoading,
        builder: (context, isLoadingValue, child) {
      return PublicScaffold(
        isLoading: isLoadingValue,
        title: widget.employee == null ? 'add_employee'.tr : 'edit_employee'.tr,
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              CustomTextField2(
                controller: _userNameController,
                labelText: 'username'.tr,
                validator: (value) {
                  if (value == null || value.trim().isEmpty)return 'username_required'.tr;
                  if (value.length < 6)  return 'username_min_length'.tr;
                  if (value.contains(' ')) return 'username_no_spaces'.tr;
                  return null;
                },
              ),
              CustomTextField2(
                maxLength: 4,
                controller: _safetyPinController,
                labelText: 'safety_pin'.tr,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'safety_pin_required'.tr;
                  if (value.length != 4) return 'safety_pin_exact'.tr;
                  if (!RegExp(r'^\d{4}$').hasMatch(value)) return 'safety_pin_numbers_only'.tr;
                  if (_isSequential(value))  return 'safety_pin_serial'.tr;
                  return null;
                },
              ),
              CustomTextField2(
                controller: _nameController,
                labelText: 'employee_name'.tr,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'employee_name_required'.tr;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                   Text('status_label'.tr),
                  ValueListenableBuilder<String>(
                      valueListenable: _selectedStatus,
                      builder: (context, status, child) {
                        return Row(
                          children: [
                            ChoiceChip(
                              label: const Text("Active"),
                              selected: status == "Active",
                              onSelected: (isSelected) {
                                if (isSelected) _selectedStatus.value = "Active";
                              },
                              selectedColor: AppColors.successColor,
                              backgroundColor: AppColors.lightGrey,
                            ),
                            const SizedBox(width: 10),
                            ChoiceChip(
                              label: const Text("Inactive"),
                              selected: status == "Inactive",
                              onSelected: (isSelected) {
                                if (isSelected) _selectedStatus.value = "Inactive";
                              },
                              selectedColor: AppColors.dangerColor,
                              backgroundColor: AppColors.lightGrey,
                            ),
                          ],
                        );
                      }),
                ],
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<String?>(
                valueListenable: _selectedRoleId,
                builder: (context, selectedRoleIdValue, child) => CustomDropdown(
                  labelText: 'select_role'.tr,
                  value: selectedRoleIdValue,
                  items: branchNotifier.roles.map((role) {
                    return {"id": "${role['role_id']}", "name": "${role['role_name']}"};
                  }).toList(),
                  onChanged: (value) => _selectedRoleId.value = value,
                  validator: (value) => (value == null || value.isEmpty) ? 'role_required'.tr : null,
                ),
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<String?>(
                valueListenable: _selectedBranchId,
                builder: (context, selectedBranchIdValue, child) => CustomDropdown(
                  labelText: 'select_branch'.tr,
                  value: selectedBranchIdValue,
                  items: branchNotifier.branches.map((branch) {
                    return {"id": "${branch['branch_id']}", "name": "${branch['branch_name']}"};
                  }).toList(),
                  onChanged: (value) => _selectedBranchId.value = value,
                  validator: (value) => (value == null || value.isEmpty) ?  'branch_required'.tr
 : null,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                   Text('location_tracking'.tr),
                  ValueListenableBuilder<String>(
                      valueListenable: _locationTrackingStatus,
                      builder: (context, status, child) {
                        return Row(
                          children: [
                            ChoiceChip(
                              label:  Text('yes'.tr),
                              selected: status == "Y",
                              onSelected: (isSelected) {
                                if (isSelected) _locationTrackingStatus.value = "Y";
                              },
                              selectedColor: AppColors.successColor,
                              backgroundColor: AppColors.lightGrey,
                            ),
                            const SizedBox(width: 10),
                            ChoiceChip(
                              label:  Text('no'.tr),
                              selected: status == "N",
                              onSelected: (isSelected) {
                                if (isSelected) _locationTrackingStatus.value = "N";
                              },
                              selectedColor: AppColors.dangerColor,
                              backgroundColor: AppColors.lightGrey,
                            ),
                          ],
                        );
                      }),
                ],
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SmallButton(
                    onPressed: () => Navigator.of(context).pop(),
                   text: 'cancel'.tr,
                    backgroundColor: AppColors.secondaryDarkColor,
                  ),
                  const SizedBox(width: 10),
                  SmallButton(
                    onPressed: () async {
                      if (_formKey.currentState?.validate() ?? false) {
                        _isLoading.value = true;
                        final newEmployee = {
                          "employee_id": widget.employee?['employee_id'],
                          "employee_name": _nameController.text,
                          "employee_status": _selectedStatus.value,
                          "role_id": _selectedRoleId.value,
                          "branch_id": _selectedBranchId.value,
                          "safety_pin": _safetyPinController.text,
                          "user_name": _userNameController.text,
                        };
                        EmployeeNotifier employeeNotifier =
                        Provider.of<EmployeeNotifier>(context, listen: false);
                        bool success;
                        if (widget.employee == null) {
                          success = await employeeNotifier.addEmployee(newEmployee);
                        } else {
                          success = await employeeNotifier.updateEmployee(
                              widget.employee!['employee_id'], newEmployee);
                        }
                        if (success) {
                          Navigator.of(context).pop();
                        }
                        _isLoading.value = false;
                      }
                    },
                   text: 'save'.tr,
                    backgroundColor: AppColors.successColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }
}
