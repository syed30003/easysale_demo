
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../DataStruncture/LoginData.dart';
import '../Services/storageService.dart';
import '../config/AppColors.dart';
import '../config/apiConfig.dart';
import '../widgets/buttonsWidget.dart';
import '../Services/toastService.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import '../Services/apiService.dart';
import 'branchesScreen.dart';
import 'package:pos/config/language_provider.dart';


/// Notifier class to manage expenses-related operations
class ExpensesNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> expensesList = [];
  List<Map<String, dynamic>> expensesCategoryList = [];
  String? selectedBranchId;
  DateTime _selectedDate = DateTime.now();
  DateTimeRange? _selectedDateRange;

  // GETTERS
  DateTime get selectedDate => _selectedDate; // Retained for filter display
  DateTimeRange? get selectedDateRange => _selectedDateRange; // Retained for filter display

  // SETTERS
  void updateSelectedDate(DateTime date) {
    _selectedDate = date;
    _loadExpensesIfReady();
  }

  void updateSelectedDateRange(DateTimeRange? range) {
    _selectedDateRange = range;
    _loadExpensesIfReady();
  }

  void _loadExpensesIfReady() {
    if (selectedBranchId != null) {
      loadExpenses();
    }
  }
  Future<void> loadExpenses({String? branchId}) async {
    try {
      final params = <String, dynamic>{};
      if (selectedBranchId != null && selectedBranchId!.isNotEmpty) {
        params['branch_id'] = selectedBranchId;
      }

      if (_selectedDateRange != null) {
        params['from_date'] = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start);
        params['to_date'] = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end);
      } else {
        params['date'] = DateFormat('yyyy-MM-dd').format(_selectedDate);
      }

      final response = await _apiService.get(
        endpoint: ApiBath.getExpensesList,
        queryParameters: params,
      );
      expensesList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading expenses: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      notifyListeners();
    }
  }
  /// Fetches all expense categories from the API
  Future<void> loadExpensesCategoryName() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getExpenseCategoryNames);
      expensesCategoryList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading expense categories: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      notifyListeners();
    }
  }

  /// Adds a new expense
  Future<bool> addExpense(Map<String, dynamic> createData) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) throw Exception("User information not available.");
      final response = await _apiService.post(
        endpoint: ApiBath.createExpenses,
        data: {...createData, "user_id": loginData.userId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(description: 'Expense added successfully'.tr,
 type: ToastType.success);
        await loadExpenses();
        return true;
      } else {
        ToastificationService.showToast(
description: response['message'] ?? 'Failed to add expense.'.tr,
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(description: 'Error adding expense'.tr + ': ${e.toString()}',
 type: ToastType.danger);
    }
    return false;
  }

  /// Updates an existing expense
  Future<bool> updateExpense(Map<String, dynamic> updateData) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) throw Exception("User information not available.");
      final response = await _apiService.post(
        endpoint: ApiBath.updateExpenses,
        data: {...updateData, "user_id": loginData.userId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(description: 'Expense updated successfully'.tr,
 type: ToastType.success);
        await loadExpenses();
        return true;
      } else {
        ToastificationService.showToast(
description: response['message'] ?? 'Failed to update expense.'.tr,
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(description: 'Error updating expense'.tr + ': ${e.toString()}',
 type: ToastType.danger);
    }
    return false;
  }

  /// Deletes an expense
  Future<bool> deleteExpense(String expenseId) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null)throw Exception("User information not available.".tr);

      final response = await _apiService.post(
        endpoint: ApiBath.deleteExpenses,
        data: {"expense_id": expenseId, "user_id": loginData.userId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(description: 'Expense deleted successfully'.tr,
 type: ToastType.success);
        await loadExpenses(); // Refresh the list after deletion
        return true;
      } else {
        ToastificationService.showToast(
description: response['message'] ?? 'Failed to delete expense.'.tr,
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(description: 'Error deleting expense'.tr + ': ${e.toString()}',
 type: ToastType.danger);
    }
    return false;
  }
}

