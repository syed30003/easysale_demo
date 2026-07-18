

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/branchesScreen.dart';
import 'package:pos/screens/cardScreen.dart';
import 'package:pos/screens/price_master.dart';
import 'package:pos/widgets/CommonWidget.dart';
import '../Providers/HomeProvider.dart';
import '../Services/cartManagerService.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/apiConfig.dart';
import 'package:pos/config/language_provider.dart';

import '../Services/apiService.dart';
import '../Services/toastService.dart';
import 'package:provider/provider.dart';
import '../main.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/scannerWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:app_settings/app_settings.dart';
import 'package:geolocator/geolocator.dart';
import 'package:app_settings/app_settings.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomerNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> items = [];
  Map<String, dynamic> selectCustomerToSale = {};
  Future<void> loadCustomers() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getCustomer);
      customers =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error loading customers: ${e.toString()}'.tr,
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

  Future<void> loadItemsList() async {
    try {
      final response =
          await _apiService.get(endpoint: ApiBath.getItemListForCustomer);
      items = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      // ToastificationService.showToast(
      //   description: 'Error loading customers: ${e.toString()}',
      //   type: ToastType.danger,
      // );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }

  Future<bool> selectCustomer(int? customerId) async {
    try {
      // await loadCustomers();
      if (customerId != null) {
        final customer = customers.firstWhere(
          (customer) => customer['customer_id'] == customerId,
          orElse: () => {}, // Return an empty map if no customer found
        );
        // final response = await _apiService.get(endpoint: ApiBath.getSingleCustomer,queryParameters: {'customer_id':customerId});
        // final result =
        // (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        if (customer.isNotEmpty) {
          if (customer.isNotEmpty) {
            selectCustomerToSale = customer;
            // if(selectCustomerToSale['price_master_status'] =='Y') {
            HomeNotifier homeNotifier = Provider.of<HomeNotifier>(
                navigatorKey.currentContext!,
                listen: false);
            MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(
                navigatorKey.currentContext!,
                listen: false);
            await homeNotifier.fetchSalesItems(null);
            // await notifier.loadInventory(context);
            await homeNotifier.getAllInventoryList(null);
            await cartNotifier.updateLatestItems();
            // }
            return true;
          } else {
            if (kDebugMode) {
              print("Found customer: $customer[0");
            }
            return false;
          }
        }
      } else {
        selectCustomerToSale = {};
        HomeNotifier homeNotifier = Provider.of<HomeNotifier>(
            navigatorKey.currentContext!,
            listen: false);
        MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(
            navigatorKey.currentContext!,
            listen: false);
        await homeNotifier.fetchSalesItems(null);
        // await notifier.loadInventory(context);
        await homeNotifier.getAllInventoryList(null);
        await cartNotifier.updateLatestItems();
        return false;
      }
      return false;
    } catch (e) {
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> addCustomer(Map<String, dynamic> customerData,
      {bool select = false}) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.post(
        endpoint: ApiBath.createCustomer,
        data: {
          ...customerData,
          "user_id": LoginData?.userId,
          "employee_id": LoginData?.employeeId,
          "branch_id": LoginData?.branchId
        },
        isFormData: false,
      );

      if (response['success'] == true) {
        ToastificationService.showToast(
description: 'Customer added successfully'.tr,
          type: ToastType.success,
        );
        await loadCustomers();
        if (select == true) {
          selectCustomer(response['data'][0]['customerId']);
        }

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
        description: 'Error adding customer: ${e.toString()}'.tr,
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
      return false;
    }
  }

  Future<void> updateCustomer(
      int customerId, Map<String, dynamic> customerData) async {
    try {
      final response = await _apiService.post(
        endpoint: '${ApiBath.updateCustomer}',
        data: customerData,
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Customer updated successfully'.tr,
          type: ToastType.success,
        );
        await loadCustomers();
        selectCustomer(selectCustomerToSale['customer_id']);
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error updating customer: ${e.toString()}'.tr,
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }

  Future<void> deleteCustomer(int customerId) async {
    try {
      final response = await _apiService.post(
        endpoint: '${ApiBath.deleteCustomer}',
        data: {"customerId": customerId},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Customer deleted successfully'.tr,
          type: ToastType.success,
        );
        await loadCustomers();
        selectCustomer(selectCustomerToSale['customer_id']);
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'Error deleting customer: ${e.toString()}'.tr,
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }
}

class CustomerFormScreen extends StatefulWidget {
  final Map<String, dynamic> customer;
  final bool select;

  const CustomerFormScreen(
      {Key? key, required this.customer, this.select = false})
      : super(key: key);

  @override
  _CustomerFormScreenState createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nameController;
  late TextEditingController emailController;
  late TextEditingController mobileController;
  late TextEditingController addressController;
  late TextEditingController gstController;
  late TextEditingController fssaiController;
  late TextEditingController latLngController;
  late TextEditingController latController;
  late TextEditingController lngController;
  late TextEditingController customerCodeController;
  bool isLoading = false;
  double? _lat;
  double? _lng;
  String pricePack = "";
  String? branchId;
  List<Map<String, dynamic>> customerItems = [];
  List<Map<String, dynamic>> updatedCustomerItems = [];
  @override
  void initState() {
    super.initState();
    final customer = widget.customer;
    nameController = TextEditingController(text: customer['customer_name']);
    emailController = TextEditingController(text: customer['email_address']);
    mobileController = TextEditingController(text: customer['mobile_number']);
    addressController =
        TextEditingController(text: customer['customer_address']);
    gstController = TextEditingController(text: customer['gst_number'] ?? '');
    fssaiController =
        TextEditingController(text: customer['fssai_number'] ?? '');
    latLngController = TextEditingController();
    latController = TextEditingController(text: customer['latitude'] ?? '');
    lngController = TextEditingController(text: customer['longitude'] ?? '');
    customerCodeController =
        TextEditingController(text: customer['customer_code'] ?? '');
    customerItems =
        (customer['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    // updatedCustomerItems = customer['items'] ?? [];
    pricePack = customer['price_pack']?.toString() ?? "";
    branchId = customer['branch_id']?.toString();
    loadItems();
  }

  Future<void> loadItems() async {
    setState(() {
      isLoading = true;
    });

    final customerNotifier =
        Provider.of<CustomerNotifier>(context, listen: false);
    await customerNotifier.loadItemsList();

    // Suppose this returns the new/updated list from API
    updatedCustomerItems = customerNotifier.items;

    // Now compare both lists
    mergeCustomerItems();

    setState(() {
      isLoading = false;
    });
  }

  void mergeCustomerItems() {
    if (updatedCustomerItems == null) return;

    // Create a set of existing item_ids from old list
    final existingItemIds =
        customerItems.map((item) => item['item_id'].toString()).toSet();

    updatedCustomerItems =
        (updatedCustomerItems as List).map<Map<String, dynamic>>((item) {
      final mapItem = Map<String, dynamic>.from(item);
      final isMatched = existingItemIds.contains(mapItem['item_id'].toString());
      return {
        ...mapItem,
        'is_selected': isMatched, // ✅ true if item already exists
      };
    }).toList();
  }

// Future<void>loadCustomer()async {
//     setState(() {
//       isLoading = true;
//     });
//   final customerNotifier = Provider.of<CustomerNotifier>(context, listen: false);
//  await customerNotifier.loadItemsList();
//     setState(() {
//       isLoading = false;
//     });
// }
Future<void> getLatLngFromAddress() async {
  if (addressController.text.trim().isEmpty) {
    ToastificationService.showToast(
      description: 'Please enter an address first',
      type: ToastType.warning,
    );
    return;
  }

  setState(() => isLoading = true);

  try {
    List<Location> locations =
        await locationFromAddress(addressController.text.trim());

    if (locations.isNotEmpty) {
      _lat = locations.first.latitude;
      _lng = locations.first.longitude;

      // ✅ setState-க்கு உள்ளே controller update பண்ணு
      setState(() {
        latController.text = '$_lat';
        lngController.text = '$_lng';
      });

      ToastificationService.showToast(
        description: 'Location found: $_lat, $_lng',
        type: ToastType.success,
      );
    } else {
      ToastificationService.showToast(
        description: 'No location found for this address',
        type: ToastType.warning,
      );
    }
  } catch (e) {
    // ✅ Error-ஐ catch பண்ணி காட்டு
    ToastificationService.showToast(
      description: 'Could not find location: ${e.toString()}',
      type: ToastType.danger,
    );
    debugPrint('getLatLngFromAddress error: $e');
  } finally {
    // ✅ ஒரே ஒரு தடவை மட்டும்
    setState(() => isLoading = false);
  }
}

  void displayFormattedAddress(Placemark placemark) {
    String name = placemark.name ?? '';
    String street = placemark.street ?? '';
    String thoroughfare = placemark.thoroughfare ?? '';
    String locality = placemark.locality ?? '';
    String administrativeArea = placemark.administrativeArea ?? '';
    String postalCode = placemark.postalCode ?? '';
    String country = placemark.country ?? '';

    String formattedAddress = '''
$name,
$street,
$thoroughfare,
$locality,
$administrativeArea - $postalCode,
$country
''';

    setState(() {
      addressController.text = formattedAddress;
    });
  }

  Future<bool> checkLocationPermission(BuildContext context) async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ToastificationService.showAlert('permission is required.', '');
        // ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        //   content: Text('location_permission_required'.tr),
        // ));
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // Show dialog to go to settings
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('permission_required'.tr),
          content:
              Text('location_permission_denied_permanent'.tr),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel'.tr),
            ),
            TextButton(
              onPressed: () {
                Geolocator.openAppSettings();
                Navigator.of(ctx).pop();
              },
              child: Text('open_settings'.tr),
            ),
          ],
        ),
      );
      return false;
    }

    return true;
  }

  Future<void> getCurrentLocation() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
    });
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('location_disabled'.tr),
            content: Text('enable_location'.tr),
            actions: [
              TextButton(
                child: Text('open_settings'.tr),
                onPressed: () {
                  AppSettings.openAppSettings(
                      type: AppSettingsType.location);
                  Navigator.pop(context);
                },
              ),
              TextButton(
                child: Text('cancel'.tr),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        );
        return;
      }

      if (!await checkLocationPermission(context)) return;

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      );

      if (!mounted) return;
      _lat = pos.latitude;
      _lng = pos.longitude;
      latLngController.text = '$_lat, $_lng';
      latController.text = '${pos.latitude}';
      lngController.text = '${pos.longitude}';

      List<Placemark> placemarks = await placemarkFromCoordinates(_lat!, _lng!);
      if (placemarks.isNotEmpty) {
        displayFormattedAddress(placemarks[0]);
      }
    } catch (e) {
      print('❌ Location error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Location fetch failed: $e")),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> onSave() async {
    setState(() {
      isLoading = true;
    });
    if (_formKey.currentState?.validate() ?? false) {
      final customerNotifier =
          Provider.of<CustomerNotifier>(context, listen: false);
      // ✅ Collect selected items
      final selectedItems = updatedCustomerItems
              .where((item) => item['is_selected'] == true)
              .map((e) => e['item_id'])
              .toList() ??
          [];
      final customerData = {
        "customerId": widget.customer['customer_id'],
        "customer_name": nameController.text,
        "customer_code": customerCodeController.text,
        "email_address":
            emailController.text.isEmpty ? null : emailController.text,
        "mobile_number":
            mobileController.text.isEmpty ? null : mobileController.text,
        "customer_address":
            addressController.text.isEmpty ? null : addressController.text,
        "gst_number": gstController.text.isEmpty ? null : gstController.text,
        "fssai_number":
            fssaiController.text.isEmpty ? null : fssaiController.text,
        "price_pack": pricePack.isEmpty ? null : pricePack,
        "branch_id": branchId,
        "latitude": latController.text,

        "longitude": lngController.text,
        "items": selectedItems, // ✅ include only checked items
        // "latitude": _lat,
        // "longitude": _lng,
      };

      if (widget.customer.isEmpty) {
        final result = await customerNotifier.addCustomer(customerData,
            select: widget.select);
        if (result == true) {
          Navigator.of(context).pop();
        }
      } else {
        await customerNotifier.updateCustomer(
            widget.customer['customer_id'], customerData);
        Navigator.of(context).pop();
      }
    }
    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final priceMasterNotifier = Provider.of<PriceMasterNotifier>(context);
    return PublicScaffold(
      isLoading: isLoading,

      title: widget.customer.isEmpty ? 'Add Customer'.tr : 'Edit Customer'.tr,
      // action: Row(
      //   children: [
      //     IconButton(onPressed: onSave, icon: Icon(Icons.save)),
      //   ],
      // ),

      body: Container(
        // padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              CustomTextField2(
                controller: nameController,
                labelText: 'customer_name'.tr,
                validator: (value) =>
                    value?.isEmpty == true ?'Name is required'.tr : null,
              ),
              CustomTextField2(
                controller: customerCodeController,
                labelText: 'customer_code_optional'.tr,
                // validator: (value) => value?.isEmpty == true ? 'Code is required' : null,
              ),

              CustomTextField2(
                controller: emailController,
                labelText: 'email_optional'.tr,
                keyboardType: TextInputType.emailAddress,
              ),
              CustomTextField2(
                controller: mobileController,
                labelText: 'mobile_number_label'.tr,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Mobile number is required'.tr;
                  } else if (!RegExp(r'^\d{10}$').hasMatch(value)) {
return 'Enter a valid 10-digit mobile number'.tr;
                  }
                  return null;
                },
              ),
              CustomTextField2(
                controller: addressController,
                labelText: 'address_optional'.tr,
                maxLine: 4,
              ),
              Row(
                children: [
                  Expanded(
                      child: CustomButton(
                    icon: Icons.search,
                    onPressed: getLatLngFromAddress,
                    text: 'find_lat_lng'.tr,
                    buttonColor: AppColors.successColor,
                  )),
                  SizedBox(width: 10),
                  Expanded(
                      child: CustomButton(
                    icon: Icons.my_location,
                    onPressed: getCurrentLocation,
                    text: 'use_current'.tr,
                    buttonColor: AppColors.accentColor,
                  )),

                  // Expanded(
                  //   child: ElevatedButton.icon(
                  //     onPressed: getLatLngFromAddress,
                  //     icon: Icon(Icons.search),
                  //     label: Text('find_lat_lng'.tr),
                  //   ),
                  // ),
                  // SizedBox(width: 10),
                  // Expanded(
                  //   child: ElevatedButton.icon(
                  //     onPressed: getCurrentLocation,
                  //     icon: Icon(Icons.my_location),
                  //     label: Text('use_current'.tr),
                  //   ),
                  // ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField2(
                      controller: latController,
                      labelText: 'latitude'.tr,
                      // readOnly: true,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: CustomTextField2(
                      controller: lngController,
                      labelText: 'longitude'.tr,
                      // readOnly: true,
                    ),
                  ),

                  // Expanded(
                  //   child: ElevatedButton.icon(
                  //     onPressed: getLatLngFromAddress,
                  //     icon: Icon(Icons.search),
                  //     label: Text('find_lat_lng'.tr),
                  //   ),
                  // ),
                  // SizedBox(width: 10),
                  // Expanded(
                  //   child: ElevatedButton.icon(
                  //     onPressed: getCurrentLocation,
                  //     icon: Icon(Icons.my_location),
                  //     label: Text('use_current'.tr),
                  //   ),
                  // ),
                ],
              ),

              CustomTextField2(
                controller: gstController,
                labelText: 'gst_optional'.tr,
                // hintText: "Optional",
              ),
              CustomTextField2(
                controller: fssaiController,
                labelText: 'fssai_optional'.tr,
                // hintText: "Optional",
              ),
              CustomDropdown(
                labelText: 'select_price_pack'.tr,
                value: pricePack,
                items: [
{"id": "", "name": 'DEFAULT PRICE'.tr},
                  ...priceMasterNotifier.priceMasterList.map((role) {
                    return {
                      "id": role['price_master_id'].toString(),
                      "name": role['price_master_name'].toString().toUpperCase()
                    };
                  }).toList(),
                ],
                onChanged: (value) {
                  setState(() {
                    pricePack = value!;
                  });
                },
              ),
              SizedBox(height: 20),
              if (updatedCustomerItems.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'select_customer_items'.tr,
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 8),
                      SizedBox(
                        height: 400,
                        child: CustomerItemSelection(
                            updatedCustomerItems: updatedCustomerItems),
                      )

                      // SizedBox(height: 400,child:        ListView.builder(
                      //   shrinkWrap: true,
                      //   // physics: NeverScrollableScrollPhysics(),
                      //   itemCount: updatedCustomerItems!.length,
                      //   itemBuilder: (context, index) {
                      //     final item = updatedCustomerItems![index];
                      //     return CheckboxListTile(
                      //       dense: true,
                      //       activeColor: Colors.green,
                      //       title: Text(item['item_name'] ?? 'Unnamed Item'),
                      //       subtitle: Text("SKU: ${item['sku'] ?? '-'}"),
                      //       value: item['is_selected'] ?? false,
                      //       onChanged: (value) {
                      //         setState(() {
                      //           updatedCustomerItems![index]['is_selected'] = value!;
                      //         });
                      //       },
                      //     );
                      //   },
                      // ),)
                    ],
                  ),
                ),

              CommonButton(
                  text: 'Save'.tr,
                  onPressed: () async {
                    onSave();
                  }),
              // ElevatedButton.icon(
              //   onPressed: onSave,
              //   icon: Icon(Icons.save),
              //   label: Text("Save Customer"),
              // )
            ],
          ),
        ),
      ),
    );
  }
}

