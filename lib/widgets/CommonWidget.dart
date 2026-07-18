
import 'dart:async';
import 'dart:convert';
import 'package:pos/Providers/AuthProvider.dart';
import 'package:pos/Providers/HomeProvider.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/config/Approutes.dart';
import 'package:pos/config/AssetsPath.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:pos/config/apiConfig.dart';
import 'package:pos/screens/branchesScreen.dart';
import 'package:pos/screens/customer_screen.dart';
import '../DataStruncture/LoginData.dart';
import '../Services/WebSocketService.dart';
import '../Services/apiService.dart';
import '../Services/cartManagerService.dart';
import 'package:pos/config/language_provider.dart';

import '../Services/locationService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import '../main.dart';
import '../screens/cardScreen.dart';
import 'buttonsWidget.dart';
import 'headerWidget.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:geolocator/geolocator.dart'; // 👈 NEW IMPORT

import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:modal_progress_hud_nsn/modal_progress_hud_nsn.dart';
import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/Services/storageService.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/config/AssetsPath.dart';

class CommonFrontFormWidget extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final List<Widget> formFields;
  final String title;
  // final Function() onFormSubmit;
  final bool isAppBar;
  final bool isLoading;

  const CommonFrontFormWidget({
    super.key,
    required this.formKey,
    required this.formFields,
    required this.title,
    // required this.onFormSubmit,
    this.isAppBar = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return CommonScaffold(
      isAppBar: isAppBar,
      isLoading: isLoading,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.only(top: 25.0, bottom: 10, left: 16, right: 16),
          // padding: const EdgeInsets.only(top: 25.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Image.asset(
                  ImagesPath.applogo1, // Use const path
                  height: 250,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 20),
              ...formFields,
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// Assuming ApiService has been modified to expose _database
// If not, you'll need to make _database accessible or create a new service.
// For this example, we'll assume ApiService.initDb() and its _database is accessible.
class ProductCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final bool isGridViewEnabled;
  final bool isShowFilterProduct;

  const ProductCard({
    required this.item,
    required this.isGridViewEnabled,
    required this.isShowFilterProduct,
    super.key,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool isAddedToCart = false;
  CartItemSql? cartItemDetail;
  Timer? _cartStatusTimer;
  bool isOpenKeyboard = false;
  double _displayedStock = 0.0;
  bool _isMounted = false; // Add this line

  @override
  void initState() {
    super.initState();
    _isMounted = true; // Set to true when component mounts
    checkCartStatus();
    _updateDisplayedStock();
    _cartStatusTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_isMounted) {
        // Check if still mounted
        checkCartStatus();
        _updateDisplayedStock();
      }
    });
  }

  @override
  void dispose() {
    _isMounted = false; // Set to false when component disposes
    _cartStatusTimer?.cancel();
    super.dispose();
  }

// Simple sqft detection
  bool _isSqftItem() {
    try {
      // Check if the item has sqft-related properties
      final stockUnit = widget.item['stock_unit']?.toString().toLowerCase();
      final stockUnitDataType = widget.item['stock_unit_data_type']?.toString();
      if (stockUnit == "sqft" && stockUnitDataType == "decimal") {
        // Direct check for "sqft" in stock unit name
        // if (stockUnit == "sqft") {
        //   return true;
        // }
        //
        // // Or check if it's a decimal type (common for area measurements)
        // if (stockUnitDataType == "decimal") {
        return true;
      }
      // return false;
      // // Additional check: if item name contains "sqft" or related terms
      // final itemName = widget.item['item_name']?.toString().toLowerCase() ?? '';
      // if (itemName.contains('sqft') ||
      //     itemName.contains('square') ||
      //     itemName.contains('area') ||
      //     itemName.contains('dimension')) {
      //   return true;
      // }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Error in _isSqftItem: $e');
      }
      return false;
    }
  } // Remove the _isSqftUnit method entirely or replace it with this:

  bool _isSqftUnit(int stockUnitId) {
    // Simplified version - you can customize this based on your data
    // For now, return true for any stock unit ID (adjust as needed)
    return true;
  }

  // Add this helper method to safely check if widget is mounted
  Future<void> _safeCheckCartStatus() async {
    if (!_isMounted) return;
    await checkCartStatus();
  }

  void _showSqftModal() {
    if (!_isMounted) return;
    showDialog(
      context: context,
      builder: (context) => SqftQuantityModal(
        onSave: (quantity, length, width) async {
          await _saveSqftItemToCart(quantity, length, width);
        },
      ),
    );
  }

  void _showSqftModalForEdit(CartItemSql cartItem) {
    if (!_isMounted) return;

    if (kDebugMode) {
      print('Editing sqft item - Stored dimensions:');
      print('Length: ${cartItem.length}');
      print('Width: ${cartItem.width}');
      print('Quantity: ${cartItem.quantity}');
    }

    showDialog(
      context: context,
      builder: (context) => SqftQuantityModal(
        onSave: (quantity, length, width) async {
          await _updateSqftQuantity(cartItem, quantity, length, width);
        },
        initialQuantity: cartItem.quantity,
        initialLength: cartItem.length,
        initialWidth: cartItem.width,
      ),
    );
  }

  Future<void> _saveSqftItemToCart(
      num quantity, double? length, double? width) async {
    if (!_isMounted) return;

    try {
      MyCartNotifier cartNotifier =
          Provider.of<MyCartNotifier>(context, listen: false);

      // Stock validation for sqft items
      final double currentStock =
          double.parse(widget.item['stock_quantity'].toString());
      final bool trackStock = widget.item['is_track_stock'] == "Y";

      if (trackStock && quantity > currentStock) {
        if (_isMounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Insufficient stock! Available: $currentStock sqft'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Create cart item with calculated quantity and dimensions
      final cartItem = CartItemSql(
          inventoryId: widget.item['inventory_id'],
          itemId: widget.item['item_id'],
          name: widget.item['item_name'],
          description: "",
          price: double.parse(widget.item['item_price'].toString()),
          taxAmount: double.parse(widget.item['tax_amount'].toString()),
          quantity: quantity,
          stock: currentStock,
          itemImage: widget.item['item_image'],
          branchId: widget.item['branch_id'],
          isTrackStock: widget.item['is_track_stock'],
          mrp: double.parse(widget.item['mrp'].toString()),
          cost: double.parse(widget.item['cost_price'].toString()),
          sellingPrice: double.parse(widget.item['selling_price'].toString()),
          itemType: "regular",
          taxesList: widget.item['taxes'] ?? [],
          isEditPrice: false,
          editablePrice: widget.item['isEditablePriceWhenSale'],
          stockDataType: widget.item['stock_unit_data_type'],
          stockUnitId: widget.item['stockunit_id'],
          status: 'active',
          length: length,
          width: width,
          taxType: widget.item['tax_type']);

      // Check if item already exists in cart
      CartItemSql? existingItem =
          await cartNotifier.getCartItemByItemId(widget.item['item_id']);

      if (existingItem != null) {
        // Update quantity and dimensions if exists
        CartItemSql updatedItem = existingItem.copyWith(
          quantity: quantity,
          length: length,
          width: width,
        );
        await cartNotifier.updateCartItem(updatedItem);
      } else {
        // Add new item
        await cartNotifier.saveCartItem(cartItem);
      }

      // Update UI state
      if (_isMounted) {
        await _safeCheckCartStatus();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Item added to cart with quantity: ${quantity.toStringAsFixed(2)} sqft'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error adding sqft item to cart: $e');
      }
      if (_isMounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add item to cart: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _updateSqftQuantity(
      CartItemSql cartItem, num quantity, double? length, double? width) async {
    if (!_isMounted) return;

    try {
      MyCartNotifier cartNotifier =
          Provider.of<MyCartNotifier>(context, listen: false);

      CartItemSql updatedItem = cartItem.copyWith(
        quantity: quantity,
        length: length,
        width: width,
      );
      await cartNotifier.updateCartItem(updatedItem);

      if (_isMounted) {
        await _safeCheckCartStatus();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Quantity updated to: ${quantity.toStringAsFixed(2)} sqft'),
            duration: Duration(seconds: 1),
          ),
        );
      }
      if (kDebugMode) {
        print(
            '✅ Updated sqft item with new dimensions: ${length}ft × ${width}ft');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating sqft quantity: $e');
      }
      if (_isMounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update quantity: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildQuantityInput(TextEditingController controller) {
    // For sqft items, we don't show the numeric input field
    if (_isSqftItem()) {
      return SizedBox.shrink(); // Hide the input field for sqft items
    }

    // Handle existing stock unit data types for regular items
    if (widget.item['stock_unit_data_type'] == "integer") {
      return Container(
        width: 80,
        child: IntegerInputField(
          controller: controller,
          label: "",
          onSubmit: (amount) async {
            bool res = await _updateQuantity(amount);
            if (res && _isMounted) {
              controller.text = cartItemDetail!.quantity.toString();
            }
          },
        ),
      );
    } else {
      return Container(
        width: 80,
        child: NumericInputField(
          controller: controller,
          label: "",
          onSubmit: (amount) async {
            bool res = await _updateQuantity(amount);
            if (res && _isMounted) {
              controller.text = cartItemDetail!.quantity.toString();
            }
          },
        ),
      );
    }
  }
  // Widget _buildQuantityInput(TextEditingController controller) {
  //   // Handle sqft stock unit with decimal data type
  //   if (_isSqftItem()) {
  //     return _buildSqftQuantityDisplay();
  //   }
  //
  //   // Handle existing stock unit data types
  //   if (widget.item['stock_unit_data_type'] == "integer") {
  //     return IntegerInputField(
  //       controller: controller,
  //       label: "",
  //       onSubmit: (amount) async {
  //         bool res = await _updateQuantity(amount);
  //         if (res && _isMounted) {
  //           controller.text = cartItemDetail!.quantity.toString();
  //         }
  //       },
  //     );
  //   } else {
  //     return NumericInputField(
  //       controller: controller,
  //       label: "",
  //       onSubmit: (amount) async {
  //         bool res = await _updateQuantity(amount);
  //         if (res && _isMounted) {
  //           controller.text = cartItemDetail!.quantity.toString();
  //         }
  //       },
  //     );
  //   }
  // }

  Widget _buildSqftQuantityDisplay() {
    String quantityText = 'Tap to add dimensions';
    String dimensionsText = '';

    // Check if item is already in cart and has dimensions
    if (cartItemDetail != null) {
      quantityText = '${cartItemDetail!.quantity.toStringAsFixed(2)} sqft';

      // Fetch stored dimensions from cart item
      if (cartItemDetail!.length != null && cartItemDetail!.width != null) {
        dimensionsText =
            ' (${cartItemDetail!.length!.toStringAsFixed(1)}×${cartItemDetail!.width!.toStringAsFixed(1)}ft)';
      }
    }

    return GestureDetector(
      onTap: () {
        if (!_isMounted) return;

        if (cartItemDetail != null) {
          // Edit existing sqft item - fetch stored dimensions
          _showSqftModalForEdit(cartItemDetail!);
        } else {
          // Add new sqft item
          _showSqftModal();
        }
      },
      child: Container(
        padding:
            EdgeInsets.symmetric(horizontal: 8, vertical: 6), // Reduced padding
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              quantityText,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDarkColor,
                fontSize: 10, // Smaller font
              ),
              textAlign: TextAlign.center,
            ),
            if (dimensionsText.isNotEmpty)
              Text(
                dimensionsText,
                style: TextStyle(
                  fontSize: 8, // Smaller font
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateDisplayedStock() async {
    if (!_isMounted) return;

    final offlineDb = ApiService().getDatabase;

    // Check if the item is in the offline queue
    final List<Map<String, dynamic>> queuedItems = await offlineDb.query(
      'offline_queue',
      where: 'reason = ?',
      whereArgs: ['invoice_create'],
    );

    double queuedQuantity = 0.0;
    for (var request in queuedItems) {
      final data = jsonDecode(request['data'] as String);
      if (data != null && data['invoiceItems'] != null) {
        for (var invoiceItem in data['invoiceItems']) {
          // Check for inventory_id to match the product
          if (invoiceItem['inventory_id'] == widget.item['inventory_id']) {
            queuedQuantity += (invoiceItem['qty'] as num).toDouble();
          }
        }
      }
    }

    final currentStock = double.parse(widget.item['stock_quantity'].toString());
    double finalStock = currentStock - queuedQuantity;

    if (!_isMounted) return;
    setState(() {
      _displayedStock = finalStock > 0 ? finalStock : 0.0;
    });
  }

  Future<void> checkCartStatus() async {
    if (!_isMounted) return;

    MyCartNotifier cartNotifier =
        Provider.of<MyCartNotifier>(context, listen: false);
    final data = await cartNotifier.getCartItemByItemId(widget.item['item_id']);
    if (!_isMounted) return;
    setState(() {
      cartItemDetail = data;
      isAddedToCart = data != null;
    });
  }

  Future<void> saveToCart(double quantity) async {
    if (!_isMounted) return;

    MyCartNotifier cartNotifier =
        Provider.of<MyCartNotifier>(context, listen: false);
    await checkCartStatus();

    final SavingItem = CartItemSql(
      id: cartItemDetail?.id,
      inventoryId: widget.item['inventory_id'],
      itemId: widget.item['item_id'],
      name: widget.item['item_name'],
      description: "",
      price: double.parse(widget.item['item_price'].toString()),
      taxAmount: double.parse(widget.item['tax_amount'].toString()),
      quantity: quantity,
      stock: double.parse(widget.item['stock_quantity'].toString()),
      itemImage: widget.item['item_image'],
      branchId: widget.item['branch_id'],
      isTrackStock: widget.item['is_track_stock'],
      mrp: double.parse(widget.item['mrp'].toString()),
      cost: double.parse(widget.item['cost_price'].toString()),
      sellingPrice: double.parse(widget.item['selling_price'].toString()),
      itemType: "regular",
      taxesList: widget.item['taxes'] ?? [],
      isEditPrice: false,
      editablePrice: widget.item['isEditablePriceWhenSale'],
      stockDataType: widget.item['stock_unit_data_type'],
      stockUnitId: widget.item['stockunit_id'],
      status: 'active',
    );

    if (!isAddedToCart) {
      final saveRes = await cartNotifier.saveCartItem(SavingItem);
    } else {
      final saveRes = await cartNotifier.updateCartItem(SavingItem);
      if (_isMounted) {
        setState(() {
          isOpenKeyboard = false;
        });
      }
    }
    checkCartStatus();
  }

  Widget _buildActionButtons(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isTablet = screenWidth > 600;
    bool isOutOfStock =
        _displayedStock <= 0 && widget.item['is_track_stock'] == "Y";

    // Check if this is a sqft item
    bool isSqftItem = _isSqftItem();

    if (isOutOfStock) {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 3),
        child: Text('Remove'.tr,

          style: TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: isTablet == false ? 12 : 18,
          ),
        ),
      );
    }

    // For sqft items - custom UI without +/- buttons
    if (isSqftItem) {
      if (isAddedToCart &&
          cartItemDetail != null &&
          cartItemDetail!.quantity > 0) {
        // Sqft item in cart - show quantity with remove option
        String quantityText =
            '${cartItemDetail!.quantity.toStringAsFixed(2)} sqft';
        String dimensionsText = '';

        // Show dimensions if available
        if (cartItemDetail!.length != null && cartItemDetail!.width != null) {
          dimensionsText =
              ' (${cartItemDetail!.length!.toStringAsFixed(1)}×${cartItemDetail!.width!.toStringAsFixed(1)}ft)';
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Quantity display
            GestureDetector(
              onTap: () {
                if (!_isMounted) return;
                _showSqftModalForEdit(cartItemDetail!);
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryDarkColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primaryDarkColor),
                ),
                child: Column(
                  children: [
                    Text(
                      quantityText,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkColor,
                        fontSize: isTablet ? 16 : 14,
                      ),
                    ),
                    if (dimensionsText.isNotEmpty)
                      Text(
                        dimensionsText,
                        style: TextStyle(
                          fontSize: isTablet ? 12 : 10,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 8),
            // Remove button
            // Remove button
            GestureDetector(
              onTap: () async {
                if (!_isMounted) return;
                await _updateQuantity(0);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.remove,
                        color: Colors.red, size: isTablet ? 16 : 14),
                    const SizedBox(width: 4),
                    Text(
                      'Remove',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: isTablet ? 14 : 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      } else {
        // Sqft item not in cart - show add dimension button
        return GestureDetector(
          onTap: () {
            if (!_isMounted) return;
            _showSqftModal();
          },
          child: Container(
            height: isTablet == false ? 40 : 50,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryDarkColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, color: Colors.white, size: isTablet ? 18 : 16),
                const SizedBox(width: 6),
             Text('Add Dimension'.tr,

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTablet ? 16 : 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    // For regular items - keep existing +/- buttons behavior
    if (isAddedToCart) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Decrement Button
          Container(
            height: isTablet == false ? 40 : 50,
            width: 40,
            child: IconButton(
              icon: Icon(Icons.remove_circle,
                  color: Colors.red, size: isTablet == false ? null : 35),
              onPressed: () {
                if (!_isMounted) return;
                _updateQuantity(cartItemDetail!.quantity - 1);
              },
            ),
          ),

          // Quantity Input
          _buildQuantityInput(TextEditingController(
            text: (cartItemDetail?.quantity == cartItemDetail?.quantity.toInt())
                ? cartItemDetail?.quantity.toInt().toString()
                : cartItemDetail?.quantity.toString(),
          )),

          // Increment Button
          Container(
            height: isTablet == false ? 40 : 50,
            width: 40,
            child: IconButton(
              icon: Icon(Icons.add_circle,
                  color: Colors.green, size: isTablet == false ? null : 35),
              onPressed: () {
                if (!_isMounted) return;
                _updateQuantity(cartItemDetail!.quantity + 1);
              },
            ),
          ),
        ],
      );
    }

    // Add to Cart Button for regular items
    return GestureDetector(
      onTap: () async {
        if (!_isMounted) return;
        setState(() {
          isOpenKeyboard = false;
        });
        await saveToCart(1);
      },
      child: Container(
        height: isTablet == false ? 40 : 50,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.primaryDarkColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add,
                color: Colors.white, size: isTablet == false ? 16 : 20),
            const SizedBox(width: 4),
           Text('Add to Cart'.tr,

              style: TextStyle(
                  color: Colors.white, fontSize: isTablet == false ? 12 : 18),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _updateQuantity(num newQuantity) async {
    if (!_isMounted) return false;

    MyCartNotifier cartNotifier =
        Provider.of<MyCartNotifier>(context, listen: false);
    try {
      CartItemSql? item = cartItemDetail;

      if (newQuantity <= 0) {
        // Remove item from cart when quantity becomes 0
        if (item != null) {
          await cartNotifier.deleteCartItem(item.id!);
        }
      } else {
        // Update quantity
        cartItemDetail = item?.copyWith(quantity: newQuantity);
        await cartNotifier.updateCartItem(cartItemDetail!);
      }

      await checkCartStatus();
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error updating quantity: $e');
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isTablet = screenWidth > 600;

    final displayedStockText = _displayedStock == _displayedStock.toInt()
        ? _displayedStock.toInt().toString()
        : _displayedStock.toStringAsFixed(2);

    return widget.isGridViewEnabled == false
        ? Card(
            elevation: 4,
            margin: const EdgeInsets.all(4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            color: Colors.white,
            child: Container(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CustomImageWidget(
                      imageUrl: ApiConfig.ApiBaseURL +
                          ApiConfig.ApiSubPath +
                          '${widget.item['item_image'] ?? ' '}',
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item['item_name'],
                          style: TextStyle(
                            fontSize: isTablet ? 24 : 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rs ${widget.item['item_price']}',
                          style: TextStyle(
                            fontSize: isTablet ? 20 : 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDarkColor,
                          ),
                        ),
                        if (widget.isShowFilterProduct == true)
                          Text(
                            '${widget.item['category_name']}',
                            style: TextStyle(
                              fontSize: isTablet ? 20 : 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        child: Column(
                          children: [
                            Text(
                              '$displayedStockText in stock'.tr
,
                              style: TextStyle(
                                color: Colors.grey,
                                fontWeight: FontWeight.bold,
                                fontSize: isTablet ? 20 : 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildActionButtons(context),
                          ],
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),
          )
        : Card(
            elevation: 4,
            margin: const EdgeInsets.all(2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            color: Colors.white,
            child: Container(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CustomImageWidget(
                      imageUrl: ApiConfig.ApiBaseURL +
                          ApiConfig.ApiSubPath +
                          '${widget.item['item_image'] ?? ' '}',
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.item['item_name'],
                    style: TextStyle(
                      fontSize: isTablet ? 16 : 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rs ${widget.item['item_price']}',
                    style: TextStyle(
                      fontSize: isTablet ? 20 : 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
'$displayedStockText in stock'.tr,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: isTablet ? 18 : 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 50,
                    child: _buildActionButtons(context),
                  ),
                ],
              ),
            ),
          );
  }
}

class SqftQuantityModal extends StatefulWidget {
  final Function(num, double?, double?) onSave;
  final num initialQuantity;
  final double? initialLength;
  final double? initialWidth;

  const SqftQuantityModal({
    Key? key,
    required this.onSave,
    this.initialQuantity = 0,
    this.initialLength,
    this.initialWidth,
  }) : super(key: key);

  @override
  _SqftQuantityModalState createState() => _SqftQuantityModalState();
}

class _SqftQuantityModalState extends State<SqftQuantityModal> {
  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _widthController = TextEditingController();
  num _calculatedQuantity = 0;

  @override
  void initState() {
    super.initState();
    _initializeWithStoredData();
    _lengthController.addListener(_calculateQuantity);
    _widthController.addListener(_calculateQuantity);
  }

  void _initializeWithStoredData() {
    // Always use stored data if available, otherwise start fresh
    if (widget.initialLength != null && widget.initialLength! > 0) {
      _lengthController.text = widget.initialLength!.toStringAsFixed(2);
    }

    if (widget.initialWidth != null && widget.initialWidth! > 0) {
      _widthController.text = widget.initialWidth!.toStringAsFixed(2);
    }

    _calculateQuantity(); // Calculate initial quantity
  }

  void _calculateQuantity() {
    final length = num.tryParse(_lengthController.text) ?? 0;
    final width = num.tryParse(_widthController.text) ?? 0;

    setState(() {
      _calculatedQuantity = length * width;
    });
  }

  void _saveQuantity() {
    final length = double.tryParse(_lengthController.text);
    final width = double.tryParse(_widthController.text);

    if (_calculatedQuantity > 0 && length != null && width != null) {
      widget.onSave(_calculatedQuantity, length, width);
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter valid length and width'.tr),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _clearFields() {
    setState(() {
      _lengthController.clear();
      _widthController.clear();
      _calculatedQuantity = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Clear button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
               Text('Enter Dimensions (Feet)'.tr,

                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                if (_lengthController.text.isNotEmpty ||
                    _widthController.text.isNotEmpty)
                  TextButton(
                    onPressed: _clearFields,
                    child: Text('Clear'.tr,

                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 20),

            // Length and Width Inputs
            Row(
              children: [
                Expanded(
                  child: _buildDimensionField('Length'.tr, _lengthController),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _buildDimensionField('Width'.tr, _widthController),
                ),
              ],
            ),
            SizedBox(height: 20),

            // Quantity Display
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                Text('Quantity'.tr,

                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  Text(
                    '${_calculatedQuantity.toStringAsFixed(2)} sqft',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDarkColor,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                    ),
                    child: Text('Cancel'.tr),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saveQuantity,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryDarkColor,
                      foregroundColor: Colors.white,
                    ),
                    child: Text('Save'.tr),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDimensionField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        SizedBox(height: 4),
        Container(
          height: 40,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 8),
              border: OutlineInputBorder(),
              suffixText: 'ft',
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    super.dispose();
  }
}

class PublicScaffold extends StatefulWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final bool isBottomNavigationBar;
  final int initialBottomIndex;
  final int initialDrawerIndex;
  final String? title;
  final bool
      isDrawerBar; // Note: This parameter isn't used in the provided code
  final bool isLoading;
  final FloatingActionButton? floatingActionButton;
  final Widget? action;
  final bool isOfflineScreen;
  final bool isCartMenu;

  const PublicScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.isBottomNavigationBar = false,
    this.initialBottomIndex = 0,
    this.initialDrawerIndex = -1,
    this.title,
    this.isDrawerBar = false,
    this.isLoading = false,
    this.floatingActionButton,
    this.action,
    this.isOfflineScreen = false,
    this.isCartMenu = false,
  });

  @override
  State<PublicScaffold> createState() => _PublicScaffoldState();
}

class _PublicScaffoldState extends State<PublicScaffold> {
  int _currentBottomIndex = 0;
  int _currentDrawerIndex = -1;
  UserModel? _loggedInUserData;
  bool _isOffline = false;
  late final Connectivity _connectivity;
  late final StreamSubscription<List<ConnectivityResult>>
      _connectivitySubscription;
  late final WebSocketService _webSocket;
  bool _isDisplayExpiredScreen = false;
  LocationStatus _locationStatus = LocationStatus.granted;

  @override
  void initState() {
    super.initState();
    _currentBottomIndex = widget.initialBottomIndex;
    _currentDrawerIndex = widget.initialDrawerIndex;
    _connectivity = Connectivity();
    _checkConnectivity();
    _connectivitySubscription =
        _connectivity.onConnectivityChanged.listen(_onConnectivityChanged);
    _getLoggedInData();
    _loadInitState();
    _initWebSocket();
    _checkAndStartService();
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    // _webSocket.disconnect(autoReconnect: false); // Uncomment if you need to explicitly disconnect
    super.dispose();
  }

  // --- Initializers and Data Loaders ---

  Future<void> _getLoggedInData() async {
    _loggedInUserData = await SessionStorageService.getUserInfo();
    setState(() {});
  }

  void _loadInitState() async {
    _loggedInUserData = await SessionStorageService.getUserInfo();
    // Use `WidgetsBinding.instance.addPostFrameCallback` for provider calls in initState
    // to avoid issues if the context is not fully initialized, though `listen: false` often mitigates this.
    // For simplicity, we keep it as is, but be mindful of this pattern.
    final notifier = Provider.of<MyCartNotifier>(context, listen: false);
    final homeNotifier = Provider.of<HomeNotifier>(context, listen: false);
    notifier.loadCartItems();
    await homeNotifier.getUserBranchDetails();

    setState(() {}); // To update any UI dependent on _loggedInUserData
    await ApiService().syncOfflineRequests();
  }

  void _initWebSocket() async {
    final authNotifier = Provider.of<AuthNotifier>(context, listen: false);
    // await
    await authNotifier.getCurrentUser();
    // MyApp.of(context).recheckTrackingStatus();
    _loggedInUserData = await SessionStorageService.getUserInfo();
    if (_loggedInUserData == null) return;
    final token = _loggedInUserData!.token ?? '';
    var baseUrl = ApiConfig.ApiBaseURLWs;
    _webSocket = WebSocketService(
      baseUrl: baseUrl,
      token: token,
      onMessage: (msg) {
        debugPrint("💬 WebSocket Message: $msg");
      },
      onStatusChange: (status) {
        debugPrint("🌐 WebSocket status: $status");
      },
      onServerError: (data) {
        if (data['success'] == false && mounted) {
          setState(() {
            _isDisplayExpiredScreen = true;
          });
          // Note: The original code used Navigator.pushReplacement inside onServerError,
          // but setting a state flag and handling it in build is a cleaner way for Scaffolds.
        }
      },
    );

    _webSocket.connect();
  }

  // --- Connectivity Management ---

  Future<void> _checkConnectivity() async {
    final connectivityResult = await _connectivity.checkConnectivity();
    _onConnectivityChanged(connectivityResult);
  }

  void _onConnectivityChanged(List<ConnectivityResult> result) {
    final isCurrentlyOffline = result.contains(ConnectivityResult.none);
    if (_isOffline != isCurrentlyOffline) {
      setState(() {
        _isOffline = isCurrentlyOffline;
      });
    }
  }

  // --- Location Management ---

  Future<void> _checkAndStartService() async {
    _loggedInUserData = await SessionStorageService.getUserInfo();

    if (_loggedInUserData?.is_tracking_location == "Y") {
      LocationStatus status = await checkLocationStatus(context);

      if (status != LocationStatus.granted) {
        setState(() {
          _locationStatus = status;
        });
        debugPrint("? Location service/permission not granted: $status");
      } else {
        // Location is granted, proceed with service startup (uncomment your actual logic)
        // await service.configure(...)
        // await service.startService();
        setState(() {
          _locationStatus = LocationStatus.granted;
        });
        debugPrint("? Location granted, service started");
      }
    }
  }

  // --- UI Handlers ---

  void _handleBottomNavTap(int index) {
    if (index == _currentBottomIndex) return;

    final customerNotifier =
        Provider.of<CustomerNotifier>(context, listen: false);
    final homeNotifier = Provider.of<HomeNotifier>(context, listen: false);

    switch (index) {
      case 0:
        Navigator.pushNamed(context, Approutes.menus_screen);
        break;
      case 1:
        Navigator.pushNamed(context, Approutes.home);
        break;
      case 2:
        final needsCustomer = homeNotifier
                .selectedUserBranchDetails['is_customer_need_for_invoice'] ==
            'Y';

        if (needsCustomer && customerNotifier.selectCustomerToSale.isEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SelectCustomerScreen(
                onCustomerSelected: (selectedCustomer, Items) {
                  Navigator.pop(context); // Pop SelectCustomerScreen
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => MyCartScreen()),
                  );
                },
              ),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => MyCartScreen()),
          );
        }
        break;
    }
  }

  void _handleDrawerTap(int index) {
    if (index == _currentDrawerIndex) return;

    // Use a switch statement for clearer routing
    switch (index) {
      case 0:
        Navigator.pushNamed(context, Approutes.branchesScreen);
        break;
      case 1:
        Navigator.pushNamed(context, Approutes.employeeScreen);
        break;
      case 2:
        Navigator.pushNamed(context, Approutes.categoriesScreen);
        break;
      case 3:
        Navigator.pushNamed(context, Approutes.itemScreen);
        break;
      case 4:
        Navigator.pushNamed(context, Approutes.inventoryScreen);
        break;
      case 6:
        Navigator.pushNamed(context, Approutes.stock_adjustment);
        break;
      case 7:
        Navigator.pushNamed(context, Approutes.stock_transfer);
        break;
      case 5:
        SessionStorageService.clear();
        Navigator.pushNamedAndRemoveUntil(
          context,
          Approutes.sigIn,
          (Route<dynamic> route) => false,
        );
        break;
    }
    // Note: If you have a Drawer, you'd typically call `Navigator.pop(context)` here to close it.
  }

  // --- UI Builders ---

  Widget _buildLocationErrorScreen(LocationStatus status) {
    String title;
    String message;
    Function() action;
    String actionText;

    switch (status) {
      case LocationStatus.serviceDisabled:
        title = 'location_service_off'.tr;
        message = 'turn_on_location'.tr;
        actionText = 'open_location_settings'.tr;
        action = () async {
          await Geolocator.openLocationSettings();
          _checkAndStartService(); // Re-check status
        };
        break;

      case LocationStatus.permissionDenied:
        title = 'permission_denied'.tr;
        message = 'location_permission_denied'.tr;
        actionText = 'request_permission'.tr;
        action = _checkAndStartService; // Re-request and check status
        break;

      case LocationStatus.deniedForever:
        title = 'permission_permanently_denied'.tr;
        message = 'location_permanently_denied'.tr;
        actionText = 'open_app_settings'.tr;
        action = () async {
          await Geolocator.openAppSettings();
          _checkAndStartService(); // Re-check status
        };
        break;

      case LocationStatus.granted:
      default:
        return const SizedBox.shrink(); // Should not happen
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_off, size: 60, color: Colors.red),
            const SizedBox(height: 20),
            Text(title,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 30),
            TextButton(
              onPressed: action,
              child: Text(actionText,
                  style: const TextStyle(fontSize: 16, color: Colors.blue)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.signal_cellular_off, size: 50),
          const SizedBox(height: 20),
          const Text('You are offline', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 20),
          SmallButton(
            onPressed: _checkConnectivity,
            text: 'Retry',
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.red,
      child: const Row(
        children: [
          Icon(Icons.wifi_off, color: Colors.white),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'You are offline. Please check your internet connection.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Build Method ---

  @override
  Widget build(BuildContext context) {
    if (_isDisplayExpiredScreen) {
      return const SessionExpiredScreen(
          message: 'Session expired. Please login again.');
    }

    final cartNotifier = Provider.of<MyCartNotifier>(context);

    // Custom Progress Indicator for ModalProgressHUD
    final progressIndicator = Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryDarkColor),
        ),
      ),
    );

    // Determine the AppBar to use
    PreferredSizeWidget? resolvedAppBar = widget.appBar;
    if (widget.title != null && widget.title!.isNotEmpty) {
      resolvedAppBar =
          CustomAppBar2(title: widget.title!, action: widget.action);
    }

    // Determine the main content based on connectivity and location
    Widget mainContent;
    final isFullyOnline = !_isOffline || widget.isOfflineScreen;

    if (!isFullyOnline) {
      // Offline Screen
      mainContent = _buildOfflineScreen();
    } else if (_locationStatus != LocationStatus.granted) {
      // Location Error Screen (Online/OfflineScreen mode allows this check)
      mainContent = _buildLocationErrorScreen(_locationStatus);
    } else {
      // Main Body
      mainContent = widget.body;
    }

    return ModalProgressHUD(
      inAsyncCall: widget.isLoading,
      progressIndicator: progressIndicator,
      child: Scaffold(
        backgroundColor: Colors.white,
        // Removed `key: _scaffoldKey` as it was unused
        appBar: isFullyOnline ? resolvedAppBar : null,
        body: SafeArea(
          child: Column(
            children: [
              // Gray line below the app bar (only if app bar is present)
              if (isFullyOnline && resolvedAppBar != null)
                Container(height: 1, color: Colors.grey[300]),

              // Offline Status Bar (always visible if offline, unless isOfflineScreen is true)
              if (_isOffline && !widget.isOfflineScreen) _buildOfflineBar(),

              // Body content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(
                      10), // Applied padding consistently here
                  child: mainContent,
                ),
              ),

              // Spacer for FAB visibility
              if (widget.floatingActionButton != null)
                const SizedBox(height: 55),
            ],
          ),
        ),
        bottomNavigationBar: widget.isBottomNavigationBar
            ? _buildBottomNavigationBar(cartNotifier)
            : null,
        floatingActionButton:
            isFullyOnline ? widget.floatingActionButton : null,
      ),
    );
  }

  Widget _buildBottomNavigationBar(MyCartNotifier cartNotifier) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.primaryDarkColor,
      currentIndex: _currentBottomIndex,
      onTap: _handleBottomNavTap,
      selectedItemColor: AppColors.secondaryDarkColor,
      unselectedItemColor: Colors.white,
      selectedFontSize: 15,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
      items: [
        BottomNavigationBarItem(
          icon: Icon(Icons.menu),
          label: 'menu'.tr,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.shopping_bag),
          label: 'sale'.tr,
        ),
        if (widget.isCartMenu)
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_cart),
                if (cartNotifier.cartItems.isNotEmpty)
                  Positioned(
                    right: -6,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        '${cartNotifier.cartItems.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            label: 'cart'.tr,
          ),
      ],
    );
  }
}

class SessionExpiredScreen extends StatelessWidget {
  final String message;
  const SessionExpiredScreen({required this.message, Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.warning_amber_rounded, size: 80, color: Colors.red),
                SizedBox(height: 20),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () async {
                    // Clear session
                    await SessionStorageService.clear();
                    // Navigate to login
                    Navigator.pushNamedAndRemoveUntil(
                        context, Approutes.sigIn, (route) => false);
                  },
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                    backgroundColor: Colors.red,
                  ),
                  child: Text('Logout', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CustomCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap; // Optional for clickable cards

  const CustomCard({
    Key? key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class CustomImageWidget extends StatelessWidget {
  final String? imageUrl; // The network image URL (nullable).
  final String? assetPlaceholder; // Local asset image path.
  final double width; // Width of the image.
  final double height; // Height of the image.
  final BoxFit fit; // BoxFit for the image.

  const CustomImageWidget({
    Key? key,
    required this.imageUrl,
    this.assetPlaceholder,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      // If the image URL is null or empty, show the asset placeholder.
      return Image.asset(
        assetPlaceholder ?? 'images/no_images.png',
        width: width,
        height: height,
        fit: fit,
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl!,
      width: width,
      height: height,
      fit: fit,
      placeholder: (context, url) => Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      errorWidget: (context, url, error) => Image.asset(
        assetPlaceholder ?? 'images/no_images.png',
        width: width,
        height: height,
        fit: fit,
      ),
    );
  }
}

class CustomImagePicker extends StatefulWidget {
  final String? imageUrl;
  final Function(File?) onImageSelected;
  final IconData placeholderIcon;
  final double size;

  const CustomImagePicker({
    Key? key,
    this.imageUrl,
    required this.onImageSelected,
    this.placeholderIcon = Icons.camera_alt,
    this.size = 150,
  }) : super(key: key);

  @override
  State<CustomImagePicker> createState() => _CustomImagePickerState();
}

class _CustomImagePickerState extends State<CustomImagePicker> {
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
      widget.onImageSelected(_selectedImage);
    }
  }

  void _showPickerDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: Icon(
                  Icons.camera_alt,
                  color: AppColors.primaryDarkColor,
                ),
                title: Text('Take a photo'.tr),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library,
                    color: AppColors.primaryDarkColor),
                title: Text('Choose from gallery'.tr),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _showPickerDialog,
      child: Stack(
        children: [
          // Image Container
          Container(
            height: widget.size,
            width: widget.size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _selectedImage != null
                  ? Image.file(
                      _selectedImage!,
                      fit: BoxFit.cover,
                    )
                  : widget.imageUrl != null
                      ? FadeInImage.assetNetwork(
                          placeholder: 'assets/loading.gif',
                          image: widget.imageUrl!,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.grey.shade300,
                                Colors.grey.shade100,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Icon(
                            widget.placeholderIcon,
                            color: Colors.grey.shade500,
                            size: 50,
                          ),
                        ),
            ),
          ),
          // Gradient Overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [Colors.black.withOpacity(0.3), Colors.transparent],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
              ),
            ),
          ),
          // Edit Icon
          Positioned(
            bottom: 10,
            right: 10,
            child: GestureDetector(
              onTap: _showPickerDialog,
              child: Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.primaryDarkColor,
                      AppColors.primaryDarkColor
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.edit,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NumericInputField extends StatefulWidget {
  final TextEditingController? controller;

  final String label;
  final double? height;
  final Function(num)? onSubmit;
  bool isDefaultOpenKeyboard;

  NumericInputField(
      {Key? key,
      required this.controller,
      required this.label,
      this.height = null,
      this.onSubmit,
      this.isDefaultOpenKeyboard = false})
      : super(key: key);

  @override
  _NumericInputFieldState createState() => _NumericInputFieldState();
}

class _NumericInputFieldState extends State<NumericInputField> {
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();

    // Open the keyboard if `isDefaultOpenKeyboard` is true
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.isDefaultOpenKeyboard) {
        _openKeyboard();
      }
    });
  }

  void _openKeyboard() {
    _focusNode.requestFocus();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return NumericKeyboard(
          controller: widget.controller ?? null,
          focusNode: _focusNode,
          onSubmit: (value) {
            if (widget.onSubmit != null) {
              widget.onSubmit!(value);
            }
            Navigator.pop(context);
          },
        );
      },
    );
  }

  @override
  void didUpdateWidget(NumericInputField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isDefaultOpenKeyboard != oldWidget.isDefaultOpenKeyboard) {
      if (widget.isDefaultOpenKeyboard) {
        _openKeyboard();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    bool isTablet = screenWidth > 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty) ...[
          Text(widget.label,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          SizedBox(height: 5),
        ],
        GestureDetector(
            onTap: _openKeyboard,
            child: Container(
              height: widget.height,
              padding: EdgeInsets.all(10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey, width: 1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal, // Enable horizontal scrolling
                child: Text(
                  widget.controller!.text.isEmpty
                      ? "0"
                      : widget.controller!.text,
                  style: TextStyle(
                      fontSize: isTablet ? 16 : 14,
                      fontWeight: FontWeight.bold),
                ),
              ),
            )),
      ],
    );
  }
}

class NumericKeyboard extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode focusNode;
  final Function(num) onSubmit;

  const NumericKeyboard({
    Key? key,
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
  }) : super(key: key);

  @override
  _NumericKeyboardState createState() => _NumericKeyboardState();
}

class _NumericKeyboardState extends State<NumericKeyboard> {
  void initState() {
    super.initState();
    // Automatically request focus when the keyboard is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.focusNode.requestFocus();
    });
  }

  void _onKeyPressed(String value) {
    final text = widget.controller?.text ?? '';

    if (value == ".") {
      if (!text.contains(".")) {
        widget.controller?.text += value;
      }
      return;
    }

    if (text.contains(".")) {
      List<String> parts = text.split(".");
      if (parts.length > 1 && parts[1].length >= 3) {
        return; // Limit to 4 decimal places
      }
    }

    widget.controller?.text += value;
  }

  // void _onKeyPressed(String value) {
  //   final text = widget.controller.text;
  //
  //   if (value == ".") {
  //     if (!text.contains(".")) {
  //       widget.controller.text += value;
  //     }
  //     return;
  //   }
  //
  //   if (text.contains(".")) {
  //     List<String> parts = text.split(".");
  //     if (parts.length > 1 && parts[1].length >= 2) {
  //       return; // Limit to 2 decimal places
  //     }
  //   }
  //
  //   widget.controller.text += value;
  // }

  void _onBackspace() {
    final text = widget.controller?.text;
    if (text!.isNotEmpty) {
      widget.controller?.text = text.substring(0, text.length - 1);
    }
  }

  void _onClear() {
    setState(() {
      widget.controller?.clear();
    });
  }

  void _onSubmit() {
    String text = widget.controller?.text ?? '';
    if (kDebugMode) {
      print(text);
    }
    if (text.isNotEmpty) {
      num? finalValue = num.tryParse(text);
      if (kDebugMode) print(finalValue);
      if (finalValue != null) {
        widget.onSubmit(finalValue);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600; // You can adjust this breakpoint

    return Container(
      padding: EdgeInsets.all(15),
      color: Colors.white,
      // width:isTablet ? MediaQuery.of(context).size.width/1.5 : double.infinity,
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            keyboardType: TextInputType.none,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
            decoration: InputDecoration(border: OutlineInputBorder()),
          ),
          SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: isTablet ? 2.2 : 1.4,
              crossAxisSpacing: isTablet ? 6 : 10,
              mainAxisSpacing: isTablet ? 6 : 10,
            ),
            itemCount: 12,
            itemBuilder: (context, index) {
              String buttonText;
              if (index < 9) {
                buttonText = "${index + 1}";
              } else if (index == 9) {
                buttonText = "0";
              } else if (index == 10) {
                buttonText = ".";
              } else {
                buttonText = "⌫";
              }

              return GestureDetector(
                onTap: () {
                  if (buttonText == "⌫") {
                    _onBackspace();
                  } else {
                    _onKeyPressed(buttonText);
                  }
                },
                child: Card(
                  elevation: 5,
                  color: Colors.white,
                  child: Container(
                    alignment: Alignment.center,
                    child: Text(
                      buttonText,
                      style: TextStyle(
                        fontSize: isTablet ? 22 : 26,
                        color: AppColors.primaryDarkColor,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(
                    'back'.tr,
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                    backgroundColor: Colors.red,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _onClear,
                  child: Text('clear'.tr,
                      style: TextStyle(fontSize: 18, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                    backgroundColor: Colors.blue,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _onSubmit,
                  child: Text('save'.tr,
                      style: TextStyle(
                          fontSize: 18, color: AppColors.secondaryDarkColor)),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                    backgroundColor: AppColors.primaryDarkColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // @override
  // Widget build(BuildContext context) {
  //   return Container(
  //     padding: EdgeInsets.all(15),
  //     color: Colors.white,
  //     child: Column(
  //       mainAxisSize: MainAxisSize.min,
  //       children: [
  //         TextField(
  //           controller: widget.controller,
  //           focusNode: widget.focusNode,
  //           keyboardType: TextInputType.none,
  //           style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
  //           textAlign: TextAlign.center,
  //           decoration: InputDecoration(border: OutlineInputBorder()),
  //         ),
  //         SizedBox(height: 10),
  //         GridView.builder(
  //           shrinkWrap: true,
  //           physics: NeverScrollableScrollPhysics(),
  //           gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
  //             crossAxisCount: 3,
  //             childAspectRatio: 1.4,
  //             crossAxisSpacing: 10,
  //             mainAxisSpacing: 10,
  //           ),
  //           itemCount: 12,
  //           itemBuilder: (context, index) {
  //             String buttonText;
  //             if (index < 9) {
  //               buttonText = "${index + 1}";
  //             } else if (index == 9) {
  //               buttonText = "0";
  //             } else if (index == 10) {
  //               buttonText = ".";
  //             } else {
  //               buttonText = "⌫";
  //             }
  //
  //             return GestureDetector(
  //               onTap: () {
  //                 if (buttonText == "⌫") {
  //                   _onBackspace();
  //                 } else {
  //                   _onKeyPressed(buttonText);
  //                 }
  //               },
  //               child: Card(
  //                   elevation: 5,
  //                   // decoration: BoxDecoration(
  //                   color: Colors.white,
  //                   //   borderRadius: BorderRadius.circular(10),
  //                   // ),
  //                   // alignment: Alignment.center,
  //                   child: Container(
  //                     alignment: Alignment.center,
  //                     child: Text(
  //                       buttonText,
  //                       style: TextStyle(fontSize: 26, color: AppColors.primaryDarkColor, fontWeight: FontWeight.bold),
  //                       textAlign: TextAlign.center,
  //                     ),
  //                   )
  //
  //               ),
  //             );
  //           },
  //         ),
  //         SizedBox(height: 10),
  //         Row(
  //           children: [
  //             Expanded(
  //               child: ElevatedButton(
  //                 onPressed: _onClear,
  //                 child: Text('clear'.tr, style: TextStyle(fontSize: 18, color: Colors.white)),
  //                 style: ElevatedButton.styleFrom(
  //                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  //                   padding: EdgeInsets.symmetric(vertical: 12),
  //                   backgroundColor: Colors.red,
  //                 ),
  //               ),
  //             ),
  //             SizedBox(width: 10),
  //             Expanded(
  //               child: ElevatedButton(
  //                 onPressed: _onSubmit,
  //                 child: Text('save'.tr, style: TextStyle(fontSize: 18, color: AppColors.secondaryDarkColor)),
  //                 style: ElevatedButton.styleFrom(
  //                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  //                   padding: EdgeInsets.symmetric(vertical: 12),
  //                   backgroundColor: AppColors.primaryDarkColor,
  //                 ),
  //               ),
  //             ),
  //           ],
  //         ),
  //       ],
  //     ),
  //   );
  // }
}

class IntegerInputField extends StatefulWidget {
  // final TextEditingController controller;
  final TextEditingController? controller;

  final String label;
  final double? height;
  final Function(int)? onSubmit;
  bool isDefaultOpenKeyboard;

  IntegerInputField({
    Key? key,
    required this.controller,
    required this.label,
    this.height = null,
    this.onSubmit,
    this.isDefaultOpenKeyboard = false,
  }) : super(key: key);

  @override
  _IntegerInputFieldState createState() => _IntegerInputFieldState();
}

class _IntegerInputFieldState extends State<IntegerInputField> {
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
  }

  void _openKeyboard() {
    _focusNode.requestFocus();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return IntegerKeyboard(
          controller: widget.controller ?? null,
          focusNode: _focusNode,
          onSubmit: (value) {
            if (widget.onSubmit != null) {
              widget.onSubmit!(value);
            }
            Navigator.pop(context);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    bool isTablet = screenWidth > 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty) ...[
          Text(widget.label,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          SizedBox(height: 5),
        ],
        GestureDetector(
          onTap: _openKeyboard,
          child: Container(
            height: widget.height,
            padding: EdgeInsets.all(10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey, width: 1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SingleChildScrollView(
                scrollDirection: Axis.horizontal, // Enable horizontal scrolling
                child: Text(
                  widget.controller!.text.isEmpty
                      ? "0"
                      : widget.controller!.text,
                  style: TextStyle(
                      fontSize: isTablet ? 16 : 14,
                      fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )),
          ),
        ),
      ],
    );
  }
}

class IntegerKeyboard extends StatefulWidget {
  final TextEditingController? controller;

  final FocusNode focusNode;
  final Function(int) onSubmit;

  const IntegerKeyboard({
    Key? key,
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
  }) : super(key: key);

  @override
  _IntegerKeyboardState createState() => _IntegerKeyboardState();
}

class _IntegerKeyboardState extends State<IntegerKeyboard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.focusNode.requestFocus();
    });
  }

  void _onKeyPressed(String value) {
    final text = widget.controller?.text;

    // Prevent leading zeros (unless it's the only digit)
    if (text == "0") {
      widget.controller?.text = value;
      return;
    }

    widget.controller?.text += value;
  }

  void _onBackspace() {
    final text = widget.controller?.text;
    if (text!.isNotEmpty) {
      widget.controller?.text = text.substring(0, text.length - 1);
    }
  }

  void _onClear() {
    setState(() {
      widget.controller?.clear();
    });
  }

  void _onSubmit() {
    String text = widget.controller?.text ?? '';
    if (text.isNotEmpty) {
      int? finalValue = int.tryParse(text);
      if (finalValue != null) {
        widget.onSubmit(finalValue);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600; // Adjust this threshold if needed
    return Container(
      padding: EdgeInsets.all(isTablet ? 10 : 15),
      // width:isTablet ? MediaQuery.of(context).size.width/1.5 : double.infinity,
      width: double.infinity,
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            keyboardType: TextInputType.none,
            style: TextStyle(
              fontSize: isTablet ? 20 : 24,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(border: OutlineInputBorder()),
          ),
          SizedBox(height: isTablet ? 6 : 10),
          GridView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: isTablet ? 2.2 : 1.4,
              crossAxisSpacing: isTablet ? 6 : 10,
              mainAxisSpacing: isTablet ? 6 : 10,
            ),
            itemCount: 11,
            itemBuilder: (context, index) {
              String buttonText;
              if (index < 9) {
                buttonText = "${index + 1}";
              } else if (index == 9) {
                buttonText = "0";
              } else {
                buttonText = "⌫";
              }

              return GestureDetector(
                onTap: () {
                  if (buttonText == "⌫") {
                    _onBackspace();
                  } else {
                    _onKeyPressed(buttonText);
                  }
                },
                child: Card(
                  elevation: 3,
                  color: Colors.white,
                  child: Container(
                    alignment: Alignment.center,
                    child: Text(
                      buttonText,
                      style: TextStyle(
                        fontSize: isTablet ? 20 : 26,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: isTablet ? 6 : 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(
                    'back'.tr,
                    style: TextStyle(
                        fontSize: isTablet ? 16 : 18, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                    backgroundColor: Colors.red,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _onClear,
                  child: Text(
                    'clear'.tr,
                    style: TextStyle(
                      fontSize: isTablet ? 16 : 18,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                    backgroundColor: Colors.blue,
                  ),
                ),
              ),
              SizedBox(width: isTablet ? 6 : 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _onSubmit,
                  child: Text(
                    'save'.tr,
                    style: TextStyle(
                      fontSize: isTablet ? 16 : 18,
                      color: AppColors.secondaryDarkColor,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                    backgroundColor: AppColors.primaryDarkColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

