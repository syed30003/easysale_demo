

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/CategoryScreen.dart';
import 'package:pos/screens/branchesScreen.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:pos/widgets/FilterWidget.dart';
import '../Providers/HomeProvider.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/apiConfig.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import 'package:provider/provider.dart';
import '../main.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/scannerWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:image_picker/image_picker.dart';

import 'package:pos/config/language_provider.dart';

import 'inventoryScreen.dart'; // For picking images


class PriceMasterNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> priceMasterList = [];
  List<Map<String, dynamic>> itemWithPrice = [];
  int? wholeSalePriceKey = null;


  Future<void> loadPriceMaster() async {
    try {
      final response = await _apiService.get(
        endpoint: '${ApiBath.get_price_master}',
      );
      HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);


      priceMasterList = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      wholeSalePriceKey = priceMasterList
          .firstWhere(
            (item) => item['price_type'] == 'wholesale',
        orElse: () => {},
      )['price_master_id'] as int?;
      print(wholeSalePriceKey);
      if (kDebugMode) {
        print(wholeSalePriceKey);
      }
      if (wholeSalePriceKey == null) {
        homeNotifier.EnabledWholeSale = false;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }


  Future<void> loadItemsWithPrice(int? price_master_id) async {
    try {
      final response = await _apiService.get(
        endpoint: '${ApiBath.get_price_master_with_items}',
        queryParameters: {"price_master_id": price_master_id},
      );
      itemWithPrice = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      notifyListeners();
    }
  }


  Future<void> SavePriceMaster(Map<String, dynamic> itemData, {BuildContext? context}) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.createPriceMaster,
        data: itemData,
        isFormData: false,
      );


      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Price master added successfully',
          type: ToastType.success,
        );
        await loadPriceMaster();
        InventoryNotifier notifier = Provider.of<InventoryNotifier>(navigatorKey.currentContext!, listen: false);
        HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }


  Future<void> deleteItem(int price_master_id) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();


      final response = await _apiService.post(
        endpoint: '${ApiBath.set_price_master_inactive}',
        data: {"price_master_id": price_master_id},
        isFormData: false,
      );
      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Item deleted successfully',
          type: ToastType.success,
        );
        await loadPriceMaster();
      } else {
        ToastificationService.showToast(
          description: '${response['message']}',
          type: ToastType.warning,
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    }
  }
}


class PriceMasterScreen extends StatefulWidget {
  final Map<String, dynamic> item;


  const PriceMasterScreen({
    Key? key,
    required this.item,
  }) : super(key: key);


  @override
  _PriceMasterScreenState createState() => _PriceMasterScreenState();
}


