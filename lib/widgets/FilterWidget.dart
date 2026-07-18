import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/widgets/lebelWidget.dart';
import 'package:pos/widgets/scannerWidget.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:pos/config/language_provider.dart';

import '../screens/branchesScreen.dart';
import '../screens/customer_screen.dart';
import '../screens/employeeScreen.dart';
import '../screens/Reports/SalesReport.dart';
import '../screens/price_master.dart';
import '../screens/vendorMasterScreen.dart';

enum ReportFilterType {
  branch,
  dateRange,
  employee,
  customer,
  item,
  category,
  vendor,
  singleDate,
}

class ReusableFilterWidget extends StatefulWidget {
  // ignore: must_be_immutable
  final ReportFilterType type;
  final bool showBranch;
  final bool showAllBranch;
  final bool showEmployee;
  final bool showCustomer;
  final bool showItem;
  final bool showCategory;
  final bool showVendor;
  final bool showSingleDate;
  final bool showDateRange;
  final bool showPrice;

  final List<String> selectedBranchId;
  final List<String> selectedEmployeeId;
  final List<String> selectedCustomerId;
  final List<String> selectedItemId;
  final List<String> selectedCategoryId;
  final List<String> selectedVendorId;
  final List<String> selectedPriceId;

  final DateTime? selectedDate;
  final DateTimeRange? selectedDateRange;

  final List<Map<String, String>> branchList;
  final List<Map<String, String>> employeeList;
  final List<Map<String, String>> customerList;
  final List<Map<String, String>> itemList;
  final List<Map<String, String>> categoryList;
  final List<Map<String, String>> vendorList;
  final List<Map<String, String>> priceList;
  final List<Map<String, String>> resultList;

  final Function(List<String>)? onBranchChanged;
  final Function(List<String>)? onEmployeeChanged;
  final Function(List<String>)? onCustomerChanged;
  final Function(DateTime)? onDateChanged;
  final Function(DateTimeRange?)? onDateRangeChanged;
  final Function(List<String>)? onItemChanged;
  final Function(List<String>)? onCategoryChanged;
  final Function(List<String>)? onVendorChanged;
  final Function(List<String>)? onPriceChanged;

  // ✅ ADDED CALLBACKS FOR FULL LISTS (ID and Name)
  final Function(List<Map<String, dynamic>>)? onBranchListLoaded;
  final Function(List<Map<String, dynamic>>)? onEmployeeListLoaded;
  final Function(List<Map<String, dynamic>>)? onCustomerListLoaded;
  final Function(List<Map<String, dynamic>>)? onItemListLoaded;
  final Function(List<Map<String, dynamic>>)? onCategoryListLoaded;
  final Function(List<Map<String, dynamic>>)? onVendorListLoaded;
  final Function(List<Map<String, dynamic>>)? onPriceListLoaded;

  ReusableFilterWidget(
      {super.key,
      required this.type,
      this.showAllBranch = true,
      this.showBranch = true,
      this.showEmployee = true,
      this.showCustomer = true,
      this.showSingleDate = true,
      this.showDateRange = false,
      this.showItem = false,
      this.showCategory = false,
      this.showVendor = false,
      this.selectedBranchId = const [],
      this.selectedEmployeeId = const [],
      this.selectedCustomerId = const [],
      this.selectedItemId = const [],
      this.selectedCategoryId = const [],
      this.selectedVendorId = const [],
      this.selectedDate,
      this.selectedDateRange,
      this.itemList = const [],
      this.categoryList = const [],
      this.vendorList = const [],
      this.branchList = const [],
      this.employeeList = const [],
      this.customerList = const [],
      this.resultList = const [],
      this.onItemChanged,
      this.onCategoryChanged,
      this.onVendorChanged,
      this.onBranchChanged,
      this.onEmployeeChanged,
      this.onCustomerChanged,
      this.onDateChanged,
      this.onDateRangeChanged,
      this.onBranchListLoaded,
      this.onEmployeeListLoaded,
      this.onCustomerListLoaded,
      this.onItemListLoaded,
      this.onCategoryListLoaded,
      this.onVendorListLoaded,
      this.onPriceChanged,
      this.onPriceListLoaded,
      this.priceList = const [],
      this.selectedPriceId = const [],
      this.showPrice = false});

  @override
  State<ReusableFilterWidget> createState() => _ReusableFilterWidgetState();
}

class _ReusableFilterWidgetState extends State<ReusableFilterWidget> {
  // ValueNotifiers for lists
  late final ValueNotifier<List<Map<String, String>>> _branchListNotifier;
  late final ValueNotifier<List<Map<String, String>>> _employeeListNotifier;
  late final ValueNotifier<List<Map<String, String>>> _customerListNotifier;
  late final ValueNotifier<List<Map<String, String>>> _itemListNotifier;
  late final ValueNotifier<List<Map<String, String>>> _categoryListNotifier;
  late final ValueNotifier<List<Map<String, String>>> _vendorListNotifier;
  late final ValueNotifier<List<Map<String, String>>> _priceListNotifier;

  // ValueNotifiers for loading flags
  final _isLoadingBranches = ValueNotifier<bool>(true);
  final _isLoadingEmployees = ValueNotifier<bool>(true);
  final _isLoadingCustomers = ValueNotifier<bool>(true);
  final _isLoadingItemsAndCategories = ValueNotifier<bool>(true);
  final _isLoadingVendors = ValueNotifier<bool>(true);
  final _isLoadingPrice = ValueNotifier<bool>(true);

