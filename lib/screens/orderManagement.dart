
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pos/screens/menuScreen.dart';
import 'package:pos/screens/price_master.dart';
import 'package:provider/provider.dart';
import '../Services/apiService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import '../config/AppColors.dart';
import '../config/Approutes.dart';
import '../config/apiConfig.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import 'package:pos/config/language_provider.dart';

import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import '../DataStruncture/LoginData.dart';
import 'credit_management_screen.dart';
import 'customer_screen.dart';
import 'invoice_view_screen.dart';
import 'invoices_screen.dart';
class OrderManagementNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<dynamic> customers = [];
  List<dynamic> items = [];
  List<dynamic> categories = [];
  List<Map<String, dynamic>> cartItems = [];
  List<dynamic> orders = [];
  bool isLoading = false;
  String? errorMessage;
  dynamic selectedCategoryId;
  dynamic selectedPriceMasterId;
  String? selectedCustomerId;
  Map<String, dynamic> selectedCustomerDetail= {};
  String paymentMethod = 'cash';
  double cashAmount = 0.0;
  double upiAmount = 0.0;
  double creditAmount = 0.0;


  void updatePaymentAmounts(double cash, double upi, double credit) {
    cashAmount = cash;
    upiAmount = upi;
    creditAmount = credit;
    notifyListeners();
  }


  void setPaymentMethod(String? value) {
    if (value != null) {
      paymentMethod = value;
      notifyListeners();
    }
  }


  Map<String, dynamic> get customerDetails => selectedCustomerDetail;


  double get customerOutstandingBalance {
    if (selectedCustomerDetail.isNotEmpty) {
      return double.tryParse(selectedCustomerDetail['total_outstanding_balance']?.toString() ?? '0') ?? 0.0;
    }
    return 0.0;
  }


  String get customerPricePack {
    if (selectedCustomerDetail.isNotEmpty && selectedCustomerDetail.containsKey('price_master_name')) {
      return selectedCustomerDetail['price_master_name'] ?? 'Default Price';
    }
    return 'Default Price';
  }

  Future<void> loadInventory(BuildContext context, {int? branchId}) async {
    try {
      isLoading = true;
      notifyListeners();
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.get(
        endpoint: ApiBath.getInventoryItems,
        queryParameters: {
          'branchId': branchId ?? LoginData?.branchId,
        },
      );
      items = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      errorMessage = null;
    } catch (e, stackTrace) {
      errorMessage = 'Error loading inventory: ${e.toString()}';
      ToastificationService.showToast(
        description: errorMessage!,
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print('Error: $e');
        print('StackTrace: $stackTrace');
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
  Future<void> generateInvoice(Map<String, dynamic> order) async {
    try {
      isLoading = true;
      notifyListeners();


      final loginData = await SessionStorageService.getUserInfo();
      if (loginData?.branchId == null || loginData?.userId == null) {
        throw Exception('Invalid session data');
      }


      final body = {
        'order_id': order['order_id'],
        'branch_id': loginData!.branchId,
        'user_id': loginData.userId,
      };


      final response = await _apiService.post(
        endpoint: ApiBath.invoicedelivery,
        data: body, // <-- Send data in the body instead of queryParameters
      );
      if (response['success'] != true) {

        throw Exception(response['message'] ?? 'Failed to generate invoice');

      }
      else {
        await loadOrders();
      }


      if (kDebugMode) debugPrint('Invoice generated: ${response['data']}');


    } catch (e) {
      errorMessage = 'Error generating invoice: $e';
      ToastificationService.showToast(
        description: errorMessage!,
        type: ToastType.danger,
      );
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCategories() async {
    try {
      isLoading = true;
      notifyListeners();


      // Get user info to retrieve branchId
      final LoginData = await SessionStorageService.getUserInfo();


      // Make API call with branchId
      final response = await _apiService.get(
        endpoint: ApiBath.getCategories,
        queryParameters: {
          'branchId': LoginData?.branchId,
        },
      );


      // Parse categories
      categories = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];


      // Set default category if available
      if (categories.isNotEmpty) {
        selectedCategoryId = categories[0]['category_id'];
      }


      errorMessage = null;
    } catch (e) {
      errorMessage = 'Error loading categories: $e';
      ToastificationService.showToast(description: errorMessage!, type: ToastType.danger);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }


  Future<void> loadItems({dynamic categoryId, dynamic priceMasterId}) async {
    try {
      isLoading = true;
      notifyListeners();
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.get(
        endpoint: ApiBath.getInventoryItems,
        queryParameters: {
          'branchId': LoginData?.branchId,
          'categoryId': categoryId ?? selectedCategoryId,
          if (priceMasterId != null) 'price_master_id': priceMasterId,
        },
      );
      items = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      errorMessage = null;
    } catch (e) {
      errorMessage = 'Error loading items: $e';
      ToastificationService.showToast(description: errorMessage!, type: ToastType.danger);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }


  Future<void> loadCustomers() async {
    try {
      final response = await _apiService.get(endpoint: ApiBath.getCustomer);
      customers = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      ToastificationService.showToast(description: 'Error loading customers: ${e.toString()}', type: ToastType.danger);
    } finally {
      notifyListeners();
    }
  }


  void setSelectedCustomerId(String? value) {
    selectedCustomerId = value;
    if (value != null && value.isNotEmpty) {
      try {
        // First try to find in the main customers list
        var customer = customers.firstWhere(
              (customer) => customer['customer_id'].toString() == value,
          orElse: () => <String, dynamic>{},
        );


        // If not found, check if we have selectedCustomerDetails (for newly added customers)
        if (customer.isEmpty && selectedCustomerDetail.isNotEmpty &&
            selectedCustomerDetail['customer_id'].toString() == value) {
          customer = selectedCustomerDetail;
        }


        selectedCustomerDetail = customer;
        selectedPriceMasterId = selectedCustomerDetail['price_pack']?.toString();
        loadItems(priceMasterId: selectedPriceMasterId);
      } catch (e) {
        if (kDebugMode) debugPrint("Error selecting customer: $e");
      }
    } else {
      selectedCustomerDetail = {};
      selectedPriceMasterId = null;
      loadItems();
    }
    notifyListeners();
  }


  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> orderData) async {
    try {
      isLoading = true;
      notifyListeners();
      final response = await _apiService.post(
        endpoint: ApiBath.ordermanage,
        data: orderData,
        isFormData: false,
      );
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to create order');
      }
      if (kDebugMode) debugPrint('API Response: $response');
      dynamic responseData = response['data'];
      if (responseData is List) {
        if (responseData.isNotEmpty && responseData[0] is List && responseData[0].isNotEmpty) {
          final Map<String, dynamic> orderDetails = responseData[0][0];
          return {
            'order_id': orderDetails['order_id'],
            'order_number': orderDetails['order_number'],
          };
        }
      } else if (responseData is Map) {
        return {
          'order_id': responseData['order_id'],
          'order_number': responseData['order_number'],
        };
      }
      throw Exception('Invalid response format');
    } catch (e) {
      errorMessage = 'Error creating order: ${e.toString()}';
      ToastificationService.showToast(description: errorMessage!, type: ToastType.danger);
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }


  Future<List<Map<String, dynamic>>> getOrderDetails(String orderId) async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.orderdetail,
        queryParameters: {'order_id': orderId},
      );
      if (kDebugMode) debugPrint('Order Detail Response: $response');


      if (response['data'] is List && (response['data'] as List).isNotEmpty) {
        return (response['data'] as List)
            .map((item) => item as Map<String, dynamic>)
            .toList();
      } else {
        throw Exception('Unexpected response format or empty data');
      }
    } catch (e) {
      errorMessage = 'Error fetching order details: $e';
      ToastificationService.showToast(description: errorMessage!, type: ToastType.danger);
      rethrow;
    }
  }


  Future<void> loadOrders() async {
    try {
      isLoading = true;


      final response = await _apiService.get(endpoint: ApiBath.getorder);
      orders = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      errorMessage = null;
    } catch (e) {
      errorMessage = 'Error loading orders: $e';
      ToastificationService.showToast(description: errorMessage!, type: ToastType.danger);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }


  Future<void> updateBalancePayment(Map<String, dynamic> paymentData) async {
    try {
      isLoading = true;
      notifyListeners();


      // Convert all values in the map to String
      final Map<String, String> stringPaymentData = paymentData.map((key, value) {
        return MapEntry(key, value.toString());
      });


      // Validate required fields before sending
      if (stringPaymentData["order_id"] == null ||
          stringPaymentData["payment_mode"] == null ||
          stringPaymentData["cash"] == null ||
          stringPaymentData["upi"] == null ||
          stringPaymentData["branch_id"] == null ||
          stringPaymentData["user_id"] == null) {
        throw Exception('Missing required fields in payment data');
      }


      final response = await _apiService.post(
        endpoint: ApiBath.updatepay,
        data: stringPaymentData,
        isFormData: false,
      );


      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to update balance');
      }


      if (kDebugMode) debugPrint('Balance Update Response: $response');


    } catch (e) {
      errorMessage = 'Error updating balance: $e';
      ToastificationService.showToast(
          description: errorMessage!, type: ToastType.danger);
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
  Future<Map<String, dynamic>> createDelivery(Map<String, dynamic> deliveryData) async {
    try {
      isLoading = true;
      notifyListeners();


      final response = await _apiService.post(
        endpoint: ApiBath.createdelivery,
        data: deliveryData,
        isFormData: false,
      );


      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to submit delivery');
      }




      return response;
    } finally {
      isLoading = false;


      notifyListeners();
    }
  }


  void increaseQuantity(String itemId) {
    final itemIndex = cartItems.indexWhere((item) => item['item_id'].toString() == itemId);
    if (itemIndex >= 0) {
      cartItems[itemIndex]['quantity'] += 1;
      notifyListeners();
    }
  }


  void decreaseQuantity(String itemId) {
    final itemIndex = cartItems.indexWhere((item) => item['item_id'].toString() == itemId);
    if (itemIndex >= 0) {
      int currentQuantity = cartItems[itemIndex]['quantity'];
      if (currentQuantity > 1) {
        cartItems[itemIndex]['quantity'] -= 1;
      } else {
        cartItems.removeAt(itemIndex);
      }
      notifyListeners();
    }
  }


  void setSelectedCategory(dynamic categoryId) {
    selectedCategoryId = categoryId;
    loadItems(categoryId: categoryId);
    notifyListeners();
  }


  void addToCart(Map<String, dynamic> item) {
    final index = cartItems.indexWhere((cartItem) => cartItem['item_id'] == item['item_id']);
    if (index != -1) {
      cartItems[index]['quantity'] += 1;
    } else {
      cartItems.add({
        ...item,
        'quantity': 1 as num,
        'taxesList': item['taxes'] ?? [],
        'purchased_price': item['purchased_price'] ?? 0.0,
        'selling_price': item['selling_price'] ?? 0.0,
      });
    }
    notifyListeners();
  }


  void removeFromCart(String itemId) {
    cartItems.removeWhere((item) => item['item_id'].toString() == itemId);
    notifyListeners();
  }


  void updateCartItemQuantity(String itemId, num newQuantity) {
    final index = cartItems.indexWhere((item) => item['item_id'].toString() == itemId);
    if (index != -1) {
      if (newQuantity > 0) {
        cartItems[index]['quantity'] = newQuantity;
      } else {
        cartItems.removeAt(index);
      }
      notifyListeners();
    }
  }


  void clearCart() {
    cartItems.clear();
    notifyListeners();
  }


  double _calculateItemTax(Map<String, dynamic> cartItem) {
    if (cartItem['taxesList'] == null || (cartItem['taxesList'] as List).isEmpty) {
      return 0.0;
    }
    double totalTaxPercentage = (cartItem['taxesList'] as List)
        .fold(0.0, (sum, tax) => sum + (double.tryParse(tax['percentage'].toString()) ?? 0.0));
    final price = double.tryParse(cartItem['item_price'].toString()) ?? 0.0;
    final quantity = cartItem['quantity'] ?? 1;
    return (price * quantity) * (totalTaxPercentage / 100);
  }


  double _calculateItemSubtotal(Map<String, dynamic> cartItem) {
    final price = double.tryParse(cartItem['item_price'].toString()) ?? 0.0;
    final quantity = cartItem['quantity'] ?? 1;
    return price * quantity;
  }


  double get subtotal => cartItems.fold(0.0, (sum, item) => sum + _calculateItemSubtotal(item));


  double get totalTax => cartItems.fold(0.0, (sum, item) => sum + _calculateItemTax(item));
  double get totalOrderAmount => subtotal + totalTax;


// New Getter: Rounded amount
  int get roundedTotal => totalOrderAmount.round(); // e.g., 423.67 → 424


}
class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({super.key});

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  int _currentPageIndex = 0; // 0 for order list, 1 for create order
  DateTime? orderDate;
  TimeOfDay? orderTime;

  ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _shouldShowScrollButtonNotifier = ValueNotifier(false);

  Future<void> _selectOrderTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && picked != orderTime) {
      setState(() {
        orderTime = picked;
      });
    }
  }

  Future<void> _selectOrderDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(DateTime.now().year + 1),
    );
    if (picked != null && picked != orderDate) {
      setState(() {
        orderDate = picked;
      });
    }
  }

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(() {
      final showButton = _scrollController.offset >= 300;
      _shouldShowScrollButtonNotifier.value = showButton;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final notifier = context.read<OrderManagementNotifier>();
      final customernotifier = context.read<CustomerNotifier>();
      await Future.wait([
        notifier.loadOrders(),
        notifier.loadCustomers(),
        notifier.loadCategories(),
      ]);
      notifier.loadItems(); // Load items after category load
      customernotifier.loadCustomers();
      _setPageToOrderList();
    });
  }

  void _setPageToOrderList() {
    if (mounted) {
      setState(() {
        _currentPageIndex = 0;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<OrderManagementNotifier>().loadOrders();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _shouldShowScrollButtonNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async {
          if (_currentPageIndex == 1) {
            setState(() {
              _currentPageIndex = 0;
            });
            return false;
          }
          return true;
        },
        child:
        PublicScaffold(
            title: _currentPageIndex == 1 ? 'Order List' : 'Create Order',
            action: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _currentPageIndex = _currentPageIndex == 0 ? 1 : 0;
                    });
                  },
                  icon: Icon(_currentPageIndex == 0 ? Icons.list : Icons.add,
                      size: 18, color: AppColors.secondaryDarkColor),
                  label: Text(
                    _currentPageIndex == 0 ? 'Order List' : 'Create Order',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.secondaryDarkColor),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.secondaryDarkColor,
                    side: BorderSide(
                        color: AppColors.secondaryDarkColor, width: 1.2),
                    padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
            body: _currentPageIndex == 1
                ? _buildOrderListPage()
                : _buildCreateOrderPage())
    );
    //     floatingActionButton: _currentPageIndex == 1
    //         ? FloatingActionButton(
    //       onPressed: () {
    //         setState(() {
    //           _currentPageIndex = 0;
    //         });
    //       },
    //       // child: const Icon(Icons.add),
    //     )
    //         : null,
    //   ),
    // );
  }

  Widget _buildOrderListPage() {
    final notifier = context.read<OrderManagementNotifier>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!notifier.isLoading && notifier.orders.isEmpty) {
        notifier.loadOrders();
      }
    });

    return Consumer<OrderManagementNotifier>(
      builder: (context, notifier, child) {
        List<dynamic> allOrders = [...notifier.orders];
        allOrders.sort((a, b) {
          final DateTime dateA = DateTime.parse(a['order_time']);
          final DateTime dateB = DateTime.parse(b['order_time']);
          return dateA.compareTo(dateB);
        });

        List<dynamic> pendingOrders = allOrders.where((order) {
          final deliveryStatus = order['delivery_status']?.toString().toLowerCase() ?? '';
          final paymentStatus = order['payment_status']?.toString().toLowerCase() ?? '';
          return paymentStatus == 'pending' ||
              deliveryStatus == 'not started' ||
              deliveryStatus == 'partially delivered';
        }).toList();

        List<dynamic> completedOrders = allOrders.where((order) {
          final deliveryStatus = order['delivery_status']?.toString().toLowerCase() ?? '';
          final paymentStatus = order['payment_status']?.toString().toLowerCase() ?? '';
          return paymentStatus == 'completed' && deliveryStatus == 'fully delivered';
        }).toList();

        if (notifier.isLoading) {
          return const Center(child: CircularProgressIndicator());
        } else if (allOrders.isEmpty) {
          return NoDataFoundScreen(
            imagePath: null,
            title: 'oops_nothing_here'.tr,
            message: 'no_orders_msg'.tr,
          );
        }

        return Stack(
          children: [
            DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  Container(
                    color: Colors.white,
                    child: const TabBar(
                      labelColor: AppColors.primaryDarkColor,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: AppColors.primaryDarkColor,
                      tabs: [
                        Tab(text: 'Pending'),
                        Tab(text: 'Completed'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        buildOrderListView(pendingOrders, context),
                        buildOrderListView(completedOrders, context),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Scroll to Bottom Button
            Positioned(
              left: 16,
              bottom: 0,
              child: ValueListenableBuilder<bool>(
                valueListenable: _shouldShowScrollButtonNotifier,
                builder: (_, shouldShow, __) {
                  return AnimatedOpacity(
                    opacity: shouldShow ? 1 : 0,
                    duration: const Duration(milliseconds: 300),
                    child: FloatingActionButton(
                      onPressed: () {
                        _scrollController.animateTo(
                          _scrollController.position.maxScrollExtent,
                          duration: const Duration(seconds: 1),
                          curve: Curves.easeOut,
                        );
                      },
                      child: const Icon(Icons.arrow_downward),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget buildOrderListView(List<dynamic> orders, BuildContext context) {
    if (orders.isEmpty) {
      return  Center(
        child: Text('no_orders_found'.tr),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(8),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        final deliveryStatus =
            order['delivery_status']?.toString().toLowerCase() ?? 'pending';
        Color statusColor;
        IconData statusIcon;

        switch (deliveryStatus) {
          case 'delivered':
          case 'fully delivered':
            statusColor = Colors.blue;
            statusIcon = Icons.check_circle;
            break;
          case 'cancelled':
            statusColor = Colors.red;
            statusIcon = Icons.cancel;
            break;
          case 'in_progress':
          case 'processing':
          case 'partially delivered':
            statusColor = Colors.orange;
            statusIcon = Icons.autorenew;
            break;
          case 'not started':
            statusColor = Colors.black;
            statusIcon = Icons.pending;
            break;
          default:
            statusColor = Colors.grey;
            statusIcon = Icons.pending;
        }

        final bool isInvoiceGenerated =
            order.containsKey('invoice_id') && order['invoice_id'] != null;

        return Card(
          elevation: 3,
          color: Colors.white,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Container(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Order #${order['order_number']}",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          "₹ ${double.tryParse(order['total_amount'].toString())?.toStringAsFixed(2) ?? '0.00'}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.primaryDarkColor,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.visibility, size: 20),
                          onPressed: () {
                            _showOrderDetails(order['order_id'].toString());
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  "Customer: ${order['customer_name']}",
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  "Branch: ${order['branch_name']}",
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  "Delivery Time: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(order['order_time']))}",
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  "Payment Status: ${order['payment_status'] ?? 'N/A'}",
                  style: TextStyle(
                    fontSize: 16,
                    color: order['payment_status'] == 'Pending'
                        ? Colors.orange
                        : Colors.green,
                  ),
                ),
                Text(
                  "Delivery Status: ${deliveryStatus.toUpperCase()}",
                  style: TextStyle(
                    fontSize: 16,
                    color: statusColor,
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if ((double.tryParse(order['balance_amount']?.toString() ?? '0') ?? 0) > 0)
                      Expanded(
                        flex: 2,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8.0, right: 4.0),
                          child: CommonButton(
                            text:
                            "Pay Balance - ₹ ${(double.tryParse(order['balance_amount']?.toString() ?? '0') ?? 0).toStringAsFixed(2)}",
                            icon: Icons.payment,
                            textColor: Colors.white,
                            backgroundColor: AppColors.primaryDarkColor,
                            horizontalPadding: 12,
                            verticalPadding: 6,
                            textStyle:
                            const TextStyle(fontSize: 14, color: Colors.white),
                            onPressed: () async {
                              _navigateToBalancePaymentScreen(context, order);
                            },
                          ),
                        ),
                      ),
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8.0, left: 4.0),
                        child: CommonButton(
                          text: isInvoiceGenerated ? 'view_invoice'.tr : 'generate_invoice'.tr,
                          icon: isInvoiceGenerated ? Icons.visibility : Icons.receipt,
                          horizontalPadding: 12,
                          verticalPadding: 6,
                          textColor: Colors.black,
                          backgroundColor: AppColors.secondaryDarkColor,
                          textStyle:
                          const TextStyle(fontSize: 14, color: Colors.white),
                          onPressed: () async {
                            if (isInvoiceGenerated) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => InvoiceDetailsScreen(
                                    invoiceId: order['invoice_id'],
                                  ),
                                ),
                              );
                            } else {
                              final paymentStatus =
                                  order['payment_status']?.toString() ?? '';
                              final deliveryStatus =
                                  order['delivery_status']?.toString() ?? '';
                              if (paymentStatus == 'Completed' &&
                                  deliveryStatus == 'Fully Delivered') {
                                await _generateInvoice(context, order);
                              } else {
                                ToastificationService.showToast(
                                  description:
                                  'Invoice can only be generated for fully paid and delivered orders.',
                                  type: ToastType.warning,
                                );
                              }
                            }
                          },
                        ),
                      ),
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

  Future<void> _generateInvoice(BuildContext context,
      Map<String, dynamic> order) async {
    final notifier = context.read<OrderManagementNotifier>();
    try {
      await notifier.generateInvoice(order); // Call existing API logic
      ToastificationService.showToast(
        description: 'Invoice generated successfully!',
        type: ToastType.success,
      );


      // Optionally navigate to a preview screen or show dialog
      // Navigator.push(...GenerateBillScreen...)


    } catch (e) {
      ToastificationService.showToast(
        description: 'Failed to generate invoice: $e',
        type: ToastType.danger,
      );
    }
  }


  void _navigateToBalancePaymentScreen(BuildContext context,
      Map<String, dynamic> order) async
  {
    final notifier = context.read<OrderManagementNotifier>();
    final String orderId = order['order_id'].toString();
    final double balanceAmount = double.tryParse(
        order['balance_amount']?.toString() ?? '0') ?? 0.0;


    if (balanceAmount <= 0) {
      ToastificationService.showToast(
          description: 'No balance to pay.', type: ToastType.warning);
      return;
    }


    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CreditPaymentScreen(
              totalAmount: balanceAmount,
              selectedInvoices: [],
              label: "Balance for Order #${order['order_number']}",
              onPaymentComplete: (method, cash, upi, credit) {
                // Optional: You could update the order with partial payments
                _submitBalancePayment(notifier, orderId, cash, upi, credit);
              },
              SelectCustomerButtonEnable: false,
              buttonLabel: 'confirm_payment'.tr,
              isCreditMode: false, // Adjust based on business logic
            ),
      ),
    );
  }


  void _submitBalancePayment(OrderManagementNotifier notifier, String orderId,
      double cash, double upi, double credit) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();


      if (LoginData?.branchId == null || LoginData?.userId == null) {
        ToastificationService.showToast(
          description: 'Invalid session data',
          type: ToastType.warning,
        );
        return;
      }


      // Build base payment data
      final Map<String, dynamic> paymentData = {
        "order_id": int.tryParse(orderId),
        "cash": cash,
        "upi": upi,
        "credit": credit,
        "branch_id": LoginData!.branchId,
        "user_id": LoginData.userId,
      };


      // Conditionally add payment_mode and upi
      if (upi > 0) {
        paymentData["payment_mode"] = "upi";
        paymentData["upi"] = upi;
      } else if (cash > 0) {
        paymentData["payment_mode"] = "cash";
      } else {
        paymentData["payment_mode"] = "credit";
      }


      if (kDebugMode) debugPrint("Submitting Payment Data: $paymentData");


      // Call the notifier method to send the data
      await notifier.updateBalancePayment(paymentData);


      // Show success message
      ToastificationService.showToast(
        description: 'Balance updated successfully!',
        type: ToastType.success,
      );


      // Delay for UX feedback
      // await Future.delayed(const Duration(seconds: 1));


      // Reload orders to reflect the change
      await notifier.loadOrders();
      Navigator.pop(context);
    } catch (e) {
      // Handle any errors
      ToastificationService.showToast(
        description: 'Error applying payment: $e',
        type: ToastType.danger,
      );
    }
  }


  // List<Widget> _buildOrderItemsList(List<dynamic>? items) {
  //   if (items == null || items.isEmpty) {
  //     return [
  //       const Center(
  //         child: Text('No items found.',
  //             style: TextStyle(fontSize: 16, color: Colors.grey)),
  //       )
  //     ];
  //   }
  //
  //   return items.map((item) {
  //     final itemName = item['item_name'] ?? 'Unknown Item';
  //     final qty = item['order_quantity']?.toString() ?? '0';
  //     final deliveredQty = item['delivered_quantity']?.toString() ?? '0';
  //     final balanceQty = item['balance_quantity']?.toString() ?? '0';
  //
  //     final int balance = int.tryParse(balanceQty) ?? 0;
  //
  //     return Padding(
  //       padding: const EdgeInsets.symmetric(vertical: 6),
  //       child: Card(
  //         elevation: 2,
  //         shape: RoundedRectangleBorder(
  //             borderRadius: BorderRadius.circular(10)),
  //         child: Padding(
  //           padding: const EdgeInsets.all(12.0),
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               // Item Name
  //               Row(
  //                 children: [
  //                   const Icon(Icons.fastfood_outlined, color: Colors.blue),
  //                   const SizedBox(width: 8),
  //                   Expanded(
  //                     child: Text(
  //                       itemName,
  //                       style: const TextStyle(
  //                         fontSize: 16,
  //                         fontWeight: FontWeight.bold,
  //                         color: Colors.black87,
  //                       ),
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //
  //               const SizedBox(height: 8),
  //
  //               // Quantity Details
  //               Padding(
  //                 padding: const EdgeInsets.only(left: 4.0),
  //                 child: Column(
  //                   crossAxisAlignment: CrossAxisAlignment.start,
  //                   children: [
  //                     Row(
  //                       children: [
  //                         const Icon(Icons.shopping_cart, size: 16,
  //                             color: Colors.green),
  //                         const SizedBox(width: 4),
  //                         Text("Ordered Qty: $qty",
  //                             style: const TextStyle(fontSize: 14)),
  //                       ],
  //                     ),
  //                     const SizedBox(height: 4),
  //                     Row(
  //                       children: [
  //                         const Icon(Icons.check_circle_outline, size: 16,
  //                             color: Colors.teal),
  //                         const SizedBox(width: 4),
  //                         Text("Delivered: $deliveredQty",
  //                             style: const TextStyle(fontSize: 14)),
  //                       ],
  //                     ),
  //                     const SizedBox(height: 4),
  //                     Row(
  //                       children: [
  //                         Icon(
  //                           Icons.warning_amber_rounded,
  //                           size: 16,
  //                           color: balance > 0 ? Colors.orange : Colors.green,
  //                         ),
  //                         const SizedBox(width: 4),
  //                         Text(
  //                           "Balance: $balanceQty",
  //                           style: TextStyle(
  //                             fontSize: 14,
  //                             color: balance > 0 ? Colors.orange[800] : Colors
  //                                 .green[800],
  //                             fontWeight: FontWeight.w500,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //
  //               const Divider(height: 20, thickness: 1),
  //
  //               // Customer ID (optional)
  //               if (item.containsKey('customer_id'))
  //                 Padding(
  //                   padding: const EdgeInsets.only(top: 8.0),
  //                   child: Text(
  //                     "Customer ID: ${item['customer_id'] ?? 'N/A'}",
  //                     style: const TextStyle(fontSize: 13, fontStyle: FontStyle
  //                         .italic, color: Colors.grey),
  //                   ),
  //                 ),
  //             ],
  //           ),
  //         ),
  //       ),
  //     );
  //   }).toList();
  // }


  void _showOrderDetails(String orderId) async {
    final notifier = context.read<OrderManagementNotifier>();
    try {
      final orderItems = await notifier.getOrderDetails(orderId);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OrderDetailsPage(orderItems: orderItems),
        ),
      );
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error fetching order details: $e',
        type: ToastType.danger,
      );
    }
  }


  Widget _buildCreateOrderPage() {
    final notifier = context.watch<OrderManagementNotifier>();
    final customernotifier = context.watch<CustomerNotifier>();
    // customernotifier.loadCustomers();
    return SingleChildScrollView(
      child: Form(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Customer selection section with dropdown and add button
            Align(
              alignment: Alignment.centerLeft,
              child: _buildTabIcon(
                icon: Icons.person_add,
                label: 'add_customer'.tr,
                onTap: () async {
                  final customerNotifier = context.read<CustomerNotifier>();
                  await customerNotifier.selectCustomer(
                      null); // Clear previous selection
                  await customerNotifier.loadCustomers(); // Refresh data


                  final newCustomer = await Navigator.push(
                    context,


                    MaterialPageRoute(
                      builder: (context) =>
                          SelectCustomerForOrderScreen(
                            appBarTitle: 'select_customer_order'.tr,
                            onCustomerSelected: (selectedCustomer) {
                              final notifier = context.read<
                                  OrderManagementNotifier>();
                              final bool exists = notifier.customers.any(
                                    (c) =>
                                c['customer_id'] ==
                                    selectedCustomer['customer_id'],
                              );
                              if (!exists) {
                                notifier.customers.add(selectedCustomer);
                                notifier.notifyListeners();
                              }
                              final String? customerId = selectedCustomer['customer_id']
                                  ?.toString();
                              if (customerId != null) {
                                notifier.setSelectedCustomerId(customerId);
                              }
                                                          Navigator.pop(context, selectedCustomer);
                            },
                          ),
                    ),
                  );


                  if (newCustomer != null &&
                      newCustomer is Map<String, dynamic>) {
                    final notifier = context.read<OrderManagementNotifier>();
                    final String? customerId = newCustomer['customer_id']
                        ?.toString();
                    if (customerId != null) {
                      notifier.setSelectedCustomerId(customerId);
                    }
                  }
                },
              ),
            ),
            // Display selected customer card
            Consumer<OrderManagementNotifier>(
              builder: (context, notifier, _) {
                if (notifier.selectedCustomerDetail.isNotEmpty) {
                  return _buildCustomerCard(notifier);
                }
                return const SizedBox();
              },
            ),


            const SizedBox(height: 20),


            // Select Items Button
            _buildSelectItemsButton(context),
            const SizedBox(height: 20),


            // Cart items display
            Consumer<OrderManagementNotifier>(
              builder: (context, notifier, _) {
                if (notifier.cartItems.isNotEmpty) {
                  return _buildCartItemsList(notifier);
                }
                return const SizedBox();
              },
            ),


            const SizedBox(height: 20),


            // Order Date and Time fields
            _buildOrderDateField(),
            const SizedBox(height: 16),
            _buildOrderTimeField(),
            const SizedBox(height: 30),


            // Save and Proceed buttons
            Row(
              children: [
                // Expanded(child: _buildSaveOrderButton(context)),
                const SizedBox(width: 10),
                Expanded(child: _buildProceedToPaymentButton(context)),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }


// Helper widget for the add customer button
  Widget _buildTabIcon({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: AppColors.primaryDarkColor),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.primaryDarkColor),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildProceedToPaymentButton(BuildContext context) {
    final notifier = context.watch<OrderManagementNotifier>();
    return CommonButton(
      text: 'Proceed to Payment',
      icon: Icons.payment,
      onPressed: notifier.isLoading ||
          notifier.selectedCustomerId == null ||
          notifier.cartItems.isEmpty ||
          orderDate == null ||
          orderTime == null
          ? null
          : () => _navigateToPaymentScreen(notifier),
      backgroundColor: Colors.white,
      textColor: Colors.black87,
      horizontalPadding: 16,
      verticalPadding: 14,
      textStyle: const TextStyle(fontSize: 16, color: Colors.black87),
    );
  }


  Widget _buildCustomerDropdown(BuildContext context) {
    final notifier = context.watch<OrderManagementNotifier>();


    // Convert customers to List<Map<String, String>>
    List<Map<String, String>> customerItems = notifier.customers.map((
        customer) {
      final Map<String, dynamic> customerMap = customer;
      return {
        "id": customerMap['customer_id'].toString(),
        "name": (customerMap['customer_name'] ?? 'Unknown Customer').toString(),
      };
    }).toList();


    return CustomDropdown(
      searchableDropdown: false,
      labelText: 'select_customer'.tr,
      value: notifier.selectedCustomerId,
      items: customerItems,
      // Now it's List<Map<String, String>>
      onChanged: (value) {
        notifier.setSelectedCustomerId(value);
      },
    );
  }


  Widget _buildOrderDateField() {
    return InkWell(
      onTap: () => _selectOrderDate(context),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Order Date',
          border: OutlineInputBorder(),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(orderDate == null ? 'No date selected' : DateFormat(
                'yyyy-MM-dd').format(orderDate!)),
            const Icon(Icons.calendar_today),
          ],
        ),
      ),
    );
  }


  Widget _buildOrderTimeField() {
    return InkWell(
      onTap: () => _selectOrderTime(context),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Order Time',
          border: OutlineInputBorder(),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(orderTime == null ? 'No time selected' : orderTime!.format(
                context)),
            const Icon(Icons.access_time),
          ],
        ),
      ),
    );
  }


  Widget _buildCustomerCard(OrderManagementNotifier notifier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notifier.selectedCustomerDetail['customer_name'] ??
                      'Customer Name',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Outstanding: Rs ${notifier.customerOutstandingBalance
                      .toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.primaryDarkColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (notifier.selectedCustomerDetail['price_master_name'] !=
                    null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Price Pack: ${notifier.customerPricePack}',
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.primaryDarkColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.red),
            onPressed: () {
              notifier.setSelectedCustomerId(null);
            },
          ),
        ],
      ),
    );
  }


  Widget _buildPaymentModeSelector(BuildContext context) {
    final notifier = context.watch<OrderManagementNotifier>();
    return CustomDropdown(
      labelText: 'select_payment_method'.tr,
      value: notifier.paymentMethod,
      items: [
        {"id": "cash", "name": 'cash'.tr},
        {"id": "upi", "name": 'upi'.tr},
        {"id": "credit", "name": 'credit'.tr},
      ],
      onChanged: (value) {
        notifier.setPaymentMethod(value);
      },
    );
  }


  Widget _buildSelectItemsButton(BuildContext context) {
    final notifier = context.watch<OrderManagementNotifier>();
    return ElevatedButton.icon(
      onPressed: notifier.isLoading ? null : () =>
          _openItemSelectionDialog(notifier),
      icon: const Icon(Icons.shopping_cart, color: Colors.white,),
      label: const Text('Select Items', style: TextStyle(color: Colors.white),),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        backgroundColor: AppColors.primaryDarkColor,
        foregroundColor: Colors.black87,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Colors.grey.shade300),
        ),
      ),
    );
  }


  // void _openItemSelectionDialog(OrderManagementNotifier notifier) async {
  //   await showDialog(
  //     context: context,
  //     builder: (context) {
  //       return StatefulBuilder(
  //         builder: (context, setState) {
  //           return AlertDialog(
  //             title: const Text('Select Items'),
  //             content: SizedBox(
  //               width: double.maxFinite,
  //               height: 500,
  //               child: Column(
  //                 children: [
  //                   _buildCategoryTabBar(notifier),
  //                   const SizedBox(height: 10),
  //                   Expanded(
  //                     child: Consumer<OrderManagementNotifier>(
  //                       builder: (context, notifier, _) {
  //                         return ListView.builder(
  //                           shrinkWrap: true,
  //                           itemCount: notifier.items.length,
  //                           itemBuilder: (context, index) {
  //                             final item = notifier.items[index];
  //                             final id = item['item_id'].toString();
  //                             final cartItem = notifier.cartItems.firstWhere(
  //                                   (cartItem) =>
  //                               cartItem['item_id'].toString() == id,
  //                               orElse: () => {},
  //                             );
  //                             final quantityInCart = cartItem.isNotEmpty
  //                                 ? cartItem['quantity']
  //                                 : 0;
  //                             return _ItemRow(
  //                               item: item,
  //                               quantity: quantityInCart,
  //                               onQuantityChanged: (newQuantity) {
  //                                 if (newQuantity > 0) {
  //                                   if (quantityInCart == 0) {
  //                                     notifier.addToCart(item);
  //                                   }
  //                                   notifier.updateCartItemQuantity(
  //                                       id, newQuantity);
  //                                 } else {
  //                                   notifier.removeFromCart(id);
  //                                 }
  //                               },
  //                             );
  //                           },
  //                         );
  //                       },
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //             actions: [
  //               TextButton(
  //                 onPressed: () => Navigator.of(context).pop(),
  //                 child: const Text('Close'),
  //               ),
  //             ],
  //           );
  //         },
  //       );
  //     },
  //   );
  // }
  void _openItemSelectionDialog(OrderManagementNotifier notifier) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ChangeNotifierProvider.value(
              value: notifier,
              child: ItemSelectionScreen(notifier: notifier),
            ),
      ),
    );
  }




  Widget _buildCategoryTabBar(OrderManagementNotifier notifier) {
    if (notifier.categories.isEmpty) {
      return const SizedBox.shrink();
    }
    return DefaultTabController(
      length: notifier.categories.length,
      initialIndex: 0,
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: TabBar(
              isScrollable: true,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.black87,
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14),
              unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.normal, fontSize: 14),
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: Colors.grey[300],
              ),
              onTap: (index) {
                notifier.setSelectedCategory(
                    notifier.categories[index]['category_id']);
                notifier.loadItems();
              },
              tabs: notifier.categories.map((category) {
                return MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: Text(
                      category['category_name'] ?? 'Unknown',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildCartItemsList(OrderManagementNotifier notifier) {
    return Consumer<OrderManagementNotifier>(
      builder: (context, notifier, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Selected Items:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 2,
              color: Colors.white,
              child: Container(
                // padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    ...notifier.cartItems.map((item) {
                      final subtotal = notifier._calculateItemSubtotal(
                          item);
                      final tax = notifier._calculateItemTax(item);
                      final itemId = item['item_id'].toString();
                      final qtyController = TextEditingController(
                          text: item['quantity'].toString());
                      final taxesList = item['taxesList'] as List<
                          dynamic>? ?? [];
                      return ListTile(
                        title: Text(item['item_name']),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                'Rs ${item['item_price']} x ${item['quantity']}'),
                            if (taxesList.isNotEmpty)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment
                                    .start,
                                children: [
                                  ...taxesList.map((tax) =>
                                      Text(
                                          '${tax['tax_name']}: ${tax['percentage']}%',
                                          style: const TextStyle(
                                              fontSize: 12))),
                                  Text('Tax: Rs ${tax.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              color: AppColors.primaryDarkColor,
                              onPressed: () {
                                notifier.decreaseQuantity(itemId);
                              },
                            ),
                            Container(
                              width: 60,
                              child: TextField(
                                controller: qtyController
                                  ..selection = TextSelection.collapsed(
                                      offset: qtyController.text.length),
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets
                                      .symmetric(vertical: 4),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          4)),
                                ),
                                onChanged: (value) {
                                  final newQty = int.tryParse(value);
                                  if (newQty != null && newQty > 0) {
                                    notifier.updateCartItemQuantity(
                                        itemId, newQty);
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.add_circle_outline,
                                color: AppColors.successColor,
                                size: 24.0,
                              ),
                              onPressed: () {
                                notifier.increaseQuantity(itemId);
                              },
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                notifier.removeFromCart(itemId);
                              },
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment
                                .spaceBetween,
                            children: [
                              const Text('Subtotal:'),
                              Text('Rs ${notifier.subtotal.toStringAsFixed(
                                  2)}'),
                            ],
                          ),
                          if (notifier.totalTax > 0)
                            Row(
                              mainAxisAlignment: MainAxisAlignment
                                  .spaceBetween,
                              children: [
                                const Text('Tax:'),
                                Text(
                                    'Rs ${notifier.totalTax.toStringAsFixed(
                                        2)}'),
                              ],
                            ),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment
                                .spaceBetween,
                            children: [
                              const Text(
                                'Total:',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16),
                              ),
                              Text(
                                'Rs ${notifier.totalOrderAmount
                                    .toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.primaryDarkColor,
                                ),
                              ),
                              Text(
                                'Rounded Total: ₹ ${notifier.roundedTotal}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange[800],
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


              // ),
            ),
          ],
        );
      },
    );
  }


  Widget _buildSaveOrderButton(BuildContext context) {
    final notifier = context.watch<OrderManagementNotifier>();
    return CommonButton(
      text: 'Save Order',
      icon: Icons.save,
      onPressed: notifier.isLoading ||
          notifier.selectedCustomerId == null ||
          notifier.cartItems.isEmpty ||
          orderDate == null ||
          orderTime == null
          ? null
          : () => _submitOrder(notifier),
      backgroundColor: AppColors.primaryDarkColor,
      textColor: Colors.white,
      horizontalPadding: 16,
      verticalPadding: 14,
    );
  }


  bool isLoading = false;
  bool isAdvance = true;


  Future<void> _navigateToPaymentScreen(
      OrderManagementNotifier notifier) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            PaymentSelectionScreen(
              totalAmount: notifier.totalOrderAmount,
              roundedAmount: notifier.roundedTotal,
              notifier: notifier,
              onPaymentComplete: (method, cash, upi, credit) async {
                notifier.updatePaymentAmounts(cash, upi, credit);
                await _submitOrder(notifier); // ✅ Awaited correctly
              },
            ),
      ),
    );
  }


  // Future<void> _navigateToPaymentScreen(
  //     OrderManagementNotifier notifier) async {
  //
  //
  //   final result = await Navigator.push(
  //     context,
  //     MaterialPageRoute(
  //       builder: (context) =>
  //          PublicScaffold(
  //     title: "Total Pay - ₹${notifier.totalOrderAmount.toStringAsFixed(2)}",
  //     isOfflineScreen: true,
  //     isLoading: isLoading,
  //     body: Column(
  //       children: [
  //         RadioListTile<bool>(
  //           title: Text('Advance Amount'),
  //           value: true,
  //           groupValue: isAdvance,
  //           onChanged: (value) {
  //             setState(() {
  //               isAdvance = value ?? true;
  //             });
  //           },
  //         ),
  //         RadioListTile<bool>(
  //           title: Text('Full Amount'),
  //           value: true,
  //           groupValue: isAdvance,
  //           onChanged: (value) {
  //             setState(() {
  //               isAdvance = value ?? true;
  //             });
  //           },
  //         ),
  //
  //
  //     CommonPaymentScreen(
  //       SelectCustomerButtonEnable: false,
  //       label: "",
  //       billAmount:notifier.totalOrderAmount, // Always updated
  //       onPaymentComplete: (method, cash, upi, credit) async {
  //         setState(() {
  //           isLoading =true;
  //         });
  //            notifier.updatePaymentAmounts(cash, upi, credit);
  //           await _submitOrder(notifier); // ✅ Awaited correctly
  //         setState(() {
  //           isLoading =false;
  //         });
  //          },
  //
  //
  //       isCreditMode:isAdvance  ? true :false ,
  //       buttonLabel: 'Confirm Payment',
  //       customerValidation: false,
  //       isSeperateCrditMode: false,
  //
  //     ),
  //
  //     ],
  //   ))
  //           // CreditPaymentScreen(
  //           //   totalAmount: notifier.totalOrderAmount,
  //           //   selectedInvoices: [],
  //           //   label: "",
  //           //   onPaymentComplete: (method, cash, upi, credit) async {
  //           //     notifier.updatePaymentAmounts(cash, upi, credit);
  //           //     await _submitOrder(notifier); // ✅ Awaited correctly
  //           //   },
  //           //   SelectCustomerButtonEnable: false,
  //           //   buttonLabel: 'confirm_payment'.tr,
  //           //   isCreditMode: true,
  //           // ),
  //     ),
  //   );
  // }


  Future<void> _submitOrder(OrderManagementNotifier notifier) async {
    try {
      if (!mounted) return;


      if (notifier.selectedCustomerId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please select a customer')));
        }
        return;
      }


      if (notifier.cartItems.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please add at least one item')));
        }
        return;
      }


      final orderDateTime = DateTime(
        orderDate!.year,
        orderDate!.month,
        orderDate!.day,
        orderTime!.hour,
        orderTime!.minute,
      );


      final formattedOrderTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(
          orderDateTime);


      if (mounted) {
        setState(() {
          notifier.isLoading = true;
        });
      }


      final LoginData = await SessionStorageService.getUserInfo();
      if (LoginData?.branchId == null || LoginData?.companyId == null ||
          LoginData?.userId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Invalid branch or company information')));
        }
        return;
      }


      final orderItems = notifier.cartItems.map((item) {
        return {
          'item_id': item['item_id'],
          'quantity': item['quantity'],
          'selling_price': double.tryParse(item['selling_price'].toString()) ??
              0.0,
          'purchased_price': double.tryParse(
              item['item_price'].toString()) ?? 0.0,
          'taxes': item['taxesList'] ?? [],
        };
      }).toList();


      final payload = {
        "customer_id": int.parse(notifier.selectedCustomerId!),
        "order_items": orderItems,
        "order_time": formattedOrderTime,
        "delivery_time": null,
        "payment_mode": notifier.paymentMethod,
        "cash_amount": notifier.cashAmount,
        "upi_amount": notifier.upiAmount,
        "credit_amount": notifier.creditAmount,
        "base_amount": notifier.subtotal,
        "tax_amount": notifier.totalTax,
        "rounded_amount": notifier.roundedTotal,
        "company_id": LoginData!.companyId,
        "branch_id": LoginData.branchId,
        "user_id": LoginData.userId,
        "price_master_id": notifier.selectedCustomerDetail['price_pack'],
      };


      if (kDebugMode) debugPrint('Sending Order Payload: $payload');


      final response = await notifier.createOrder(payload);


      // Extract invoice info from response
      final String? invoiceId = response['invoice_id']?.toString();
      final String? invoiceNumber = response['invoice_number']?.toString();
      final String orderId = response['order_id'].toString();
      final String orderNumber = (response['order_number'] ?? 'N/A').toString();
      final double totalAmount = notifier.totalOrderAmount;


      final cartCopy = List<Map<String, dynamic>>.from(notifier.cartItems);


      notifier.clearCart();
      notifier.setSelectedCustomerId(null);


      if (!mounted) return;


      // Show confirmation dialog
      await showDialog(
        context: context,
        builder: (context) =>
            OrderConfirmationScreen(
              orderId: orderId,
              orderNumber: orderNumber,
              invoiceId: invoiceId,
              invoiceNumber: invoiceNumber,
              totalAmount: totalAmount,
              roundedAmount: notifier.roundedTotal,
              cartItems: cartCopy,
              onDonePressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                      builder: (context) => OrderManagementScreen()),
                      (route) =>
                  route.settings.name == '${Approutes.menus_screen}',
                );
                notifier.loadOrders();// Refresh the order list

              },
            ),
      );
    } catch (e) {
      if (mounted) {
        ToastificationService.showToast(
            description: 'Error creating order: $e', type: ToastType.danger);
      }
    } finally {
      if (mounted) {
        setState(() {
          notifier.isLoading = false;
        });
      }
    }
  }
}


