import 'dart:async';
import 'dart:convert';
import 'package:pos/Services/cartManagerService.dart';
import 'package:pos/config/apiConfig.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/screens/homeScreen.dart';
import 'package:pos/screens/price_master.dart';
import '../Services/CommonService.dart';
import '../Services/apiService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:provider/provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/config/AssetsPath.dart';
import 'package:pos/screens/invoices_screen.dart';
import 'package:pos/screens/item_Screen.dart';
import 'package:pos/screens/paymentscreen.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:pos/screens/taxSettingScreen.dart';
import 'package:pos/widgets/buttonsWidget.dart';
import '../Providers/HomeProvider.dart';
import '../config/Approutes.dart';
import '../main.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'CategoryScreen.dart';
import 'customer_screen.dart';
import 'package:intl/intl.dart';
import 'package:pos/config/language_provider.dart';

class CartNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> mapCartToInvoiceItems(List<CartItemSql> carttlist) {
    return carttlist.map((cartItem) {
      return {
        "inventory_id": cartItem.inventoryId,
        "gross_amount": cartItem.price! * cartItem.quantity,
        "net_amount": (cartItem.price! + (cartItem.taxAmount != 0 && cartItem.quantity != 0 ? (cartItem.taxAmount! / cartItem.quantity) : 0)) * cartItem.quantity,
        "tax_amount": cartItem.taxAmount! / cartItem.quantity,
        "qty": cartItem.quantity,
        "purchased_price": cartItem.price,
        "cost": cartItem.cost,
        "selling_price": cartItem.sellingPrice,
        "mrp": cartItem.mrp,
        "item_name": cartItem.name,
        "price_taxes": cartItem.taxesList,
        "stock_unit_id": cartItem.stockUnitId,
        "length": cartItem.length,
        "width": cartItem.width
      };
    }).toList();
  }

  Future<Map<String, dynamic>> generateInvoice({
    required dynamic customerId,
    required Map<String, dynamic> paymentDetails,
    String? customerName,
    String? customerMobileNo,
    String? customerAddress,
    String? customerEmailAddress,
    String? discountType,
    double discountValue = 0.0,
    required double totalAmount,
    required double disount_amount,
    required double disount_percentage,
  }) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      final HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
      CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!, listen: false);
      PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!, listen: false);
      final MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(navigatorKey.currentContext!, listen: false);

      if (LoginData == null) {
        ToastificationService.showToast(
          description: 'user_session_expired'.tr,
          type: ToastType.warning,
        );
        return {};
      }

      discountType ??= 'none';

      double roundNetAmount(double amount) {
        return amount % 1 >= 0.5 ? amount.ceilToDouble() : amount.floorToDouble();
      }

      final totalBeforeDiscount = cartNotifier.calculatedBillDetails['total_amount'] ?? totalAmount;

      double calculatedDiscountPercentage = 0.0;
      double calculatedDiscountAmount = 0.0;
      double totalAfterDiscount = totalBeforeDiscount;

      if (discountType == 'percent' && discountValue > 0) {
        calculatedDiscountPercentage = discountValue;
        calculatedDiscountAmount = roundNetAmount((totalBeforeDiscount * discountValue) / 100);
        totalAfterDiscount -= calculatedDiscountAmount;
      } else if (discountType == 'amount' && discountValue > 0) {
        calculatedDiscountAmount = roundNetAmount(discountValue);
        calculatedDiscountPercentage = roundNetAmount((discountValue / totalBeforeDiscount) * 100);
        totalAfterDiscount -= calculatedDiscountAmount;
      }

      totalAfterDiscount = roundNetAmount(totalAfterDiscount);
      totalAfterDiscount = totalAfterDiscount < 0 ? 0 : totalAfterDiscount;

      int? getPriceListId() {
        if (customerNotifier.selectCustomerToSale['price_master_status'] == 'Y') {
          return customerNotifier.selectCustomerToSale['price_pack'];
        }
        if (homeNotifier.selectedPriceMaster != null) {
          return homeNotifier.selectedPriceMaster!['price_master_id'];
        }
        return homeNotifier.EnabledWholeSale ? priceMasterNotifier.wholeSalePriceKey : null;
      }

      final data = {
        "customerId": customerId,
        "branchId": LoginData.branchId,
        "invoiceItems": mapCartToInvoiceItems(cartNotifier.cartItems),
        "paymentDetails": paymentDetails,
        "customerName": customerName,
        "customerMobileNo": customerMobileNo,
        "customerAddress": customerAddress,
        "customerEmailAddress": customerEmailAddress,
        "discount_percentage": disount_percentage,
        "discount_amount": disount_amount,
        "total_before_discount": totalBeforeDiscount,
        "total_after_discount": totalAfterDiscount,
        if (getPriceListId() != null) 'priceListId': getPriceListId(),
      };

      if (kDebugMode) { print(data); }

      final response = await _apiService.post(
        endpoint: ApiBath.generateInvoice,
        data: data,
        isFormData: false,
        reason: 'invoice_create',
      );

      final List<ConnectivityResult> connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult.contains(ConnectivityResult.none)) {
        cartNotifier.clearCart();
        return {};
      }

      if (response['success'] == true) {
        final invoiceData = response['data'];
        cartNotifier.clearCart();
        ToastificationService.showToast(
          description: 'invoice_generated_success'.tr + ' ${invoiceData['invoice_number']}',
          type: ToastType.success,
        );
        return invoiceData;
      } else {
        ToastificationService.showToast(
          description: 'invoice_generated_failed'.tr + ': ${response['message']}',
          type: ToastType.warning,
        );
        if (kDebugMode) { print('Invoice Generation Failed: ${response['message']}'); }
        return {};
      }
    } catch (e, stackTrace) {
      ToastificationService.showToast(
        description: 'invoice_error'.tr,
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error generating invoice: $e');
        print('StackTrace: $stackTrace');
      }
      return {};
    }
  }
}

// ─────────────────────────────────────────
// HoldBillScreen
// ─────────────────────────────────────────
class HoldBillScreen extends StatefulWidget {
  const HoldBillScreen({super.key});
  @override
  _HoldBillScreenState createState() => _HoldBillScreenState();
}