  @override
  void initState() {
    super.initState();
    _branchListNotifier = ValueNotifier([...widget.branchList]);
    _employeeListNotifier = ValueNotifier([...widget.employeeList]);
    _customerListNotifier = ValueNotifier([...widget.customerList]);
    _itemListNotifier = ValueNotifier([...widget.itemList]);
    _categoryListNotifier = ValueNotifier([...widget.categoryList]);
    _vendorListNotifier = ValueNotifier([...widget.vendorList]);
    _priceListNotifier = ValueNotifier([...widget.priceList]);

    // Call individual load methods
    // Use a post-frame callback to ensure context is available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadBranches();
        _loadEmployees();
        _loadCustomers();
        _loadVendors();
        _loadPriceMasters();
        _loadItemsAndCategories();
      }
    });
  }

  @override
  void didUpdateWidget(covariant ReusableFilterWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Check if a filter was enabled and load its data if needed.
    if (widget.showBranch && !oldWidget.showBranch) {
      _loadBranches();
    }
    if (widget.showEmployee && !oldWidget.showEmployee) {
      _loadEmployees();
    }
    if (widget.showCustomer && !oldWidget.showCustomer) {
      _loadCustomers();
    }
    if (widget.showVendor && !oldWidget.showVendor) {
      _loadVendors();
    }
    if (widget.showPrice && !oldWidget.showPrice) {
      _loadPriceMasters();
    }
    // Grouped check for Item and Category
    if ((widget.showItem && !oldWidget.showItem) ||
        (widget.showCategory && !oldWidget.showCategory)) {
      // Only reload if the loading notifier is not currently false (i.e., it hasn't successfully loaded before)
      // if (_isLoadingItemsAndCategories.value) {
      _loadItemsAndCategories();
      // }
    }
  }

  Future<void> _loadBranches() async {
    if (!widget.showBranch) {
      _isLoadingBranches.value = false;
      return;
    }
    final branchNotifier = context.read<BranchNotifier>();
    await branchNotifier.loadBranches();
    if (!mounted) return;

    final loadedList = [
      if (widget.showAllBranch) {"id": "", "name": 'all_branches'.tr},
      ...branchNotifier.branches
          .map((role) => {
                "id": role['branch_id'].toString(),
                "name": role['branch_name'].toString().toUpperCase()
              })
          .toList()
    ];
    _branchListNotifier.value = loadedList;
    _isLoadingBranches.value = false;

    // ✅ Fire callback for full list
    widget.onBranchListLoaded?.call(
        loadedList.map((e) => {'id': e['id']!, 'name': e['name']!}).toList());
  }

  Future<void> _loadEmployees() async {
    if (!widget.showEmployee) {
      _isLoadingEmployees.value = false;
      return;
    }
    final employeeNotifier = context.read<EmployeeNotifier>();
    await employeeNotifier.loadEmployees();
    if (!mounted) return;

    final loadedList = [
      {"id": "", "name": 'all_employees'.tr},
      ...employeeNotifier.employees
          .map((role) => {
                "id": role['employee_id'].toString(),
                "name": role['employee_name'].toString().toUpperCase()
              })
          .toList()
    ];
    _employeeListNotifier.value = loadedList;
    _isLoadingEmployees.value = false;

    // ✅ Fire callback for full list
    widget.onEmployeeListLoaded?.call(
        loadedList.map((e) => {'id': e['id']!, 'name': e['name']!}).toList());
  }

  Future<void> _loadCustomers() async {
    if (!widget.showCustomer) {
      _isLoadingCustomers.value = false;
      return;
    }
    final customerNotifier = context.read<CustomerNotifier>();
    await customerNotifier.loadCustomers();
    if (!mounted) return;

    final loadedList = [
      {"id": "", "name": 'all_customers'.tr},
      {"id": 'walk-in-customer'.toString(), "name": 'WALK-IN-CUSTOMER'},
      ...customerNotifier.customers
          .map((role) => {
                "id": role['customer_id'].toString(),
                "name": role['customer_name'].toString().toUpperCase()
              })
          .toList()
    ];
    _customerListNotifier.value = loadedList;
    _isLoadingCustomers.value = false;

    // ✅ Fire callback for full list
    widget.onCustomerListLoaded?.call(
        loadedList.map((e) => {'id': e['id']!, 'name': e['name']!}).toList());
  }

  Future<void> _loadVendors() async {
    if (!widget.showVendor) {
      _isLoadingVendors.value = false;
      return;
    }
    final vendorNotifier = context.read<VendorProviderNotifier>();
    await vendorNotifier.listVendors();
    if (!mounted) return;

    final loadedList = [
      {"id": "", "name": 'all_vendors'.tr},
      ...vendorNotifier.vendorList
          .map((role) => {
                "id": role['vendor_id'].toString(),
                "name": role['vendor_name'].toString().toUpperCase()
              })
          .toList()
    ];
    _vendorListNotifier.value = loadedList;
    _isLoadingVendors.value = false;

    // ✅ Fire callback for full list
    widget.onVendorListLoaded?.call(
        loadedList.map((e) => {'id': e['id']!, 'name': e['name']!}).toList());
  }

  Future<void> _loadPriceMasters() async {
    if (!widget.showPrice) {
      _isLoadingPrice.value = false;
      return;
    }
    final priceMasterNotifier = context.read<PriceMasterNotifier>();
    await priceMasterNotifier.loadPriceMaster();
    if (!mounted) return;

    final loadedList = [
      {"id": "", "name": 'all_prices'.tr},
      {"id": 'retail_price'.toString(), "name": 'RETAIL PRICE'},
      ...priceMasterNotifier.priceMasterList
          .map((role) => {
                "id": role['price_master_id'].toString(),
                "name": role['price_master_name'].toString().toUpperCase()
              })
          .toList()
    ];
    _priceListNotifier.value = loadedList;
    _isLoadingPrice.value = false;

    // ✅ Fire callback for full list
    widget.onPriceListLoaded?.call(
        loadedList.map((e) => {'id': e['id']!, 'name': e['name']!}).toList());
  }

  Future<void> _loadItemsAndCategories() async {
    if (!widget.showItem && !widget.showCategory) {
      _isLoadingItemsAndCategories.value = false;
      return;
    }

    final salesReport2Notifier = context.read<SalesReport2Notifier>();
    await salesReport2Notifier.loadItemList();
    if (!mounted) return;

    final groupedItems = <String, Map<String, String>>{};
    for (var item in salesReport2Notifier.item_list) {
      final item_id = item['item_id']?.toString() ?? '';
      final item_name = item['item_name']?.toString() ?? '';
      final key = "$item_id-$item_name";
      if (!groupedItems.containsKey(key)) {
        groupedItems[key] = {
          'id': item_id,
          'name': item_name.toUpperCase(),
        };
      }
    }
    final loadedItemList = [
      {"id": "", "name": 'all_items'.tr},
      ...groupedItems.values.toList()
    ];

    final groupedCategories = <String, Map<String, String>>{};
    for (var item in salesReport2Notifier.item_list) {
      final category_id = item['category_id']?.toString() ?? '';
      final category_name = item['category_name']?.toString() ?? '';
      final key = "$category_id-$category_name";
      if (!groupedCategories.containsKey(key)) {
        groupedCategories[key] = {
          'id': category_id,
          'name': category_name.toUpperCase(),
        };
      }
    }
    final List<Map<String, String>> loadedCategoryList = [
      {"id": "", "name": 'all_categories'.tr},
      ...groupedCategories.values.toList()
    ];

    _itemListNotifier.value = loadedItemList;
    _categoryListNotifier.value = loadedCategoryList;
    _isLoadingItemsAndCategories.value = false;

    widget.onItemListLoaded?.call(loadedItemList
        .map((e) => {'id': e['id']!, 'name': e['name']!})
        .toList());
    widget.onCategoryListLoaded?.call(loadedCategoryList
        .map((e) => {'id': e['id']!, 'name': e['name']!})
        .toList());
  }

  @override
  void dispose() {
    _branchListNotifier.dispose();
    _employeeListNotifier.dispose();
    _customerListNotifier.dispose();
    _itemListNotifier.dispose();
    _categoryListNotifier.dispose();
    _vendorListNotifier.dispose();
    _priceListNotifier.dispose();

    _isLoadingBranches.dispose();
    _isLoadingEmployees.dispose();
    _isLoadingCustomers.dispose();
    _isLoadingItemsAndCategories.dispose();
    _isLoadingVendors.dispose();
    _isLoadingPrice.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showSingleDate) ...[
          _FilterRow(
            label: 'Select Date'.tr,

            child: DatePickerField(
              label: 'select_date'.tr,
              selectedDate: widget.selectedDate,
              onDateChanged: widget.onDateChanged,
            ),
          ),
        ],
        if (widget.showDateRange) ...[
          _FilterRow(
            label: 'Date:'.tr,
            child: DateRangePickerField(
              label: 'select_date_range'.tr,
              selectedRange: widget.selectedDateRange,
              onRangeChanged: widget.onDateRangeChanged,
            ),
          ),
        ],
        if (widget.showBranch) ...[
          _buildFilterDropdown(
            label: 'Branch:'.tr,
            isLoadingNotifier: _isLoadingBranches,
            listNotifier: _branchListNotifier,
            builder: (items) => CustomMultiSelectDropdownFilter(
              multiSelect: false,
              labelText: 'branch'.tr,
              selectedIds: widget.selectedBranchId,
              items: items,
              enableSearch: false,
              enableImages: false,
              searchItemsKey: 'name',
              onChanged: widget.onBranchChanged ?? (data) {},
              filterIcon: Icons.store,
            ),
          ),
        ],
        if (widget.showEmployee) ...[
          _buildFilterDropdown(
            label: 'Employee:'.tr,
            isLoadingNotifier: _isLoadingEmployees,
            listNotifier: _employeeListNotifier,
            builder: (items) => CustomMultiSelectDropdownFilter(
              multiSelect: false,
              labelText: 'employee'.tr,
              selectedIds: widget.selectedEmployeeId,
              items: items,
              enableSearch: true,
              enableImages: false,
              searchItemsKey: 'name',
              onChanged: widget.onEmployeeChanged ?? (data) {},
              filterIcon: Icons.supervisor_account,
            ),
          ),
        ],
        if (widget.showCustomer) ...[
          _buildFilterDropdown(
            label: 'Customer:'.tr,
            isLoadingNotifier: _isLoadingCustomers,
            listNotifier: _customerListNotifier,
            builder: (items) => CustomMultiSelectDropdownFilter(
              multiSelect: false,
              labelText: 'customer'.tr,
              selectedIds: widget.selectedCustomerId,
              items: items,
              enableSearch: true,
              enableImages: false,
              searchItemsKey: 'name',
              onChanged: widget.onCustomerChanged ?? (data) {},
              filterIcon: Icons.groups,
            ),
          ),
        ],
        if (widget.showItem) ...[
          _buildFilterDropdown(
            label: 'Item:'.tr,
            isLoadingNotifier: _isLoadingItemsAndCategories,
            listNotifier: _itemListNotifier,
            builder: (items) => CustomSelectDropdownWithQR(
              multiSelect: false,
              labelText: 'item'.tr,
              items: items,
              selectedIds: widget.selectedItemId,
              onChanged: widget.onItemChanged ?? (data) {},
              filterIcon: Icons.inventory_2,
            ),
          ),
        ],
        if (widget.showCategory) ...[
          _buildFilterDropdown(
            label: 'Category'.tr,
            isLoadingNotifier: _isLoadingItemsAndCategories,
            listNotifier: _categoryListNotifier,
            builder: (items) => CustomMultiSelectDropdownFilter(
              multiSelect: false,
              labelText: 'category'.tr,
              selectedIds: widget.selectedCategoryId,
              items: items,
              enableSearch: true,
              enableImages: false,
              searchItemsKey: 'name',
              onChanged: widget.onCategoryChanged ?? (data) {},
              filterIcon: Icons.category,
            ),
          ),
        ],
        if (widget.showVendor) ...[
          _buildFilterDropdown(
            label: 'Vendor'.tr,
            isLoadingNotifier: _isLoadingVendors,
            listNotifier: _vendorListNotifier,
            builder: (items) => CustomMultiSelectDropdownFilter(
              multiSelect: false,
              labelText: 'vendor'.tr,
              selectedIds: widget.selectedVendorId,
              items: items,
              enableSearch: true,
              enableImages: false,
              searchItemsKey: 'name',
              onChanged: widget.onVendorChanged ?? (data) {},
              filterIcon: Icons.local_shipping,
            ),
          ),
        ],
        if (widget.showPrice) ...[
          _buildFilterDropdown(
            label: 'Price:'.tr,
            isLoadingNotifier: _isLoadingPrice,
            listNotifier: _priceListNotifier,
            builder: (items) => CustomMultiSelectDropdownFilter(
              multiSelect: false,
              labelText: 'customer'.tr,
              selectedIds: widget.selectedPriceId,
              items: items,
              enableSearch: true,
              enableImages: false,
              searchItemsKey: 'name',
              onChanged: widget.onPriceChanged ?? (data) {},
              filterIcon: Icons.groups,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFilterDropdown({
    required String label,
    required ValueNotifier<bool> isLoadingNotifier,
    required ValueNotifier<List<Map<String, String>>> listNotifier,
    required Widget Function(List<Map<String, String>> items) builder,
  }) {
    return _FilterRow(
      label: label,
      child: ValueListenableBuilder<bool>(
        valueListenable: isLoadingNotifier,
        builder: (context, isLoading, _) {
          if (isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return ValueListenableBuilder<List<Map<String, String>>>(
            valueListenable: listNotifier,
            builder: (context, items, _) {
              return builder(items);
            },
          );
        },
      ),
    );
  }
}

/// A reusable widget to structure a filter row with a label and a child widget.
class _FilterRow extends StatelessWidget {
  final String label;
  final Widget child;

  const _FilterRow({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 1, child: BeautifulLabelWidget(text: label)),
          Expanded(flex: 2, child: child),
        ],
      ),
    );
  }
}