class PaymentSelectionScreen extends StatefulWidget {
  final double totalAmount;
  final int roundedAmount;
  final OrderManagementNotifier notifier;
  final Function(String paymentMethod, double cash, double upi, double credit)onPaymentComplete;


  const PaymentSelectionScreen({
    required this.totalAmount,
    required this.notifier,
    required this.roundedAmount,
    required this.onPaymentComplete,


    super.key,
  });


  @override
  State<PaymentSelectionScreen> createState() => _PaymentSelectionScreenState();
}


class _PaymentSelectionScreenState extends State<PaymentSelectionScreen> {
  bool isLoading = false;
  bool isAdvance = true;


  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      // title: "Total Pay - ₹${widget.totalAmount.toStringAsFixed(2)}",
      title: "Total Pay : ₹${widget.roundedAmount}", // ✅ Show rounded value
      isOfflineScreen: true,
      isLoading: isLoading,
      body: Column(
        children: [
          // Radio buttons placed in a Row (same horizontal line)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Advance Radio
                Row(
                  children: [
                    Transform.scale(
                      scale: 1.5,
                      child: Radio<bool>(
                        value: true,
                        groupValue: isAdvance,
                        onChanged: (value) {
                          setState(() {
                            isAdvance = value ?? true;
                          });
                        },
                      ),
                    ),
                    const Text('Advance', style: TextStyle(fontSize: 16)),
                  ],
                ),


                const SizedBox(width: 20),


                // FullPayment Radio
                Row(
                  children: [
                    Transform.scale(
                      scale: 1.5,
                      child: Radio<bool>(
                        value: false,
                        groupValue: isAdvance,
                        onChanged: (value) {
                          setState(() {
                            isAdvance = value ?? true;
                          });
                        },
                      ),
                    ),
                    const Text('FullPayment', style: TextStyle(fontSize: 16)),
                  ],
                ),
              ],
            ),
          ),


          // Payment screen below the radio buttons
          CommonPaymentScreen(
            SelectCustomerButtonEnable: false,
            label: "",
            billAmount: widget.roundedAmount.toDouble(),
            onPaymentComplete: widget.onPaymentComplete,
            isCreditMode: isAdvance == true ? true : false,
            buttonLabel: 'Save Order',
            customerValidation: false,
            isSeperateCrditMode: false,
            isSeperateCashMode: isAdvance == true ? false :true,
            isSeperateUpiMode:  isAdvance ==true  ? false :true,
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatefulWidget {
  final Map<String, dynamic> item;
  final num quantity; // Supports both int and double
  final Function(num) onQuantityChanged;

  const _ItemRow({
    Key? key,
    required this.item,
    required this.quantity,
    required this.onQuantityChanged,
  }) : super(key: key);

  @override
  State<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends State<_ItemRow> {
  late TextEditingController _quantityController;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _quantityController =
        TextEditingController(text: widget.quantity.toString());
  }

  @override
  void didUpdateWidget(covariant _ItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quantity != widget.quantity) {
      _quantityController.text = widget.quantity.toString();
    }
  }

  void _updateQuantity(String value) {
    final newQty = num.tryParse(value);

    if (newQty != null && newQty >= 0) {
      final stockUnitType = widget.item['stock_unit_data_type']?.toString() ??
          'integer';
      final isDecimal = stockUnitType == 'decimal';

      num adjustedQty = isDecimal ? newQty : newQty.toInt();

      if (isTrackStock && adjustedQty > availableStock) {
        setState(() {
          _validationError = 'Only $availableStock units available!';
        });
        return;
      }

      setState(() {
        _validationError = null;
      });

      _quantityController.text = isDecimal
          ? adjustedQty.toStringAsFixed(1)
          : adjustedQty.toStringAsFixed(0);

      widget.onQuantityChanged(adjustedQty);
    } else {
      setState(() {
        _validationError = 'Invalid quantity';
      });
    }
  }

  void _decreaseQuantity() {
    final stockUnitType = widget.item['stock_unit_data_type']?.toString() ??
        'integer';
    final step = stockUnitType == 'decimal' ? 0.1 : 1;
    final newQty = (widget.quantity - step).clamp(0, double.infinity);

    _quantityController.text = newQty.toStringAsFixed(
        stockUnitType == 'decimal' ? 1 : 0);
    widget.onQuantityChanged(newQty);
  }

  void _increaseQuantity() {
    final stockUnitType = widget.item['stock_unit_data_type']?.toString() ??
        'integer';
    final step = stockUnitType == 'decimal' ? 0.1 : 1;
    final newQty = widget.quantity + step;

    if (isTrackStock && newQty > availableStock) {
      setState(() {
        _validationError = 'Only $availableStock units available!';
      });
      return;
    }

    _quantityController.text = newQty.toStringAsFixed(
        stockUnitType == 'decimal' ? 1 : 0);
    setState(() {
      _validationError = null;
    });
    widget.onQuantityChanged(newQty);
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  bool get isTrackStock => widget.item['is_track_stock'] == "Y";

  double get availableStock {
    if (isTrackStock) {
      return double.tryParse(widget.item['stock_quantity']?.toString() ?? '0') ??
          0.0;
    } else {
      return 999999.0; // Unlimited stock
    }
  }

  bool get isOutOfStock => isTrackStock && availableStock <= 0;

  @override
  Widget build(BuildContext context) {
    final stockUnitType = widget.item['stock_unit_data_type']?.toString() ??
        'integer';
    final price = double.tryParse(widget.item['item_price'].toString()) ?? 0.0;

    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    widget.item['item_name'].toString().toUpperCase(),
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (!isOutOfStock) ...[
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                    onPressed: _decreaseQuantity,
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 80, minHeight: 16),
                    child: stockUnitType == 'integer'
                        ? IntegerInputField(
                      controller: _quantityController,
                      label: '',
                      onSubmit: (value) {
                        _updateQuantity(value.toString());
                      },
                    )
                        : NumericInputField(
                      controller: _quantityController,
                      label: '',
                      onSubmit: (value) {
                        _updateQuantity(value.toString());
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: Colors.green),
                    onPressed: _increaseQuantity,
                  ),
                ] else ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Stock: ${availableStock.toStringAsFixed(stockUnitType == 'decimal' ? 1 : 0)}',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Text(
                        'Sold Out!',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            // const SizedBox(height: 6),
            Text(
              'Rs ${price.toStringAsFixed(2)}',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            // const SizedBox(height: 6),
            if (_validationError != null)
              Text(
                _validationError!,
                style: const TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }
}



// return Card(
//   // margin: const EdgeInsets.symmetric(vertical: 4),
//   child: Container(
//     // padding: const EdgeInsets.all(0.0),
//     child: Row(
//       children: [
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 widget.item['item_name'],
//                 style: const TextStyle(
//                   fontWeight: FontWeight.bold,
//                   fontSize: 16,
//                 ),
//               ),
//               const SizedBox(height: 4),
//               Text(
//                 'Rs ${price.toStringAsFixed(2)}',
//                 style: const TextStyle(
//                   color: Colors.green,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//               if (isTrackStock)
//                 Text(
//                   'Stock: ${availableStock.toInt()}',
//                   style: TextStyle(
//                     color: isOutOfStock ? Colors.red : Colors.grey[700],
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               if (isTrackStock && isOutOfStock)
//                 const Text(
//                   'Sold Out!',
//                   style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
//                 ),
//             ],
//           ),
//         ),
//         if ((isTrackStock && !isOutOfStock) || (!isTrackStock && isOutOfStock))
//           Row(
//             children: [
//               IconButton(
//                 icon: const Icon(Icons.remove_circle_outline),
//                 color: AppColors.primaryDarkColor,
//                 onPressed: () => _updateQuantity(widget.quantity - 1),
//               ),
//               SizedBox(
//                 width: 50,
//                 child: TextField(
//                   controller: _quantityController,
//                   keyboardType: TextInputType.number,
//                   textAlign: TextAlign.center,
//                   decoration: const InputDecoration(
//                     border: OutlineInputBorder(),
//                     contentPadding: EdgeInsets.symmetric(vertical: 8),
//                   ),
//                   onChanged: (value) {
//                     final newQuantity = int.tryParse(value) ?? 0;
//                     _updateQuantity(newQuantity);
//                   },
//                 ),
//               ),
//               IconButton(
//                 icon: const Icon(Icons.add_circle_outline),
//                 color: AppColors.successColor,
//                 onPressed: () => _updateQuantity(widget.quantity + 1),
//               ),
//             ],
//           ),
//         // if (isOutOfStock)
//         //   const Padding(
//         //     padding: EdgeInsets.symmetric(horizontal: 8.0),
//         //     child: Icon(Icons.block, color: Colors.red),
//         //   ),
//       ],
//     ),
//   ),
// );



class OrderConfirmationScreen extends StatelessWidget {
  final String orderId;
  final String orderNumber;
  final double totalAmount;
  final String? invoiceId;        // Optional
  final String? invoiceNumber;
  final int roundedAmount;
  final List<Map<String, dynamic>> cartItems;
  final VoidCallback onDonePressed;


  const OrderConfirmationScreen({
    Key? key,
    required this.orderId,
    required this.orderNumber,
    this.invoiceId,               // ✅ Add this
    this.invoiceNumber,
    required this.totalAmount,
    required this.roundedAmount,
    required this.cartItems,
    required this.onDonePressed,
  }) : super(key: key);


  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final notifier = Provider.of<OrderManagementNotifier>(context, listen: false);
    return WillPopScope(
      onWillPop: () async => false,
      child: PublicScaffold(
        title: 'Order Confirmation',
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Success Image
              Container(
                decoration: BoxDecoration(
                  color: Colors.lightBlue[50],
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.1),
                      blurRadius: 10,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  height: mediaQuery.size.height * 0.25,
                  width: mediaQuery.size.width * 0.7,
                  child: Image.asset(
                    'images/ordersuccess.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Success Message
              Text(
                'Order Confirmed Successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[800],
                ),
              ),
              const SizedBox(height: 8),


              // Order ID
              // Order ID
              Hero(
                tag: 'orderID_$orderId',
                child: Material(
                  type: MaterialType.transparency,
                  child: Text(
                    'Order ID: $orderId',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

// Order Number
//               Text(
//                 'Order No: $orderNumber',
//                 style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//               ),
//               const SizedBox(height: 8),

              // Order Number


              const SizedBox(height: 24),


              // Summary Card
              Card(
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.blue.shade100, width: 1),
                ),
                shadowColor: Colors.blue.withOpacity(0.2),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Text(
                        'ORDER SUMMARY',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[800],
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(height: 1, color: Colors.grey[200]),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Amount',
                            style: TextStyle(fontSize: 16, color: Colors.black),
                          ),
                          Text(
                            '${totalAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          // Text(
                          //   'Rounded Amount: ₹ $roundedAmount',
                          //   style: TextStyle(
                          //     fontSize: 16,
                          //     fontWeight: FontWeight.bold,
                          //     color: Colors.orange[800],
                          //   ),
                          // ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),


              const SizedBox(height: 24),


              // Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[700],
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 2,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => OrderSummaryScreen(
                              orderId: orderId,
                              orderNumber: orderNumber,
                              cartItems: cartItems,
                              customerName: notifier.selectedCustomerDetail['customer_name'] ?? 'N/A',
                            ),
                          ),
                        );
                      },
                      child: const Text(
                        'View Order Details',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.blue[700],
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: Colors.blue[700]!,
                            width: 1.5,
                          ),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.pop(context); // Close dialog
                        onDonePressed(); // Go back to order list
                      },
                      child: Text(
                        'Done',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue[700],
                        ),
                      ),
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




// class ViewItemDetailsScreen extends StatelessWidget {
//   final String orderId;
//   final String orderNumber;
//   final List<Map<String, dynamic>> cartItems;
//
//   const ViewItemDetailsScreen({
//     Key? key,
//     required this.orderId,
//     required this.orderNumber,
//     required this.cartItems,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return PublicScaffold(
//       title: 'Order Details',
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               'Order ID: $orderId',
//               style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'Order No: $orderNumber',
//               style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//             ),
//             const SizedBox(height: 20),
//             const Text(
//               'Ordered Items',
//               style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//             ),
//             const Divider(),
//             Expanded(
//               child: ListView.builder(
//                 itemCount: cartItems.length,
//                 itemBuilder: (context, index) {
//                   final item = cartItems[index];
//                   final itemName = item['item_name'];
//                   final quantity = item['quantity'];
//                   final price = double.tryParse(item['selling_price'].toString()) ?? 0.0;
//                   final total = price * quantity;
//                   return ListTile(
//                     title: Text(itemName),
//                     subtitle: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text('Quantity: $quantity'),
//                         Text('Price: Rs ${price.toStringAsFixed(2)}'),
//                       ],
//                     ),
//                     trailing: Text('Total: Rs ${total.toStringAsFixed(2)}'),
//                   );
//                 },
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }


class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});


  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}


