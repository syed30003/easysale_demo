import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:pos/screens/ScannerSettingScreen.dart';
import 'package:pos/screens/ThermalPrinterconfigurationScreen.dart';
import 'package:pos/screens/taxSettingScreen.dart';
import 'package:pos/widgets/CommonWidget.dart';
import '../DataStruncture/LoginData.dart';
import '../Services/apiService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import '../config/AppColors.dart';
import '../config/Approutes.dart';
import '../config/apiConfig.dart';
import '../widgets/FilterWidget.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/lebelWidget.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../widgets/scannerWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'Settings/userLoginSettingScreen.dart';
import 'branchesScreen.dart';
import 'inventoryScreen.dart';
import 'package:pos/config/language_provider.dart';
import 'package:pos/config/language_provider.dart';

class DisplaySettingScreen extends StatefulWidget {
  @override
  _DisplaySettingScreenState createState() => _DisplaySettingScreenState();
}
class _DisplaySettingScreenState extends State<DisplaySettingScreen> {
  late Box settingsBox;
  bool isGridViewEnabled = false;
  @override
  void initState() {
    super.initState();
    _loadSettings();
  }
  // Load the saved setting from the database
  void _loadSettings() async {
    settingsBox = await Hive.openBox('settingsBox');
    setState(() {
      isGridViewEnabled = settingsBox.get('enableGridView', defaultValue: false);
    });
  }


  // Save the setting to the database
  void _saveSetting(bool value) {
    settingsBox.put('enableGridView', value);
    setState(() {
      isGridViewEnabled = value;
    });
  }


  // Navigate to Tax Master Setting Screen
  void _navigateToTaxSetting() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => TaxSettingScreen()),
    );
  }


  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: 'display_settings'.tr,
      body: ListView(
        children: [
          // Grid View Toggle
          ListTile(
            title:  Text(
              'enable_grid_view'.tr,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            trailing: Switch(
              value: isGridViewEnabled,
              onChanged: (value) {
                _saveSetting(value);
              },
            ),
          ),
          const Divider(),


        ],
      ),
    );


  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}
// ... (existing imports and class structure)