/// Screen to display the list of expenses
class ExpenseHistoryScreen extends StatefulWidget {
  @override
  _ExpenseHistoryScreenState createState() => _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends State<ExpenseHistoryScreen> {
  bool isLoading = false;
  UserModel? loginData;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    loginData = await SessionStorageService.getUserInfo();
    Provider.of<BranchNotifier>(context, listen: false).loadBranches();
    final expensesProvider = Provider.of<ExpensesNotifier>(context, listen: false);

    // Set default date range (yesterday to today)
    final now = DateTime.now();
    final yesterday = now.subtract(Duration(days: 1));
    expensesProvider._selectedDateRange = DateTimeRange(start: yesterday, end: now);

    // For admin, set empty branch ID to indicate "All Branches"
    if (loginData?.employeeRole == "Admin") {
      expensesProvider.selectedBranchId = "";
    } else {
      // For non-admin, set their branch ID
      expensesProvider.selectedBranchId = loginData?.branchId?.toString();
    }

    await _loadExpenses();
  }


  Future<void> _loadExpenses() async {
    final expensesProvider = Provider.of<ExpensesNotifier>(context, listen: false);
    try {
      setState(() => isLoading = true);
      await expensesProvider.loadExpenses(branchId: expensesProvider.selectedBranchId);
    } catch (e) {
      ToastificationService.showToast(description: 'Error loading expenses: ${e.toString()}', type: ToastType.danger);
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _deleteExpense(String expenseId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('confirm_deletion'.tr),
        content: Text('delete_expense_msg'.tr),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('cancel'.tr)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('delete'.tr)),
        ],
      ),
    );
    if (confirmed == true) {
      await Provider.of<ExpensesNotifier>(context, listen: false).deleteExpense(expenseId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expensesProvider = Provider.of<ExpensesNotifier>(context);
    final branchNotifier = Provider.of<BranchNotifier>(context);
    return
      PublicScaffold(
          title: 'Expenses'.tr,
          // action:
          //     CommonOutlinedIconButton(
          //       onPressed: () async {
          //         await Provider.of<ExpensesNotifier>(context, listen: false).loadExpensesCategoryName();
          //         Navigator.push(
          //           context,
          //           MaterialPageRoute(builder: (context) => EditExpensePopup(expense: null)),
          //         );
          //       },
          //       icon: Icons.add,
          //       label: 'Create',
          //       color: AppColors.secondaryDarkColor,
          //     ),

              // OutlinedButton.icon(
              //   onPressed: () async{
              //     await Provider.of<ExpensesNotifier>(context, listen: false).loadExpensesCategoryName();
              //     Navigator.push(
              //       context,
              //       MaterialPageRoute(builder: (context) => EditExpensePopup(expense: null)),
              //     );
              //     // setState(() {
              //     //   _currentPageIndex = _currentPageIndex == 0 ? 1 : 0;
              //     // });
              //   },
              //   icon: Icon( Icons.add,
              //       size: 18, color: AppColors.secondaryDarkColor),
              //   label: Text(
              //      'Create',
              //     style: TextStyle(
              //         fontSize: 14,
              //         fontWeight: FontWeight.w500,
              //         color: AppColors.secondaryDarkColor),
              //   ),
              //   style: OutlinedButton.styleFrom(
              //     foregroundColor: AppColors.secondaryDarkColor,
              //     side: BorderSide(
              //         color: AppColors.secondaryDarkColor, width: 1.2),
              //     padding:
              //     const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              //     shape: RoundedRectangleBorder(
              //       borderRadius: BorderRadius.circular(20),
              //     ),
              //   ),
              // ),




      // title: "Expenses",
      // floatingActionButton: FloatingActionButton(
      //   backgroundColor: AppColors.secondaryDarkColor,
      //   child: Icon(Icons.add, color: Colors.black),
      //   onPressed: () async {
      //     // Load categories before opening the form
      //     await Provider.of<ExpensesNotifier>(context, listen: false).loadExpensesCategoryName();
      //     Navigator.push(
      //       context,
      //       MaterialPageRoute(builder: (context) => EditExpensePopup(expense: null)),
      //     );
      //   },
      // ),
      body: Column(
        children: [
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: loginData?.employeeRole == 'Admin',
            isAllBranch: loginData?.employeeRole == 'Admin',
            selectedDate: expensesProvider.selectedDate,
            selectedBranch: expensesProvider.selectedBranchId,
            loginData: loginData,
            onDateSelected: (DateTime selectedDate) {
                expensesProvider.updateSelectedDate(selectedDate);
            },
            onDateRangeSelected: (DateTimeRange? selectedDateRange) {
                // The date range is set, now trigger the load.
                expensesProvider.updateSelectedDateRange(selectedDateRange);
            },
            onBranchSelected: (String? selectedBranchId) {
              expensesProvider.selectedBranchId = selectedBranchId;
              _loadExpenses();
            },
            onStartTimeSelected: (TimeOfDay? selectedStartTime) {},
            onEndTimeSelected: (TimeOfDay? selectedEndTime) {},
          ),
          // Expense List
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : Consumer<ExpensesNotifier>(
                    builder: (context, provider, child) {
                      if (provider.expensesList.isEmpty) {
                        return  NoDataFoundScreen(
                          title: 'oops_nothing_here'.tr,
                          message: 'no_expenses_msg'.tr,
                        );
                      }
                      return ListView.builder(
                        itemCount: provider.expensesList.length,
                        itemBuilder: (context, index) {
                          final expense = provider.expensesList[index];
                          return _ExpenseListItem(
                            expense: expense,
                            onDelete: () => _deleteExpense(expense['expense_id'].toString()),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// A stateless widget to display a single expense item.
/// It's extracted to be a const widget for performance optimization.
class _ExpenseListItem extends StatelessWidget {
  final Map<String, dynamic> expense;
  final VoidCallback onDelete;

  const _ExpenseListItem({required this.expense, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final formattedDate = expense['expense_for_the_day'] ?? '';
    final totalPaid = double.tryParse(expense['total_paid_amount']?.toString() ?? '0') ?? 0;
    final canDelete = totalPaid <= 0;

    return CustomCard(
      child: ListTile(
        title: Text(
          (expense['expenses_name'] ?? '').toString().toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkColor),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow('Amount'.tr, '₹${expense['expense_amount'] ?? 0}', isBold: true),
            if (totalPaid > 0)
              _buildInfoRow('Paid'.tr, '₹${totalPaid.toStringAsFixed(2)}', color: AppColors.successColor, isBold: true),
_buildInfoRow('Category'.tr, expense['category_name'] ?? 'N/A'),
            _buildInfoRow('Date'.tr, formattedDate),
          ],
        ),
        trailing: canDelete
            ? IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: onDelete,
              )
            : null,
      ),
    );
  }

  /// Helper widget to create a consistent row for displaying information.
  Widget _buildInfoRow(String label, String value, {Color? color, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text('$label:', style: TextStyle(color: color ?? Colors.black54))),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: color ?? AppColors.primaryDarkColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Popup screen for creating or editing an expense
class EditExpensePopup extends StatelessWidget {
  final Map<String, dynamic>? expense;
  final DateTime? selectedDate;

  const EditExpensePopup({this.expense, this.selectedDate});

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: expense == null ? 'create_expense'.tr : 'edit_expense'.tr,
      // action:
      // CommonOutlinedIconButton(
      //   onPressed: () async {
      //     Navigator.push(
      //       context,
      //       MaterialPageRoute(builder: (context) => ExpenseHistoryScreen()),
      //     );
      //   },
      //   icon: Icons.list,
      //   label: 'View',
      //   color: AppColors.secondaryDarkColor,
      // ),
      body: ExpenseForm(expense: expense, selectedDate: selectedDate),
    );
  }
}
/// Form widget for creating or editing an expense
class ExpenseForm extends StatefulWidget {
  final Map<String, dynamic>? expense;
  final DateTime? selectedDate;

  const ExpenseForm({this.expense, this.selectedDate});

  @override
  _ExpenseFormState createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _expenseNameController = TextEditingController();
  final TextEditingController _expenseAmountController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  UserModel? loginData = null;
  String? selectedBranch;
  String? selectedCategory;
  DateTime? selectedDate;
  String expenseType = "today"; // Default to "Today's Expense"
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final LoginData = await SessionStorageService.getUserInfo();

    setState(() {
      loginData = LoginData;
    });
    final branchProvider = Provider.of<BranchNotifier>(context, listen: false);
    final expensesProvider = Provider.of<ExpensesNotifier>(context, listen: false);

    await branchProvider.loadBranches();
    await expensesProvider.loadExpensesCategoryName();

    if (widget.expense != null) {
      _expenseNameController.text = widget.expense!['expenses_name'];
      _expenseAmountController.text = widget.expense!['expense_amount'].toString();
      _remarksController.text = widget.expense!['remarks'];
      selectedBranch = widget.expense!['branch_id'].toString();
      selectedCategory = widget.expense!['category_name'];

      if (widget.expense!['expense_date'] != null) {
        try {
          selectedDate = DateTime.parse(widget.expense!['expense_date']);
        } catch (e) {
          selectedDate = DateTime.now();
        }
      } else {
        selectedDate = widget.selectedDate ?? DateTime.now();
      }

      if (selectedDate != null && isSameDay(selectedDate!, DateTime.now())) {
        expenseType = "today";
      } else {
        expenseType = "previous";
      }
    } else {
      selectedDate = widget.selectedDate ?? DateTime.now();
    }

    setState(() => isLoading = false);
  }

  bool isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year && date1.month == date2.month && date1.day == date2.day;
  }

  Future<void> _submitExpense() async {

    if (!_formKey.currentState!.validate()) return;
    final LoginData = await SessionStorageService.getUserInfo();
    final expenseName = _expenseNameController.text.trim();
    final amountText = _expenseAmountController.text.trim();
    final remarks = _remarksController.text.trim();
    final double? amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      showDialog(
        context: context,
        builder: (_) => CustomConfirmationDialog(
          title: 'invalid_input'.tr,
          content: 'invalid_amount_msg'.tr,
          confirmText: 'ok'.tr,
          cancelText: "",
          onConfirm: () => Navigator.of(context).pop(),
        ),
      );
      return;
    }

    final formattedDate = expenseType == "today"
        ? DateFormat('yyyy-MM-dd').format(DateTime.now())
        : DateFormat('yyyy-MM-dd').format(selectedDate!);

    final data = {
      "expense_id": widget.expense?["expense_id"],

      "branch_id": LoginData?.employeeRole!='Admin'?LoginData?.branchId :selectedBranch,
      "category_name": selectedCategory,
      "expenses_name": expenseName,
      "expense_amount": amount,
      "remarks": remarks,
      "expense_date": formattedDate,
    };

    final result = widget.expense == null
        ? await Provider.of<ExpensesNotifier>(context, listen: false).addExpense(data)
        : await Provider.of<ExpensesNotifier>(context, listen: false).updateExpense(data);

    if (result == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<BranchNotifier, ExpensesNotifier>(
      builder: (context, branchProvider, expensesProvider, child) {
        if (isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        return Form(
          key: _formKey,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: ListView(
              children: [
                if (widget.expense == null) const SizedBox(height: 16),

                // Branch Dropdown for Admin
                if (loginData?.employeeRole == 'Admin') ...[
                  CustomDropdown(
                    labelText: 'branch'.tr,
                    value: selectedBranch,
                    items: branchProvider.branches.map((branch) {
                      return {'id': branch['branch_id'].toString(), 'name': branch['branch_name'] as String};
                    }).toList(),
                    onChanged: (value) => setState(() => selectedBranch = value),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select a branch'.tr;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // Category Dropdown
                CustomDropdownWithDialog(
                  labelText: 'category'.tr,
customOptionLabel: 'Enter New category'.tr,
                  value: selectedCategory,
                  items: [
                    {"id": "", "name": 'select_category'.tr},
                    ...expensesProvider.expensesCategoryList.map((category) {
                      return {
                        'id': category['category_name'].toString(),
                        'name': category['category_name'] as String,
                      };
                    }).toList(),
                  ],
                  onChanged: (value) => setState(() => selectedCategory = value ?? ''),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
return 'Please select or enter a category'.tr;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Expense Name Field
                CustomTextField2(
                  labelText: 'Expense Name'.tr,
                  controller: _expenseNameController,
                  keyboardType: TextInputType.text,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
return 'Expense name is required'.tr;
                    }
                    if (value.length < 3) {
return 'Expense name must be at least 3 characters'.tr;                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Amount Field
                CustomTextField2(
                  labelText: 'Amount'.tr,
                  controller: _expenseAmountController,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
return 'Amount is required'.tr;
                    }
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return 'Please enter a valid amount greater than zero'.tr;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Remarks Field
                CustomTextField2(
labelText: 'Remarks'.tr,
                  controller: _remarksController,
                  maxLength: 255,
                  validator: (value) {
                    if (value != null && value.length > 255) {
                      return 'Remarks cannot exceed 255 characters'.tr;                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Select Date Field
                if ((widget.expense != null) || (widget.expense == null && expenseType == "previous")) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                       Text(
                        'select_date'.tr,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      CustomDatePickerButton(
                        selectedDate: selectedDate ?? DateTime.now(),
                        onDateSelected: (newDate) => setState(() => selectedDate = newDate),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SmallButton(
text: 'Cancel'.tr,
                      onPressed: () => Navigator.of(context).pop(),
                      backgroundColor: AppColors.secondaryDarkColor,
                    ),
                    const SizedBox(width: 16),
                    SmallButton(
                      text: 'Save'.tr,
                      onPressed: _submitExpense,
                      backgroundColor: AppColors.successColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class GeneralPurchaseNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> purchasesList = [];
  List<Map<String, dynamic>> purchaseCategoryList = [];
  String? selectedBranchId;
  DateTime _selectedDate = DateTime.now();
  DateTimeRange? _selectedDateRange;

  DateTime get selectedDate => _selectedDate;
  DateTimeRange? get selectedDateRange => _selectedDateRange;

  set selectedDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
    _loadPurchasesIfReady();
  }

  set selectedDateRange(DateTimeRange? range) {
    _selectedDateRange = range;
    notifyListeners();
    _loadPurchasesIfReady();
  }

  void _loadPurchasesIfReady() {
    if (selectedBranchId != null) {
      loadPurchases();
    }
  }

  Future<void> loadPurchases({String? branchId}) async {
    try {
      final params = {
        'branch_id': selectedBranchId,
        'expense_type': 'purchase',
      };

      if (_selectedDateRange != null) {
        params['from_date'] = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start);
        params['to_date'] = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end);
      } else {
        params['date'] = DateFormat('yyyy-MM-dd').format(_selectedDate);
      }

      final response = await _apiService.get(
        endpoint: ApiBath.getExpensesList,
        queryParameters: params,
      );
      purchasesList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading purchases: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadPurchaseCategories() async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getExpenseCategoryNames,
        queryParameters: {'expense_type': 'purchase'},
      );
      purchaseCategoryList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading purchase categories: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      notifyListeners();
    }
  }

  Future<bool> addPurchase(Map<String, dynamic> createData) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) throw Exception("User information not available.");
      final response = await _apiService.post(
        endpoint: ApiBath.createExpenses,
        data: {...createData, "user_id": loginData.userId, "expense_type": "purchase"},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(description: 'Purchase added successfully', type: ToastType.success);
        await loadPurchases();
        return true;
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to add purchase.',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(description: 'Error adding purchase: ${e.toString()}', type: ToastType.danger);
    }
    return false;
  }

  Future<bool> updatePurchase(Map<String, dynamic> updateData) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) throw Exception("User information not available.");
      final response = await _apiService.post(
        endpoint: ApiBath.updateExpenses,
        data: {...updateData, "user_id": loginData.userId, "expense_type": "purchase"},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(description: 'Purchase updated successfully', type: ToastType.success);
        await loadPurchases();
        return true;
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to update purchase.',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(description: 'Error updating purchase: ${e.toString()}', type: ToastType.danger);
    }
    return false;
  }

  Future<bool> deletePurchase(String purchaseId) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) throw Exception("User information not available.");
      final response = await _apiService.post(
        endpoint: ApiBath.deleteExpenses,
        data: {"expense_id": purchaseId, "user_id": loginData.userId, "expense_type": "purchase"},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(description: 'Purchase deleted successfully', type: ToastType.success);
        await loadPurchases();
        return true;
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to delete purchase.',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(description: 'Error deleting purchase: ${e.toString()}', type: ToastType.danger);
    }
    return false;
  }
}

class GeneralPurchaseScreen extends StatefulWidget {
  @override
  _GeneralPurchaseScreenState createState() => _GeneralPurchaseScreenState();
}

class _GeneralPurchaseScreenState extends State<GeneralPurchaseScreen> {
  bool isLoading = false;
  UserModel? loginData;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    loginData = await SessionStorageService.getUserInfo();
    Provider.of<BranchNotifier>(context, listen: false).loadBranches();
    final purchaseProvider = Provider.of<GeneralPurchaseNotifier>(context, listen: false);

    // Set default date range (yesterday to today)
    final now = DateTime.now();
    final yesterday = now.subtract(Duration(days: 1));
    purchaseProvider.selectedDateRange = DateTimeRange(start: yesterday, end: now);

    if (loginData != null && loginData!.employeeRole == "Admin") {
      setState(() {
        purchaseProvider.selectedBranchId = loginData!.branchId.toString();
      });
    }
    await _loadPurchases();
  }

  Future<void> _loadPurchases() async {
    final purchaseProvider = Provider.of<GeneralPurchaseNotifier>(context, listen: false);
    try {
      setState(() => isLoading = true);
      await purchaseProvider.loadPurchaseCategories();
      await purchaseProvider.loadPurchases(branchId: purchaseProvider.selectedBranchId);
    } catch (e) {
      ToastificationService.showToast(description: 'Error loading purchases: ${e.toString()}', type: ToastType.danger);
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _deletePurchase(String purchaseId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('confirm_deletion'.tr),
        content: Text('delete_purchase_msg'.tr),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('cancel'.tr)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('delete'.tr)),
        ],
      ),
    );
    if (confirmed == true) {
      await Provider.of<GeneralPurchaseNotifier>(context, listen: false).deletePurchase(purchaseId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchaseProvider = Provider.of<GeneralPurchaseNotifier>(context);
    //final branchNotifier = Provider.of<BranchNotifier>(context);

    return PublicScaffold(
title: "General Purchases".tr,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.secondaryDarkColor,
        child: Icon(Icons.add, color: Colors.black),
        onPressed: () async {
          await Provider.of<GeneralPurchaseNotifier>(context, listen: false).loadPurchaseCategories();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => EditPurchasePopup(purchase: null)),
          );
        },
      ),
      body: Column(
        children: [
          // Filter Container
          FilterContainer(
            enableDateFilter: false,
            enableDateRangeFilter: true,
            enableTimeRangeFilter: false,
            enableBranchFilter: loginData?.employeeRole == 'Admin',
            selectedDate: purchaseProvider.selectedDate,
            selectedBranch: purchaseProvider.selectedBranchId,
            loginData: loginData,
            onDateSelected: (DateTime selectedDate) {
              purchaseProvider.selectedDate = selectedDate;
            },
            onDateRangeSelected: (DateTimeRange? selectedDateRange) {
              purchaseProvider.selectedDateRange = selectedDateRange;
              _loadPurchases();
            },
            onBranchSelected: (String? selectedBranchId) {
              purchaseProvider.selectedBranchId = selectedBranchId;
              _loadPurchases();
            },
            onStartTimeSelected: (TimeOfDay? selectedStartTime) {},
            onEndTimeSelected: (TimeOfDay? selectedEndTime) {},
          ),

          // Purchase List
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator())
                : purchaseProvider.purchasesList.isEmpty
                ? NoDataFoundScreen(
              imagePath: null,
              title: "No Purchases Found".tr,
              message: "No purchases are available for the selected date range.".tr,
            )
                : ListView.builder(
              itemCount: purchaseProvider.purchasesList.length,
              itemBuilder: (context, index) {
                final purchase = purchaseProvider.purchasesList[index];
                final formattedDate = purchase['expense_for_the_day'] ?? '';
                return Stack(
                  children: [
                    CustomCard(
                      child: ListTile(
                        title: Text(
                          purchase['expenses_name'] ?? '',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
"Amount".tr + "    : ₹${purchase['expense_amount'] ?? 0}",                              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkColor),
                            ),
                            Text("Category".tr + "  : ${purchase['category_name'] ?? 'N/A'}",),
                            Text("Date".tr + "          : $formattedDate",),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // IconButton(
                            //   icon: Icon(Icons.edit, color: AppColors.successColor),
                            //   onPressed: () async {
                            //     await Provider.of<GeneralPurchaseNotifier>(context, listen: false).loadPurchaseCategories();
                            //     Navigator.push(
                            //       context,
                            //       MaterialPageRoute(
                            //         builder: (context) => EditPurchasePopup(purchase: purchase),
                            //       ),
                            //     );
                            //   },
                            // ),

                            IconButton(
                              icon: Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deletePurchase(purchase['expense_id'].toString()),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class EditPurchasePopup extends StatelessWidget {
  final Map<String, dynamic>? purchase;
  final DateTime? selectedDate;

  const EditPurchasePopup({this.purchase, this.selectedDate});

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: purchase == null ? "Create Purchase".tr : "Edit Purchase".tr,
      body: PurchaseForm(purchase: purchase, selectedDate: selectedDate),
    );
  }
}

class PurchaseForm extends StatefulWidget {
  final Map<String, dynamic>? purchase;
  final DateTime? selectedDate;

  const PurchaseForm({this.purchase, this.selectedDate});

  @override
  _PurchaseFormState createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<PurchaseForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _purchaseNameController = TextEditingController();
  final TextEditingController _purchaseAmountController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  String? selectedBranch;
  String? selectedCategory;
  DateTime? selectedDate;
  String purchaseType = "today";
  bool isLoading = true;
  UserModel? loginData = null;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final LoginData = await SessionStorageService.getUserInfo();

    setState(() {
      loginData = LoginData;
    });
    final branchProvider = Provider.of<BranchNotifier>(context, listen: false);
    final purchaseProvider = Provider.of<GeneralPurchaseNotifier>(context, listen: false);

    await branchProvider.loadBranches();
    await purchaseProvider.loadPurchaseCategories();

    if (widget.purchase != null) {
      _purchaseNameController.text = widget.purchase!['expenses_name'];
      _purchaseAmountController.text = widget.purchase!['expense_amount'].toString();
      _remarksController.text = widget.purchase!['remarks'];
      selectedBranch = widget.purchase!['branch_id'].toString();
      selectedCategory = widget.purchase!['category_name'];

      if (widget.purchase!['expense_date'] != null) {
        try {
          selectedDate = DateTime.parse(widget.purchase!['expense_date']);
        } catch (e) {
          selectedDate = DateTime.now();
        }
      } else {
        selectedDate = widget.selectedDate ?? DateTime.now();
      }

      if (selectedDate != null && isSameDay(selectedDate!, DateTime.now())) {
        purchaseType = "today";
      } else {
        purchaseType = "previous";
      }
    } else {
      selectedDate = widget.selectedDate ?? DateTime.now();
    }

    setState(() => isLoading = false);
  }

  bool isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year && date1.month == date2.month && date1.day == date2.day;
  }

  Future<void> _submitPurchase() async {
    if (!_formKey.currentState!.validate()) return;
    final LoginData = await SessionStorageService.getUserInfo();
    final purchaseName = _purchaseNameController.text.trim();
    final amountText = _purchaseAmountController.text.trim();
    final remarks = _remarksController.text.trim();
    final double? amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      showDialog(
        context: context,
        builder: (_) => CustomConfirmationDialog(
          title: 'invalid_input'.tr,
          content: 'invalid_amount_msg'.tr,
          confirmText: 'ok'.tr,
          cancelText: "",
          onConfirm: () => Navigator.of(context).pop(),
        ),
      );
      return;
    }

    final formattedDate = purchaseType == "today"
        ? DateFormat('yyyy-MM-dd').format(DateTime.now())
        : DateFormat('yyyy-MM-dd').format(selectedDate!);

    final data = {
      "expense_id": widget.purchase?["expense_id"],
       "branch_id": LoginData?.employeeRole!='Admin'?LoginData?.branchId :selectedBranch,
      "category_name": selectedCategory,
      "expenses_name": purchaseName,
      "expense_amount": amount,
      "remarks": remarks,
      "expense_date": formattedDate,
      "expense_type": "purchase",
    };

    final result = widget.purchase == null
        ? await Provider.of<GeneralPurchaseNotifier>(context, listen: false).addPurchase(data)
        : await Provider.of<GeneralPurchaseNotifier>(context, listen: false).updatePurchase(data);

    if (result == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final branchProvider = Provider.of<BranchNotifier>(context);
    final purchaseProvider = Provider.of<GeneralPurchaseNotifier>(context);

    if (isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Container(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Branch Dropdown
              if (loginData?.employeeRole=='Admin')
                ...[CustomDropdown(
                  labelText: 'branch'.tr,
                  value: selectedBranch,
                  items: branchProvider.branches.map((branch) {
                    return {'id': branch['branch_id'].toString(), 'name': branch['branch_name'] as String};
                  }).toList(),
                  onChanged: (value) => setState(() => selectedBranch = value),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
return 'Please select a branch'.tr;
                    }
                    return null;
                  },
                ),  SizedBox(height: 16),],
              // Branch Dropdown
              // CustomDropdown(
              //   labelText: "Select Branch",
              //   value: selectedBranch,
              //   items: branchProvider.branches.map((branch) {
              //     return {'id': branch['branch_id'].toString(), 'name': branch['branch_name'] as String};
              //   }).toList(),
              //   onChanged: (value) => setState(() => selectedBranch = value),
              //   validator: (value) {
              //     if (value == null || value.isEmpty) {
              //       return 'Please select a branch';
              //     }
              //     return null;
              //   },
              // ),
              // SizedBox(height: 16),

              // Category Dropdown
              CustomDropdownWithDialog(
                labelText: "Select Category".tr,
customOptionLabel: 'Enter New category'.tr,
                value: selectedCategory,
                items: [
                  {"id": "", "name": 'select_category'.tr},
                  ...purchaseProvider.purchaseCategoryList.map((category) {
                    return {
                      'id': category['category_name'].toString(),
                      'name': category['category_name'] as String,
                    };
                  }).toList(),
                ],
                onChanged: (value) => setState(() => selectedCategory = value ?? ''),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select or enter a category'.tr;
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Purchase Name Field
              CustomTextField2(
                labelText: 'Purchase Name'.tr,
                controller: _purchaseNameController,
                keyboardType: TextInputType.text,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Purchase name is required'.tr;
                  }
                  if (value.length < 3) {
                    return 'Purchase name must be at least 3 characters'.tr;                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Amount Field
              CustomTextField2(
labelText: 'Amount'.tr,
                controller: _purchaseAmountController,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
return 'Amount is required'.tr;
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
return 'Please enter a valid amount greater than zero'.tr;                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Remarks Field
              CustomTextField2(
labelText: 'Remarks'.tr,
                controller: _remarksController,
                maxLength: 255,
                validator: (value) {
                  if (value != null && value.length > 255) {
return 'Remarks cannot exceed 255 characters'.tr;
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Select Date Field
              if ((widget.purchase != null) || (widget.purchase == null && purchaseType == "previous")) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'select_date'.tr,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(width: 8),
                    CustomDatePickerButton(
                      selectedDate: selectedDate ?? DateTime.now(),
                      onDateSelected: (newDate) => setState(() => selectedDate = newDate),
                    ),
                  ],
                ),
              ],
              SizedBox(height: 24),

              // Save Button
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SmallButton(
                    text: 'Cancel'.tr,
                    onPressed: () => Navigator.of(context).pop(),
                    backgroundColor: AppColors.secondaryDarkColor,
                  ),
                  SizedBox(width: 16),
                  SmallButton(
text: 'Save'.tr,
                    onPressed: _submitPurchase,
                    backgroundColor: AppColors.successColor,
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