class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  late Future<void> _loadOrdersFuture;


  @override
  void initState() {
    super.initState();
    _loadOrdersFuture = context.read<OrderManagementNotifier>().loadOrders();
  }


  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<OrderManagementNotifier>();
    return PublicScaffold(
      title: 'Recent Orders',
      body: FutureBuilder(
        future: _loadOrdersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (notifier.errorMessage != null) {
            return Center(child: Text(notifier.errorMessage!));
          } else if (notifier.orders.isEmpty) {
            return const Center(child: Text('No orders found.'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              await notifier.loadOrders();
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: notifier.orders.length,
              itemBuilder: (context, index) {
                final order = notifier.orders[index];
                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Order No: ${order['order_number']}",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(
                              "Rs ${double.tryParse(order['total_amount'].toString())?.toStringAsFixed(2) ?? '0.00'}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text("Customer: ${order['customer_name']}"),
                        Text("Phone: ${order['customer_phone']}"),
                        Text("Date: ${DateFormat('yyyy-MM-dd').format(DateTime.parse(order['created_at']))}"),
                        const SizedBox(height: 4),
                        const SizedBox(height: 6),
                        Text("Delivery Status: ${order['delivery_status']}"),
                        Text("Base Amount: Rs ${order['base_amount']}"),
                        Text("Tax: Rs ${order['tax_amount']}"),
                        Text("Paid: Rs ${order['paid_amount']}"),
                        Text("Balance: Rs ${order['balance_amount']}"),
                        Text("Cash: Rs ${order['cash_amount']}"),
                        Text("UPI: Rs ${order['upi_amount']}"),
                        Chip(
                          label: Text(order['payment_status']),
                          backgroundColor: order['payment_status'] == 'Pending'
                              ? Colors.orange.shade200
                              : Colors.green.shade200,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}


// Assuming PublicScaffold and OrderManagementNotifier are defined elsewhere
class OrderDetailsPage extends StatelessWidget {
  final List<Map<String, dynamic>> orderItems;
  final bool showFloatingButton;

  const OrderDetailsPage({
    Key? key,
    required this.orderItems,
    this.showFloatingButton = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final hasDeliverableItems = orderItems.any((item) {
      final balanceQty = double.tryParse(item['balance_quantity'].toString()) ?? 0.0;
      return balanceQty > 0;
    });
    return PublicScaffold(
      title: 'Order Details',
      body: Padding(
        padding: const EdgeInsets.all(0.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order Info Section
            if (orderItems.isNotEmpty)
              _buildInfoContainer(
                icon: Icon(Icons.shopping_cart_outlined, color: Colors.blue.shade600),
                title: "Order Information",
                children: [
                  _buildDetailRow("Order No  :", "${orderItems[0]['order_number'] ?? 'N/A'}"),
                  _buildDetailRow("Customer:", "${orderItems[0]['customer_name'] ?? 'N/A'}"),
                ],
              ),

            // Items Section Title
            _buildSectionTitle("Ordered Items"),

            // Items List
            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: orderItems.length,
                itemBuilder: (context, index) {
                  final item = orderItems[index];
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    padding: const EdgeInsets.all(0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item['item_name'] ?? 'N/A',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                  color: Colors.grey[800],
                                ),
                              ),
                            ),
                            // IconButton(
                            //   icon: Icon(
                            //     Icons.edit,
                            //     color: Colors.blue.shade600,
                            //     size: 20,
                            //   ),
                            //   onPressed: () async {
                            //     final result = await Navigator.push(
                            //       context,
                            //       MaterialPageRoute(
                            //         builder: (context) => EditItemPage(
                            //           itemName: item['item_name'] ?? 'Unknown Item',
                            //           initialQuantity:
                            //           double.tryParse(item['order_quantity'].toString()) ?? 0.0,
                            //         ),
                            //       ),
                            //     );
                            //
                            //     // Handle the updated quantity here
                            //     if (result != null && result is double) {
                            //       ScaffoldMessenger.of(context).showSnackBar(
                            //         SnackBar(
                            //             content: Text("Updated quantity to ${result.toString()}")),
                            //       );
                            //
                            //       // You can also call an API or update state here
                            //     }
                            //   },
                            // ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow("Ordered Qty       :", "${item['order_quantity'] ?? '0'}"),
                        _buildDetailRow("Delivered Qty     :", "${item['delivered_quantity'] ?? '0'}"),
                        _buildDetailRow("Balance Qty       :", "${item['balance_quantity'] ?? '0'}"),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: hasDeliverableItems
          ? FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DeliveryScreen(orderItems: orderItems),
            ),
          );
          if (result == true) {
            final notifier = context.read<OrderManagementNotifier>();
            await notifier.loadOrders(); // Reload orders immediately
          }
        },
        label: const Text('Proceed to Delivery'),
        icon: const Icon(Icons.local_shipping),
      )
          : null,
    );
  }
}

// Reusable info container for sections like Order & Customer
Widget _buildInfoContainer({
  required Icon icon,
  required String title,
  required List<Widget> children,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
    margin: const EdgeInsets.only(bottom: 24),
    decoration: BoxDecoration(
      color: Colors.white38,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: Colors.black,
        width: 0.5,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.06),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.blue.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...children.map((child) => Padding(
          padding: const EdgeInsets.only(left: 32),
          child: child,
        )),
      ],
    ),
  );
}

TextStyle _boldStyle({double fontSize = 16, Color color = Colors.black}) {
  return TextStyle(
    fontWeight: FontWeight.bold,
    fontSize: fontSize,
    color: color,
  );
}

Widget _buildSectionTitle(String title) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 0, top: 16),
    child: Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 19,
        color: Colors.grey[800],
      ),
    ),
  );
}

Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4.0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 15, color: Colors.grey[600])),
        Text(
          value,
          style: isBold
              ? _boldStyle(fontSize: 15)
              : TextStyle(fontSize: 15, color: Colors.black87),
        ),
      ],
    ),
  );
}



