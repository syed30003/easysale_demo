import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pos/config/language_provider.dart';
import '../../Services/apiService.dart';
import '../../Services/toastService.dart';
import '../../config/AppColors.dart';
import '../../config/apiConfig.dart';
import '../../widgets/CommonWidget.dart';
import '../../widgets/buttonsWidget.dart';
import '../../widgets/lebelWidget.dart';
import '../../widgets/textBoxWidget.dart';


class TableManagementNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  // State variables
  List<Map<String, dynamic>> tables = [];
  List<Map<String, dynamic>> branches = [];
  List<Map<String, dynamic>> employees = [];
  List<Map<String, dynamic>> priceMasters = [];
  bool isLoading = false;
  int? selectedBranchId;

  // Initialize data
  Future<void> initialize() async {
    await loadBranches();
  }

  // Load branches
  Future<void> loadBranches() async {
    try {
      isLoading = true;
      notifyListeners();

      final response = await _apiService.get(endpoint: ApiBath.getBranches);

      if (response != null && response['success'] == true) {
        branches = List<Map<String, dynamic>>.from(response['data']);
      } else {
        branches = [];
        showError(response?['message'] ?? 'Failed to fetch branches');
      }
    } catch (e) {
      branches = [];
      showError('Error loading branches: ${e.toString()}');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // Load tables and employees for selected branch
  Future<void> loadBranchData(int branchId) async {
    try {
      isLoading = true;
      selectedBranchId = branchId;
      notifyListeners();

      await Future.wait([
        loadTables(branchId: branchId),
        loadEmployees(branchId: branchId),
        loadPriceMasters(),
      ]);
    } catch (e) {
      showError('Error loading branch data: ${e.toString()}');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTables({required int branchId}) async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getTabelList,
        queryParameters: {'branch_id': branchId},
      );

      if (response != null && response['success'] == true) {
        tables = List<Map<String, dynamic>>.from(response['data'])
            .map((table) => table..putIfAbsent('status', () => 'available'.tr))
            .toList();
      } else {
        tables = [];
        showError(response?['message'] ?? 'Failed to fetch tables');
      }
      notifyListeners();
    } catch (e) {
      tables = [];
      showError('Error loading tables: ${e.toString()}');
      notifyListeners();
    }
  }

  Future<void> loadEmployees({required int branchId}) async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getEmployee,
        queryParameters: {'branch_id': branchId},
      );

      if (response != null && response['success'] == true) {
        employees = List<Map<String, dynamic>>.from(response['data'])
            .where((emp) => emp['role_name'] == 'Waiter')
            .toList();
      } else {
        employees = [];
      }
    } catch (e) {
      employees = [];
      showError('Error loading employees: ${e.toString()}');
    }
  }

  Future<void> loadPriceMasters() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.get_price_master);

      if (response != null && response['success'] == true) {
        priceMasters = List<Map<String, dynamic>>.from(response['data']);
      } else {
        showError(response?['message'] ?? 'Failed to fetch price masters');
      }
    } catch (e) {
      priceMasters = [];
      showError('Error loading price masters: ${e.toString()}');
    }
  }

  Future<void> createTable({
    required String tableName,
    required int tableCapacity,
    required int waiterId,
    required int branchId,
    required int priceMasterId,
  }) async {
    try {
      isLoading = true;
      notifyListeners();

      final response = await _apiService.post(
        endpoint: ApiBath.tableCreate,
        data: {
          "table_name": tableName,
          "table_capacity": tableCapacity,
          "waiter_id": waiterId,
          "branch_id": branchId,
          "price_master_id": priceMasterId,
        },
      );

      if (response != null && response['success'] == true) {
        showSuccess('table_created'.tr);
        await loadTables(branchId: branchId);
      } else {
        showError(response?["message"] ?? "Failed to create table");
      }
    } catch (e) {
      showError("Error creating table: ${e.toString()}");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateTableStatus(int tableId, String status) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.tableUpdate,
        data: {
          "table_id": tableId,
          "status": status,
        },
      );

      if (response != null && response['success'] == true) {
        showSuccess('table_status_updated'.tr);
        await loadTables(branchId: selectedBranchId!);
      } else {
        showError(response?["message"] ?? "Failed to update table status");
      }
    } catch (e) {
      showError("Error updating table status: ${e.toString()}");
    }
  }

  void showError(String message) {
    ToastificationService.showToast(
      description: message,
      type: ToastType.danger,
    );
  }

  void showSuccess(String message) {
    ToastificationService.showToast(
      description: message,
      type: ToastType.success,
    );
  }
}

class TableManagementScreen extends StatefulWidget {
  const TableManagementScreen({super.key});
  @override
  _TableManagementScreenState createState() => _TableManagementScreenState();
}