class _PriceMasterScreenState extends State<PriceMasterScreen> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  List<Map<String, dynamic>> item_data = [];
  List<Map<String, dynamic>> filteredItemData = [];
  bool isLoading = false;
  String selectedAvailableAllBranch = 'N';
  final TextEditingController searchController = TextEditingController();


  @override
  void initState() {
    super.initState();
    if (widget.item.isNotEmpty) {
      nameController.text = widget.item['price_master_name'] ?? '';
    }
    loadInit();
    // searchController.addListener(_filterItems);
  }


  @override
  void dispose() {
    nameController.dispose();
    // searchController.removeListener(_filterItems);
    searchController.dispose();
    priceControllers.forEach((_, controller) => controller.dispose());
    quantityControllers.forEach((_, controller) => controller.dispose());
    super.dispose();
  }


  void _filterItems() {
    String query = searchController.text.trim();


    setState(() {
      filteredItemData = item_data.where((item) {
        final isNumericQuery = RegExp(r'^\d+$').hasMatch(query);
        if (isNumericQuery) {
          final sku = (item['sku'] ?? '').toString().trim();
          if (kDebugMode) {
            print('Comparing SKU: "$sku" with Query: "$query"');
          }
          return sku == query;
        } else {
          final itemName = (item['item_name'] ?? '').toString().toLowerCase().trim();
          final categoryName = (item['category_name'] ?? '').toString().toLowerCase().trim();
          final queryLower = query.toLowerCase().trim();
          if (kDebugMode) {
            print('Non-numeric query: "$queryLower", Item Name: "$itemName", Category: "$categoryName"');
          }
          return itemName.contains(queryLower) || categoryName.contains(queryLower);
        }
      }).toList();
    });
  }


  Future<void> loadInit() async {
    final BranchNotifier notifier = Provider.of<BranchNotifier>(context, listen: false);
    final PriceMasterNotifier itemNotifier = Provider.of<PriceMasterNotifier>(context, listen: false);
    final CategoryNotifier categoryNotifier = Provider.of<CategoryNotifier>(context, listen: false);
    setState(() {
      isLoading = true;
    });
    await itemNotifier.loadItemsWithPrice(widget.item['price_master_id'] == null ? 0 : widget.item['price_master_id']);
    setState(() {
      item_data = itemNotifier.itemWithPrice.map((data) {
        return {
          "discount_percentage":data['discount_percentage'],
          "mrp":data['mrp'],
          "item_id": data['item_id'],
          "barcode": data['barcode'],
          "item_name": data['item_name'],
          "category_name": data['category_name'] ?? '',
          "sku": data['sku'] ?? '',
          "price": data['item_price'] == null ? data['selling_price'] : data['item_price'],
          "active_status": data['active_status'] ?? 'Y',
          "availability_status": data['availability_status'],
        };
      }).toList();





      for (var branch in item_data) {
        priceControllers[branch['item_id']] = TextEditingController(
          text: (branch['price'] ?? branch['branch_price']).toString(),
        );
        discountPercentageController[branch['item_id']] = TextEditingController(
          text: (branch['discount_percentage'] ?? 0.00).toString(),
        );
        quantityControllers[branch['item_id']] = TextEditingController(
          text: branch['stock_quantity'].toString(),
        );
      }
    });

    setState(() {
      filteredItemData = List.from(item_data);
    });


    setState(() {
      isLoading = false;
    });
  }


  Map<int, TextEditingController> priceControllers = {};
  Map<int, TextEditingController> discountPercentageController= {};
  Map<int, TextEditingController> quantityControllers = {};


  List<Map<String, dynamic>> getSelectedBranches() {
    return filteredItemData
        .map((branch) => {
      "item_id": branch['item_id'],
      "price": branch['price'],
      "active_status": 'Y',
    })
        .toList();
  }


  @override
  Widget build(BuildContext context) {
    final ImagePicker _picker = ImagePicker();
    final CategoryNotifier categoryNotifier = Provider.of<CategoryNotifier>(context);


    return PublicScaffold(
      action: SmallButton(
        onPressed: () async {
          setState(() {
            isLoading = true;
          });
          if (_formKey.currentState?.validate() ?? false) {
            setState(() {
              isLoading = true;
            });


            final newItem = {
              "price_master_name": nameController.text,
              "price_master_id": widget.item['price_master_id'],
              "items": getSelectedBranches(),
            };


            if (kDebugMode) {
              print(getSelectedBranches());
            }
            final itemNotifier = Provider.of<PriceMasterNotifier>(context, listen: false);
            if (widget.item.isEmpty) {
              await itemNotifier.SavePriceMaster(newItem);
            } else {
              newItem['price_master_id'] = widget.item['price_master_id'];
              await itemNotifier.SavePriceMaster(newItem);
            }


            setState(() {
              isLoading = false;
            });


            Navigator.of(context).pop();
          } else {
            ToastificationService.showToast(
              description: 'Please check the form. Some fields are missing.'.tr,
              type: ToastType.warning,
            );
          }
          setState(() {
            isLoading = false;
          });
        },
        text: '${widget.item.isEmpty ? "Add" : "Save"}',
      ),
      isLoading: isLoading,
      title: widget.item.isEmpty ? 'add_price_list'.tr : 'edit_price_list'.tr,
      body: Container(
        padding: const EdgeInsets.all(0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              CustomTextField2(
                enabled: widget.item['price_type'] != "wholesale",
                controller: nameController,
                labelText: 'price_master_name'.tr,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Price Master Name is required';
                  }

                  return null;
                },

              ),

              SearchWithQRField(
                items: item_data,
                onFiltered: (List<Map<String, dynamic>> newFilteredList)async{
                  // setState(() {
                  setState(() {
                    filteredItemData = newFilteredList;
                  });
                  // });
                },
              ),

              const SizedBox(height: 16),
              Expanded(
                child: FixedColumnDataTable(
                  headers: ['item_name'.tr,'mrp'.tr,  'Price'.tr, 'percentage'.tr,],
                  data: filteredItemData.map((e) {
                    double mrp = double.tryParse(e['mrp'].toString()) ?? 0;
                    return [
                      e['item_name'].toString(),
                      e['mrp'].toString(),
                      // Discount Percentage Field
                      // Price Field
                      Container(
                        child: TextField(
                          controller: priceControllers[e['item_id']],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: "",
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (value) {
                            setState(() {
                              double enteredPrice = double.tryParse(value) ?? 0;
                              e['price'] = enteredPrice;

                              if (mrp > 0) {
                                // Auto-calc percentage when price entered
                                double discount =
                                    ((mrp - enteredPrice) / mrp) * 100;
                                e['discount_percentage'] =
                                    double.parse(discount.toStringAsFixed(2));
                                discountPercentageController[e['item_id']]?.text =
                                    e['discount_percentage'].toString();
                              }
                            });
                          },
                        ),
                      ),
                      Container(
                        child: TextField(
                          controller: discountPercentageController[e['item_id']],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: "",
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (value) {
                            setState(() {
                              double enteredPercentage = double.tryParse(value) ?? 0;
                              e['discount_percentage'] = enteredPercentage;

                              if (mrp > 0) {
                                // Auto-calc price when percentage entered
                                double discountedPrice =
                                    mrp - ((enteredPercentage / 100) * mrp);
                                e['price'] = double.parse(discountedPrice.toStringAsFixed(2));
                                priceControllers[e['item_id']]?.text =
                                    e['price'].toString(); // update UI
                              }
                            });
                          },
                        ),
                      ),
                    ];
                  }).toList(),
                ),
              )

              // Expanded(child:   FixedColumnDataTable(headers: ['item_name'.tr, 'percentage'.tr, 'Price'.tr], data: filteredItemData.map((e) {
              //   return [
              //
              //
              //     e['item_name'].toString(),
              //     // e['item_name'].toString(),
              //     // e['item_name'].toString(),
              //     Container(
              //       // width: constraints.maxWidth * 0.2,
              //       child: TextField(
              //         controller: discountPercentageController[e['item_id']],
              //         keyboardType: TextInputType.number,
              //         decoration: InputDecoration(
              //           hintText: "",
              //           border: OutlineInputBorder(),
              //           isDense: true,
              //         ),
              //         onChanged: (value) {
              //           setState(() {
              //             e['discount_percentage'] = double.tryParse(value) ?? e['discount_percentage'];
              //           });
              //
              //
              //
              //         },
              //       ),
              //     ),
              //     Container(
              //       // width: constraints.maxWidth * 0.2,
              //       child: TextField(
              //         controller: priceControllers[e['item_id']],
              //         keyboardType: TextInputType.number,
              //         decoration: InputDecoration(
              //           hintText: "",
              //           border: OutlineInputBorder(),
              //           isDense: true,
              //         ),
              //         onChanged: (value) {
              //
              //           setState(() {
              //             e['price'] = double.tryParse(value) ?? e['price'];
              //           });
              //         },
              //       ),
              //     ),
              //
              //   ];
              // }).toList()),
              // ),

            ],
          ),
        ),
      ),
    );
  }
}