// edit_item_page.dart

//
// class EditItemPage extends StatefulWidget {
//   final String itemName;
//   final double initialQuantity;
//
//   const EditItemPage({
//     Key? key,
//     required this.itemName,
//     required this.initialQuantity,
//   }) : super(key: key);
//
//   @override
//   State<EditItemPage> createState() => _EditItemPageState();
// }
//
// class _EditItemPageState extends State<EditItemPage> {
//   late double _quantity;
//
//   @override
//   void initState() {
//     super.initState();
//     _quantity = widget.initialQuantity;
//   }
//
//   void _increment() {
//     setState(() {
//       _quantity++;
//     });
//   }
//
//   void _decrement() {
//     if (_quantity > 0) {
//       setState(() {
//         _quantity--;
//       });
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return PublicScaffold(
//
//         title: ("Edit Quantity"),
//         // actions: [
//         //   TextButton(
//         //     onPressed: () {
//         //       Navigator.pop(context, _quantity);
//         //     },
//         //     child: const Text("Save", style: TextStyle(color: Colors.white)),
//         //   )
//         // ],
//
//       body: Padding(
//         padding: const EdgeInsets.all(20.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               "Item: ${widget.itemName}",
//               style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//             ),
//             const SizedBox(height: 20),
//             const Text("Quantity"),
//             const SizedBox(height: 10),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 IconButton(onPressed: _decrement, icon: const Icon(Icons.remove)),
//                 Container(
//                   width: 60,
//                   alignment: Alignment.center,
//                   child: Text(
//                     "$_quantity",
//                     style: const TextStyle(fontSize: 20),
//                   ),
//                 ),
//                 IconButton(onPressed: _increment, icon: const Icon(Icons.add)),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }


class ItemSelectionScreen extends StatefulWidget {
  final OrderManagementNotifier notifier;

  const ItemSelectionScreen({Key? key, required this.notifier}) : super(key: key);

  @override
  State<ItemSelectionScreen> createState() => _ItemSelectionScreenState();
}

class _ItemSelectionScreenState extends State<ItemSelectionScreen> {
  String combinedSearchQuery = '';

  @override
  void initState() {
    super.initState();
    // Load all items using the adapted loadInventory logic
    widget.notifier.loadInventory(context);
  }

  @override
  Widget build(BuildContext context) {
    final notifier = widget.notifier;

    return PublicScaffold(
      title: 'Select Items',
      body: Column(
        children: [
          // Search Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 1),
            child: SearchField(
hintText: 'Search by Item or Category or SKU'.tr,
              backgroundColor: Colors.white,
              borderColor: Colors.blueGrey,
              borderRadius: 13.0,
              onChanged: (value) {
                setState(() {
                  combinedSearchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Consumer<OrderManagementNotifier>(
              builder: (context, notifier, _) {
                if (notifier.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (notifier.items.isEmpty) {
                  return const Center(child: Text('No items available'));
                }
                return Column(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final filteredItems = notifier.items
                              .where((item) => item['is_track_stock'] == 'Y')
                              .where((item) {
                            final query = combinedSearchQuery;
                            if (query.isEmpty) return true;

                            final isNumericQuery = RegExp(r'^\d+$').hasMatch(query);
                            if (isNumericQuery) {
                              final sku = (item['sku'] ?? '').toString();
                              return sku == query;
                            } else {
                              final itemName = (item['item_name'] ?? '').toString().toLowerCase();
                              final categoryName = (item['category_name'] ?? '').toString().toLowerCase();
                              return itemName.contains(query) || categoryName.contains(query);
                            }
                          })
                              .toList();

                          if (filteredItems.isEmpty) {
                            return NoDataFoundScreen(
                              imagePath: null,
                              title: "No Stock Found",
                              message: "No stock items available for selection.",
                            );
                          }

                          return ListView.builder(
                            itemCount: filteredItems.length,
                            itemBuilder: (context, index) {
                              final item = filteredItems[index];
                              final id = item['item_id'].toString();
                              final cartItem = notifier.cartItems.firstWhere(
                                    (cartItem) => cartItem['item_id'].toString() == id,
                                orElse: () => {},
                              );
                              final quantityInCart = cartItem.isNotEmpty ? cartItem['quantity'] as num : 0;
                              return _ItemRow(
                                item: item,
                                quantity: quantityInCart,
                                onQuantityChanged: (newQuantity) {
                                  setState(() {
                                    if (newQuantity > 0) {
                                      if (quantityInCart == 0) {
                                        notifier.addToCart(item);
                                      }
                                      notifier.updateCartItemQuantity(item['item_id'].toString(), newQuantity);
                                    } else {
                                      notifier.removeFromCart(item['item_id'].toString());
                                    }
                                  });
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                    // Add Save Button at the bottom using CommonButton
                    if (notifier.cartItems.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: CommonButton(
                          text: 'Save Items',
                          onPressed: () async {
                            Navigator.pop(context, notifier.cartItems);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Items saved successfully'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                            return;
                          },
                          backgroundColor: AppColors.primaryDarkColor,
                          textColor: Colors.white,
                          textStyle: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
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

class DeliveryScreen extends StatefulWidget {
  final List<Map<String, dynamic>> orderItems;

  const DeliveryScreen({Key? key, required this.orderItems}) : super(key: key);

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  late List<Map<String, dynamic>> deliveredItems;
  late TextEditingController deliveryNoteController;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    // Initialize delivered quantities to match ordered quantities
    deliveredItems = widget.orderItems
        .where((item) {
      final balanceQuantity = double.tryParse(item['balance_quantity'].toString()) ?? 0;
      return balanceQuantity > 0;
    })
        .map((item) {
      final balanceQuantity = double.tryParse(item['balance_quantity'].toString()) ?? 0;
      final itemId = item['item_id'] ?? 0;
      final stockUnitType = item['stock_unit_data_type']?.toString() ?? 'integer';

      // Initialize with the full balance quantity
      final initializedItem = {
        "item_id": itemId,
        "delivered_quantity": balanceQuantity,
        "stock_unit_type": stockUnitType,
        "max_decimal_places": stockUnitType == 'decimal' ? 4 : 0,
      };

      if (kDebugMode) debugPrint("Initialized Item: $initializedItem");
      return initializedItem;
    }).toList();

    deliveryNoteController = TextEditingController(text: "");
  }

  @override
  void dispose() {
    deliveryNoteController.dispose();
    super.dispose();
  }

  void _updateDeliveredQuantity(int index, num newQuantity) {
    setState(() {
      deliveredItems[index]['delivered_quantity'] = newQuantity;
    });
  }

  Future<void> _submitDelivery(BuildContext context) async {
    final loginData = await SessionStorageService.getUserInfo();
    if (loginData?.branchId == null || loginData?.userId == null) {
      ToastificationService.showToast(
        description: 'Invalid session data',
        type: ToastType.warning,
      );
      return;
    }

    // Validate delivered items before submission
    bool isValid = true;
    String errorMessage = "";

    // Check each item for validity
    for (var item in deliveredItems) {
      final itemId = item['item_id'];
      final deliveredQuantity = item['delivered_quantity'];
      final stockUnitType = item['stock_unit_type'];
      final maxDecimalPlaces = item['max_decimal_places'] ?? 0;

      if (itemId == null || itemId == 0) {
        isValid = false;
        errorMessage = "One or more items have an invalid item ID.";
        break;
      }

      if (deliveredQuantity == null || deliveredQuantity < 0) {
        isValid = false;
        errorMessage = "Delivered quantity cannot be negative.";
        break;
      }

      // Validate decimal places for decimal items
      if (stockUnitType == 'decimal') {
        final quantityStr = deliveredQuantity.toString();
        if (quantityStr.contains('.')) {
          final decimalPlaces = quantityStr.split('.')[1].length;
          if (decimalPlaces > maxDecimalPlaces) {
            isValid = false;
            errorMessage = "Maximum $maxDecimalPlaces decimal places allowed for this item.";
            break;
          }
        }
      }
    }

    if (!isValid) {
      ToastificationService.showToast(
        description: errorMessage,
        type: ToastType.danger,
      );
      return;
    }

    // Ensure at least one item is delivered
    final totalDelivered = deliveredItems.fold<double>(
      0,
          (sum, item) => sum + (item['delivered_quantity'] as num).toDouble(),
    );

    if (totalDelivered <= 0) {
      ToastificationService.showToast(
        description: 'Please deliver at least one item.',
        type: ToastType.warning,
      );
      return;
    }

    // Prepare payload
    final String deliveryNote = deliveryNoteController.text.trim();

    // Construct payload dynamically
    final payload = {
      "order_id": int.tryParse(
          widget.orderItems.first['order_id']?.toString() ?? '0') ?? 0,
      "delivered_items": deliveredItems
          .where((item) => (item['delivered_quantity'] as num).toDouble() > 0)
          .map((item) {
        return {
          "item_id": item['item_id'],
          "delivered_quantity": item['delivered_quantity'],
        };
      }).toList(),

      "delivery_note": deliveryNote.isNotEmpty ? deliveryNote : "null",
      "branch_id": loginData!.branchId,
      "user_id": loginData.userId,
    };

    if (kDebugMode) debugPrint("Submitting Delivery Payload: $payload");

    try {
      setState(() => isLoading = true);

      final response = await Provider.of<OrderManagementNotifier>(
          context, listen: false)
          .createDelivery(payload);

      if (response['success'] == true) {
        ToastificationService.showToast(
          description: 'Delivery submitted successfully!',
          type: ToastType.success,
        ); // Trigger a reload of the order details
        await Future.delayed(const Duration(seconds: 1));
        await Provider.of<OrderManagementNotifier>(
            context, listen: false).getOrderDetails(payload['order_id'].toString() ?? '');
        Navigator.pop(context, true); // Pass `true` to indicate success
      }
      else {
        throw Exception(response['message'] ?? 'Failed to submit delivery');
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error submitting delivery: $e',
        type: ToastType.danger,
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: "Deliver Items",
      body: Padding(
        padding: const EdgeInsets.all(2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Enter Delivered Quantities",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: ListView.builder(
                itemCount: deliveredItems.length,
                itemBuilder: (context, index) {
                  final item = deliveredItems[index];
                  final orderItem = widget.orderItems.firstWhere(
                        (oi) => oi['item_id'] == item['item_id'],
                    orElse: () => {},
                  );

                  if (orderItem.isEmpty) return SizedBox();

                  final itemName = orderItem['item_name'];
                  final orderedQty = double.tryParse(orderItem['order_quantity'].toString()) ?? 0;
                  final deliveredQty = (item['delivered_quantity'] as num).toDouble();
                  final stockUnitType = item['stock_unit_type'] ?? 'integer';
                  final isDecimal = stockUnitType == 'decimal';
                  final maxDecimalPlaces = item['max_decimal_places'] ?? 4;
                  // Get balance quantity from payload
                  final balanceQty = double.tryParse(orderItem['balance_quantity'].toString()) ?? 0;

                  return ListTile(
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          itemName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          "Ordered: ${isDecimal ? orderedQty.toStringAsFixed(maxDecimalPlaces) : orderedQty.toInt()}",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.remove_circle_outline,
                                color: deliveredQty > 0
                                    ? AppColors.primaryDarkColor
                                    : Colors.grey,
                              ),
                              onPressed: deliveredQty > 0
                                  ? () {
                                double newValue = deliveredQty - (isDecimal ? 0.1 : 1);
                                if (newValue < 0) newValue = 0;
                                _updateDeliveredQuantity(index, newValue);
                              }
                                  : null,
                            ),

                            // Quantity display and edit button
                            GestureDetector(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (context) {
                                    final controller = TextEditingController(
                                        text: deliveredQty.toStringAsFixed(isDecimal ? maxDecimalPlaces : 0)
                                    );

                                    return AlertDialog(
                                      title: Text("Edit Quantity"),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text("Item: $itemName"),
                                          SizedBox(height: 16),
                                          isDecimal
                                              ? NumericInputField(
                                            controller: controller,
                                            label: "Delivered Quantity",
                                            isDefaultOpenKeyboard: true,
                                          )
                                              : IntegerInputField(
                                            controller: controller,
                                            label: "Delivered Quantity",
                                            isDefaultOpenKeyboard: true,
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context),
                                          child: Text("Cancel"),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            final newValue = isDecimal
                                                ? double.tryParse(controller.text) ?? deliveredQty
                                                : int.tryParse(controller.text)?.toDouble() ?? deliveredQty;
                                            _updateDeliveredQuantity(index, newValue);
                                            Navigator.pop(context);
                                          },
                                          child: Text("Save"),
                                        ),
                                      ],
                                    );
                                  },
                                );
                              },
                              child: Container(
                                width: 80,
                                alignment: Alignment.center,
                                child: Text(
                                  isDecimal
                                      ? deliveredQty.toStringAsFixed(maxDecimalPlaces)
                                      : deliveredQty.toInt().toString(),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                            IconButton(
                              icon: Icon(
                                Icons.add_circle_outline,
                                color: deliveredQty < orderedQty
                                    ? AppColors.successColor
                                    : Colors.grey,
                              ),
                              onPressed: deliveredQty < orderedQty
                                  ? () {
                                double newValue = deliveredQty + (isDecimal ? 0.1 : 1);
                                if (newValue > orderedQty) newValue = orderedQty;
                                _updateDeliveredQuantity(index, newValue);
                              }
                                  : null,
                            ),
                          ],
                        ),
                        // Show partial delivery message if needed
                        if (deliveredQty < orderedQty && deliveredQty > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              'Partially delivered: ${(orderedQty - deliveredQty).toStringAsFixed(isDecimal ? maxDecimalPlaces : 0)} remaining',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.orange,
                              ),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              padding:
                              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: balanceQty == 0
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                "${balanceQty.toStringAsFixed(isDecimal ? maxDecimalPlaces : 0)} left",
                                style: TextStyle(
                                  color:
                                  balanceQty == 0 ? Colors.green : Colors.orange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (isDecimal)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              'Unit: ${orderItem['stock_unit_name'] ?? 'kg'}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: deliveryNoteController,
              decoration: const InputDecoration(
                labelText: "Delivery Note (Optional)",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 8),
            CommonButton(
              text: "Submit Delivery",
              onPressed: () => _submitDelivery(context),
              backgroundColor: AppColors.primaryDarkColor,
              textColor: Colors.white,
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            )
          ],
        ),
      ),
    );
  }
}


class OrderSummaryScreen extends StatelessWidget {
  final String orderId;
  final String orderNumber;
  final List<Map<String, dynamic>> cartItems;
  final String customerName;


  const OrderSummaryScreen({
    Key? key,
    required this.orderId,
    required this.orderNumber,
    required this.cartItems,
    required this.customerName,
  }) : super(key: key);


  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: 'Order Summary',
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Section
            // _buildTitleSection(),


            // Order Information Section
            _buildOrderInfoSection(orderId, orderNumber, customerName),


            // Ordered Items Section
            _buildOrderedItemsSection(cartItems),
          ],
        ),
      ),
    );
  }


  // Title Section
  // Widget _buildTitleSection() {
  //   return Container(
  //     alignment: Alignment.center,
  //     margin: const EdgeInsets.symmetric(vertical: 20),
  //     // child: Text(
  //     //   'Order Summary',
  //     //   style: TextStyle(
  //     //     fontSize: 24,
  //     //     fontWeight: FontWeight.bold,
  //     //     color: Colors.blue[800],
  //     //   ),
  //     // ),
  //   );
  // }


  // Order Information Section
  Widget _buildOrderInfoSection(String orderId, String orderNumber, String customerName) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Order Information'),
            const SizedBox(height: 10),
            _buildDetailRow('Order ID:', orderId),
            _buildDetailRow('Order Number:', orderNumber),
            _buildDetailRow('Customer Name:', customerName),
          ],
        ),
      ),
    );
  }


  // Ordered Items Section
  Widget _buildOrderedItemsSection(List<Map<String, dynamic>> cartItems) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cartItems.length,
      itemBuilder: (context, index) {
        final item = cartItems[index];
        final itemName = item['item_name'] ?? 'N/A';
        final orderQuantity = item['quantity'].toString();
        final deliveredQuantity = '0'; // Default value, can be updated dynamically
        final balanceQuantity = orderQuantity; // Balance is initially equal to order quantity


        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader('Item ${index + 1}'),
                const SizedBox(height: 10),
                _buildDetailRow('Item Name:', itemName),
                _buildDetailRow('Order Quantity:', orderQuantity),
                _buildDetailRow('Delivered Quantity:', deliveredQuantity),
                _buildDetailRow('Balance Quantity:', balanceQuantity),
              ],
            ),
          ),
        );
      },
    );
  }


  // Section Header
  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.blue[700],
      ),
    );
  }


  // Detail Row
  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            '$label ',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black,
            ),
          ),
        ),
      ],
    );
  }
}