class _TableManagementScreenState extends State<TableManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tableNameController = TextEditingController();
  final _capacityController = TextEditingController();
  int? _selectedWaiterId;
  int? _selectedPriceMasterId;
  bool _showForm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TableManagementNotifier>(context, listen: false).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TableManagementNotifier>(
      builder: (context, provider, _) {
        return PublicScaffold(
          title: _showForm ? 'create_table'.tr : 'table_management'.tr,
          body: _buildContent(provider),
        );
      },
    );
  }

  Widget _buildContent(TableManagementNotifier provider) {
    if (provider.isLoading && provider.branches.isEmpty) {
      return Center(child: CircularProgressIndicator());
    }

    return WillPopScope(
      onWillPop: _handleBackPress,
      child: provider.selectedBranchId == null
          ? _buildBranchList(provider)
          : _buildTableManagement(provider),
    );
  }

  Future<bool> _handleBackPress() async {
    final provider = Provider.of<TableManagementNotifier>(context, listen: false);

    if (_showForm) {
      setState(() => _showForm = false);
      return false;
    } else if (provider.selectedBranchId != null) {
      provider.selectedBranchId = null;
      return false;
    }

    return true;
  }

  Widget _buildBranchList(TableManagementNotifier provider) {
    return Padding(
      padding: const EdgeInsets.all(3.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'select_branch'.tr,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDarkColor,
            ),
          ),
          SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: provider.branches.length,
              itemBuilder: (context, index) {
                final branch = provider.branches[index];
                return Card(
                  elevation: 2,
                  margin: EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(branch['branch_name']),
                    leading: Icon(Icons.store, color: AppColors.primaryDarkColor),
                    trailing: Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => provider.loadBranchData(branch['branch_id']),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableManagement(TableManagementNotifier provider) {
    return Column(
      children: [
        if (!_showForm) _buildManagementHeader(provider),
        Expanded(
          child: _showForm ? _buildCreateTableForm(provider) : _buildTablesView(provider),
        ),
      ],
    );
  }

  Widget _buildManagementHeader(TableManagementNotifier provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(width: 1.0, color: AppColors.primaryDarkColor.withOpacity(0.6)),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Branch Info Section
          Expanded(
            child: _showForm
                ? const SizedBox.shrink()
                : Row(
              children: [
                // Branch Icon Container
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryDarkColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.store,
                    color: AppColors.primaryDarkColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                // Branch Name Column
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'current_branch'.tr,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FutureBuilder(
                      future: _getBranchName(provider),
                      builder: (context, snapshot) {
                        return ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: Text(
                            snapshot.data ?? 'select_branch'.tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action Button (Animated)
          if (!_showForm)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => setState(() => _showForm = true),
                child: ScaleTransition(
                  scale: AlwaysStoppedAnimation<double>(_showForm ? 3.0 : 1.0),
                  child: FadeTransition(
                    opacity: AlwaysStoppedAnimation<double>(_showForm ? 0.7 : 1.0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryDarkColor.withOpacity(0.95),
                            AppColors.primaryDarkColor.withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(width: 2.0, color: Colors.white),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                            // color: AppColors.primaryDarkColor.withOpacity(0.5),
                            // blurRadius: 20,
                            // offset: const Offset(0,2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 10),
                          Text(
                            'create_new_table'.tr,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
  Future<String> _getBranchName(TableManagementNotifier provider) async {
    try {
      final branch = provider.branches.firstWhere(
            (b) => b['branch_id'] == provider.selectedBranchId,
        orElse: () => <String, dynamic>{},
      );
      return branch['branch_name'] ?? 'No Branch Selected';
    } catch (e) {
      return 'Loading...';
    }
  }

  Widget _buildCreateTableForm(TableManagementNotifier provider) {
    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            SizedBox(height: 0),
            _buildTableNameField(),
            SizedBox(height: 10),
            _buildCapacityField(),
            SizedBox(height: 9),
            _buildWaiterDropdown(provider),
            SizedBox(height: 10),
            _buildPriceMasterDropdown(provider),
            SizedBox(height: 20),
            _buildActionButtons(provider),
          ],
        ),
      ),
    );
  }

  Widget _buildTableNameField() {
    return CustomTextField2(
      labelText: 'table_name'.tr,
      controller: _tableNameController,
      validator: (value) => value?.isEmpty ?? true ? 'required'.tr : null,
    );
  }

  Widget _buildCapacityField() {
    return CustomTextField2(
      labelText: 'table_capacity'.tr,
      controller: _capacityController,
      keyboardType: TextInputType.number,
      validator: (value) {
        if (value?.isEmpty ?? true) return 'required'.tr;
        if (int.tryParse(value!) == null) return 'Invalid number';
        return null;
      },
    );
  }

  Widget _buildWaiterDropdown(TableManagementNotifier provider) {
    return CustomDropdown(
      labelText: 'select_waiter'.tr,
      value: _selectedWaiterId?.toString(),
      items: provider.employees.map((employee) => {
        "id": "${employee['employee_id']}",
        "name": "${employee['employee_name']}"
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedWaiterId = int.tryParse(value ?? '');
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select a waiter';
        }
        return null;
      },
    );
  }

  Widget _buildPriceMasterDropdown(TableManagementNotifier provider) {
    return CustomDropdown(
      labelText: 'select_price_master'.tr,
      value: _selectedPriceMasterId?.toString(),
      items: provider.priceMasters
          .map((priceMaster) => {
        "id": "${priceMaster['price_master_id']}",
        "name": "${priceMaster['price_master_name']}"
      })
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedPriceMasterId = int.tryParse(value ?? '');
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select a price master';
        }
        return null;
      },
    );
  }

  Widget _buildActionButtons(TableManagementNotifier provider) {
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.0),
            child: CommonButton(
              onPressed: () => _submitForm(provider),
              text: 'save_table'.tr,
              backgroundColor: AppColors.successColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTablesView(TableManagementNotifier provider) {
    if (provider.isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    if (provider.tables.isEmpty) {
      return NoDataFoundScreen(
        imagePath: null,
        title: 'no_tables_added'.tr,
        message: 'add_tables_msg'.tr,
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(0),
      itemCount: provider.tables.length,
      itemBuilder: (context, index) {
        final table = provider.tables[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: _buildTableCard(provider, table),
        );
      },
    );
  }

  Widget _buildTableCard(TableManagementNotifier provider, Map<String, dynamic> table) {
    return Card(
      elevation: 14,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200, width: 0.0),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {}, // Keep your original onTap functionality
        child: Container(
          padding: EdgeInsets.all(0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            //border: Border.all(width: 1.9, color: Colors.black),

            color: Colors.white54,
          ),
          child: Row(
            children: [
              // Icon Container with Background
              Container(
                height: 130,
                width: 90,
                padding: EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primaryDarkColor,
                      Colors.green,
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                    topRight: Radius.zero,
                    bottomRight: Radius.zero,
                  ),
                ),
                child: Icon(
                  Icons.table_restaurant,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              SizedBox(width: 20),

              // Table Info Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      table['table_name'] ?? 'Table',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade900,
                      ),
                    ),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        ShaderMask(
                          shaderCallback: (Rect bounds) {
                            return LinearGradient(
                              colors: [
                                AppColors.secondaryDarkColor,
                                AppColors.primaryDarkColor,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ).createShader(bounds);
                          },
                          blendMode: BlendMode.srcIn,
                          child: Icon(Icons.people, size: 18),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Capacity  : ${table['table_capacity']}',
                          style: TextStyle(
                              color: Colors.black, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        ShaderMask(
                          shaderCallback: (Rect bounds) {
                            return LinearGradient(
                              colors: [
                                AppColors.secondaryDarkColor,
                                AppColors.primaryDarkColor,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ).createShader(bounds);
                          },
                          blendMode: BlendMode.srcIn,
                          child: Icon(Icons.person, size: 18),
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Waiter     : ${table['employee_name'] ?? 'Unassigned'}',
                            style: TextStyle(
                                color: Colors.black, fontSize: 14, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        ShaderMask(
                          shaderCallback: (Rect bounds) {
                            return LinearGradient(
                              colors: [
                                AppColors.secondaryDarkColor,
                                AppColors.primaryDarkColor,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ).createShader(bounds);
                          },
                          blendMode: BlendMode.srcIn,
                          child: Icon(Icons.ac_unit, size: 18),
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Zone        : ${table['price_master_name'] ?? 'na'.tr}',
                            style: TextStyle(
                                color: Colors.black, fontSize: 14, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitForm(TableManagementNotifier provider) async {
    if (_formKey.currentState!.validate()) {
      await provider.createTable(
        tableName: _tableNameController.text.toUpperCase(),
        tableCapacity: int.parse(_capacityController.text),
        waiterId: _selectedWaiterId!,
        branchId: provider.selectedBranchId!,
        priceMasterId: _selectedPriceMasterId!,
      );

      if (mounted) {
        setState(() {
          _showForm = false;
          _tableNameController.clear();
          _capacityController.clear();
          _selectedWaiterId = null;
          _selectedPriceMasterId = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _tableNameController.dispose();
    _capacityController.dispose();
    super.dispose();
  }
}