var _datePickerTheme = ThemeData.light().copyWith(
  primaryColor: Colors.black,
  colorScheme: ColorScheme.light(primary: Colors.black),
  buttonTheme: const ButtonThemeData(textTheme: ButtonTextTheme.primary),
);

class DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? selectedDate;
  final Function(DateTime)? onDateChanged;

  const DatePickerField({
    super.key,
    required this.label,
    this.selectedDate,
    this.onDateChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CustomFilterChip(
      displayText: selectedDate != null
          ? DateFormat('yyyy-MM-dd').format(selectedDate!)
          : label,
      isSelected: selectedDate != null,
      filterIcon: Icons.calendar_today,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: selectedDate ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
          builder: (context, child) {
            return Theme(data: _datePickerTheme, child: child!);
          },
        );
        if (picked != null && onDateChanged != null) {
          onDateChanged?.call(picked);
        }
      },
    );
  }
}

class DateRangePickerField extends StatelessWidget {
  final String label;
  final DateTimeRange? selectedRange;
  final Function(DateTimeRange?)? onRangeChanged;
  final IconData filterIcon;

  const DateRangePickerField(
      {super.key,
      required this.label,
      this.selectedRange,
      this.onRangeChanged,
      this.filterIcon = Icons.calendar_today});

  @override
  Widget build(BuildContext context) {
    return CustomFilterChip(
      displayText: selectedRange != null
          ? '${DateFormat('MMM dd, yyyy').format(selectedRange!.start)} → ${DateFormat('MMM dd, yyyy').format(selectedRange!.end)}'
          : label,
      isSelected: selectedRange != null,
      filterIcon: Icons.calendar_today,
      onTap: () async {
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
          initialDateRange: selectedRange,
          builder: (context, child) {
            return Theme(data: _datePickerTheme, child: child!);
          },
        );
        if (picked != null && onRangeChanged != null) {
          onRangeChanged?.call(picked);
        }
      },
    );
    //   FilterChip(
    //   label: Text(selectedRange != null
    //       ? '${DateFormat('yyyy-MM-dd').format(selectedRange!.start)} → ${DateFormat('yyyy-MM-dd').format(selectedRange!.end)}'
    //       : label,),
    //   selected: selectedRange !=null,
    //   avatar: selectedRange !=null
    //       ? const Icon(Icons.check, size: 18)
    //       : const Icon(Icons.filter_list, size: 18),
    //   onSelected: (_) async {
    //     final picked = await showDateRangePicker(
    //       context: context,
    //       firstDate: DateTime(2000),
    //       lastDate: DateTime(2100),
    //       initialDateRange: selectedRange,
    //     );
    //     if (picked != null) {
    //       onRangeChanged?.call(picked);
    //     }
    //   },
    //   selectedColor: Colors.green.shade100,
    //   shape: RoundedRectangleBorder(
    //     borderRadius: BorderRadius.circular(8),
    //   ),
    // );
  }
}