class _SettingsScreenState extends State<SettingsScreen> {
  // ... (existing state and methods like initState, getLoggedInData, build)
  @override
  UserModel? loggedInUserData;
  void initState() {
    super.initState();
    getLoggedInData();
  }
  Future<void> getLoggedInData() async {
    loggedInUserData = await SessionStorageService.getUserInfo();
    setState(() {});
  }
  Widget build(BuildContext context) {
    return
      PublicScaffold(
        title: 'Settings'.tr,
        body: Container(
          child: MenuListWidget(menuItems: _buildMenuItems()),
        ),
        isDrawerBar: false,
        isBottomNavigationBar: false,
        isOfflineScreen: true,
      );
  }
  List<MenuItem> _buildMenuItems() {
    final List<MenuItem> menuItems = [];

    // --- Common Settings for All Roles (Manager 1, Manager 2, Cashier, Admin) ---
    // Display Settings
    menuItems.add(
        MenuItem(
            menuName: 'display_settings'.tr,
            menuIcon:FontAwesomeIcons.solidSun, // ☀️ Sun icon for display/brightness
            clickAction: (BuildContext context) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DisplaySettingScreen()),
              );
            }
        )
    );

    // Printer Settings
    menuItems.add(
        MenuItem(
            menuName: 'printer_settings'.tr,
            menuIcon:FontAwesomeIcons.print, // 🖨️ Printer icon
            clickAction: (BuildContext context) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ThermalPrinterConfigurationScreen()),
              );
            }
        )
    );

    // Scanner Settings
    menuItems.add(
        MenuItem(
            menuName: 'scanner_settings'.tr,
            menuIcon:FontAwesomeIcons.barcode, // 📊 Barcode icon for scanner
            clickAction: (BuildContext context) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ScannerSettingsScreen()),
              );
            }
        )
    );

    // --- Manager 1 Specific Settings ---
    if (loggedInUserData?.employeeRole == "Manager") {
      menuItems.add(   MenuItem(
            menuName: 'price_settings'.tr,
            menuIcon: FontAwesomeIcons.tags,
            routeName: Approutes.price_master_screen
        ));
      menuItems.add(
        MenuItem(
            menuName: 'default_price_settings'.tr, // "Default Price Printing option"
            menuIcon: FontAwesomeIcons.tags,
            routeName: Approutes.defaultPriceSettings
        ),
      );

    }

    // --- Admin Specific Settings (Retained and simplified logic) ---
    if (loggedInUserData?.employeeRole == "Admin") {
      menuItems.addAll([
        MenuItem(
          menuName: 'my_profile'.tr,
          menuIcon: FontAwesomeIcons.user,
          routeName: Approutes.myprofile,
        ),
        MenuItem(
          menuName: 'my_branches'.tr,
          menuIcon: FontAwesomeIcons.building,
          routeName: Approutes.branchesScreen,
        ),
        MenuItem(
          menuName: 'my_employees'.tr,
          menuIcon: FontAwesomeIcons.users,
          routeName: Approutes.employeeScreen,
        ),
        MenuItem(
          menuName: 'active_users'.tr,
          menuIcon: FontAwesomeIcons.userClock,
    clickAction: (BuildContext context) {
    Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => UserLoginSettingsScreen()),
    );}),


        MenuItem(
            menuName: 'tax_settings'.tr,
            menuIcon: FontAwesomeIcons.fileInvoiceDollar,
            clickAction: (BuildContext context) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => TaxSettingScreen()),
              );
            }
        ),
        MenuItem(
            menuName: 'price_settings'.tr,
            menuIcon: FontAwesomeIcons.tags,
            routeName: Approutes.price_master_screen
        ),
        MenuItem(
            menuName: 'default_price_settings'.tr,
            menuIcon: FontAwesomeIcons.tags,
            routeName: Approutes.defaultPriceSettings
        ),
        MenuItem(
          menuName: 'invoice_number_settings'.tr,
          menuIcon: FontAwesomeIcons.fileInvoice,
          routeName: Approutes.invoiceNumberSettings,
        ),
        MenuItem(
          menuName: 'order_number_settings'.tr,
          menuIcon: FontAwesomeIcons.tableList,
          routeName: Approutes.orderNumberSettings,
        ),
        MenuItem(
          menuName: 'company_info'.tr,
          menuIcon: FontAwesomeIcons.circleNotch,
          routeName: Approutes.CompanyInfo,
        ),
      ]);
    }

    // Note: Manager 2 and Cashier roles only have the common settings (Display, Printer, Scanner),
    // which are already added to the list above. No separate logic is needed for them.

    return menuItems;
  }
}

class InvoiceNumberSettingsNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> invoiceSettings = [];
  List<Map<String, dynamic>> branches = [];
  bool isLoading = true;
  int? selectedBranchId;


  /// Fetch Invoice Settings
  Future<void> loadInvoiceSettings({int? branchId}) async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getInvoiceSettings,
        queryParameters: branchId != null ? {'branch_id': branchId} : null,
      );
      if (response != null && response['success'] == true && response['data'] is List) {
        invoiceSettings = List<Map<String, dynamic>>.from(response['data']);
      } else {
        invoiceSettings = [];
        ToastificationService.showToast(
          description: response?['message'] ?? 'Failed to fetch invoice settings',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      invoiceSettings = [];
      ToastificationService.showToast(
        description: 'Error loading invoice settings: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }


  /// Fetch Branches
  Future<void> loadBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      if (response != null && response['success'] == true) {
        branches = List<Map<String, dynamic>>.from(response['data']);
        if (branches.isNotEmpty && selectedBranchId == null) {
          selectedBranchId = branches.first['branch_id'];
        }
      } else {
        branches = [];
        ToastificationService.showToast(
          description: response?['message'] ?? 'Failed to fetch branches',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error loading branches: $e");
      }
      ToastificationService.showToast(
        description: 'Error loading branches: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      notifyListeners();
    }
  }


  /// Save Invoice Settings
  Future<void> saveInvoiceSettings({
    required String prefix,
    required int startNumber,
    required int incrementBy,
    required int branchId,
  }) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.createInvoiceSetting,
        data: {
          "prefix": prefix,
          "start_number": startNumber,
          "increment_by": incrementBy,
          "branch_id": branchId,
        },
      );
      if (response != null && response['success'] == true) {
        ToastificationService.showToast(
          description: 'invoice_settings_saved'.tr,
          type: ToastType.success,
        );
        await loadInvoiceSettings(branchId: branchId);
      } else {
        ToastificationService.showToast(
          description: response?["message"] ?? 'failed_save_settings'.tr,
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: "Error: ${e.toString()}",
        type: ToastType.danger,
      );
    }
  }
}