class SelectCustomerForOrderScreen extends StatefulWidget {
  final Function(Map<String, dynamic>) onCustomerSelected;
  final String appBarTitle; // New parameter
  const SelectCustomerForOrderScreen({
    Key? key,
    required this.onCustomerSelected,
    this.appBarTitle = "Select Customer to Sale", // Default value
  }) : super(key: key);


  @override
  _SelectCustomerForOrderScreenState createState() =>
      _SelectCustomerForOrderScreenState();
}


class _SelectCustomerForOrderScreenState
    extends State<SelectCustomerForOrderScreen> {
  bool isLoading = false;
  String filterQuery = "";


  @override
  void initState() {
    super.initState();
    loadInit();
  }


  Future<void> loadInit() async {
    final customerNotifier =
    Provider.of<CustomerNotifier>(context, listen: false);
    setState(() {
      isLoading = true;
    });
    await customerNotifier.loadCustomers();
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
    customer['mobile_number']
        .toString()
        .toLowerCase()
        .contains(filterQuery.trim().toLowerCase()) ||
        customer['customer_name']
            .toString()
            .toLowerCase()
            .contains(filterQuery.trim().toLowerCase()))
        .toList();
    return PublicScaffold(
      isOfflineScreen: true,
      isLoading: isLoading,
      title: widget.appBarTitle,
      body: Column(
        children: [
          // Filter/Search bar
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: (query) {
                setState(() {
                  filterQuery = query;
                });
              },
              decoration: InputDecoration(
                labelText: 'Search by Name or Mobile Number',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filteredCustomers.length,
              itemBuilder: (context, index) {
                final customer = filteredCustomers[index];
                return GestureDetector(
                  onTap: () {
                    // You can pass the selected customer to another screen or use it here
                    // Navigator.pop(context, customer); // Example: Go back with selected customer
                  },
                  child: CustomerCard(
                      customer: customer,
                      onEdit: () {
                        showCustomerDialog(context, customer, select: true);
                      },
                      onDelete: () {
                        showDialog(
                          context: context,
                          builder: (context) {
                            return CustomConfirmationDialog(
                              title: 'Delete Customer',
                              content:
                              'Are you sure you want to delete this customer?',
                              confirmText: 'Delete',
                              cancelText: 'Cancel',
                              onConfirm: () async {
                                setState(() {
                                  isLoading = true;
                                });
                                await customerNotifier.deleteCustomer(
                                    customer['customer_id']);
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
                      isSelect: true, // Show radio button
                      isSelected: customer['customer_id'] ==
                          customerNotifier.selectCustomerToSale['customer_id'],
                      onSelect: (selected) {
                        if (selected == true) {
                          widget.onCustomerSelected(customer); // Pass only the selected customer
                        }
                      }
                  ),
                );
              },
            ),
          ),
          // Show the "Okay" button only when a customer is selected
          // if (customerNotifier.selectCustomerToSale['customer_id'] != null)
          //   Padding(
          //     padding: const EdgeInsets.all(16.0),
          //     child: SmallButton(
          //       onPressed: () async{
          //         // Call the callback function to pass the selected customer
          //
          //         // Navigator.pop(context); // Optionally, pop the screen after selecting
          //       },
          //       text:'Okay'
          //     ),
          //   ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryDarkColor,
        child: Icon(Icons.add, color: Colors.white),
        onPressed: () =>
            showCustomerDialog(context, {}, select: true),
      ),
    );
  }
}


Future<void> showCustomerDialog(
    BuildContext context, Map<String, dynamic> customer,
    {bool select = false}) async {
  final customerNotifier =
  Provider.of<CustomerNotifier>(context, listen: false);
  final priceMasterNotifier =
  Provider.of<PriceMasterNotifier>(context, listen: false);
  final _formKey = GlobalKey<FormState>();
  final nameController =
  TextEditingController(text: customer['customer_name']);
  final emailController =
  TextEditingController(text: customer['email_address']);
  final mobileController =
  TextEditingController(text: customer['mobile_number']);
  final addressController =
  TextEditingController(text: customer['customer_address']);
  String pricePack = customer['price_pack'] != null
      ? customer['price_pack'].toString()
      : "";
  String? branchId = customer['branch_id']?.toString();
  final content = Form(
    key: _formKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomTextField2(
          controller: nameController,
          labelText: "Customer Name",
          validator: (value) =>
          value?.isEmpty == true ? 'Name is required' : null,
        ),
        CustomTextField2(
          controller: emailController,
          labelText: "Email Address",
          keyboardType: TextInputType.emailAddress,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return null;
              // return 'Email address is required';
            } else if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$')
                .hasMatch(value)) {
              return 'Enter a valid email address';
            }
            return null;
          },
        ),
        CustomTextField2(
          controller: mobileController,
          labelText: "Mobile Number",
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Mobile number is required';
            } else if (!RegExp(r'^\d{10}$').hasMatch(value)) {
              return 'Enter a valid 10-digit mobile number';
            }
            return null;
          },
        ),
        CustomTextField2(
          controller: addressController,
          labelText: "Address",
        ),
        CustomDropdown(
          labelText: "Select Price Pack",
          value: pricePack,
          items: [
            {"id": "", "name": 'Default Price'.toUpperCase()},
            ...priceMasterNotifier.priceMasterList.map(
                  (role) {
                return {
                  "id": "${role['price_master_id'].toString()}",
                  "name":
                  "${role['price_master_name'].toUpperCase()}"
                };
              },
            ).toList()
          ],
          onChanged: (value) {
            // setState(() {
            pricePack = value!;
            // });
          },
        ),
      ],
    ),
  );
  final actions = [
    TextButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text("Cancel"),
    ),
    SmallButton(
      onPressed: () async {
        if (_formKey.currentState?.validate() ?? false) {
          final customerData = {
            "customerId": customer['customer_id'],
            "customer_name": nameController.text,
            "email_address": emailController.text.isEmpty
                ? null
                : emailController.text,
            "mobile_number": mobileController.text.isEmpty
                ? null
                : mobileController.text,
            "customer_address": addressController.text.isEmpty
                ? null
                : addressController.text,
            "price_pack": pricePack.isEmpty ? null : pricePack,
            "branch_id": branchId,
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
        title: customer.isEmpty ? 'add_customer'.tr : "Edit Customer",
        content: content,
        actions: actions,
      );
    },
  );
}