class CustomMultiSelectDropdownFilter extends StatefulWidget {
  final String labelText;
  List<String> selectedIds;
  final List<Map<String, String>> items;
  final Function(List<String>) onChanged;
  final bool enableSearch;
  final bool enableImages;
  final String searchItemsKey;
  final IconData filterIcon;
  final bool multiSelect; // 👈 toggle between multi and single
  CustomMultiSelectDropdownFilter(
      {Key? key,
      required this.labelText,
      this.selectedIds = const [],
      required this.items,
      required this.onChanged,
      this.enableSearch = false,
      this.enableImages = false,
      this.multiSelect = true,
      this.searchItemsKey = 'name',
      this.filterIcon = Icons.filter_list})
      : super(key: key);
  @override
  _CustomMultiSelectDropdownFilterState createState() =>
      _CustomMultiSelectDropdownFilterState();
}

class _CustomMultiSelectDropdownFilterState
    extends State<CustomMultiSelectDropdownFilter> {
  List<String> tempSelectedIds = [];
  void _openMultiSelectDrawer(BuildContext context) {
    tempSelectedIds = [...widget.selectedIds];
    showBottomSheet(
      context: context,
      builder: (_) {
        List<Map<String, String>> filtered = [...widget.items];
        TextEditingController searchController = TextEditingController();

        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.labelText,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),

                  /// 🔎 Search bar
                  if (widget.enableSearch)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: TextField(
                        controller: searchController,
                        onChanged: (value) {
                          setState(
                            () {
                              filtered = widget.items
                                  .where((item) =>
                                      (item[widget.searchItemsKey] ?? '')
                                          .toLowerCase()
                                          .contains(value.toLowerCase()))
                                  .toList();
                            },
                          );
                        },
                        decoration: InputDecoration(
                          hintText: "Search...".tr,
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),

                  /// 🔽 Item List
                  Expanded(
                    child: ListView.builder(
                      // Uses ListView.builder
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final itemId = item['id']!;
                        final isSelected = tempSelectedIds.contains(itemId);
                        if (widget.multiSelect) {
                          return CheckboxListTile(
                            value: isSelected,
                            title: Text(item[widget.searchItemsKey] ?? ''),
                            secondary:
                                widget.enableImages && item['icon'] != null
                                    ? CircleAvatar(
                                        backgroundImage:
                                            NetworkImage(item['icon']!),
                                      )
                                    : null,
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  tempSelectedIds.add(itemId);
                                } else {
                                  tempSelectedIds.remove(itemId);
                                }
                              });
                            },
                          );
                        } else {
                          return RadioListTile<String>(
                            value: itemId,
                            groupValue: tempSelectedIds.isNotEmpty
                                ? tempSelectedIds.first
                                : '',
                            title: Text(item[widget.searchItemsKey] ?? ''),
                            secondary:
                                widget.enableImages && item['icon'] != null
                                    ? CircleAvatar(
                                        backgroundImage:
                                            NetworkImage(item['icon']!),
                                      )
                                    : null,
                            onChanged: (val) {
                              setState(() {
                                tempSelectedIds = [val!]; // only one selected
                              });
                            },
                          );
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      // if (widget.multiSelect) // hide clear in single-select
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              tempSelectedIds = [''];

                              // tempSelectedIds.clear();
                            });
                          },
                          child: Text('clear'.tr),
                        ),
                      ),
                      // if (widget.multiSelect)
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.black,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            widget.onChanged(tempSelectedIds);
                          },
                          child: Text('apply'.tr),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedNames = widget.items
        .where((item) => widget.selectedIds.contains(item['id']))
        .map((e) => e[widget.searchItemsKey])
        .whereType<String>()
        .toList();

    final displayText = selectedNames.isEmpty
        ? "${widget.labelText}"
        : selectedNames.length > 2
            ? "${selectedNames.take(2).join(', ')} +${selectedNames.length - 2} more"
            : selectedNames.join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomFilterChip(
          displayText: "${displayText}",
          isSelected: widget.selectedIds.isNotEmpty,
          filterIcon: widget.filterIcon,
          onTap: () => _openMultiSelectDrawer(context),
        ),
      ],
    );
  }
}