// LayoutBuilder(
//   builder: (context, constraints) {
//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       child: DataTable(
//         columns: [
//           DataColumn(label: Text('item_name'.tr)),
//           DataColumn(label: Text('Price'.tr)),
//         ],
//         rows: filteredItemData.map((branch) {
//           return DataRow(
//             cells: [
//               DataCell(Text('${branch['item_name']}')),
//               DataCell(
//                 Container(
//                   width: constraints.maxWidth * 0.2,
//                   child: TextField(
//                     controller: priceControllers[branch['item_id']],
//                     keyboardType: TextInputType.number,
//                     decoration: InputDecoration(
//                       hintText: "Enter price",
//                       border: OutlineInputBorder(),
//                       isDense: true,
//                     ),
//                     onChanged: (value) {
//                       setState(() {
//                         branch['price'] = double.tryParse(value) ?? branch['price'];
//                       });
//                     },
//                   ),
//                 ),
//               ),
//             ],
//           );
//         }).toList(),
//       ),
//     );
//   },
// ),



class PriceMasterIndexScreen extends StatefulWidget {
  // final int categoryId;
  // final String categoryName;


  const PriceMasterIndexScreen({
    Key? key,
    // required this.categoryId,
    // required this.categoryName,
  }) : super(key: key);


  @override
  _PriceMasterIndexScreenState createState() => _PriceMasterIndexScreenState();
}