void _showCustomerDetails(
    BuildContext context, Map<String, dynamic> customer) {
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.person, color: AppColors.primaryDarkColor),
            const SizedBox(width: 8),
            const Text("Customer Details",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _detailRow("Name", customer['customer_name']),
            _detailRow("Email", customer['email_address']),
            _detailRow("Mobile", customer['mobile_number']),
            _detailRow("Address", customer['customer_address']),
            _detailRow("Price Pack", customer['price_master_name']),
          ],
        ),
        actions: [
          ElevatedButton.icon(
            icon: const Icon(Icons.close, size: 16),
            label: const Text("Close"),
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
        Text("$label: ",
            style: TextStyle(fontWeight: FontWeight.bold)),
        Expanded(child: Text(value != null ? value : 'N/A')),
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
  final ValueChanged<bool?>? onSelect; // Callback when the radio button is selected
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


  @override
  Widget build(BuildContext context) {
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
              CircleAvatar(
                backgroundColor: Colors.blueGrey,
                child: Text(
                  (customer['customer_name']?[0] ?? ''),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 8),
              // Customer details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (customer['customer_name'] ?? 'Customer Name'),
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
                    const SizedBox(height: 4),
                    Text(
                      (customer['mobile_number'] ?? 'Mobile No'),
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected! && isSelect
                            ? Colors.white // Highlight color when selected
                            : Colors.grey,
                      ),
                      maxLines: 1,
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
                  onChanged: onSelect, // Update the selected customer in the parent widget
                ),
              if (!isSelect)
              // Action Buttons (View, Edit, Delete)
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
    customerNotifier.selectCustomer(
        customerNotifier.selectCustomerToSale['customer_id']);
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
        builder: (context) => SelectCustomerForOrderScreen(
          onCustomerSelected: (selectedCustomer) {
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
                      'Customer Name',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  customerNotifier.selectCustomerToSale['mobile_number'] ??
                      'Mobile Number',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Outstanding: ${customerNotifier.selectCustomerToSale['total_outstanding_balance']}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primaryDarkColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (customerNotifier.selectCustomerToSale['price_pack'] != null &&
                    customerNotifier.selectCustomerToSale['price_master_status'] ==
                        'Y') ...[
                  const SizedBox(height: 4),
                  Text(
                    'Price Pack: ${customerNotifier.selectCustomerToSale['price_master_name']}',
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
              if (widget.showEdit)
                TextButton(
                  onPressed: _changeCustomer,
                  child: const Text(
                    'Change',
                    style: TextStyle(color: Colors.blue),
                  ),
                ),
              if (widget.showRemove)
                TextButton(
                  onPressed: _removeCustomer,
                  child: const Text(
                    'Remove',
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


class NumericInputField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final double? height;
  final Function(num)? onSubmit;
  bool isDefaultOpenKeyboard;

  NumericInputField({
    Key? key,
    required this.controller,
    required this.label,
    this.height=null,
    this.onSubmit,
    this.isDefaultOpenKeyboard=false
  }) : super(key: key);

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
          controller: widget.controller,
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
        if(widget.label.isNotEmpty)
          ...[ Text(widget.label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(height: 5),],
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
                  widget.controller.text.isEmpty ? "0" : widget.controller.text,
                  style: TextStyle(fontSize: isTablet ? 16 : 14, fontWeight: FontWeight.bold),
                ),
              ),
            )

        ),
      ],
    );
  }
}
class NumericKeyboard extends StatefulWidget {
  final TextEditingController controller;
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
    final text = widget.controller.text;

    if (value == ".") {
      if (!text.contains(".")) {
        widget.controller.text += value;
      }
      return;
    }

    if (text.contains(".")) {
      List<String> parts = text.split(".");
      if (parts.length > 1 && parts[1].length >= 4) {
        return; // Limit to 4 decimal places
      }
    }

    widget.controller.text += value;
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
    final text = widget.controller.text;
    if (text.isNotEmpty) {
      widget.controller.text = text.substring(0, text.length - 1);
    }
  }

  void _onClear() {
    setState(() {
      widget.controller.clear();
    });
  }

  void _onSubmit() {
    String text = widget.controller.text;
    if (kDebugMode) print(text);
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
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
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
                    "Back",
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
                  child: Text("Clear",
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
                  child: Text("Save", style: TextStyle(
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
}
class IntegerInputField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final double? height;
  final Function(int)? onSubmit;
  bool isDefaultOpenKeyboard;

  IntegerInputField({
    Key? key,
    required this.controller,
    required this.label,
    this.height =null,
    this.onSubmit,
    this.isDefaultOpenKeyboard=false,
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
          controller: widget.controller,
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
          Text(widget.label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                child:
                Text(
                  widget.controller.text.isEmpty ? "0" : widget.controller.text,
                  style: TextStyle(fontSize: isTablet? 16 : 14, fontWeight: FontWeight.bold),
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
  final TextEditingController controller;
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
    final text = widget.controller.text;

    // Prevent leading zeros (unless it's the only digit)
    if (text == "0") {
      widget.controller.text = value;
      return;
    }

    widget.controller.text += value;
  }

  void _onBackspace() {
    final text = widget.controller.text;
    if (text.isNotEmpty) {
      widget.controller.text = text.substring(0, text.length - 1);
    }
  }

  void _onClear() {
    setState(() {
      widget.controller.clear();
    });
  }

  void _onSubmit() {
    String text = widget.controller.text;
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
                    "Back",
                    style: TextStyle(  fontSize: isTablet ? 16 : 18, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
                    "Clear",
                    style: TextStyle(
                      fontSize: isTablet ? 16 : 18,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
                    "Save",
                    style: TextStyle(
                      fontSize: isTablet ? 16 : 18,
                      color: AppColors.secondaryDarkColor,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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