class CustomDropdownFilter extends StatelessWidget {
  final String labelText;
  final dynamic value;
  final List<Map<String, String>> items;
  final Function(String?)? onChanged;
  final bool enableSearch;
  final bool enableImages;
  final String searchItemsKey;
  final IconData filterIcon;
  const CustomDropdownFilter(
      {Key? key,
      required this.labelText,
      required this.value,
      required this.items,
      required this.onChanged,
      this.enableSearch = false,
      this.enableImages = false,
      this.searchItemsKey = 'name',
      this.filterIcon = Icons.filter_list})
      : super(key: key);
  void _openSearchDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        List<Map<String, String>> filtered = List.from(items);
        TextEditingController searchController = TextEditingController();
        dynamic tempSelected = value;

        // Always put selected item first
        // if (tempSelected != null) {
        //   filtered.sort((a, b) {
        //     if (a['id'] == tempSelected) return -1;
        //     if (b['id'] == tempSelected) return 1;
        //     return 0;
        //   });
        // }

        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          labelText,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),

                  // Search bar
                  if (enableSearch)
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: TextField(
                        controller: searchController,
                        onChanged: (val) {
                          setState(
                            () {
                              filtered = items
                                  .where((item) => (item[searchItemsKey] ?? '')
                                      .toLowerCase()
                                      .contains(val.toLowerCase()))
                                  .toList();

                              // Put selected first after filtering
                              if (tempSelected != null) {
                                filtered.sort((a, b) {
                                  if (a['id'] == tempSelected) return -1;
                                  if (b['id'] == tempSelected) return 1;
                                  return 0;
                                });
                              }
                            },
                          );
                        },
                        decoration: InputDecoration(
hintText: "Search...".tr,
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),

                  // List of items with Radio buttons
                  Flexible(
                    child: ListView.builder(
                      // Uses ListView.builder
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return RadioListTile<dynamic>(
                          value: item['id'],
                          groupValue: tempSelected,
                          onChanged: (val) {
                            setState(() {
                              tempSelected = val;
                            });
                          },
                          title: Text(
                            item[searchItemsKey]?.toUpperCase() ?? '',
                          ),
                          secondary: enableImages && item['icon'] != null
                              ? CircleAvatar(
                                  backgroundImage: NetworkImage(item['icon']!),
                                )
                              : null,
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              tempSelected = null;
                            });
                          },
                          child: Text('clear'.tr),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.black,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            onChanged?.call(tempSelected);
                          },
                          child: Text('apply'.tr),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedItem = items.firstWhere(
      (element) => element['id'] == value,
      orElse: () => {},
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomFilterChip(
          displayText: selectedItem.isNotEmpty
              ? (selectedItem[searchItemsKey] ?? "Select")
              : "Select".tr,
          isSelected: selectedItem.isNotEmpty,
          filterIcon: filterIcon,
          onTap: () => _openSearchDialog(context),
        ),
        // FilterChip(
        //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        //   backgroundColor: Colors.grey.shade200,
        //   selectedColor: Colors.black,
        //   checkmarkColor: Colors.white,
        //   label: Text(
        //     selectedItem.isNotEmpty
        //         ? (selectedItem[searchItemsKey] ?? "Select")
        //         : "Select",
        //     style: TextStyle(
        //       color: selectedItem.isNotEmpty ? Colors.white : Colors.black87,
        //       fontWeight: FontWeight.w600,
        //     ),
        //   ),
        //   selected: selectedItem.isNotEmpty,
        //   avatar: CircleAvatar(
        //     backgroundColor: selectedItem.isNotEmpty
        //         ? Colors.white.withOpacity(0.3)
        //         : Colors.black.withOpacity(0.2),
        //     child: Icon(
        //       selectedItem.isNotEmpty ? Icons.check :filterIcon,
        //       size: 16,
        //       color: selectedItem.isNotEmpty ? Colors.white : Colors.black,
        //     ),
        //   ),
        //   onSelected: (_) => _openSearchDialog(context),
        //   shape: RoundedRectangleBorder(
        //     borderRadius: BorderRadius.circular(30),
        //     side: BorderSide(
        //       color: selectedItem.isNotEmpty
        //           ? Colors.black
        //           : Colors.grey.shade400,
        //     ),
        //   ),
        // )
      ],
    );
  }
}