class _PriceMasterIndexScreenState extends State<PriceMasterIndexScreen>  with WidgetsBindingObserver{
  bool isLoading = false;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadItems();
    _checkConnectivity();
  }


  Future<void> loadItems() async {
    setState(() {
      isLoading = true;
    });
    final itemNotifier = Provider.of<PriceMasterNotifier>(context, listen: false);
    await itemNotifier.loadPriceMaster();
    setState(() {
      isLoading = false;
    });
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
  Widget build(BuildContext context) {
    final itemNotifier = Provider.of<PriceMasterNotifier>(context);


    return PublicScaffold(
      isLoading: isLoading,
      title: 'price_master'.tr,
      body: ListView.builder(
        itemCount: itemNotifier.priceMasterList.length,
        itemBuilder: (context, index) {
          final item = itemNotifier.priceMasterList[index];
          return PriceMasterCard(
            item: item,
            onEdit: () {
              // Navigate to ItemFormScreen with the item for editing
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PriceMasterScreen(
                    item: item,
                    // categoryId: widget.categoryId,
                  ),
                ),
              );
            },


            onDelete: () async {
              showDialog(
                context: context,
                builder: (context) {
                  return CustomConfirmationDialog(
                    title: 'delete_price_master'.tr,
                    content:
                    'Are you sure you want to delete this price?',
                    confirmText: 'delete'.tr,
                    cancelText: 'Cancel'.tr,
                    onConfirm: () async {
                      setState(() {
                        isLoading=true;
                      }); if (kDebugMode) {
                        print('Employee deleted!');
                      }
                      await itemNotifier.deleteItem(item['price_master_id']);
                      print('Employee deleted!');
                      setState(() {
                        isLoading=false;
                      });
                    },
                  );
                },
              );
              // setState(() {
              //   isLoading = true;
              // });
              // await itemNotifier.deleteItem(item['price_master_id']);
              // // Call delete API (if you have it implemented)
              // setState(() {
              //   isLoading = false;
              // });
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.secondaryDarkColor,
        child: Icon(Icons.add, color: Colors.white),
        onPressed: () {
          // Navigate to ItemFormScreen to add a new item
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PriceMasterScreen(
                item: {},  // Passing empty map to signify new item
                // categoryId: widget.categoryId,
              ),
            ),
          );
        },
      ),
    );
  }
}


class PriceMasterCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;


  const PriceMasterCard({
    Key? key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
  }) : super(key: key);


  @override
  _PriceMasterCardState createState() => _PriceMasterCardState();
}


class _PriceMasterCardState extends State<PriceMasterCard> {
  bool _isExpanded = false; // Toggle for expansion

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [


                // Item Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Item Name
                      Text(
                        widget.item['price_master_name'] ?? 'price_master_name'.tr,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),


                // Action Buttons (Edit, Delete)
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.green),
                      onPressed: widget.onEdit,
                    ),
                    if (widget.item['price_type'] !="wholesale")
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: widget.onDelete,
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemDetailRow extends StatelessWidget {
  final String title;
  final String value;

  const _ItemDetailRow({
    Key? key,
    required this.title,
    required this.value,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6), // Adjust vertical spacing for compact look
      child: Row(
        children: [
          Text(
            '$title:',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.black87,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}











