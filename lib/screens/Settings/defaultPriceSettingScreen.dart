import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../DataStruncture/LoginData.dart';
import '../../Services/storageService.dart';
import '../../widgets/FilterWidget.dart';
import '../../widgets/buttonsWidget.dart';
import '../../widgets/lebelWidget.dart';
import '../../widgets/scannerWidget.dart';
import '../../widgets/textBoxWidget.dart';
import '../ThermalPrinterconfigurationScreen.dart';
import '../branchesScreen.dart';
import '../inventoryScreen.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:pos/config/language_provider.dart';

class DefaultPriceSettingProvider with ChangeNotifier {
  bool _isLoading = false;
  UserModel? _loginData;
  List<Map<String, dynamic>> _changedPrices = [];
  String _selectedFromBranchId = '';
  List<Map<String, dynamic>> _filteredInventoryList = [];

  bool get isLoading => _isLoading;
  UserModel? get loginData => _loginData;
  List<Map<String, dynamic>> get changedPrices => _changedPrices;
  String get selectedFromBranchId => _selectedFromBranchId;
  List<Map<String, dynamic>> get filteredInventoryList =>
      _filteredInventoryList;

  final Map<String, Map<String, TextEditingController>> _controllers = {};
  Map<String, Map<String, TextEditingController>> get controllers =>
      _controllers;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void setFilteredInventoryList(List<Map<String, dynamic>> list) {
    _filteredInventoryList = list;
    _updateControllers();
    notifyListeners();
  }

  void _updateControllers() {
    for (var item in _filteredInventoryList) {
      final inventoryId = item['inventory_id'].toString();
      if (!_controllers.containsKey(inventoryId)) {
        _controllers[inventoryId] = {};
      }
      _controllers[inventoryId]!['branch_price'] ??=
          TextEditingController(text: item['branch_price'].toString());
      _controllers[inventoryId]!['mrp'] ??=
          TextEditingController(text: item['mrp'].toString());
      _controllers[inventoryId]!['cost_price'] ??=
          TextEditingController(text: item['cost_price'].toString());
    }
  }

  Future<void> loadInit(BuildContext context) async {
    _loginData = await SessionStorageService.getUserInfo();
    BranchNotifier branchNotifier =
        Provider.of<BranchNotifier>(context, listen: false);
    await branchNotifier.loadBranches();
    final notifier = Provider.of<InventoryNotifier>(context, listen: false);
    setLoading(true);
    await notifier.loadInventory(context);
    _filteredInventoryList = notifier.inventoryList;
    _updateControllers();
    setLoading(false);
    notifyListeners();
  }

  Future<void> selectBranch(BuildContext context, String? value) async {
    if (value == null) return;
    _selectedFromBranchId = value;
    final notifier = Provider.of<InventoryNotifier>(context, listen: false);
    setLoading(true);
    if (value.isNotEmpty) {
      await notifier.loadInventory(context, branchId: int.parse(value));
    }
    setFilteredInventoryList(notifier.inventoryListByBranch);
    setLoading(false);
    notifyListeners();
  }

  void handlePriceChange(String value, Map<String, dynamic> item, String priceType) {
    final newPrice = value.trim();
    final oldPrice = priceType == 'branch_price'
        ? item['branch_price'].toString().trim()
        : priceType == 'mrp'
            ? item['mrp'].toString().trim()
            : item['cost_price'].toString().trim();

    final existingIndex = _changedPrices.indexWhere((e) =>
        e['inventoryId'] == item['inventory_id'] && e['priceType'] == priceType);

    if (newPrice != oldPrice && newPrice.isNotEmpty) {
      if (existingIndex >= 0) {
        _changedPrices[existingIndex]['price'] = newPrice;
      } else {
        _changedPrices.add({
          'inventoryId': item['inventory_id'],
          'price': newPrice,
          'priceType': priceType,
        });
      }
    } else {
      if (existingIndex >= 0) {
        _changedPrices.removeAt(existingIndex);
      }
    }

    if (kDebugMode) {
      print('Changed List: $_changedPrices');
    }
  }

  void clearChangedPrices() {
    _changedPrices = [];
    notifyListeners();
  }
}

class DefaultPriceSetting extends StatefulWidget {
  const DefaultPriceSetting({super.key});

  @override
  State<DefaultPriceSetting> createState() => _DefaultPriceSettingState();
}