class CustomSelectDropdownWithQR extends StatefulWidget {
  final String labelText;
  final List<Map<String, dynamic>> items;
  final List<String> selectedIds;
  final void Function(List<String>) onChanged;
  final bool multiSelect; // 👈 toggle between multi and single
  final IconData filterIcon;

  const CustomSelectDropdownWithQR({
    super.key,
    required this.labelText,
    required this.items,
    required this.selectedIds,
    required this.onChanged,
    this.multiSelect = true,
    this.filterIcon = Icons.filter_list,
  });

  @override
  State<CustomSelectDropdownWithQR> createState() =>
      _CustomSelectDropdownWithQRState();
}

class _CustomSelectDropdownWithQRState
    extends State<CustomSelectDropdownWithQR> {
  List<String> tempSelectedIds = [];
  void _openMultiSelectDialog(BuildContext context) {
    tempSelectedIds = List<String>.from(widget.selectedIds);
    List<Map<String, dynamic>> filtered = [];

    showBottomSheet(
      context: context,
      builder: (_) {
        return StatefulBuilder(builder: (context, setState) {
          return Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.labelText,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    )
                  ],
                ),

                /// 👇 Search + QR filter
                SearchWithQRField2(
                  items: widget.items,
                  onFiltered: (result) {
                    setState(() {
                      filtered = result;
                    });
                  },
                ),

                const SizedBox(height: 12),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final filteredItemIds =
                          filtered.map((e) => e['id']?.toString()).toSet();

                      final otherItems = widget.items.where((item) {
                        final itemId = item['id']?.toString();
                        return !filteredItemIds.contains(itemId);
                      }).toList();

                      final combinedList = <Map<String, dynamic>>[];

                      final isFullMatch =
                          filtered.length == widget.items.length;

                      // CASE 1: All items match the filter → show just items
                      if (isFullMatch) {
                        combinedList.addAll(filtered.map((item) => {
                              'item': item,
                              'isFiltered': false,
                            }));
                      }
                      // CASE 2: Some items match the filter
                      else if (filtered.isNotEmpty) {
                        combinedList.add({'header': 'Search Results'.tr},);
                        combinedList.addAll(filtered.map((item) => {
                              'item': item,
                              'isFiltered': true,
                            }));

                        if (otherItems.isNotEmpty) {
                          combinedList.add({'divider': true});
                          combinedList.add({'header':'Other Items'.tr});
                          combinedList.addAll(otherItems.map((item) => {
                                'item': item,
                                'isFiltered': false,
                              }));
                        }
                      }
                      // CASE 3: No items matched the search
                      else {
                        combinedList.add({'no_results': true});
                      }

                      return ListView.builder(
                        // Uses ListView.builder
                        itemCount: combinedList.length,
                        itemBuilder: (context, index) {
                          final entry = combinedList[index];

                          // Header
                          if (entry.containsKey('header')) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              child: Text(
                                entry['header'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            );
                          }

                          // Divider
                          if (entry.containsKey('divider')) {
                            return const Divider(thickness: 1);
                          }

                          // No Results
                          if (entry.containsKey('no_results')) {
                            return  Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(
                                child: Text(
"No items found".tr,                                  style: TextStyle(
                                    fontStyle: FontStyle.italic,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            );
                          }

                          // Item
                          final item = entry['item'] as Map<String, dynamic>;
                          final itemId = item['id']?.toString() ?? '';
                          final label = item['item_name'] ?? item['name'] ?? '';
                          final isSelected = tempSelectedIds.contains(itemId);

                          // ✅ Switch between checkbox / radio
                          if (widget.multiSelect) {
                            return CheckboxListTile(
                              value: isSelected,
                              title: Text(
                                label,
                                style: entry['isFiltered']
                                    ? const TextStyle(
                                        fontWeight: FontWeight.bold)
                                    : null,
                              ),
                              onChanged: (checked) {
                                setState(() {
                                  if (checked == true) {
                                    tempSelectedIds.add(itemId);
                                  } else {
                                    tempSelectedIds.remove(itemId);
                                  }
                                });
                              },
                            );
                          } else {
                            return RadioListTile<String>(
                              value: itemId,
                              groupValue: tempSelectedIds.isNotEmpty
                                  ? tempSelectedIds.first
                                  : '',
                              title: Text(
                                label,
                                style: entry['isFiltered']
                                    ? const TextStyle(
                                        fontWeight: FontWeight.bold)
                                    : null,
                              ),
                              onChanged: (val) {
                                setState(() {
                                  tempSelectedIds = [val ?? '']; // only one
                                });
                              },
                            );
                          }
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            tempSelectedIds = [''];
                            // tempSelectedIds.clear(); // Clear all selections
                          });
                        },
                        child: Text('clear'.tr),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white, // Text color
                          backgroundColor:
                              Colors.black, // Optional: button background
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onChanged(tempSelectedIds);
                        },
                        child: Text('apply'.tr),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedNames = widget.items
        .where((item) => widget.selectedIds.contains(item['id']))
        .map((e) => e['item_name'] ?? e['name'])
        .whereType<String>()
        .toList();

    final displayText = selectedNames.isEmpty
        ? widget.labelText
        : selectedNames.length > 2
            ? "${selectedNames.take(2).join(', ')} +${selectedNames.length - 2} more"
            : selectedNames.join(', ');

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CustomFilterChip(
        displayText: "${displayText}",
        isSelected: widget.selectedIds.isNotEmpty,
        filterIcon: widget.filterIcon,
        onTap: () => _openMultiSelectDialog(context),
      ),
    ]);
  }
}