class _HoldBillScreenState extends State<HoldBillScreen> {
  @override
  void initState() {
    super.initState();
    _loadHoldOrders();
  }

  Future<void> _loadHoldOrders() async {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
    await cartNotifier.loadHoldBills();
  }

  Future<void> _resumeBill(int holdOrderId) async {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
    await cartNotifier.loadCartItems();

    if (cartNotifier.cartItems.isNotEmpty) {
      bool? shouldProceed = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'cart_has_items'.tr,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              )
            ],
          ),
          content: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'cart_has_items_msg'.tr,
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('cancel'.tr, style: TextStyle(fontSize: 16, color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                await cartNotifier.clearCart();
                Navigator.pop(context, true);
                return;
              },
              style: TextButton.styleFrom(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.delete_forever, color: Colors.red),
                  SizedBox(width: 6),
                  Text('clear_cart'.tr, style: TextStyle(color: Colors.red, fontSize: 16)),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                String billName = "Bill-${DateFormat('yyyyMMddHHmmss').format(DateTime.now())}";
                await cartNotifier.holdBill(billName);
                await cartNotifier.resumeHoldBill(holdOrderId);
                Navigator.pop(context, true);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => MyCartScreen()),
                );
                return;
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDarkColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.save, color: Colors.white),
                  SizedBox(width: 6),
                  Text('hold_current_bill'.tr, style: TextStyle(color: Colors.white, fontSize: 16)),
                ],
              ),
            ),
          ],
        ),
      );
      if (shouldProceed != true) return;
      return;
    } else {
      await cartNotifier.resumeHoldBill(holdOrderId);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MyCartScreen()),
      );
    }
  }

  Future<void> _deleteBill(int holdOrderId) async {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
    bool confirmDelete = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('delete_hold_bill'.tr),
        content: Text('delete_hold_bill_msg'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('delete'.tr, style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmDelete == true) {
      await cartNotifier.deleteHoldBill(holdOrderId);
      _loadHoldOrders();
    }
  }

  @override
  Widget build(BuildContext context) {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context);

    return PublicScaffold(
      title: 'hold_bills'.tr,
      isOfflineScreen: true,
      body: Container(
        child: cartNotifier.holdBills.isEmpty
            ? NoDataFoundScreen(
                imagePath: null,
                title: 'no_hold_bills_title'.tr,
                message: 'no_hold_bills_msg'.tr,
              )
            : ListView.builder(
                itemCount: cartNotifier.holdBills.length,
                itemBuilder: (context, index) {
                  final order = cartNotifier.holdBills[index];
                  return Card(
                    elevation: 1.0,
                    shape: const RoundedRectangleBorder(),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.primaryDarkColor,
                        child: Icon(Icons.receipt_long, color: Colors.white),
                      ),
                      title: Text(
                        order['bill_name'],
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${'bill_created'.tr}: ${DateFormat('yyyy-MM-dd').format(DateTime.now().toLocal())}',
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                          Text(
                            '${'bill_time'.tr}: ${DateFormat('hh:mm:ss a').format(DateTime.now().toLocal())}',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            iconSize: 33.0,
                            icon: const Icon(Icons.play_arrow, color: AppColors.successColor),
                            onPressed: () => _resumeBill(order['id']),
                            tooltip: 'resume_bill'.tr,
                          ),
                          IconButton(
                            iconSize: 25.0,
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteBill(order['id']),
                            tooltip: 'delete_bill'.tr,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// MyCartScreen
// ─────────────────────────────────────────
class MyCartScreen extends StatefulWidget {
  const MyCartScreen({super.key});
  @override
  State<MyCartScreen> createState() => _MyCartScreenState();
}

class _MyCartScreenState extends State<MyCartScreen> {
  @override
  Widget build(BuildContext context) {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context);
    return PublicScaffold(
      isOfflineScreen: true,
      title: '${'total_items'.tr}: ${cartNotifier.cartItems.length}',
      body: CartScreen(),
    );
  }
}

// ─────────────────────────────────────────
// CartScreen
// ─────────────────────────────────────────
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  _CartScreenState createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  bool _isSqftItem(CartItemSql item) {
    try {
      if (item.length != null && item.width != null) return true;
      final HomeNotifier homeNotifier = Provider.of<HomeNotifier>(context, listen: false);
      var inventoryItem = homeNotifier.CurrentAllProductItems.firstWhere(
        (invItem) => invItem['item_id'] == item.itemId,
        orElse: () => {},
      );
      if (inventoryItem.isEmpty) return false;
      final stockUnitDataType = inventoryItem['stock_unit_data_type']?.toString();
      final stockUnit = inventoryItem['stock_unit']?.toString().toLowerCase();
      if (stockUnit == "sqft" && stockUnitDataType == "decimal") return true;
      return false;
    } catch (e) {
      if (kDebugMode) { print('Error in _isSqftItem: $e'); }
      return false;
    }
  }

  Widget _buildQuantityDisplay(CartItemSql item, int index, TextEditingController quantityController) {
    if (_isSqftItem(item)) {
      return GestureDetector(
        onTap: () => _showSqftModalForEdit(item, index),
        child: Container(
          width: 75,
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${item.quantity.toStringAsFixed(2)} ${'sqft'.tr}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDarkColor,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
              if (item.length != null && item.width != null)
                Text(
                  '(${item.length!.toStringAsFixed(1)}×${item.width!.toStringAsFixed(1)}ft)',
                  style: TextStyle(fontSize: 9, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      );
    } else if (item.stockDataType == "integer") {
      return SizedBox(
        width: 50,
        height: 38,
        child: TextField(
          controller: quantityController,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black),
          decoration: InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.primaryDarkColor, width: 2),
            ),
            isDense: true,
          ),
          onSubmitted: (val) async {
            num? amount = num.tryParse(val);
            if (amount != null) await _updateQuantity(index, amount);
          },
        ),
      );
    } else {
      return Container(
        width: 60,
        child: NumericInputField(
          controller: quantityController,
          label: "",
          onSubmit: (amount) async {
            bool res = await _updateQuantity(index, amount);
            if (res) quantityController.text = item.quantity.toString();
          },
        ),
      );
    }
  }

  void _showSqftModalForEdit(CartItemSql cartItem, int index) {
    showDialog(
      context: context,
      builder: (context) => SqftQuantityModal(
        onSave: (quantity, length, width) async {
          await _updateSqftQuantity(cartItem, index, quantity, length, width);
        },
        initialQuantity: cartItem.quantity,
        initialLength: cartItem.length,
        initialWidth: cartItem.width,
      ),
    );
  }

  Future<void> _updateSqftQuantity(CartItemSql cartItem, int index, num quantity, double? length, double? width) async {
    try {
      MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
      if (cartItem.isTrackStock == "Y" && quantity > (cartItem.stock ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${'insufficient_stock'.tr}: ${cartItem.stock} ${'sqft'.tr}'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      CartItemSql updatedItem = cartItem.copyWith(quantity: quantity, length: length, width: width);
      await cartNotifier.updateCartItem(updatedItem);
      await _loadData();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${'quantity_updated'.tr}: ${quantity.toStringAsFixed(2)} ${'sqft'.tr}'),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      if (kDebugMode) { print('Error updating sqft quantity: $e'); }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${'quantity_update_failed'.tr}: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() { isLoading = true; });
    try {
      MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
      await cartNotifier.updateLatestItems();
      if (!mounted) return;
      setState(() { cartNotifier.discountAmount = 0; });
      await cartNotifier.loadCartItems();
    } finally {
      if (!mounted) return;
      setState(() { isLoading = false; });
    }
  }

  Future<num> _getDisplayedStock(CartItemSql item) async {
    final offlineDb = ApiService().getDatabase;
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
          if (invoiceItem['inventory_id'] == item.inventoryId) {
            queuedQuantity += (invoiceItem['qty'] as num).toDouble();
          }
        }
      }
    }
    final currentStock = item.stock ?? 0.0;
    double finalStock = currentStock - queuedQuantity;
    return finalStock > 0 ? finalStock : 0.0;
  }

  Future<void> _holdBill() async {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
    bool confirm = await _showConfirmationDialog('hold_cart'.tr, 'hold_cart_msg'.tr);
    if (confirm) {
      String billName = "Bill-${DateFormat('yyyyMMddHHmmss').format(DateTime.now())}";
      await cartNotifier.holdBill(billName);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${'bill_held'.tr}: $billName')),
      );
      _loadData();
      Navigator.pop(context);
    }
  }

  Future<bool> _updateQuantity(int index, num newQuantity) async {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
    try {
      CartItemSql item = cartNotifier.cartItems[index];
      cartNotifier.cartItems[index] = item.copyWith(quantity: newQuantity);
      await cartNotifier.updateCartItem(cartNotifier.cartItems[index]);
      return true;
    } catch (e) {
      _loadData();
      return false;
    }
  }

  void _clearCart() async {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
    bool confirm = await _showConfirmationDialog('clear_cart'.tr, 'clear_cart_msg'.tr);
    if (confirm) {
      cartNotifier.clearCart();
      Navigator.pop(context);
    }
  }

  Future<bool> _showConfirmationDialog(String title, String message) async {
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('cancel'.tr)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('confirm'.tr)),
        ],
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context);
    CustomerNotifier customernotifier = Provider.of<CustomerNotifier>(context);
    PriceMasterNotifier priceMasternotifier = Provider.of<PriceMasterNotifier>(context);
    HomeNotifier homenotifier = Provider.of<HomeNotifier>(context);
    CategoryNotifier categoryNotifier = Provider.of<CategoryNotifier>(context);
    double screenWidth = MediaQuery.of(context).size.width;
    bool isTablet = screenWidth > 600;

    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryDarkColor),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(height: 5),
        SelectedCustomerWidget(
          onRemoveCustomer: (String value) async {
            if (value == 'Y') {
              MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
              await cartNotifier.clearCart();
            }
          },
        ),
        if (cartNotifier.cartItems.isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 3),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (customernotifier.selectCustomerToSale.isEmpty &&
                      priceMasternotifier.wholeSalePriceKey != null &&
                      (homenotifier.selectedPriceMaster == null || homenotifier.selectedPriceMaster!.isEmpty))
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: buildWholesaleToggle(homenotifier, customernotifier),
                    ),
                  CustomButtonWithIcon(
                    label: 'add_items'.tr,
                    icon: Icons.add_shopping_cart,
                    onPressed: () { Navigator.pop(context); },
                    backgroundColor: AppColors.successColor,
                  ),
                  SizedBox(width: 8),
                  Row(
                    children: [
                      CustomButtonWithIcon(
                        label: 'hold'.tr,
                        icon: Icons.save,
                        onPressed: _holdBill,
                        backgroundColor: AppColors.primaryDarkColor,
                      ),
                      SizedBox(width: 8),
                      CustomButtonWithIcon(
                        label: 'clear_cart'.tr,
                        icon: Icons.remove_shopping_cart,
                        onPressed: _clearCart,
                        backgroundColor: Colors.red,
                      ),
                      SizedBox(width: 8),
                      CustomButtonWithIcon(
                        label: 'add_customer'.tr,
                        icon: Icons.person_add,
                        onPressed: () async {
                          final newCustomer = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SelectCustomerScreen(
                                onCustomerSelected: (customer, selectedItems) {
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(builder: (context) => MyCartScreen()),
                                    (route) => route.settings.name == '${Approutes.home}',
                                  );
                                },
                                isSaleMode: true,
                              ),
                            ),
                          );
                        },
                        backgroundColor: Colors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        SizedBox(height: 5),
        Expanded(
          child: cartNotifier.cartItems.isNotEmpty
              ? ListView.builder(
                  itemCount: cartNotifier.cartItems.length,
                  itemBuilder: (context, index) {
                    CartItemSql item = cartNotifier.cartItems[index];
                    TextEditingController _quantityController = TextEditingController(
                      text: (item.quantity == item.quantity.toInt())
                          ? item.quantity.toInt().toString()
                          : item.quantity.toString(),
                    );
                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 3, vertical: 3),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 2,
                      color: Colors.white,
                      child: Padding(
                        padding: EdgeInsets.all(2),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CustomImageWidget(
                                  imageUrl: ApiConfig.ApiBaseURL + ApiConfig.ApiSubPath + (item.itemImage ?? ''),
                                  width: 50,
                                  height: 50,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name ?? 'unknown_item'.tr,
                                        style: TextStyle(
                                          fontSize: isTablet ? 24 : 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 5),
                                      FutureBuilder<num>(
                                        future: _getDisplayedStock(item),
                                        builder: (context, snapshot) {
                                          final displayedStock = snapshot.data?.toStringAsFixed(0) ?? '0';
                                          return Text(
                                            '${'stock'.tr}: $displayedStock',
                                            style: TextStyle(
                                              fontSize: isTablet ? 20 : 12,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.grey[700],
                                            ),
                                          );
                                        },
                                      ),
                                      SizedBox(height: 5),
                                      Text(
                                        '₹${(item.price ?? 0)} × ${Commonservice.formatQuantity(item.quantity)} = ₹${((item.price ?? 0) * (item.quantity)).toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: isTablet ? 22 : 15,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    if (!_isSqftItem(item))
                                      IconButton(
                                        icon: Icon(Icons.remove_circle, color: Colors.red),
                                        onPressed: () {
                                          if (_isSqftItem(item)) {
                                            _showSqftModalForEdit(item, index);
                                          } else if (item.quantity > 1) {
                                            _updateQuantity(index, item.quantity - 1);
                                          }
                                        },
                                      ),
                                    _buildQuantityDisplay(item, index, _quantityController),
                                    if (!_isSqftItem(item))
                                      IconButton(
                                        icon: Icon(Icons.add_circle, color: Colors.green),
                                        onPressed: () {
                                          if (_isSqftItem(item)) {
                                            _showSqftModalForEdit(item, index);
                                          } else {
                                            _updateQuantity(index, item.quantity + 1);
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (item.editablePrice == "Y")
                                  TextButton(
                                    onPressed: () { _showEditDialog(item); },
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit, color: Colors.blue),
                                        SizedBox(width: 4),
                                        Text('edit'.tr, style: TextStyle(color: Colors.blue)),
                                      ],
                                    ),
                                  ),
                                TextButton(
                                  onPressed: () { _showDeleteConfirmation(item); },
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete, color: Colors.red),
                                      SizedBox(width: 4),
                                      Text('delete'.tr, style: TextStyle(color: Colors.red)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )
              : NoDataFoundScreen(
                  imagePath: ImagesPath.no_cart_items,
                  title: 'cart_is_empty'.tr,
                  message: 'cart_empty_msg'.tr,
                ),
        ),
        if (cartNotifier.cartItems.isNotEmpty) CartSummary(),
      ],
    );
  }

  void _showDeleteConfirmation(CartItemSql item) {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('delete_item'.tr),
          content: Text('${'delete_item_confirm'.tr} \'${item.name}\'?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('cancel'.tr),
            ),
            ElevatedButton(
              onPressed: () {
                cartNotifier.deleteCartItem(item.id ?? 0);
                Navigator.pop(context);
              },
              child: Text('delete'.tr, style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            ),
          ],
        );
      },
    );
  }

  void _showEditDialog(CartItemSql item) async {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
    final TaxNotifier taxNotifier = Provider.of<TaxNotifier>(context, listen: false);
    final ItemNotifier itemNotifier = Provider.of<ItemNotifier>(context, listen: false);

    await taxNotifier.loadTaxMaster();
    await itemNotifier.loadStockUnitList();

    List<String> selectedTax = [];
    List<Map<String, dynamic>> tax_type_list = [
      {"id": "Without Tax", "name": 'tax_exclusive'.tr},
      {"id": "Includes Tax", "name": 'tax_inclusive'.tr},
    ];

    TextEditingController priceController = TextEditingController(
      text: item.itemType == "quick sale" && (item.quickSalePrice ?? 0) > 0
          ? item.quickSalePrice.toString()
          : item.taxType == 'tax_inclusive'.tr
              ? (item.price! + item.taxAmount!.toDouble() / item.quantity ?? 0).toStringAsFixed(2)
              : "${item.price?.toStringAsFixed(2)}",
    );
    TextEditingController itemNameController = TextEditingController(text: item.name.toString());
    String selectedStockUnit = (item.stockUnitId ?? "").toString();
    String selectedTaxType = item.taxType ?? '';
    String stockDataType = "integer";

    selectedTax = item.taxesList != null && item.taxesList.isNotEmpty
        ? item.taxesList.map<String>((tax) => tax['setting_id'].toString()).toList()
        : [];

    double totalTaxPercentage = item.taxesList.fold(0.0, (sum, tax) {
      double taxPercentage = double.tryParse(tax['percentage'].toString()) ?? 0.0;
      return sum + taxPercentage;
    });

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('edit_item'.tr),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item.itemType != "regular") ...[
                    const SizedBox(height: 10),
                    CustomTextField2(
                      labelText: 'item_name'.tr,
                      controller: itemNameController,
                    ),
                    CustomDropdown(
                      labelText: 'tax_type'.tr,
                      value: selectedTaxType,
                      items: [
                        {"id": "", "name": 'no_tax'.tr},
                        ...tax_type_list.map((category) {
                          return {"id": "${category['id']}", "name": "${category['name']}"};
                        }).toList()
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedTaxType = value!;
                          if (selectedTaxType.isEmpty) selectedTax.clear();
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    CustomDropdown(
                      labelText: 'select_unit'.tr,
                      value: selectedStockUnit,
                      items: [
                        {"id": "", "name": 'select_unit'.tr},
                        ...itemNotifier.stockUnitList.value.map((category) {
                          return {
                            "id": "${category['unit_id']}",
                            "name": "${category['stock_unit_name']} (${category['stock_unit']})"
                          };
                        }).toList()
                      ],
                      onChanged: (value) {
                        setDialogState(() { selectedStockUnit = value!; });
                      },
                    ),
                    if (selectedTaxType.isNotEmpty)
                      CustomMultiSelectDropdown(
                        labelText: 'tax'.tr,
                        items: [
                          ...(taxNotifier.taxMasterList).map((category) {
                            String taxName = category['tax_name'];
                            String settingId = category['setting_id'].toString();
                            List selectedTaxNames = selectedTax.map((selectedId) {
                              var selectedItem = taxNotifier.taxMasterList.firstWhere(
                                (item) => item['setting_id'].toString() == selectedId,
                                orElse: () => {},
                              );
                              return selectedItem['tax_name'];
                            }).where((name) => name != null).toList();
                            bool isDisabled = false;
                            if (selectedTaxNames.contains(taxName)) {
                              isDisabled = !selectedTax.contains(settingId);
                            }
                            return {
                              "id": settingId,
                              "name": "$taxName ${category['percentage']}%",
                              "disabled": isDisabled ? "true" : "false"
                            };
                          }).toList()
                        ],
                        selectedValues: selectedTax,
                        onChanged: (selectedIds) {
                          setDialogState(() { selectedTax = selectedIds; });
                          if (kDebugMode) { print("Selected IDs: $selectedIds"); }
                        },
                        searchableDropdown: false,
                      ),
                  ],
                  CustomTextField2(
                    labelText: 'price'.tr,
                    controller: priceController,
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('cancel'.tr),
                ),
                SmallButton(
                  onPressed: () async {
                    double? newPrice = double.tryParse(priceController.text);
                    List<Map<String, dynamic>> itemTaxArray = taxNotifier.taxMasterList
                        .where((item) => selectedTax.contains(item['setting_id'].toString()))
                        .map((item) => {
                              'setting_id': item['setting_id'] ?? '',
                              'tax_name': item['tax_name'] ?? '',
                              'percentage': item['percentage'] ?? ''
                            })
                        .toList();

                    if (newPrice == null) { _showError('valid_price_error'.tr); return; }
                    if (newPrice < 0) { _showError('negative_price_error'.tr); return; }
                    if (item.itemType == "regular") {
                      if (newPrice < (item.cost ?? 0)) {
                        _showError('${'price_below_cost_error'.tr} (₹${item.cost ?? 0}).');
                        return;
                      }
                      if ((item.mrp ?? 0) > 0 && newPrice > (item.mrp ?? 0)) {
                        _showError('${'price_above_mrp_error'.tr} (₹${item.mrp ?? 0}).');
                        return;
                      }
                    }
                    if (selectedStockUnit.isEmpty || selectedStockUnit == "Select Unit") {
                      _showError('stock_unit_required_error'.tr);
                      return;
                    }
                    if (item.itemType != "regular" && selectedTaxType.isNotEmpty && selectedTax.isEmpty) {
                      _showError('select_at_least_one_tax'.tr);
                      return;
                    }

                    if (item.itemType == "regular") {
                      double basePrice = newPrice;
                      if (item.taxType == "Includes Tax") {
                        double calculatedBasePrice = (newPrice * 100) / (100 + totalTaxPercentage);
                        basePrice = double.parse(calculatedBasePrice.toStringAsFixed(2));
                      }
                      await cartNotifier.updateCartItem(item.copyWith(isEditPrice: true, price: basePrice ?? item.price));
                    } else {
                      String quantity = (item.stockDataType == "integer")
                          ? item.quantity.round().toString()
                          : (item.quantity % 1 == 0)
                              ? item.quantity.toInt().toString()
                              : item.quantity.toString();
                      var selectedStockDataType = itemNotifier.stockUnitList.value.firstWhere(
                        (stock) => stock['unit_id'] == int.parse(selectedStockUnit),
                        orElse: () => {},
                      )['data_type'];
                      await cartNotifier.updateCartItem(
                        item.copyWith(
                          isEditPrice: true,
                          taxType: selectedTaxType,
                          price: newPrice ?? item.price,
                          quickSalePrice: newPrice ?? double.parse(item.price.toString()),
                          stockUnitId: int.parse(selectedStockUnit),
                          stockDataType: selectedStockDataType,
                          taxesList: itemTaxArray,
                          name: itemNameController.text,
                          quantity: num.parse(quantity),
                        ),
                      );
                    }
                    Navigator.pop(context);
                  },
                  text: 'save'.tr,
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Colors.white)),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

// ─────────────────────────────────────────
// CartSummary
// ─────────────────────────────────────────
class CartSummary extends StatefulWidget {
  const CartSummary({super.key});
  @override
  State<CartSummary> createState() => _CartSummaryState();
}

class _CartSummaryState extends State<CartSummary> {
  String? discountType;
  double discountValue = 0.0;
  double discountPercentage = 0.0;
  double roundedDifference = 0.0;
  late MyCartNotifier cartNotifier;
  TextEditingController discountValueController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    cartNotifier = Provider.of<MyCartNotifier>(context);
  }

  void _updateDiscount(String? type, double value) {
    setState(() {
      discountType = type;
      discountValue = value;
    });
    if (mounted) {
      Provider.of<MyCartNotifier>(context, listen: false).notifyListeners();
    }
  }

  double roundNetAmount(double amount) {
    return amount % 1 >= 0.5 ? amount.ceilToDouble() : amount.floorToDouble();
  }

  double getRoundOffDifference(double amount) {
    double rounded = roundNetAmount(amount);
    return double.parse((rounded - amount).toStringAsFixed(2));
  }

  double get totalAfterDiscount {
    final totalBeforeDiscount = cartNotifier.calculatedBillDetails['total_amount_before_round'] ?? 0;
    double result = totalBeforeDiscount;
    if (discountType == 'percent' && discountValue > 0) {
      result -= (totalBeforeDiscount * discountValue) / 100;
    } else if (discountType == 'amount' && discountValue > 0) {
      result -= discountValue;
    } else {
      cartNotifier.discountAmount = 0;
    }
    roundedDifference = getRoundOffDifference(result);
    result = roundNetAmount(result);
    cartNotifier.salespaymentAmount = result;
    return result < 0 ? 0 : result;
  }

  @override
  Widget build(BuildContext context) {
    return _buildMobileCartButton(context);
  }

  Widget _buildMobileCartButton(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => _showCartSummarySheet(context),
      label: Text('view_summary'.tr, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      icon: const Icon(Icons.receipt_long, color: Colors.white),
      backgroundColor: AppColors.primaryDarkColor,
    );
  }

  void _showCartSummarySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                controller: scrollController,
                child: Consumer<MyCartNotifier>(
                  builder: (context, cartNotifier, child) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ..._buildSummaryContent(cartNotifier),
                        _buildDiscountSection(cartNotifier),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('total'.tr, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              Text(
                                '₹${totalAfterDiscount.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primaryDarkColor),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildContinueBillingButton(context, cartNotifier, totalAfterDiscount),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> _buildSummaryContent(MyCartNotifier cartNotifier) {
    double calculateDiscountAmount() {
      final totalBeforeDiscount = cartNotifier.calculatedBillDetails['total_amount_before_round'] ?? 0;
      if (discountType == 'percent' && discountValue > 0) {
        cartNotifier.discountAmount = (totalBeforeDiscount * discountValue) / 100;
        return (totalBeforeDiscount * discountValue) / 100;
      } else if (discountType == 'amount' && discountValue > 0) {
        cartNotifier.discountAmount = discountValue;
        return discountValue;
      }
      cartNotifier.discountAmount = 0.00;
      return 0.0;
    }

    return [
      if (cartNotifier.taxesList.isNotEmpty) ...[
        Text('tax_breakdown'.tr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Column(
          children: cartNotifier.taxesList.map((tax) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(tax['tax_name'].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: Text(
                '₹${double.parse(tax['total_tax_amount'].toString()).toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            );
          }).toList(),
        ),
        const Divider(),
      ],
      _buildSummaryRow('subtotal'.tr, cartNotifier.calculatedBillDetails['sub_total']),
      _buildSummaryRow('tax'.tr, cartNotifier.calculatedBillDetails['tax_amount']),
      _buildSummaryRow('total'.tr, cartNotifier.calculatedBillDetails['sub_total'] + cartNotifier.calculatedBillDetails['tax_amount']),
      if (discountValue > 0)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('discount_applied'.tr, style: TextStyle(fontSize: 16)),
              Text(
                '₹-${calculateDiscountAmount().toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.red),
              ),
            ],
          ),
        ),
      _buildSummaryRow('rounding_difference'.tr, roundedDifference),
      const Divider(thickness: 1.5),
    ];
  }

  Widget _buildSummaryRow(String label, double value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text('₹${value.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildDiscountSection(MyCartNotifier cartNotifier) {
    double calculateDiscountAmount() {
      final totalBeforeDiscount = cartNotifier.calculatedBillDetails['total_amount_before_round'] ?? 0;
      if (discountType == 'percent' && discountValue > 0) {
        cartNotifier.discountAmount = (totalBeforeDiscount * discountValue) / 100;
        return (totalBeforeDiscount * discountValue) / 100;
      } else if (discountType == 'amount' && discountValue > 0) {
        cartNotifier.discountAmount = discountValue;
        return discountValue;
      }
      cartNotifier.discountAmount = 0.00;
      return 0.0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('discount'.tr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Radio<String>(
                        value: 'percent',
                        groupValue: discountType,
                        onChanged: (value) => _updateDiscount(value, discountValue),
                      ),
                      Text('percentage'.tr),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Radio<String>(
                        value: 'amount',
                        groupValue: discountType,
                        onChanged: (value) => _updateDiscount(value, discountValue),
                      ),
                      Text('amount'.tr),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 0),
              child: TextField(
                controller: discountValueController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: discountType == 'percent' ? 'enter_percent'.tr : 'enter_amount'.tr,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (text) {
                  final value = double.tryParse(text) ?? 0.0;
                  _updateDiscount(discountType, value);
                },
              ),
            ),
            if (discountValue > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('discount_applied'.tr, style: TextStyle(fontSize: 16)),
                    Text(
                      '-₹${calculateDiscountAmount().toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.red),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildContinueBillingButton(BuildContext context, MyCartNotifier cartNotifier, double totalAfterDiscount) {
    double getDiscountPercent() {
      final totalBeforeDiscount = cartNotifier.calculatedBillDetails['total_amount_before_round'] ?? 0;
      if (totalBeforeDiscount > 0 && cartNotifier.discountAmount > 0) {
        return (cartNotifier.discountAmount / totalBeforeDiscount) * 100;
      }
      return 0.0;
    }

    double calculateDiscountAmount() {
      final totalBeforeDiscount = cartNotifier.calculatedBillDetails['total_amount_before_round'] ?? 0;
      if (discountType == 'percent' && discountValue > 0) {
        cartNotifier.discountAmount = (totalBeforeDiscount * discountValue) / 100;
        return (totalBeforeDiscount * discountValue) / 100;
      } else if (discountType == 'amount' && discountValue > 0) {
        cartNotifier.discountAmount = discountValue;
        return discountValue;
      }
      cartNotifier.discountAmount = 0.00;
      return 0.0;
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () async {
          final hasMrpViolation = cartNotifier.cartItems.any((item) =>
              (item.mrp ?? 0) > 0 && (item.price ?? 0) > (item.mrp ?? 0));
          if (hasMrpViolation) {
            ToastificationService.showAlert(
              'mrp_violation_msg'.tr,
              'mrp_violation_title'.tr,
            );
            return null;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => InitialPaymentScreen(
                label: "",
                onPaymentComplete: (paymentMethod, cashAmount, upiAmount, creditAmount) async {
                  try {
                    final CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(context, listen: false);
                    final CartNotifier invoiceNotifier = Provider.of<CartNotifier>(context, listen: false);
                    final HomeNotifier homeNotifier = Provider.of<HomeNotifier>(context, listen: false);

                    final mybillAmount = totalAfterDiscount.toStringAsFixed(2);
                    final invoiceData = await invoiceNotifier.generateInvoice(
                      customerId: customerNotifier.selectCustomerToSale['customer_id'],
                      customerName: customerNotifier.selectCustomerToSale['customer_name'],
                      customerAddress: customerNotifier.selectCustomerToSale['customer_address'],
                      customerEmailAddress: customerNotifier.selectCustomerToSale['email_address'],
                      customerMobileNo: customerNotifier.selectCustomerToSale['mobile_number'],
                      paymentDetails: {
                        "mode": paymentMethod.toLowerCase(),
                        "upi": upiAmount,
                        "cash": cashAmount,
                        "credit": creditAmount,
                      },
                      discountType: discountType,
                      discountValue: discountValue,
                      disount_amount: calculateDiscountAmount(),
                      disount_percentage: getDiscountPercent(),
                      totalAmount: totalAfterDiscount,
                    );

                    if (invoiceData.isNotEmpty) {
                      setState(() {
                        homeNotifier.EnabledWholeSale = false;
                        final categorynotifier = Provider.of<CategoryNotifier>(context, listen: false);
                        if (categorynotifier.categories.length > 0) {
                          homeNotifier.selectedCategoryItems = categorynotifier.categories[0];
                        } else {
                          homeNotifier.selectedCategoryItems = {};
                        }
                      });
                      customerNotifier.selectCustomer(null);
                      final AudioPlayer _audioPlayer = AudioPlayer();
                      await _audioPlayer.play(AssetSource('success.mp3'));
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PaymentSuccessScreen(
                            invoice_id: "${invoiceData['invoiceId']}",
                            billNumber: "${invoiceData['invoice_number']}",
                            paymentMode: "$paymentMethod",
                            billAmount: "$mybillAmount",
                            totalAmountPaid: "${cashAmount + upiAmount}",
                            payableAmount: "$creditAmount",
                            cashAmount: "$cashAmount",
                            upiAmount: "$upiAmount",
                            creditAmount: "$creditAmount",
                            isOffline: false,
                          ),
                        ),
                      );
                    } else {
                      final List<ConnectivityResult> connectivityResult = await Connectivity().checkConnectivity();
                      if (connectivityResult.contains(ConnectivityResult.none)) {
                        setState(() {
                          homeNotifier.EnabledWholeSale = false;
                          final categorynotifier = Provider.of<CategoryNotifier>(context, listen: false);
                          if (categorynotifier.categories.length > 0) {
                            homeNotifier.selectedCategoryItems = categorynotifier.categories[0];
                          } else {
                            homeNotifier.selectedCategoryItems = {};
                          }
                        });
                        customerNotifier.selectCustomer(null);
                        final AudioPlayer _audioPlayer = AudioPlayer();
                        await _audioPlayer.play(AssetSource('success.mp3'));
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PaymentSuccessScreen(
                              billNumber: "${invoiceData['invoice_number']}",
                              paymentMode: "$paymentMethod",
                              billAmount: "$mybillAmount",
                              totalAmountPaid: "${cashAmount + upiAmount}",
                              payableAmount: "$creditAmount",
                              cashAmount: "$cashAmount",
                              upiAmount: "$upiAmount",
                              creditAmount: "$creditAmount",
                              isOffline: true,
                            ),
                          ),
                        );
                      }
                    }
                  } catch (e) {
                    ToastificationService.showToast(
                      description: '${'error_processing_payment'.tr}: ${e.toString()}',
                      type: ToastType.danger,
                    );
                  }
                },
                SelectCustomerButtonEnable: true,
                totalAfterDiscount: cartNotifier.salespaymentAmount,
              ),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryDarkColor,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(
          'continue_billing'.tr,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// InitialPaymentScreen
// ─────────────────────────────────────────
class InitialPaymentScreen extends StatefulWidget {
  final String label;
  final bool isCreditMode;
  final String buttonLabel;
  final bool SelectCustomerButtonEnable;
  final double totalAfterDiscount;
  final Function(String paymentMethod, double cash, double upi, double credit) onPaymentComplete;

  const InitialPaymentScreen({
    this.isCreditMode = true,
    required this.label,
    required this.onPaymentComplete,
    required this.SelectCustomerButtonEnable,
    required this.totalAfterDiscount,
    this.buttonLabel = "Complete Payment",
    super.key,
  });

  @override
  State<InitialPaymentScreen> createState() => _InitialPaymentScreenState();
}

class _InitialPaymentScreenState extends State<InitialPaymentScreen> {
  bool isLoading = false;
  double remainingAmount = 0.0;

  @override
  void initState() {
    super.initState();
    remainingAmount = widget.totalAfterDiscount;
  }

  @override
  void didUpdateWidget(InitialPaymentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.totalAfterDiscount != oldWidget.totalAfterDiscount) {
      remainingAmount = widget.totalAfterDiscount;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MyCartNotifier>(
      builder: (context, cartNotifier, child) {
        remainingAmount = widget.totalAfterDiscount;
        if (widget.totalAfterDiscount != cartNotifier.salespaymentAmount) {
          remainingAmount = cartNotifier.salespaymentAmount;
        }
        return PublicScaffold(
          title: '${'total_pay'.tr}: ₹${remainingAmount.toStringAsFixed(2)}',
          isOfflineScreen: true,
          isLoading: isLoading,
          body: CommonPaymentScreen(
            SelectCustomerButtonEnable: widget.SelectCustomerButtonEnable,
            label: widget.label,
            billAmount: remainingAmount,
            isCreditMode: widget.isCreditMode,
            buttonLabel: widget.buttonLabel,
            onPaymentComplete: (paymentMethod, cash, upi, credit) async {
              setState(() { isLoading = true; });
              try {
                await widget.onPaymentComplete(paymentMethod, cash, upi, credit);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${'payment_failed'.tr}: ${e.toString()}')),
                );
              } finally {
                setState(() { isLoading = false; });
              }
            },
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────
// QuickSaleScreen
// ─────────────────────────────────────────
class QuickSaleScreen extends StatefulWidget {
  const QuickSaleScreen({super.key});
  @override
  _QuickSaleScreenState createState() => _QuickSaleScreenState();
}

class _QuickSaleScreenState extends State<QuickSaleScreen> {
  String _expression = '';
  String? _latestPrice;
  String? _latestQuantity;
  String? _latestResult;
  List<Map<String, String>> _history = [];

  @override
  Widget build(BuildContext context) {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context);
    return PublicScaffold(
      isOfflineScreen: true,
      title: 'quick_sale'.tr,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            GoToCartButton(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => MyCartScreen()));
              },
            ),
            Expanded(flex: 2, child: _buildDisplay()),
            Expanded(flex: 5, child: _buildButtons()),
          ],
        ),
      ),
    );
  }

  Widget _buildDisplay() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      alignment: Alignment.bottomRight,
      child: FittedBox(
        alignment: Alignment.centerRight,
        fit: BoxFit.scaleDown,
        child: Text(
          _expression.isEmpty ? 'quick_sale_placeholder'.tr : _expression,
          style: TextStyle(
            fontSize: 32.0,
            color: _expression.isEmpty ? Colors.grey.shade400 : Colors.black87,
          ),
          maxLines: 2,
        ),
      ),
    );
  }

  Widget _buildButtons() {
    return Column(
      children: <Widget>[
        _buildButtonRow(['AC', '⌫', '×']),
        _buildButtonRow(['7', '8', '9']),
        _buildButtonRow(['4', '5', '6']),
        _buildButtonRow(['1', '2', '3']),
        _buildButtonRow(['0', '.', 'add_items'.tr]),
      ],
    );
  }

  Widget _buildButtonRow(List<String> buttons) {
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: buttons.map((buttonText) => _buildButton(buttonText)).toList(),
      ),
    );
  }

  Widget _buildButton(String buttonText) {
    final isAdd = buttonText == 'add_items'.tr || buttonText == 'Add';
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(6.0),
        child: ElevatedButton(
          onPressed: () => _onButtonPressed(buttonText),
          style: ElevatedButton.styleFrom(
            backgroundColor: isAdd
                ? (_isExpressionValid() ? Colors.green : Colors.green[200]!)
                : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
            padding: const EdgeInsets.all(16.0),
          ),
          child: FittedBox(
            child: Text(
              buttonText,
              style: TextStyle(
                fontSize: 24.0,
                fontWeight: FontWeight.bold,
                color: ['AC', '⌫', '×'].contains(buttonText)
                    ? AppColors.primaryDarkColor
                    : isAdd
                        ? Colors.white
                        : Colors.black87,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onButtonPressed(String buttonText) {
    final addLabel = 'add_items'.tr;
    setState(() {
      if (buttonText == 'AC') {
        _expression = '';
        _latestPrice = null;
        _latestQuantity = null;
        _latestResult = null;
      } else if (buttonText == '⌫') {
        _expression = _expression.isNotEmpty ? _expression.substring(0, _expression.length - 1) : '';
      } else if (buttonText == addLabel || buttonText == 'Add') {
        if (_isExpressionValid()) _calculateResult();
      } else if (buttonText == '×') {
        if (!_expression.contains('×')) _expression += '×';
      } else {
        if (buttonText == '0' && _expression.isEmpty) return;
        if (buttonText == '.') {
          if (_expression.contains('×')) {
            List<String> parts = _expression.split('×');
            if (parts.length == 2 && !parts[1].contains('.')) _expression += buttonText;
          } else if (!_expression.contains('.')) {
            _expression += buttonText;
          }
        } else {
          _expression += buttonText;
        }
      }
    });
  }

  bool _isExpressionValid() {
    List<String> parts = _expression.split('×');
    return parts.length == 2 && parts[0].trim().isNotEmpty && parts[1].trim().isNotEmpty;
  }

  void _calculateResult() async {
    try {
      MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
      if (_expression.contains('×')) {
        List<String> parts = _expression.split('×');
        String price = parts[0].trim();
        String quantity = parts[1].trim();
        double evalResult = double.parse(price) * double.parse(quantity);
        final String itemName = "Item${cartNotifier.cartItems.length + 1}";
        _latestPrice = price;
        _latestQuantity = quantity;
        _latestResult = evalResult.toString();
        _expression = '';
        final cartItem = CartItemSql(
          inventoryId: null,
          itemId: null,
          name: itemName,
          description: null,
          price: double.parse(price),
          taxAmount: 0.00,
          quantity: double.parse(_latestQuantity!),
          stock: 0,
          itemImage: "",
          branchId: 0,
          isTrackStock: "N",
          mrp: 0.00,
          cost: 0.00,
          sellingPrice: 0.00,
          itemType: "quick sale",
          taxesList: [],
          status: "active",
          editablePrice: "Y",
          quickSalePrice: double.parse(price),
        );
        await cartNotifier.saveCartItem(cartItem);
      }
    } catch (e, errorStack) {
      if (kDebugMode) { print(errorStack); print(e.toString()); }
      setState(() { _latestResult = 'Error'; });
    }
  }
}

// ─────────────────────────────────────────
// GoToCartButton
// ─────────────────────────────────────────
class GoToCartButton extends StatelessWidget {
  final VoidCallback onPressed;
  const GoToCartButton({Key? key, required this.onPressed}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    MyCartNotifier cartNotifier = Provider.of<MyCartNotifier>(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black12, offset: Offset(2, 2), blurRadius: 6),
            BoxShadow(color: Colors.white, offset: Offset(-2, -2), blurRadius: 6),
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(Icons.shopping_cart, color: AppColors.primaryDarkColor, size: 40),
                  if (cartNotifier.cartItems.length > 0)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: EdgeInsets.all(5),
                        decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                        child: Text(
                          cartNotifier.cartItems.length.toString(),
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Text('go_to_cart'.tr, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.black)),
              Spacer(),
              Text(
                '₹${cartNotifier.calculatedBillDetails['total_amount'].toStringAsFixed(2)}',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green[700]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// buildWholesaleToggle
// ─────────────────────────────────────────
Widget buildWholesaleToggle(HomeNotifier homenotifier, CustomerNotifier customernotifier) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        height: 32,
        width: 60,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: homenotifier.EnabledWholeSale ? AppColors.successColor.withOpacity(0.2) : Colors.grey[200],
        ),
        child: Switch(
          value: homenotifier.EnabledWholeSale,
          onChanged: (value) async {
            homenotifier.EnabledWholeSale = value;
            await customernotifier.selectCustomer(null);
            homenotifier.selectPriceMaster(null);
            await homenotifier.fetchSalesItems(homenotifier.selectedCategoryItems?['category_id']);
          },
          activeThumbColor: AppColors.successColor,
          activeTrackColor: AppColors.successColor.withOpacity(0.4),
          inactiveThumbColor: Colors.grey[600],
          inactiveTrackColor: Colors.grey[400],
        ),
      ),
      SizedBox(height: 4),
      Text(
        'wholesale'.tr,
        style: TextStyle(color: AppColors.primaryDarkColor, fontSize: 12, fontWeight: FontWeight.w500),
      ),
    ],
  );
}