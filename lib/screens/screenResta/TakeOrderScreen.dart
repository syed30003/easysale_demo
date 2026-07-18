import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Services/apiService.dart';
import '../../Services/storageService.dart';
import '../../Services/toastService.dart';
import '../../config/AppColors.dart';
import '../../config/apiConfig.dart';
import '../../widgets/CommonWidget.dart';

class TakeOrderNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<dynamic> categories = [];
  List<dynamic> items = [];
  List<Map<String, dynamic>> cartItems = [];
  bool isLoading = false;
  String? errorMessage;
  dynamic selectedCategoryId;
  String? customerGroupId;

  Future<void> loadCategories() async {
    try {
      isLoading = true;
      notifyListeners();
      final response = await _apiService.get(endpoint: ApiBath.getCategories);
      categories =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      if (categories.isNotEmpty) {
        selectedCategoryId = categories[0]['category_id'];
      }
      errorMessage = null;
    } catch (e) {
      errorMessage = 'Error loading categories: $e';
      ToastificationService.showToast(
          description: errorMessage!, type: ToastType.danger);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setQuantity(String itemId, int quantity) {
    final index = cartItems.indexWhere((cartItem) => cartItem['item_id'].toString() == itemId);
    if (index != -1) {
      if (quantity <= 0) {
        cartItems.removeAt(index);
      } else {
        cartItems[index]['quantity'] = quantity;
      }
      notifyListeners();
    }
  }

  Future<void> loadItems({dynamic categoryId}) async {
    try {
      isLoading = true;
      notifyListeners();
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.get(
        endpoint: ApiBath.getInventoryItems,
        queryParameters: {
          'branchId': LoginData?.branchId,
          'categoryId': categoryId ?? selectedCategoryId,
        },
      );
      items = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      errorMessage = null;
    } catch (e) {
      errorMessage = 'Error loading items: $e';
      ToastificationService.showToast(
          description: errorMessage!, type: ToastType.danger);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setSelectedCategory(dynamic categoryId) {
    selectedCategoryId = categoryId;
    loadItems(categoryId: categoryId);
    notifyListeners();
  }

  void addToCart(Map<String, dynamic> item) {
    final index = cartItems.indexWhere((cartItem) =>
    cartItem['item_id'] == item['item_id']);
    if (index != -1) {
      cartItems[index]['quantity'] += 1;
    } else {
      cartItems.add({
        ...item,
        'quantity': 1,
        'taxesList': item['taxes'] ?? [],
        'selling_price': item['selling_price'] ?? 0.0,
        'notes': '', // Initialize notes field
      });
    }
    notifyListeners();
  }

  void removeFromCart(String itemId) {
    cartItems.removeWhere((item) => item['item_id'].toString() == itemId);
    notifyListeners();
  }

  void increaseQuantity(String itemId) {
    final itemIndex = cartItems.indexWhere((item) =>
    item['item_id'].toString() == itemId);
    if (itemIndex >= 0) {
      cartItems[itemIndex]['quantity'] += 1;
      notifyListeners();
    }
  }

  void decreaseQuantity(String itemId) {
    final itemIndex = cartItems.indexWhere((item) =>
    item['item_id'].toString() == itemId);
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

  void updateItemNotes(String itemId, String notes) {
    final itemIndex = cartItems.indexWhere((item) =>
    item['item_id'].toString() == itemId);
    if (itemIndex >= 0) {
      cartItems[itemIndex]['notes'] = notes;
      notifyListeners();
    }
  }

  void clearCart() {
    cartItems.clear();
    notifyListeners();
  }

  double _calculateItemTax(Map<String, dynamic> cartItem) {
    if (cartItem['taxesList'] == null ||
        (cartItem['taxesList'] as List).isEmpty) {
      return 0.0;
    }
    double totalTaxPercentage = (cartItem['taxesList'] as List)
        .fold(0.0, (sum, tax) => sum +
        (double.tryParse(tax['percentage'].toString()) ?? 0.0));
    final price = double.tryParse(cartItem['selling_price'].toString()) ?? 0.0;
    final quantity = cartItem['quantity'] ?? 1;
    return (price * quantity) * (totalTaxPercentage / 100);
  }

  double _calculateItemSubtotal(Map<String, dynamic> cartItem) {
    final price = double.tryParse(cartItem['selling_price'].toString()) ?? 0.0;
    final quantity = cartItem['quantity'] ?? 1;
    return price * quantity;
  }

  double get subtotal =>
      cartItems.fold(0.0, (sum, item) => sum + _calculateItemSubtotal(item));

  double get totalTax =>
      cartItems.fold(0.0, (sum, item) => sum + _calculateItemTax(item));

  double get totalOrderAmount => subtotal + totalTax;

  Future<void> submitOrder() async {
    try {
      if (cartItems.isEmpty) throw Exception(
          'Please add at least one item to place order');
      final loginData = await SessionStorageService.getUserInfo();
      if (loginData == null) throw Exception('User information not available');

      List<Future> orderFutures = [];

      for (var item in cartItems) {
        List<Map<String, dynamic>> taxes = [];
        if (item['taxesList'] != null && item['taxesList'] is List) {
          taxes = (item['taxesList'] as List).map((tax) {
            return {
              'setting_id': tax['setting_id'] ?? 0,
              'tax_name': tax['tax_name'] ?? '',
              'percentage': double.tryParse(tax['percentage'].toString()) ??
                  0.0,
            };
          }).toList();
        }

        final payload = {
          "order_item_id": null,
          "customer_group_id": customerGroupId,
          "item_id": item['item_id'].toString(),
          "quantity": item['quantity'].toString(),
          "taxes": taxes,
          "price_per_qty": item['selling_price'].toString(),
          "selling_price": double.tryParse(item['selling_price'].toString()) ??
              0.0,
          "tax_per_qty": _calculateItemTax(item).toString(),
          "notes": item['notes'] ?? "",
          "branch_id": loginData.branchId.toString(),
          "user_id": loginData.userId.toString()
        };

        orderFutures.add(_apiService.post(
          endpoint: ApiBath.takeOrder,
          data: payload,
          isFormData: false,
        ));
      }

      final responses = await Future.wait(orderFutures);
      for (var response in responses) {
        if (response['success'] != true) {
          throw Exception(response['message'] ?? 'Failed to place order');
        }
      }

      clearCart();
      ToastificationService.showToast(
        description: 'Order placed successfully!',
        type: ToastType.success,
      );
    } catch (e) {
      errorMessage = 'Error placing order: $e';
      ToastificationService.showToast(
          description: errorMessage!, type: ToastType.danger);
      rethrow;
    }
  }
}

class TakeOrderScreen extends StatefulWidget {
  final String customerGroupId;

  const TakeOrderScreen({Key? key, required this.customerGroupId})
      : super(key: key);

  @override
  State<TakeOrderScreen> createState() => _TakeOrderScreenState();
}

class _TakeOrderScreenState extends State<TakeOrderScreen> {
  bool _showOrderSummary = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = context.read<TakeOrderNotifier>();
      notifier.customerGroupId = widget.customerGroupId;
      notifier.loadCategories();
      notifier.loadItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: _showOrderSummary ? 'Order Summary' : 'Take Order',
      body: Consumer<TakeOrderNotifier>(
        builder: (context, notifier, _) {
          return Stack(
            children: [
              Column(
                children: [
                  if (!_showOrderSummary) _buildCategoryTabBar(notifier),
                  Expanded(
                    child: _showOrderSummary
                        ? _buildOrderSummaryScreen(notifier)
                        : _buildItemsGrid(notifier),
                  ),
                ],
              ),
              if (!_showOrderSummary && notifier.cartItems.isNotEmpty)
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: FloatingActionButton(
                    onPressed: () {
                      setState(() {
                        _showOrderSummary = true;
                      });
                    },
                    backgroundColor: AppColors.primaryDarkColor,
                    child: Stack(
                      children: [
                        const Icon(Icons.shopping_cart, color: Colors.white),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              notifier.cartItems.length.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),

                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOrderSummaryScreen(TakeOrderNotifier notifier) {
    return WillPopScope(
      onWillPop: () async {
        setState(() {
          _showOrderSummary = false;
        });
        return false;
      },
      child: Column(
        children: [
          Expanded(
            child: notifier.cartItems.isEmpty
                ? const Center(child: Text('No items added yet'))
                : ListView.builder(
              itemCount: notifier.cartItems.length,
              itemBuilder: (context, index) {
                final item = notifier.cartItems[index];
                return _CartItemTile(
                  item: item,
                  onQuantityChanged: (quantity) =>
                      notifier.setQuantity(item['item_id'].toString(), quantity),
                  onRemove: () =>
                      notifier.removeFromCart(item['item_id'].toString()),
                  onNotesChanged: (notes) =>
                      notifier.updateItemNotes(item['item_id'].toString(), notes),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildTotalRow('Subtotal:', notifier.subtotal),
                _buildTotalRow('Tax:', notifier.totalTax),
                _buildTotalRow('Total:', notifier.totalOrderAmount, isTotal: true),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: notifier.isLoading
                        ? null
                        : () async {
                      try {
                        await notifier.submitOrder();
                        if (mounted) {
                          Navigator.pop(context, true);
                        }
                      } catch (e) {
                        // Error handled by notifier
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryDarkColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: notifier.isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                      'Place Order',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsGrid(TakeOrderNotifier notifier) {
    if (notifier.isLoading && notifier.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (notifier.items.isEmpty) {
      return const Center(child: Text('No items found in this category'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 10,
        mainAxisSpacing: 8,
      ),
      itemCount: notifier.items.length,
      itemBuilder: (context, index) {
        final item = notifier.items[index];
        final cartItem = notifier.cartItems.firstWhere(
              (cartItem) => cartItem['item_id'] == item['item_id'],
          orElse: () => {},
        );
        final quantityInCart = cartItem.isNotEmpty ? cartItem['quantity'] : 0;
        return _ItemCard(
          item: item,
          quantity: quantityInCart,
          onAdd: () => notifier.addToCart(item),
          onQuantityChanged: (quantity) =>
              notifier.setQuantity(item['item_id'].toString(), quantity),
          onIncrease: () => {},
          onDecrease: () => {},
        );
      },
    );
  }

  Widget _buildCategoryTabBar(TakeOrderNotifier notifier) {
    if (notifier.categories.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: notifier.categories.length,
        itemBuilder: (context, index) {
          final category = notifier.categories[index];
          final isSelected = notifier.selectedCategoryId == category['category_id'];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ChoiceChip(
              label: Text(
                category['category_name'] ?? 'Unknown',
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) notifier.setSelectedCategory(category['category_id']);
              },
              selectedColor: AppColors.primaryDarkColor,
              backgroundColor: Colors.grey[200],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTotalRow(String label, double amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 18 : 16,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            'Rs ${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: isTotal ? 18 : 16,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal ? AppColors.primaryDarkColor : Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final ValueChanged<int> onQuantityChanged;

  const _ItemCard({
    Key? key,
    required this.item,
    required this.quantity,
    required this.onAdd,
    required this.onIncrease,
    required this.onDecrease,
    required this.onQuantityChanged,
  }) : super(key: key);

  @override
  __ItemCardState createState() => __ItemCardState();
}

class __ItemCardState extends State<_ItemCard> {
  late TextEditingController _quantityController;
  late int _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = widget.quantity;
    _quantityController = TextEditingController(text: _quantity.toString());
  }

  @override
  void didUpdateWidget(covariant _ItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quantity != widget.quantity) {
      _quantity = widget.quantity;
      _quantityController.text = _quantity.toString();
    }
  }

  void _updateQuantity(int newQuantity) {
    if (newQuantity < 0) return;
    setState(() {
      _quantity = newQuantity;
      _quantityController.text = newQuantity.toString();
    });
    widget.onQuantityChanged(newQuantity);
  }

  @override
  Widget build(BuildContext context) {
    final price = double.tryParse(widget.item['selling_price'].toString()) ?? 0.0;
    final availableStock = double.tryParse(widget.item['stock_quantity']?.toString() ?? '0') ?? 0.0;
    final isTrackStock = widget.item['is_track_stock'] == "Y";
    final isOutOfStock = isTrackStock && availableStock <= 0;
    final imageUrl = widget.item['image_url'] ?? '';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image at the top
              Container(
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  color: Colors.grey[200],
                  image: imageUrl.isNotEmpty
                      ? DecorationImage(
                    image: NetworkImage(imageUrl),
                    fit: BoxFit.cover,
                  )
                      : null,
                ),
                child: imageUrl.isEmpty
                    ? const Center(child: Icon(Icons.fastfood, size: 50, color: Colors.grey))
                    : null,
              ),

              // Item details
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item['item_name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rs ${price.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: Colors.green[800],
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    if (isTrackStock)
                      Text(
                        'Stock: ${availableStock.toInt()}',
                        style: TextStyle(
                          color: isOutOfStock ? Colors.red : Colors.grey,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),

              // Add to cart button or quantity controls
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                child: _quantity > 0
                    ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: () => _updateQuantity(_quantity - 1),
                      padding: EdgeInsets.zero,
                    ),
                    Container(
                      width: 30,
                      child: Text(
                        _quantity.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () => _updateQuantity(_quantity + 1),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                )
                    : ElevatedButton(
                  onPressed: isOutOfStock ? null : widget.onAdd,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    backgroundColor: AppColors.primaryDarkColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  child: const Text(
                    'ADD',
                    style: TextStyle(fontSize: 12, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),

          if (isOutOfStock)
            Container(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  'SOLD OUT',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }
}

class _CartItemTile extends StatefulWidget {
  final Map<String, dynamic> item;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onRemove;
  final ValueChanged<String> onNotesChanged;

  const _CartItemTile({
    Key? key,
    required this.item,
    required this.onQuantityChanged,
    required this.onRemove,
    required this.onNotesChanged,
  }) : super(key: key);

  @override
  __CartItemTileState createState() => __CartItemTileState();
}

class __CartItemTileState extends State<_CartItemTile> {
  late TextEditingController _notesController;
  late TextEditingController _quantityController;
  late int _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item['quantity'];
    _quantityController = TextEditingController(text: _quantity.toString());
    _notesController = TextEditingController(text: widget.item['notes'] ?? '');
  }

  @override
  void didUpdateWidget(covariant _CartItemTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item['quantity'] != widget.item['quantity']) {
      _quantity = widget.item['quantity'];
      _quantityController.text = _quantity.toString();
    }
  }

  void _updateQuantity(int newQuantity) {
    if (newQuantity < 1) {
      widget.onQuantityChanged(0); // Remove item by setting quantity 0
      return;
    }
    _quantity = newQuantity;
    _quantityController.text = newQuantity.toString();
    widget.onQuantityChanged(newQuantity);
  }

  @override
  Widget build(BuildContext context) {
    final price = double.tryParse(widget.item['selling_price'].toString()) ?? 0.0;
    final total = price * _quantity;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          ListTile(
            title: Text(
              widget.item['item_name'],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Rs ${price.toStringAsFixed(2)} x $_quantity = Rs ${total.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 14),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 20),
                  onPressed: () => _updateQuantity(_quantity - 1),
                  color: Colors.red,
                  padding: EdgeInsets.zero,
                ),
                Container(
                  width: 50,
                  child: IntegerInputField(
                    controller: _quantityController,
                    label: "",
                    onSubmit: (value) => _updateQuantity(value ?? 0),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: () => _updateQuantity(_quantity + 1),
                  color: Colors.green,
                  padding: EdgeInsets.zero,
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20),
                  onPressed: widget.onRemove,
                  color: Colors.red,
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              controller: _notesController,
              decoration: InputDecoration(
                labelText: 'Special Instructions',
                hintText: 'e.g., Less Spicy, No Onion, etc.',
                border: const OutlineInputBorder(),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                isDense: true,
              ),
              onChanged: (value) {
                widget.onNotesChanged(value);
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    _quantityController.dispose();
    super.dispose();
  }
}