class ProfessionalGroupByCardSelector extends StatefulWidget {
  final Function(String) onChanged;
  final String selectedItems;
  final List<Map<String, dynamic>> options;

  const ProfessionalGroupByCardSelector({
    super.key,
    required this.selectedItems,
    required this.onChanged,
    required this.options,
  });

  @override
  State<ProfessionalGroupByCardSelector> createState() =>
      _ProfessionalGroupByCardSelectorState();
}

class _ProfessionalGroupByCardSelectorState
    extends State<ProfessionalGroupByCardSelector> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: widget.options.map((option) {
          final bool isSelected = widget.selectedItems == option['id'];
          return GestureDetector(
            onTap: () {
              widget.onChanged(option['id']!);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 15.0),
              margin:
                  const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primarylight : Colors.white,
                borderRadius: BorderRadius.circular(15.0),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? AppColors.secondaryDarkColor.withOpacity(0.5)
                        : Colors.grey.shade300,
                    offset: const Offset(5, 5),
                    blurRadius: 10,
                  ),
                  BoxShadow(
                    color: isSelected
                        ? Colors.deepPurpleAccent.withOpacity(0.3)
                        : Colors.white,
                    offset: const Offset(-5, -5),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    option['icon'] as IconData?,
                    color: isSelected ? Colors.white : Colors.black54,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    option['name']!,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class ItemDataGridSource extends DataGridSource {
  final List<List<dynamic>> _data;

  ItemDataGridSource({required List<List<dynamic>> data}) : _data = data;

  @override
  List<DataGridRow> get rows {
    return _data.map<DataGridRow>((row) {
      return DataGridRow(
        cells: row.map<DataGridCell>((cellData) {
          // This is a simplified example. In a real app, you would have
          // specific column names and data types.
          return DataGridCell<dynamic>(
            columnName:
                cellData.toString(), // Simplified column name for example
            value: cellData,
          );
        }).toList(),
      );
    }).toList();
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    return DataGridRowAdapter(
      cells: row.getCells().map<Widget>((e) {
        // Handle custom widgets (like your TextField) here.
        if (e.value is Widget) {
          return Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: e.value as Widget,
          );
        }
        // Handle standard text cells.
        return Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Text(e.value.toString()),
        );
      }).toList(),
    );
  }
}

class FixedColumnDataTable extends StatelessWidget {
  final List<String> headers;
  final List<List<dynamic>> data;
  final double fixedColumnWidth;
  final double cellWidth;
  final double cellHeight;

  const FixedColumnDataTable({
    super.key,
    required this.headers,
    required this.data,
    this.fixedColumnWidth = 150.0,
    this.cellWidth = 100.0,
    this.cellHeight = 50.0,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || headers.isEmpty) {
      return Center(child: Text("No data to display.".tr))
;
    }

    // Create the DataGridSource instance
    final ItemDataGridSource dataSource = ItemDataGridSource(data: data);

    return Container(
      width: double.infinity,
      child: SfDataGrid(
        source: dataSource,
        // Set column sizing to fill the available space.
        gridLinesVisibility: GridLinesVisibility.both,
        headerGridLinesVisibility: GridLinesVisibility.both,
        columnWidthMode: ColumnWidthMode.auto,
        frozenColumnsCount: 1, // This makes the first column fixed

        columns: headers.map<GridColumn>((header) {
          // The first column is the frozen column with a fixed width.
          if (headers.indexOf(header) == 0) {
            return GridColumn(
              columnName: header,
              label: Container(
                alignment: Alignment.center,
                color: Colors.blue.shade100, // Example header background color
                padding: const EdgeInsets.all(8.0),
                width: fixedColumnWidth,
                child: Text(
                  header,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              width: fixedColumnWidth,
            );
          }
          // The other columns have a standard width.
          return GridColumn(
            columnName: header,
            label: Container(
              alignment: Alignment.center,
              color: Colors.blue.shade100, // Example header background color

              padding: const EdgeInsets.all(8.0),
              width: cellWidth,
              child: Text(
                header,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            width: cellWidth,
          );
        }).toList(),
      ),
    );
  }
}

/// A reusable DataGrid widget that highlights subtotal/total rows dynamically.
class CommonDataGrid extends StatelessWidget {
  final List<DataGridRow> rows;
  final List<GridColumn> columns;
  final double rowHeight;
  final double headerHeight;
  final bool showBorders;

  /// Optional: custom keywords for subtotal or total detection
  final List<String> subtotalKeywords;
  final List<String> grandTotalKeywords;

  const CommonDataGrid({
    Key? key,
    required this.rows,
    required this.columns,
    this.rowHeight = 45,
    this.headerHeight = 50,
    this.showBorders = true,
    this.subtotalKeywords = const ['subtotal', 'sub total'],
    this.grandTotalKeywords = const [
      'grand total',
      'total amount',
      'overall total'
    ],
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SfDataGrid(
      source: _CommonDataSource(
        rows,
        subtotalKeywords: subtotalKeywords,
        grandTotalKeywords: grandTotalKeywords,
      ),
      columns: columns,
      rowHeight: rowHeight,
      headerRowHeight: headerHeight,
      gridLinesVisibility:
          showBorders ? GridLinesVisibility.both : GridLinesVisibility.none,
      headerGridLinesVisibility:
          showBorders ? GridLinesVisibility.both : GridLinesVisibility.none,
    );
  }
}

class _CommonDataSource extends DataGridSource {
  final List<DataGridRow> _rows;
  final List<String> subtotalKeywords;
  final List<String> grandTotalKeywords;

  _CommonDataSource(
    this._rows, {
    required this.subtotalKeywords,
    required this.grandTotalKeywords,
  });

  @override
  List<DataGridRow> get rows => _rows;

  bool _containsKeyword(String value, List<String> keywords) {
    final lowerValue = value.toLowerCase();
    return keywords.any((k) => lowerValue.contains(k.toLowerCase()));
  }

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    final String firstCell = row.getCells().first.value.toString();

    final bool isSubtotal = _containsKeyword(firstCell, subtotalKeywords);
    final bool isGrandTotal = _containsKeyword(firstCell, grandTotalKeywords);

    Color? background;
    FontWeight fontWeight = FontWeight.normal;
    Color textColor = Colors.black;

    if (isGrandTotal) {
      background = Colors.green[100];
      fontWeight = FontWeight.w900;
      textColor = Colors.green[900]!;
    } else if (isSubtotal) {
      background = Colors.blue[50];
      fontWeight = FontWeight.bold;
      textColor = Colors.blueGrey[900]!;
    }

    return DataGridRowAdapter(
      cells: row.getCells().map((cell) {
        return Container(
          color: background,
          padding: const EdgeInsets.all(8),
          alignment: Alignment.centerLeft,
          child: Text(
            cell.value.toString(),
            style: TextStyle(fontWeight: fontWeight, color: textColor),
            overflow: TextOverflow.visible,
            softWrap: true,
          ),
        );
      }).toList(),
    );
  }
}

class CustomFilterChip extends StatelessWidget {
  final String displayText;
  final bool isSelected;
  final IconData filterIcon;
  final VoidCallback onTap;

  const CustomFilterChip({
    super.key,
    required this.displayText,
    required this.isSelected,
    required this.filterIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      backgroundColor: Colors.blue.shade50,
      selectedColor: Colors.blue,
      checkmarkColor: Colors.white,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            displayText,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.blue.shade900,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.arrow_drop_down,
            size: 20,
            color: isSelected ? Colors.white : Colors.blue.shade700,
          ),
        ],
      ),
      selected: isSelected,
      avatar: CircleAvatar(
        backgroundColor: isSelected
            ? Colors.white.withOpacity(0.3)
            : Colors.blue.withOpacity(0.2),
        child: Icon(
          isSelected ? Icons.check : filterIcon,
          size: 16,
          color: isSelected ? Colors.white : Colors.blue.shade800,
        ),
      ),
      onSelected: (_) => onTap(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? AppColors.primaryDarkColor : Colors.blue.shade200,
        ),
      ),
    );
  }
}