class CustomerItemSelection extends StatefulWidget {
  final List<Map<String, dynamic>> updatedCustomerItems;

  const CustomerItemSelection({
    super.key,
    required this.updatedCustomerItems,
  });

  @override
  State<CustomerItemSelection> createState() => _CustomerItemSelectionState();
}

class _CustomerItemSelectionState extends State<CustomerItemSelection> {
  List<Map<String, dynamic>> filteredItems = [];
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    filteredItems =
        List<Map<String, dynamic>>.from(widget.updatedCustomerItems);

    // searchController.addListener(_filterItems);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 🔍 Search Box
        SearchWithQRField(
          items: widget.updatedCustomerItems.where((inventory) {
            return inventory['is_track_stock'] == 'Y';
          }).toList(),
          onFiltered: (List<Map<String, dynamic>> newFilteredList) async {
            if (!mounted) return;
            setState(() {
              filteredItems = newFilteredList;
            });
          },
        ),
        // Padding(
        //   padding: const EdgeInsets.all(8.0),
        //   child: TextField(
        //     controller: searchController,
        //     decoration: InputDecoration(
        //       hintText: 'search_item_sku'.tr,
        //       prefixIcon: const Icon(Icons.search),
        //       border: OutlineInputBorder(
        //         borderRadius: BorderRadius.circular(10),
        //       ),
        //       contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        //     ),
        //   ),
        // ),