class _DefaultPriceSettingState extends State<DefaultPriceSetting> {
  late final DefaultPriceSettingProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = DefaultPriceSettingProvider();
    _provider.loadInit(context);
  }

  Widget _buildDetailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text('₹${value}'),
        ],
      ),
    );
  }

  Widget _buildLastUpdated(dynamic date) {
    return Row(
      children: [
        const Icon(Icons.access_time, size: 16, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          '${'last_updated'.tr}$date',
          style: const TextStyle(
            color: Colors.grey,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Future<void> _printTableLog(BuildContext context, List<Map<String, dynamic>> items) async {
    BranchNotifier branchNotifier = Provider.of<BranchNotifier>(context, listen: false);

    final branch = branchNotifier.branches.firstWhere(
      (e) => e['branch_id'] == _provider.selectedFromBranchId,
      orElse: () => {},
    );

    final branchName = branch['branch_name'] ?? 'Unknown';

    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);
      List<int> bytes = [];

      bytes += generator.text(
        'price_update_log_title'.tr,
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
        ),
      );

      bytes += generator.text(
        '${'branch_label'.tr}$branchName',
        styles: const PosStyles(align: PosAlign.center),
      );

      bytes += generator.hr();

      bytes += generator.row([
        PosColumn(
          text: 'item_name'.tr,
          width: 4,
          styles: const PosStyles(bold: true),
        ),
        PosColumn(
          text: 'cp_header'.tr,
          width: 2,
          styles: const PosStyles(bold: true, align: PosAlign.right),
        ),
        PosColumn(
          text: 'mrp_header'.tr,
          width: 2,
          styles: const PosStyles(bold: true, align: PosAlign.right),
        ),
        PosColumn(
          text: 'sp_header'.tr,
          width: 2,
          styles: const PosStyles(bold: true, align: PosAlign.right),
        ),
        PosColumn(
          text: 'date_header'.tr,
          width: 2,
          styles: const PosStyles(bold: true, align: PosAlign.right),
        ),
      ]);

      bytes += generator.hr();

      for (var item in items) {
        final itemName = item['item_name'] ?? '';
        final costPrice = item['cost_price']?.toString() ?? 'na'.tr;
        final mrp = item['mrp']?.toString() ?? 'na'.tr;
        final sellingPrice = item['item_price']?.toString() ?? 'na'.tr;
        final lastUpdated = item['latest_updated_at']?.toString() ?? '';

        final shortItemName = itemName.length > 12
            ? '${itemName.substring(0, 12)}'
            : itemName;

        bytes += generator.row([
          PosColumn(text: shortItemName, width: 4),
          PosColumn(
            text: costPrice,
            width: 2,
            styles: const PosStyles(align: PosAlign.right),
          ),
          PosColumn(
            text: mrp,
            width: 2,
            styles: const PosStyles(align: PosAlign.right),
          ),
          PosColumn(
            text: sellingPrice,
            width: 2,
            styles: const PosStyles(align: PosAlign.right),
          ),
          PosColumn(
            text: lastUpdated,
            width: 2,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }

      bytes += generator.hr();

      final now = DateTime.now();
      final formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(now);

      bytes += generator.text(
        '${'printed_on'.tr}$formattedDate',
        styles: const PosStyles(align: PosAlign.center),
      );

      bytes += generator.feed(2);
      bytes += generator.cut();

      await PrintService.printBytes(context, bytes);
    } catch (e, errorStack) {
      if (kDebugMode) {
        print(e);
        print(errorStack);
      }
    }
  }

  Future<void> _openSearchDialog(BuildContext context) async {
    ValueNotifier<bool> isPrintButtonLoading = ValueNotifier(false);

    showModalBottomSheet(
      isDismissible: !isPrintButtonLoading.value,
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.8,
          child: Column(
            children: [
              Expanded(
                child: FixedColumnDataTable(
                  headers: [
                    'item_name'.tr,
                    'selling_price'.tr,
                    'latest_updated_at'.tr,
                  ],
                  data: _provider.filteredInventoryList.map((item) {
                    return [
                      item['item_name'].toString(),
                      item['branch_price'].toString(),
                      item['latest_updated_at'].toString(),
                    ];
                  }).toList(),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: isPrintButtonLoading,
                builder: (context, isLoading, child) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    child: CustomButton2(
                      loadingText: 'printing'.tr,
                      onTap: isLoading
                          ? () { return null; }
                          : () async {
                              isPrintButtonLoading.value = true;
                              await _printTableLog(context, _provider.filteredInventoryList);
                              isPrintButtonLoading.value = false;
                            },
                      icon: Icons.print,
                      text: 'print_upper'.tr,
                      isLoading: isLoading,
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _provider.controllers.forEach((key, controllerMap) {
      controllerMap.forEach((key, controller) {
        controller.dispose();
      });
    });
    _provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _provider,
      child: Consumer<DefaultPriceSettingProvider>(
        builder: (context, provider, child) {
          final BranchNotifier branchNotifier =
              Provider.of<BranchNotifier>(context);
          final inventoryNotifier =
              Provider.of<InventoryNotifier>(context, listen: false);

          return PublicScaffold(
            title: 'default_price_setting'.tr,
            body: Column(
              children: [
                if (provider.loginData?.employeeRole == 'Admin')
                  CustomDropdown(
                    labelText: 'select_branch'.tr,
                    value: provider.selectedFromBranchId,
                    items: [
                      {"id": "", "name": 'select_branch'.tr},
                      ...(branchNotifier.branches).map(
                        (role) => {
                          "id": "${role['branch_id']}",
                          "name": "${role['branch_name']}"
                        },
                      ).toList(),
                    ],
                    onChanged: (value) =>
                        provider.selectBranch(context, value),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'branch_required'.tr;
                      }
                      return null;
                    },
                  ),
                if (provider.selectedFromBranchId.isNotEmpty ||
                    provider.loginData?.employeeRole != 'Admin') ...[
                  SearchWithQRField(
                    items: provider.loginData?.employeeRole == 'Admin' &&
                            provider.selectedFromBranchId.isNotEmpty
                        ? inventoryNotifier.inventoryListByBranch
                        : inventoryNotifier.inventoryList,
                    onFiltered: (List<Map<String, dynamic>> newFilteredList) {
                      provider.setFilteredInventoryList(newFilteredList);
                    },
                  ),
                  const SizedBox(height: 10),
                  if (provider.filteredInventoryList.isNotEmpty &&
                      !provider.isLoading)
                    Container(
                      alignment: Alignment.topRight,
                      child: CustomButton2(
                        onTap: () {
                          _openSearchDialog(context);
                        },
                        text: 'price_update_log'.tr,
                        icon: Icons.history,
                      ),
                    ),
                  if (provider.isLoading)
                    const Expanded(
                      child: Center(
                        child: LoaderWidget(),
                      ),
                    )
                  else
                    Expanded(
                      child: provider.filteredInventoryList.isNotEmpty &&
                              !provider.isLoading
                          ? FixedColumnDataTable(
                              headers: [
                                'item_name'.tr,
                                'selling_price'.tr,
                                'mrp_header'.tr,
                                'please_change_price'.tr,
                              ],
                              data: provider.filteredInventoryList.map((item) {
                                final inventoryId =
                                    item['inventory_id'].toString();
                                final branchPriceController = provider
                                    .controllers[inventoryId]?['branch_price'];
                                final mrpController =
                                    provider.controllers[inventoryId]?['mrp'];
                                final costPriceController = provider
                                    .controllers[inventoryId]?['cost_price'];

                                return [
                                  item['item_name'].toString(),
                                  TextField(
                                    controller: branchPriceController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                    ),
                                    onChanged: (value) =>
                                        provider.handlePriceChange(
                                            value, item, 'branch_price'),
                                  ),
                                  TextField(
                                    controller: mrpController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                    ),
                                    onChanged: (value) =>
                                        provider.handlePriceChange(
                                            value, item, 'mrp'),
                                  ),
                                  TextField(
                                    controller: costPriceController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                    ),
                                    onChanged: (value) =>
                                        provider.handlePriceChange(
                                            value, item, 'cost_price'),
                                  ),
                                ];
                              }).toList(),
                            )
                          : NoDataFoundScreen(
                              imagePath: null,
                              title: 'no_items_found'.tr,
                              message: "",
                            ),
                    ),
                  if (provider.changedPrices.isNotEmpty)
                    CommonButton(
                      text: 'save'.tr,
                      onPressed: () async {
                        if (provider.changedPrices.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('please_change_price'.tr),
                              backgroundColor: Colors.black,
                            ),
                          );
                          return;
                        }
                        provider.setLoading(true);

                        await inventoryNotifier.updateDefaultPrice(
                            context, provider.changedPrices);
                        await inventoryNotifier.loadInventory(
                          context,
                          branchId: int.tryParse(provider.selectedFromBranchId),
                        );

                        provider.clearChangedPrices();
                        provider.setLoading(false);
                      },
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