class InvoiceNumberSettingsScreen extends StatefulWidget {
  @override
  _InvoiceNumberSettingsScreenState createState() =>
      _InvoiceNumberSettingsScreenState();
}
class _InvoiceNumberSettingsScreenState extends State<InvoiceNumberSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _prefixController = TextEditingController();
  final TextEditingController _startNumberController = TextEditingController();
  final TextEditingController _incrementByController = TextEditingController();
  bool _showForm = false;
  int? selectedBranchCardId;


  @override
  void initState() {
    super.initState();
    final provider = Provider.of<InvoiceNumberSettingsNotifier>(context, listen: false);
    provider.loadBranches();
  }


  Future<void> _saveInvoiceSettings() async {
    if (_formKey.currentState!.validate()) {
      final provider = Provider.of<InvoiceNumberSettingsNotifier>(
        context,
        listen: false,
      );
      final Map<String, dynamic> requestData = {
        "prefix": _prefixController.text,
        "start_number": int.tryParse(_startNumberController.text) ?? 0,
        "increment_by": int.tryParse(_incrementByController.text) ?? 1,
        "branch_id": provider.selectedBranchId,
      };
      if (requestData["branch_id"] == null || requestData["branch_id"] <= 0) {
        ToastificationService.showToast(
          description: 'please_select_valid_branch'.tr,
          type: ToastType.warning,
        );
        return;
      }
      try {
        final response = await ApiService().post(
          endpoint: ApiBath.createInvoiceSetting,
          data: requestData,
        );
        if (response != null && response['success'] == true) {
          ToastificationService.showToast(
            description: 'invoice_settings_saved'.tr,
            type: ToastType.success,
          );
          await provider.loadInvoiceSettings(branchId: requestData["branch_id"]);
          setState(() => _showForm = false);
          // Clear the form after successful save
          _prefixController.clear();
          _startNumberController.clear();
          _incrementByController.clear();
        } else {
          ToastificationService.showToast(
            description: response?["message"] ?? 'failed_save_settings'.tr,
            type: ToastType.warning,
          );
        }
      } catch (e) {
        ToastificationService.showToast(
          description: "An unexpected error occurred: ${e.toString()}",
          type: ToastType.danger,
        );
      }
    }
  }


  @override
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<InvoiceNumberSettingsNotifier>(context);
    return WillPopScope(
      onWillPop: () async {
        if (_showForm) {
          // Hide the form and return to the invoice settings card screen
          setState(() {
            _showForm = false;
          });
          return false; // Prevent the default back behavior
        } else if (selectedBranchCardId != null) {
          // Navigate back to the branch list page
          setState(() {
            selectedBranchCardId = null;
            provider.selectedBranchId = null;
          });
          return false; // Prevent the default back behavior
        }
        return true; // Allow the default back behavior (exit the screen)
      },
      child: PublicScaffold(
        title: 'invoice_number_settings'.tr,
        body: provider.branches.isEmpty
            ? Center(child: CircularProgressIndicator())
            : selectedBranchCardId == null
            ? _buildBranchList(provider)
            : _buildInvoiceSettings(provider),
      ),
    );
  }
  Widget _buildBranchList(InvoiceNumberSettingsNotifier provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
        ),
        ...provider.branches.map((branch) {
          return Card(
            color: Colors.white,
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              title: Text(
                branch["branch_name"],
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              leading: Icon(Icons.store, color: AppColors.primaryDarkColor),
              trailing: Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () async {
                setState(() {
                  selectedBranchCardId = branch["branch_id"];
                  provider.selectedBranchId = branch["branch_id"];
                  _showForm = false;
                });
                await provider.loadInvoiceSettings(branchId: branch["branch_id"]);
              },
            ),
          );
        }).toList(),
      ],
    );
  }


  Widget _buildInvoiceSettings(InvoiceNumberSettingsNotifier provider) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_showForm) _buildInvoiceForm(),
          if (!_showForm)
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: MyStyleButton.buildActionButton(
                  provider.invoiceSettings.isEmpty ? Icons.add : Icons.edit,
                  provider.invoiceSettings.isEmpty ? "Create" : "Edit",
                  AppColors.primaryDarkColor,
                      () {
                    setState(() => _showForm = true);
                    if (provider.invoiceSettings.isNotEmpty) {
                      final settings = provider.invoiceSettings[0];
                      _prefixController.text = settings["prefix"] ?? "";
                      _startNumberController.text =
                          settings["start_number"]?.toString() ?? "";
                      _incrementByController.text =
                          settings["increment_by"]?.toString() ?? "";
                    } else {
                      // Clear the form if creating new settings
                      _prefixController.clear();
                      _startNumberController.clear();
                      _incrementByController.clear();
                    }
                  },
                ),
              ),
            ),
          SizedBox(height: 10),
          if (!provider.isLoading && provider.invoiceSettings.isEmpty && !_showForm)
            NoDataFoundScreen(
              imagePath: null,
              title: "Oops! No invoice settings detail Yet",
              message: "Start adding invoice settings and track your Sales efficiently!",
            ),
          if (!provider.isLoading && provider.invoiceSettings.isNotEmpty && !_showForm)
            _buildInvoiceCard(provider.invoiceSettings[0]),
          if (provider.isLoading && !_showForm)
            Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }


  Widget _buildInvoiceCard(Map<String, dynamic> settings) {
    String formattedDateTime = "N/A";
    if (settings["updated_at"] != null) {
      try {
        DateTime dateTime = DateTime.parse(settings["updated_at"]);
        formattedDateTime = DateFormat("dd/MM/yyyy hh:mm a").format(dateTime);
      } catch (e) {
        if (kDebugMode) {
          print("Error parsing date: $e");
        }
      }
    }
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.all(16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.receipt_long, color: AppColors.primaryDarkColor),
                SizedBox(width: 8),
                Text(
                  'invoice_number_settings'.tr,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDarkColor,
                  ),
                ),
              ],
            ),
            Divider(),
            _buildIconText(Icons.text_fields, "Prefix", settings["prefix"]),
            _buildIconText(Icons.confirmation_number, "Start No", settings["start_number"]),
            _buildIconText(Icons.trending_up, "Increment By", settings["increment_by"]),
            _buildIconText(Icons.access_time, "Last Updated", formattedDateTime),
          ],
        ),
      ),
    );
  }


  Widget _buildIconText(IconData icon, String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.successColor, size: 20),
          SizedBox(width: 10),
          Text(
            "$label:",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDarkColor,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "${value ?? 'na'.tr}",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildInvoiceForm() {
    final provider = Provider.of<InvoiceNumberSettingsNotifier>(context);
    final selectedBranch = provider.branches.firstWhere(
          (b) => b['branch_id'] == provider.selectedBranchId,
      orElse: () => null as Map<String, dynamic>,
    );
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${provider.invoiceSettings.isEmpty ? "Create New" : "Edit"} Invoice Number Setting",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            /// Branch Name Display as Read-Only TextField
            CustomTextField2(
              controller: TextEditingController(text: selectedBranch['branch_name']),
              labelText: "Branch Name",
              readOnly: true,
              keyboardType: TextInputType.text,
            ),
            SizedBox(height: 10),
            CustomTextField2(
              labelText: 'prefix'.tr,
              controller: _prefixController,
              maxLength: 4,
              textCapitalization: TextCapitalization.characters,
              keyboardType: TextInputType.text,
            ),
            SizedBox(height: 10),
            CustomTextField2(
              labelText: 'starting_number'.tr,
              controller: _startNumberController,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 10),
            CustomTextField2(
              labelText: 'increment_by'.tr,
              controller: _incrementByController,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: CommonButton(
                    onPressed: () async {
                      setState(() => _showForm = false);
                    },
                    text: "Cancel",
                    backgroundColor: Colors.red,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: CommonButton(
                    onPressed: _saveInvoiceSettings,
                    text: "Save Settings",
                    backgroundColor: AppColors.successColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}








class OrderNumberSettingsNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> orderSettings = [];
  List<Map<String, dynamic>> branches = [];
  bool isLoading = true;
  int? selectedBranchId;


  Future<void> loadOrderSettings({int? branchId}) async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getOrderSettings,
        queryParameters: {
          if (branchId != null) 'branch_id': branchId,
          'setting_for': 'order', // Add this line
        },
      );
      if (response != null && response['success'] == true && response['data'] is List) {
        orderSettings = List<Map<String, dynamic>>.from(response['data']);
      } else {
        orderSettings = [];
        ToastificationService.showToast(
          description: response?['message'] ?? 'Failed to fetch order settings',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      orderSettings = [];
      ToastificationService.showToast(
        description: 'Error loading order settings: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
  Future<void> loadBranches() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      if (response != null && response['success'] == true) {
        branches = List<Map<String, dynamic>>.from(response['data']);
        if (branches.isNotEmpty && selectedBranchId == null) {
          selectedBranchId = branches.first['branch_id'];
        }
      } else {
        branches = [];
        ToastificationService.showToast(
          description: response?['message'] ?? 'Failed to fetch branches',
          type: ToastType.warning,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error loading branches: $e");
      }
      ToastificationService.showToast(
        description: 'Error loading branches: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      notifyListeners();
    }
  }


  Future<void> saveOrderSettings({
    required String prefix,
    required int startNumber,
    required int incrementBy,
    required int branchId,
    required settingForOrder,
  }) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.createorderSetting,
        data: {
          "prefix": prefix,
          "start_number": startNumber,
          "increment_by": incrementBy,
          "branch_id": branchId,
          "setting_for": settingForOrder,
        },
      );
      if (response != null && response['success'] == true) {
        ToastificationService.showToast(
          description: "Order settings saved successfully",
          type: ToastType.success,
        );
        await loadOrderSettings(branchId: branchId);
      } else {
        ToastificationService.showToast(
          description: response?["message"] ?? 'failed_save_settings'.tr,
          type: ToastType.warning,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: "Error: ${e.toString()}",
        type: ToastType.danger,
      );
    }
  }
}



class OrderNumberScreen extends StatefulWidget {
  const OrderNumberScreen({super.key});

  @override
  _OrderNumberScreenState createState() => _OrderNumberScreenState();
}

class _OrderNumberScreenState extends State<OrderNumberScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _prefixController = TextEditingController();
  final TextEditingController _startNumberController = TextEditingController();
  final TextEditingController _incrementByController = TextEditingController();
  bool _showForm = false;
  int? selectedBranchCardId;

  @override
  void dispose() {
    _prefixController.dispose();
    _startNumberController.dispose();
    _incrementByController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Defer provider access to a point where context is guaranteed to be valid.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<OrderNumberSettingsNotifier>(context, listen: false);
      provider.loadBranches();
    });
  }


  Future<void> _saveOrderSettings() async {
    if (_formKey.currentState!.validate()) {
      final provider = Provider.of<OrderNumberSettingsNotifier>(context, listen: false);

      final prefix = _prefixController.text;
      final startNumber = int.tryParse(_startNumberController.text) ?? 0;
      final incrementBy = int.tryParse(_incrementByController.text) ?? 1;
      final branchId = provider.selectedBranchId;


      if (branchId == null || branchId <= 0) {
        ToastificationService.showToast(
          description: 'please_select_valid_branch'.tr,
          type: ToastType.warning,
        );
        return;
      }


      try {
        await provider.saveOrderSettings(
          prefix: prefix,
          startNumber: startNumber,
          incrementBy: incrementBy,
          branchId: branchId,
          settingForOrder: "order", // or move this into the notifier
        );


        setState(() => _showForm = false);
        _prefixController.clear();
        _startNumberController.clear();
        _incrementByController.clear();

      } catch (e) {
        ToastificationService.showToast(
          description: "An unexpected error occurred: ${e.toString()}",
          type: ToastType.danger,
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<OrderNumberSettingsNotifier>(context);


    return WillPopScope(
      onWillPop: () async {
        if (_showForm) {
          setState(() {
            _showForm = false;
          });
          return false;
        } else if (selectedBranchCardId != null) {
          setState(() {
            selectedBranchCardId = null;
            provider.selectedBranchId = null;
          });
          return false;
        }
        return true;
      },
      child: PublicScaffold(
        title: 'order_number_settings'.tr,
        body: (provider.isLoading && provider.branches.isEmpty)
            ? const Center(child: CircularProgressIndicator())
            : selectedBranchCardId == null
            ? _buildBranchList(provider)
            : _buildOrderSettings(provider),
      ),
    );
  }

  Widget _buildBranchList(OrderNumberSettingsNotifier provider) {
    return ListView.builder(
      itemCount: provider.branches.length,
      itemBuilder: (context, index) {
        final branch = provider.branches[index];
        return _BranchListItem(
          branch: branch,
          onTap: () {
            setState(() {
              selectedBranchCardId = branch["branch_id"];
              provider.selectedBranchId = branch["branch_id"];
              _showForm = false;
            });
            provider.loadOrderSettings(branchId: branch["branch_id"]);
          },
        );
      },
    );
  }

  Widget _buildOrderSettings(OrderNumberSettingsNotifier provider) {
    if (_showForm) {
      return _buildOrderForm(provider);
    }

    return Column(
      children: [
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: MyStyleButton.buildActionButton(
              provider.orderSettings.isEmpty ? Icons.add : Icons.edit,
              provider.orderSettings.isEmpty ? "Create" : "Edit",
              AppColors.primaryDarkColor,
                  () {
                setState(() => _showForm = true);
                if (provider.orderSettings.isNotEmpty) {
                  final settings = provider.orderSettings.first;
                  _prefixController.text = settings["prefix"] ?? "";
                  _startNumberController.text =
                      settings["start_number"]?.toString() ?? "";
                  _incrementByController.text =
                      settings["increment_by"]?.toString() ?? "";
                } else {
                  _prefixController.clear();
                  _startNumberController.clear();
                  _incrementByController.clear();
                }
              },
            ),
          ),
        ),
        Expanded(
          child: (provider.isLoading)
              ? const Center(child: CircularProgressIndicator())
              : (provider.orderSettings.isEmpty)
              ? const NoDataFoundScreen(
            title: "Oops! No order settings yet",
            message:
            "Start adding order settings and track your orders efficiently!",
          )
              : ListView(
            children: [_buildOrderCard(provider.orderSettings.first)],
          ),
        )
      ],
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> settings) {
    String formattedDateTime = 'na'.tr;
    if (settings["updated_at"] != null) {
      try {
        DateTime dateTime = DateTime.parse(settings["updated_at"]);
        formattedDateTime = DateFormat("dd/MM/yyyy hh:mm a").format(dateTime);
      } catch (e) {
        if (kDebugMode) {
          print("Error parsing date: $e");
        }
      }
    }

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(Icons.list_alt, color: AppColors.primaryDarkColor, size: 22),
                const SizedBox(width: 8),
                Text(
                  'order_number_settings'.tr,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
            const Divider(),
            _IconTextRow(icon: Icons.text_fields, label: "Prefix", value: settings["prefix"]),
            _IconTextRow(icon: Icons.confirmation_number, label: "Start No", value: settings["start_number"]),
            _IconTextRow(icon: Icons.trending_up, label: "Increment By", value: settings["increment_by"]),
            _IconTextRow(icon: Icons.access_time, label: "Last Updated", value: formattedDateTime),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderForm(OrderNumberSettingsNotifier provider) {
    final selectedBranch = provider.branches.firstWhere(
          (b) => b['branch_id'] == provider.selectedBranchId,
      orElse: () => null as Map<String, dynamic>,
    );

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            Text(
              "${provider.orderSettings.isEmpty ? "Create New" : "Edit"} Order Number Setting",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...[
            CustomTextField2(
              controller:
              TextEditingController(text: selectedBranch['branch_name']),
              labelText: "Branch Name",
              readOnly: true,
            ),
            const SizedBox(height: 10),
          ],
            CustomTextField2(
              labelText: 'prefix'.tr,
              controller: _prefixController,
              maxLength: 4,
              textCapitalization: TextCapitalization.characters,
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 10),
            CustomTextField2(
              labelText: 'starting_number'.tr,
              controller: _startNumberController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            CustomTextField2(
              labelText: 'increment_by'.tr,
              controller: _incrementByController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: CommonButton(
                    onPressed: () async{ setState(() => _showForm = false);},
                    text: "Cancel",
                    backgroundColor: AppColors.dangerColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CommonButton(
                    onPressed: _saveOrderSettings,
                    text: "Save Settings",
                    backgroundColor: AppColors.successColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BranchListItem extends StatelessWidget {
  final Map<String, dynamic> branch;
  final VoidCallback onTap;

  const _BranchListItem({required this.branch, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0.5,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.lightGrey, width: 0.5),
      ),
      child: ListTile(
        title: Text(
          branch["branch_name"],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: const Icon(Icons.store, color: AppColors.primaryDarkColor),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}

class _IconTextRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final dynamic value;

  const _IconTextRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryDarkColor, size: 20),
          const SizedBox(width: 10),
          Text(
            "$label:",
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDarkColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "${value ?? 'na'.tr}",
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }
}


// class DefaultPriceSetting extends StatefulWidget {
//   const DefaultPriceSetting({super.key});
//
//
//   @override
//   State<DefaultPriceSetting> createState() => _DefaultPriceSettingState();
// }
//
//
// class _DefaultPriceSettingState extends State<DefaultPriceSetting> {
//   bool isLoading = false;
//   UserModel? loginData = null;
//   List<Map<String, dynamic>> changedPrices = [];
//   String selectedFromBranchId='';
//   String combinedSearchQuery = '';
//
//
//   @override
//   void initState() {
//     super.initState();
//     loadInit();
//
//
//
//
//   }
//   void handlePriceChange(String value, Map<String, dynamic> item) {
//     final newPrice = value.trim();
//     final oldPrice = item['branch_price'].toString().trim();
//
//
//     final existingIndex = changedPrices.indexWhere((e) => e['inventoryId'] == item['inventory_id']);
//
//
//     if (newPrice != oldPrice && newPrice.isNotEmpty) {
//       if (existingIndex >= 0) {
//         changedPrices[existingIndex]['price'] = newPrice;
//       } else {
//         changedPrices.add({
//           'inventoryId': item['inventory_id'],
//           'price': newPrice,
//         });
//       }
//     } else {
//       // Revert back to original: remove from changed list
//       if (existingIndex >= 0) {
//         changedPrices.removeAt(existingIndex);
//       }
//     }
//
//
//     print('Changed List: $changedPrices');
//   }
//   Future<void> loadInit() async {
//     final LoginData = await SessionStorageService.getUserInfo();
//     setState(() {
//       loginData=LoginData;
//     });
//     BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context,listen: false);
//     await branchNotifier.loadBranches();
//     // Updated class name
//     final notifier = Provider.of<InventoryReadNotifier>(context, listen: false);
//     setState(() {
//       isLoading = true;
//     });
//     await notifier.loadInventory(context);
//     setState(() {
//       isLoading = false;
//     });
//   }
//   @override
//   Widget build(BuildContext context) {
//     // Updated class name
//     final notifier = Provider.of<InventoryReadNotifier>(context);
//     BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context);
//
//
//     final inventoryList = loginData?.employeeRole == 'Admin' && selectedFromBranchId.isNotEmpty
//         ? notifier.inventoryListByBranch
//         : notifier.inventoryList;
//     // final filteredInventoryList = inventoryList
//     //     .where((inventory) =>
//     //
//     //     (combinedSearchQuery.isEmpty ||
//     //         inventory['item_name'].toString().toLowerCase().contains(combinedSearchQuery) ||
//     //         inventory['category_name'].toString().toLowerCase().contains(combinedSearchQuery)))
//     //     .toList();
//     final filteredInventoryList = combinedSearchQuery.isEmpty
//         ? inventoryList
//         : (RegExp(r'^\d+$').hasMatch(combinedSearchQuery)
//         ? inventoryList.where((item) {
//       final sku = (item['sku'] ?? '').toString();
//       return sku == combinedSearchQuery;
//     }).toList()
//         : inventoryList.where((item) {
//       final itemName = (item['item_name'] ?? '').toString().toLowerCase();
//       final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
//       return itemName.contains(combinedSearchQuery.toLowerCase()) || categoryName.contains(combinedSearchQuery.toLowerCase());
//     }).toList());
//
//
//
//
//     return PublicScaffold(
//         isLoading: isLoading,
//         title: "Default Price Setting",
//         body: Column(
//             children: [
//               if (loginData?.employeeRole == 'Admin')
//                 CustomDropdown(
//
//
//                   labelText: "Select Branch",
//                   value: selectedFromBranchId,
//                   items: [
//                     {"id": "", "name": "Select Branch"},
//                     ...(branchNotifier.branches).map(
//                           (role) => {"id": "${role['branch_id']}", "name": "${role['branch_name']}"},
//                     ).toList(),
//                   ],
//                   onChanged: (value) async {
//                     setState(() {
//                       selectedFromBranchId = value!;
//                       isLoading = true;
//                     });
//                     if (value!.isNotEmpty) {
//                       await notifier.loadInventory(context, branchId: int.parse(value ?? ''));
//                     }
//                     setState(() {
//                       selectedFromBranchId = value!;
//                       isLoading = false;
//                     });
//                   },
//                   validator: (value) {
//                     if (value == null || value.isEmpty) {
//                       return 'Branch is required'.tr;
//                     }
//                     return null;
//                   },
//                 ),
//               if (selectedFromBranchId.isNotEmpty || loginData?.employeeRole != 'Admin') ...[
//                 Padding(
//                   padding: const EdgeInsets.all(1.0),
//                   child: SearchField(
//                     hintText: 'search_by_item_category_sku'.tr,
//                     backgroundColor: Colors.white,
//                     borderColor: Colors.blueGrey,
//                     borderRadius: 13.0,
//                     onChanged: (value) {
//                       setState(() {
//                         combinedSearchQuery = value.toLowerCase();
//                       });
//                     },
//                   ),
//                 ),
//                 Expanded(child:
//                 filteredInventoryList.isNotEmpty?
//                 SingleChildScrollView(
//                   child: DataTable(
//                     columns: const [
//                       DataColumn(label: Text('item_name'.tr)),
//                       DataColumn(label: Text('default_price'.tr)),
//                     ],
//                     rows: filteredInventoryList.map((item) {
//                       TextEditingController controller = TextEditingController(text: item['branch_price'].toString());
//                       return DataRow(cells: [
//                         DataCell(Text(item['item_name'] ?? '')),
//                         DataCell(
//                           TextField(
//                             controller: controller,
//                             keyboardType: TextInputType.number,
//                             decoration: InputDecoration(
//                               // labelText: 'Price'.tr,
//                               border: OutlineInputBorder(), // Adds the outline border
//                               contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//                             ),
//                             onChanged: (value) => handlePriceChange(value, item),
//                           ),
//
//
//                           // TextField(
//                           //   controller: controller,
//                           //   keyboardType: TextInputType.number,
//                           //   decoration: InputDecoration(border: InputBorder.none),
//                           //   onChanged: (value) => handlePriceChange(value, item),
//                           // ),
//                         ),
//                       ]);
//                     }).toList(),
//                   ),
//                 ):
//                 NoDataFoundScreen(
//                   imagePath: null,
//                   title: "No Items Found",
//                   message: "",
//                 )),
//                 // if(changedPrices.isNotEmpty)
//                 CommonButton(text: 'save'.tr, onPressed: () async{
//                   if (changedPrices.isEmpty) {
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       SnackBar(
//                         content: Text('change_price_before_save'.tr),
//                         backgroundColor: Colors.black,
//                       ),
//                     );
//                     return; // Don't proceed
//                   }
//                   setState(() {
//                     isLoading=true;
//                   });
//
//
//                   await notifier.updateDefaultPrice(context, changedPrices);
//                   await notifier.loadInventory(context, branchId: int.parse(selectedFromBranchId));
//
//
//                   setState(() {
//                     isLoading=false;
//                   });
//                   // // Use changedPrices to send to API
//                   print("Final data to send: $changedPrices");
//                 })]
//             ])
//       // floatingActionButton: FloatingActionButton(
//       // onPressed: () {
//       // // Use changedPrices to send to API
//       // print("Final data to send: $changedPrices");
//       // },
//       // child: Icon(Icons.save),
//       // ),
//     );
//   }
// }