        // 🧾 List of items
        Expanded(
          child: ListView.builder(
            itemCount: filteredItems.length,
            itemBuilder: (context, index) {
              final item = filteredItems[index];
              return CheckboxListTile(
                dense: true,
                activeColor: Colors.green,
                title: Text(item['item_name'] ?? 'Unnamed Item'),
                subtitle: Text("SKU: ${item['sku'] ?? '-'}"),
                value: item['is_selected'] ?? false,
                onChanged: (value) {
                  setState(() {
                    // Update in both filtered list & original list
                    item['is_selected'] = value!;
                    final originalIndex =
                        widget.updatedCustomerItems.indexWhere(
                      (i) => i['item_id'] == item['item_id'],
                    );
                    if (originalIndex != -1) {
                      widget.updatedCustomerItems[originalIndex]
                          ['is_selected'] = value;
                    }
                  });
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class CustomerScreen extends StatefulWidget {
  @override
  _CustomerScreenState createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen>
    with WidgetsBindingObserver {
  bool isLoading = false;
  String filterQuery = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadInit();
  }

  Future<void> loadInit() async {
    final customerNotifier =
        Provider.of<CustomerNotifier>(context, listen: false);
    final priceMasterNotifier =
        Provider.of<PriceMasterNotifier>(context, listen: false);
    setState(() {
      isLoading = true;
    });
    await customerNotifier.loadCustomers();
    await priceMasterNotifier.loadPriceMaster();
    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final customerNotifier = Provider.of<CustomerNotifier>(context);

    // Filtered customers based on the query.
    final filteredCustomers = customerNotifier.customers
        .where((customer) =>
            customer['mobile_number'].toString().toLowerCase().contains(
                filterQuery.trim().toLowerCase()) || // Search by mobile number
            customer['customer_name']
                .toString()
                .toLowerCase()
                .contains(filterQuery.trim().toLowerCase())) // Search by name
        .toList();
    return PublicScaffold(
      isLoading: isLoading,
      title: 'customers'.tr,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: (query) {
                setState(() {
                  filterQuery = query;
                });
              },
              decoration: InputDecoration(
                labelText: 'Search by Name or Mobile Number'.tr,
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              keyboardType: TextInputType.text,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filteredCustomers.length,
              itemBuilder: (context, index) {
                final customer = filteredCustomers[index];
                return CustomerCard(
                  customer: customer,
                  onEdit: () {
                    showCustomerDialog(context, customer);
                  },
                  onDelete: () {
                    showDialog(
                      context: context,
                      builder: (context) {
                        return CustomConfirmationDialog(
title: 'Delete Customer'.tr,
                          content:
'Are you sure you want to delete this customer?'.tr,          
confirmText: 'Delete'.tr,
cancelText: 'Cancel'.tr,
                          onConfirm: () async {
                            setState(() {
                              isLoading = true;
                            });
                            await customerNotifier
                                .deleteCustomer(customer['customer_id']);
                            setState(() {
                              isLoading = false;
                            });
                          },
                        );
                      },
                    );
                  },
                  onView: () {
                    _showCustomerDetails(context, customer);
                  },
                );
              },
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryDarkColor,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => showCustomerDialog(context, {}),
      ),
    );
  }
}

class SelectCustomerScreen extends StatefulWidget {
  final void Function(Map<String, dynamic> customer,
      List<Map<String, dynamic>> customerWithItems) onCustomerSelected;
  final bool isSaleMode; // ✅ add this flag

  const SelectCustomerScreen({
    super.key,
    required this.onCustomerSelected,
    this.isSaleMode = false,
  });

  @override
  _SelectCustomerScreenState createState() => _SelectCustomerScreenState();
}

class _SelectCustomerScreenState extends State<SelectCustomerScreen> {
  final ValueNotifier<bool> _isLoading = ValueNotifier(false);
  final ValueNotifier<String> _filterQuery = ValueNotifier("");
  late final CustomerNotifier _customerNotifier;

  @override
  void initState() {
    super.initState();
    _customerNotifier = Provider.of<CustomerNotifier>(context, listen: false);
    loadInit();
  }

  Future<void> loadInit() async {
    _isLoading.value = true;
    await _customerNotifier.loadCustomers();
    _isLoading.value = false;
  }

  @override
  void dispose() {
    _isLoading.dispose();
    _filterQuery.dispose();
    super.dispose();
  }

  Future<void> saveToCartWithItem(Map<String, dynamic> item) async {
    if (!mounted) return;
    final MyCartNotifier cartNotifier =
        Provider.of<MyCartNotifier>(context, listen: false);

    // Convert necessary fields safely
    final price = double.tryParse(item['item_price']?.toString() ?? '0') ?? 0.0;
    final taxAmount =
        double.tryParse(item['tax_amount']?.toString() ?? '0') ?? 0.0;
    final stock =
        double.tryParse(item['stock_quantity']?.toString() ?? '0') ?? 0.0;
    final mrp = double.tryParse(item['mrp']?.toString() ?? '0') ?? 0.0;
    final cost = double.tryParse(item['cost_price']?.toString() ?? '0') ?? 0.0;
    final sellingPrice =
        double.tryParse(item['selling_price']?.toString() ?? '0') ?? 0.0;

    // double sellingPrice = double.tryParse(item['selling_price']?.toString() ?? '0') ?? 0;
    // 🔍 Check if the item already exists in the cart
    final existingCartItem =
        await cartNotifier.getCartItemByItemId(item['item_id']);
    final stockUnit = item['stock_unit']?.toString().toLowerCase();

    if (stockUnit == "sqft") {
      // return true;
    }

    if (existingCartItem != null) {
      // 🔄 If exists, update the quantity and total price
      // final updatedQuantity = existingCartItem.quantity + 1;
      final updatedQuantity = existingCartItem.quantity + 0;
      final updatedItem = existingCartItem.copyWith(
        quantity: updatedQuantity,
        price: price,
        taxAmount: taxAmount,
        stock: stock,
        sellingPrice: sellingPrice,
      );

      await cartNotifier.updateCartItem(updatedItem);
      debugPrint(
          "🟡 Cart item updated: ${item['item_name']} → Qty: $updatedQuantity");
    } else {
      // 🆕 If not exists, add as new item
      final newCartItem = CartItemSql(
          id: null,
          inventoryId: item['inventory_id'],
          itemId: item['item_id'],
          name: item['item_name'],
          description: "",
          price: price,
          taxAmount: taxAmount,
          quantity: 1,
          stock: stock,
          itemImage: item['item_image'],
          branchId: item['branch_id'],
          isTrackStock: item['is_track_stock'],
          mrp: mrp,
          cost: cost,
          sellingPrice: sellingPrice,
          itemType: "regular",
          taxesList: item['taxes'] ?? [],
          isEditPrice: false,
          editablePrice: item['isEditablePriceWhenSale'],
          stockDataType: item['stock_unit_data_type'],
          stockUnitId: item['stockunit_id'],
          status: 'active',
          length: stockUnit == "sqft" ? 1 : null,
          width: stockUnit == "sqft" ? 1 : null);

      await cartNotifier.saveCartItem(newCartItem);
      debugPrint("🟢 Cart item added: ${item['item_name']}");
    }
  }

  Future<void> fetchInventoryAndAddToCart(
      List<Map<String, dynamic>> selectedItems) async {
    if (!mounted) return;
    try {
      // 1️⃣ Get HomeNotifier instance
      HomeNotifier homeNotifier = Provider.of<HomeNotifier>(
        navigatorKey.currentContext!,
        listen: false,
      );

      await homeNotifier.getAllInventoryList(null);

      selectedItems.forEach((data) async {
        // Check if the item exists in the inventory
        var item = homeNotifier.CurrentAllProductItems.firstWhere(
          (inventoryItem) => inventoryItem['item_id'] == data['item_id'],
          orElse: () => {},
        );
        // 2️⃣ Fetch all inventory (or you can skip if already fetched)
        if (item.isNotEmpty) await saveToCartWithItem(item);
      });
      // Optionally show confirmation
      // showToast("${filteredInventories.length} items added to cart!");
    } catch (e) {
      print("❌ Error fetching inventory and adding to cart: $e");
    }
  }

  // Future<void> fetchInventoryAndAddToCart(List<Map<String, dynamic>> selectedItems) async {
  //   try {
  //     // Collect item IDs
  //     final itemIds = selectedItems.map((e) => e['item_id']).join(',');
  //
  //     // Call your API to get inventory
  //     // final response = await ApiService.getInventoryByItemIds(itemIds);
  //     HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
  //     await  homeNotifier.getAllInventoryList(null);
  //    final inventories= homeNotifier.CurrentAllProductItems;
  //     if (response['success'] == true) {
  //       final List<dynamic> inventories = response['data'];
  //
  //       for (var inv in inventories) {
  //         await saveToCartWithItem(inv);
  //       }
  //
  //       // showToast("Items added to sale successfully!");
  //     } else {
  //       // showToast("Failed to fetch inventory.");
  //     }
  //   } catch (e) {
  //     print("Error fetching inventory: $e");
  //   }
  // }

  // Future<void> saveToCartWithItem(Map<String, dynamic> item) async {
  //   final MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
  //
  //   final cartItem = CartItemSql(
  //     id: null,
  //     inventoryId: item['inventory_id'],
  //     itemId: item['item_id'],
  //     name: item['item_name'],
  //     description: "",
  //     price: double.parse(item['item_price'].toString()),
  //     taxAmount: double.parse(item['tax_amount'].toString()),
  //     quantity: 1,
  //     stock: double.parse(item['stock_quantity'].toString()),
  //     itemImage: item['item_image'],
  //     branchId: item['branch_id'],
  //     isTrackStock: item['is_track_stock'],
  //     mrp: double.parse(item['mrp'].toString()),
  //     cost: double.parse(item['cost_price'].toString()),
  //     sellingPrice: double.parse(item['selling_price'].toString()),
  //     itemType: "regular",
  //     taxesList: item['taxes'] ?? [],
  //     isEditPrice: false,
  //     editablePrice: item['isEditablePriceWhenSale'],
  //     stockDataType: item['stock_unit_data_type'],
  //     stockUnitId: item['stockunit_id'],
  //     status: 'active',
  //   );
  //
  //   await cartNotifier.saveCartItem(cartItem);
  // }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isLoading,
      builder: (context, isLoading, child) {
        return PublicScaffold(
          isLoading: isLoading,
title: "Select Customer to Sale".tr,
          body: Column(
            children: [
              // Filter/Search bar
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  onChanged: (query) => _filterQuery.value = query,
                  decoration:  InputDecoration(
labelText: 'Search by Name or Mobile Number'.tr,
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: Consumer<CustomerNotifier>(
                  builder: (context, customerNotifier, _) {
                    return ValueListenableBuilder<String>(
                      valueListenable: _filterQuery,
                      builder: (context, filterQuery, _) {
                        final filteredCustomers =
                            customerNotifier.customers.where((customer) {
                          final query = filterQuery.trim().toLowerCase();
                          return customer['mobile_number']
                                  .toString()
                                  .toLowerCase()
                                  .contains(query) ||
                              customer['customer_name']
                                  .toString()
                                  .toLowerCase()
                                  .contains(query);
                        }).toList();

                        return ListView.builder(
                          itemCount: filteredCustomers.length,
                          itemBuilder: (context, index) {
                            final customer = filteredCustomers[index];
                            return CustomerCard(
                              customer: customer,
                              onEdit: () => showCustomerDialog(
                                  context, customer,
                                  select: true),
                              onDelete: () {
                                showDialog(
                                  context: context,
                                  builder: (context) =>
                                      CustomConfirmationDialog(
title: 'Delete Customer'.tr,
                                    content:
'Are you sure you want to delete this customer?'.tr,                      
confirmText: 'Delete'.tr,
cancelText: 'Cancel'.tr,
                                    onConfirm: () async {
                                      _isLoading.value = true;
                                      await customerNotifier.deleteCustomer(
                                          customer['customer_id']);
                                      _isLoading.value = false;
                                    },
                                  ),
                                );
                              },
                              onView: () =>
                                  _showCustomerDetails(context, customer),
                              isSelect: true,
                              isSelected: customer['customer_id'] ==
                                  customerNotifier
                                      .selectCustomerToSale['customer_id'],
                              onSelect: (selected) async {
                                _isLoading.value = true;
                                await customerNotifier.selectCustomer(
                                    selected == true
                                        ? customer['customer_id']
                                        : null);
                                final selectedCustomer =
                                    customerNotifier.selectCustomerToSale;
                                _isLoading.value = false;

                                if (widget.isSaleMode &&
                                    selectedCustomer['items'] != null &&
                                    selectedCustomer['items'].isNotEmpty) {
                                  if (!mounted) return;
                                  showDialog(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (context) {
                                      return SelectCustomerItemsDialog(
                                        customer: selectedCustomer,
                                        onConfirm: (selectedItems) async {
                                          if (selectedItems.isNotEmpty) {
                                            await fetchInventoryAndAddToCart(
                                                selectedItems);
                                          }
                                          widget.onCustomerSelected(
                                              selectedCustomer, selectedItems);
                                        },
                                        onCancel: () {
                                          widget.onCustomerSelected(
                                              selectedCustomer, []);
                                        },
                                      );
                                    },
                                  );
                                } else {
                                  widget
                                      .onCustomerSelected(selectedCustomer, []);
                                }
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.primaryDarkColor,
            child: const Icon(Icons.add, color: Colors.white),
            onPressed: () => showCustomerDialog(context, {}, select: true),
          ),
        );
      },
    );
  }
}

Future<void> showCustomerDialog(
    BuildContext context, Map<String, dynamic> customer,
    {bool select = false}) async {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) =>
          CustomerFormScreen(customer: customer, select: select),
    ),
  );
  return;
  final customerNotifier =
      Provider.of<CustomerNotifier>(context, listen: false);
  final priceMasterNotifier =
      Provider.of<PriceMasterNotifier>(context, listen: false);

  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(text: customer['customer_name']);
  final emailController =
      TextEditingController(text: customer['email_address']);
  final mobileController =
      TextEditingController(text: customer['mobile_number']);
  final addressController =
      TextEditingController(text: customer['customer_address']);
  final gstController =
      TextEditingController(text: customer['gst_number'] ?? '');
  final fssaiController =
      TextEditingController(text: customer['fssai_number'] ?? '');
  final latLngController = TextEditingController();

  String pricePack =
      customer['price_pack'] != null ? customer['price_pack'].toString() : "";
  String? branchId = customer['branch_id']?.toString();

  double? _lat;
  double? _lng;

  Future<void> getLatLngFromAddress() async {
    final address = addressController.text;
    if (address.isEmpty) return;
    try {
      List<Location> locations = await locationFromAddress(address);
      if (locations.isNotEmpty) {
        _lat = locations.first.latitude;
        _lng = locations.first.longitude;
        latLngController.text = '$_lat, $_lng';
      }
    } catch (_) {}
  }

  void displayFormattedAddress(Placemark placemark) {
    String street = placemark.street ?? '';
    String name = placemark.name ?? '';
    String locality = placemark.locality ?? '';
    String thoroughfare = placemark.thoroughfare ?? '';
    String administrativeArea = placemark.administrativeArea ?? '';
    String postalCode = placemark.postalCode ?? '';
    String country = placemark.country ?? '';

    String formattedAddress = '''
$name,
$street,
$thoroughfare,
$locality,
$administrativeArea - $postalCode,
$country
''';
    addressController.text = formattedAddress;
    print(formattedAddress);
  }

  Future<void> getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
      Position pos = await Geolocator.getCurrentPosition();
      _lat = pos.latitude;
      _lng = pos.longitude;
      latLngController.text = '$_lat, $_lng';

      List<Placemark> placemarks = await placemarkFromCoordinates(_lat!, _lng!);
      if (placemarks.isNotEmpty) {
        displayFormattedAddress(placemarks[0]);
        if (kDebugMode) {
          print('address: ${placemarks[0]}');
        }
        // addressController.text = placemarks.first.street ?? '';
      }
    } catch (_) {}
  }

  final content = Form(
    key: _formKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomTextField2(
          controller: nameController,
          labelText: "Customer Name",
          validator: (value) =>
              value?.isEmpty == true ? 'Name is required'.tr : null,
        ),
        CustomTextField2(
          controller: emailController,
          labelText: "Email Address",
          keyboardType: TextInputType.emailAddress,
        ),
        CustomTextField2(
          controller: mobileController,
          labelText: 'mobile_number_label'.tr,
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Mobile number is required'.tr;
            } else if (!RegExp(r'^\d{10}\$').hasMatch(value)) {
              return 'Enter a valid 10-digit mobile number'.tr;
            }
            return null;
          },
        ),
        CustomTextField2(
          controller: addressController,
          labelText: "Address",
          maxLine: 4,
        ),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: getLatLngFromAddress,
                icon: Icon(Icons.search),
                label: Text('find_lat_lng'.tr),
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: getCurrentLocation,
                icon: Icon(Icons.my_location),
                label: Text('use_current'.tr),
              ),
            ),
          ],
        ),
        SizedBox(height: 8),
        CustomTextField2(
          controller: latLngController,
          labelText: "Latitude, Longitude",
          readOnly: true,
        ),
        CustomTextField2(
          controller: gstController,
          labelText: "GST Number",
          hintText: "Optional",
          validator: (value) {
            if (value != null && value.isNotEmpty) {
              if (!RegExp(r'^[0-9A-Za-z]{15}\$').hasMatch(value)) {
                return 'Enter a valid 15-character GST number';
              }
            }
            return null;
          },
        ),
        CustomTextField2(
          controller: fssaiController,
          labelText: "FSSAI Number",
          hintText: "Optional",
          validator: (value) {
            if (value != null && value.isNotEmpty) {
              if (!RegExp(r'^\d{14}\$').hasMatch(value)) {
                return 'Enter a valid 14-digit FSSAI number';
              }
            }
            return null;
          },
        ),
        CustomDropdown(
          labelText: 'select_price_pack'.tr,
          value: pricePack,
          items: [
{"id": "", "name": 'DEFAULT PRICE'.tr},
            ...priceMasterNotifier.priceMasterList.map((role) {
              return {
                "id": role['price_master_id'].toString(),
                "name": role['price_master_name'].toString().toUpperCase()
              };
            }).toList(),
          ],
          onChanged: (value) {
            pricePack = value!;
          },
        ),
      ],
    ),
  );

  final actions = [
    TextButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text('cancel'.tr),
    ),
    SmallButton(
      onPressed: () async {
        if (_formKey.currentState?.validate() ?? false) {
          final customerData = {
            "customerId": customer['customer_id'],
            "customer_name": nameController.text,
            "email_address":
                emailController.text.isEmpty ? null : emailController.text,
            "mobile_number":
                mobileController.text.isEmpty ? null : mobileController.text,
            "customer_address":
                addressController.text.isEmpty ? null : addressController.text,
            "gst_number":
                gstController.text.isEmpty ? null : gstController.text,
            "fssai_number":
                fssaiController.text.isEmpty ? null : fssaiController.text,
            "price_pack": pricePack.isEmpty ? null : pricePack,
            "branch_id": branchId,
            "latitude": _lat,
            "longitude": _lng,
          };

          if (customer.isEmpty) {
            final result = await customerNotifier.addCustomer(customerData,
                select: select);
            if (result == true) {
              Navigator.of(context).pop();
            }
          } else {
            await customerNotifier.updateCustomer(
                customer['customer_id'], customerData);
            Navigator.of(context).pop();
          }
        }
      },
      text: "Save",
    ),
  ];

  showDialog(
    context: context,
    builder: (context) {
      return CustomDialog(
        title: customer.isEmpty ? "Add Customer" : "Edit Customer",
        content: content,
        actions: actions,
      );
    },
  );
}

void _showCustomerDetails(BuildContext context, Map<String, dynamic> customer) {
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.person, color: AppColors.primaryDarkColor),
            const SizedBox(width: 8),
Text("Customer Details".tr,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
_detailRow("Name".tr, customer['customer_name']),
_detailRow("Email".tr, customer['email_address']),
_detailRow("Mobile".tr, customer['mobile_number']),
_detailRow("Address".tr, customer['customer_address']),
_detailRow("GST Number".tr, customer['gst_number']),
_detailRow("FSSAI Number".tr, customer['fssai_number']),
_detailRow("Price Pack".tr, customer['price_master_name']),          ],
        ),
        actions: [
          ElevatedButton.icon(
            icon: const Icon(Icons.close, size: 16),
label: Text("Close".tr),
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
    padding: const EdgeInsets.symmetric(vertical: 4.0),
    child: Row(
      children: [
        Text("$label: ", style: TextStyle(fontWeight: FontWeight.bold)),
        Expanded(child: Text(value != null ? value : 'na'.tr)),
      ],
    ),
  );
}

class CustomerCard extends StatelessWidget {
  final Map<String, dynamic> customer;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onView;
  final bool isSelect; // Determines if the card has a radio button
  final ValueChanged<bool?>?
      onSelect; // Callback when the radio button is selected
  final bool? isSelected; // Selection state of the card

  CustomerCard({
    required this.customer,
    required this.onEdit,
    required this.onDelete,
    required this.onView,
    this.isSelect = false, // Default to false
    this.onSelect,
    this.isSelected = false, // Default selection state is false
  });
  Future<void> openGoogleMapDirection({
    required double destLat,
    required double destLng,
  }) async {
    final Uri googleMapUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$destLat,$destLng&travelmode=driving',
    );

    if (await canLaunchUrl(googleMapUrl)) {
      await launchUrl(googleMapUrl, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Could not open the map.');
    }
  }

  // Future<void> openGoogleMapDirection({
  //   required double originLat,
  //   required double originLng,
  //   required double destLat,
  //   required double destLng,
  // }) async
  // {
  //   final String googleMapsUrl = 'https://www.google.com/maps/dir/?api=1'
  //       // '&origin=$originLat,$originLng'
  //       '&destination=$destLat,$destLng'
  //       '&travelmode=driving'; // Optional: driving, walking, bicycling, transit
  //
  //   if (await canLaunchUrl(Uri.parse(googleMapsUrl))) {
  //     await launchUrl(Uri.parse(googleMapsUrl), mode: LaunchMode.externalApplication);
  //   } else {
  //     throw 'Could not open the map.';
  //   }
  // }
  @override
  Widget build(BuildContext context) {
    final latStr = customer['latitude']?.toString();
    final lngStr = customer['longitude']?.toString();
    return GestureDetector(
      onTap: () {
        if (isSelect && onSelect != null) {
          onSelect!(!isSelected!); // Toggle selection state
        }
      },
      child: Card(
        elevation: 4,
        margin: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        color: isSelected! && isSelect
            ? AppColors.primaryDarkColor // Highlight color when selected
            : Colors.white, // Default color
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              // Placeholder for customer image or icon
              // CircleAvatar(
              //   backgroundColor: Colors.blueGrey,
              //   child: Text(
              //     (customer['customer_name']?[0] ?? ''),
              //     style: const TextStyle(color: Colors.white),
              //   ),
              // ),
              const SizedBox(width: 8),

              // Customer details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (customer['customer_name'] ?? 'customer_name'.tr),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isSelected! && isSelect
                            ? Colors.white // Highlight color when selected
                            : AppColors.primaryDarkColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
(customer['customer_address'] ?? 'Address'.tr),
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected! && isSelect
                            ? Colors.white // Highlight color when selected
                            : Colors.grey,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
('Mobile No'.tr + ': ${customer['mobile_number'] ?? 'Mobile No'.tr}'),
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected! && isSelect
                            ? Colors.white // Highlight color when selected
                            : Colors.grey,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // If isSelect is true, show a radio button
              if (isSelect)
                Radio<bool>(
                  value: true, // Always true for a single selection
                  groupValue: isSelected, // Check if this customer is selected
                  onChanged:
                      onSelect, // Update the selected customer in the parent widget
                ),
              if (!isSelect)
                // Action Buttons (View, Edit, Delete)
                Column(
                  children: [
                    if (latStr != null &&
                        lngStr != null &&
                        latStr.isNotEmpty &&
                        lngStr.isNotEmpty)
                      IconButton(
                        icon:
                            const Icon(Icons.directions, color: Colors.orange),
                        onPressed: () async {
                          final latStr = customer['latitude']?.toString();
                          final lngStr = customer['longitude']?.toString();

                          if (latStr != null &&
                              lngStr != null &&
                              latStr.isNotEmpty &&
                              lngStr.isNotEmpty) {
                            final lat = double.parse(latStr);
                            final lng = double.parse(lngStr);

                            await openGoogleMapDirection(
                                destLat: lat, destLng: lng);
                            // final url = 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
                            // launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                          } else {}
                        },
                      ),
                    Row(
                      children: [
                        IconButton(
                          icon:
                              const Icon(Icons.visibility, color: Colors.blue),
                          onPressed: onView,
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.green),
                          onPressed: onEdit,
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: onDelete,
                        )
                      ],
                    )
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SelectedCustomerWidget extends StatefulWidget {
  final Function(String)? onRemoveCustomer;
  final bool showRemove;
  final bool showEdit;

  const SelectedCustomerWidget({
    Key? key,
    this.onRemoveCustomer,
    this.showRemove = true,
    this.showEdit = true,
  }) : super(key: key);

  @override
  _SelectedCustomerWidgetState createState() => _SelectedCustomerWidgetState();
}

class _SelectedCustomerWidgetState extends State<SelectedCustomerWidget> {
  @override
  void initState() {
    super.initState();
    loadInitState();
  }

  void loadInitState() {
    final customerNotifier =
        Provider.of<CustomerNotifier>(context, listen: false);
    customerNotifier
        .selectCustomer(customerNotifier.selectCustomerToSale['customer_id']);
  }

  void _removeCustomer() async {
    final customerNotifier =
        Provider.of<CustomerNotifier>(context, listen: false);
    await customerNotifier.selectCustomer(null);
    if (widget.onRemoveCustomer != null) {
      widget.onRemoveCustomer!('Y');
    }
  }

  void _changeCustomer() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectCustomerScreen(
          isSaleMode: true,
          onCustomerSelected: (selectedCustomer, selectedCustomerWithItems) {
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customerNotifier = Provider.of<CustomerNotifier>(context);

    if (customerNotifier.selectCustomerToSale.isEmpty) {
      return const SizedBox(); // No customer selected
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Customer Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customerNotifier.selectCustomerToSale['customer_name'] ??
                      'customer_name'.tr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  customerNotifier.selectCustomerToSale['mobile_number'] ??
                      'mobile_number'.tr,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
'Outstanding'.tr + ': ${customerNotifier.selectCustomerToSale['total_outstanding_balance']}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primaryDarkColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (customerNotifier.selectCustomerToSale['price_pack'] !=
                        null &&
                    customerNotifier
                            .selectCustomerToSale['price_master_status'] ==
                        'Y') ...[
                  const SizedBox(height: 4),
                  Text(
'Price Pack'.tr + ': ${customerNotifier.selectCustomerToSale['price_master_name']}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Action Buttons (Optional)
          Row(
            children: [
              // if (widget.showEdit)
              //   TextButton(
              //     onPressed: _changeCustomer,
              //     child: const Text(
              //       'Change'.tr,
              //       style: TextStyle(color: Colors.blue),
              //     ),
              //   ),
              if (widget.showRemove)
                TextButton(
                  onPressed: _removeCustomer,
                  child:  Text(
                   'Remove'.tr,
                    style: TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class SelectCustomerItemsDialog extends StatefulWidget {
  final Map<String, dynamic> customer;
  final Function(List<Map<String, dynamic>>) onConfirm;
  final VoidCallback onCancel;

  const SelectCustomerItemsDialog({
    required this.customer,
    required this.onConfirm,
    required this.onCancel,
    Key? key,
  }) : super(key: key);

  @override
  State<SelectCustomerItemsDialog> createState() =>
      _SelectCustomerItemsDialogState();
}

class _SelectCustomerItemsDialogState extends State<SelectCustomerItemsDialog> {
  late List<Map<String, dynamic>> items;
  late List<bool> selected;
  bool selectAll = true;

  @override
  void initState() {
    super.initState();
    filterExistingItems();
  }

  void filterExistingItems() {
    final homeNotifier = Provider.of<HomeNotifier>(
      navigatorKey.currentContext!,
      listen: false,
    );

    final List<dynamic> allProducts = homeNotifier.CurrentAllProductItems ?? [];
    final Set<int> availableItemIds = allProducts
        .map((e) => int.tryParse(e['item_id'].toString()) ?? 0)
        .toSet();

    final customerItems =
        List<Map<String, dynamic>>.from(widget.customer['items'] ?? []);

    items = customerItems
        .where((item) => availableItemIds
            .contains(int.tryParse(item['item_id'].toString()) ?? 0))
        .toList();

    selected = List<bool>.filled(items.length, true);
  }

  Future<void> _handleAddToSale() async {
    final selectedItems = [
      for (int i = 0; i < items.length; i++)
        if (selected[i]) items[i],
    ];

    if (selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text("Please select at least one item".tr)),
      );
      return;
    }

    widget.onConfirm(selectedItems);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 550),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Header
              Row(
                children: [
                  const Icon(Icons.shopping_bag_outlined, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
"Add Items for".tr + " ${widget.customer['customer_name'] ?? 'Customer'.tr}",
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: widget.onCancel,
                  ),
                ],
              ),
              const Divider(),

              // Select All toggle
              if (items.isNotEmpty)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
"Select All".tr + " (${items.length})",
                      style: theme.textTheme.labelLarge,
                    ),
                    Switch(
                      value: selectAll,
                      onChanged: (val) {
                        setState(() {
                          selectAll = val;
                          selected = List<bool>.filled(items.length, val);
                        });
                      },
                    ),
                  ],
                ),
              if (items.isNotEmpty) const Divider(),

              // Items list
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Text(
                          "No matching items found in your product list.",
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: Colors.redAccent),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 8),
                            leading: Checkbox(
                              value: selected[index],
                              onChanged: (val) {
                                setState(() {
                                  selected[index] = val ?? false;
                                  selectAll = selected.every((e) => e);
                                });
                              },
                            ),
                            title: Text(
                              item['item_name'] ?? 'Unnamed Item',
                              style: theme.textTheme.bodyLarge,
                            ),
                            subtitle: Text(
                              "SKU: ${item['sku'] ?? '-'}",
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey[600]),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 12),

              // Bottom Buttons
              if (items.isNotEmpty)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onCancel();
                        },
                        child:  Text('cancel'.tr),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.add_shopping_cart),
label: Text("Add to Sale".tr),
                        onPressed: _handleAddToSale,
                      ),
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
