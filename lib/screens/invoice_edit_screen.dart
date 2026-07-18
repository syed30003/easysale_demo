
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/customer_screen.dart';
import 'package:pos/screens/ThermalPrinterconfigurationScreen.dart';
import 'package:pos/screens/reports_screen.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'dart:io';
import '../Providers/HomeProvider.dart';
import '../Services/CommonService.dart';
import '../Services/apiService.dart';
import '../Services/storageService.dart';
import '../Services/toastService.dart';
import '../config/apiConfig.dart';
import '../main.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'CategoryScreen.dart';
import 'credit_management_screen.dart';
import 'homeScreen.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:pos/config/language_provider.dart';
import 'invoices_screen.dart';

class InvoiceEditItemScreen extends StatefulWidget {
  final int? invoiceId;
  const InvoiceEditItemScreen({super.key, required this.invoiceId});
  @override
  State<InvoiceEditItemScreen> createState() => _InvoiceEditItemScreenState();
}
class _InvoiceEditItemScreenState extends State<InvoiceEditItemScreen> {
  final ValueNotifier<bool> _isLoading = ValueNotifier(false);
  late final Map<num, TextEditingController> _quantityControllers;
  late final List<Map<String, dynamic>> _refundedItems;
  late final TextEditingController _discountAmountController;
  late final TextEditingController _discountPercentageController;

  @override
  void initState() {
    super.initState();
    _quantityControllers = {};
    _refundedItems = [];
    _discountAmountController = TextEditingController();
    _discountPercentageController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInvoiceDetails();
    });
  }
Future<void> _loadInvoiceDetails() async {
  final notifier = Provider.of<InvoiceDetailsProvider>(context, listen: false);
  if (mounted) setState(() => _isLoading.value = true);

  await notifier.fetchInvoiceDetails(widget.invoiceId!);

  if (mounted) {
    _quantityControllers.values.forEach((c) => c.dispose());
    _quantityControllers.clear();

    for (var item in notifier.editedInvoiceItems) {
      // ✅ originalQty fix - increment work aagum
      item['originalQty'] ??= item['qty'];
      _quantityControllers[item['invoice_item_id']] = TextEditingController(
        text: item['qty'].toString(),
      );
    }

    setState(() {
      _discountAmountController.text =
          (double.tryParse(notifier.invoiceDetails['discount_amount']?.toString() ?? '0.0') ?? 0.0).toStringAsFixed(2);
      _discountPercentageController.text =
          (double.tryParse(notifier.invoiceDetails['discount_percentage']?.toString() ?? '0.0') ?? 0.0).toStringAsFixed(2);
      _isLoading.value = false;
    });
  }
}

  @override
  void dispose() {
    _quantityControllers.values.forEach((controller) => controller.dispose());
    _quantityControllers.clear();
    _discountAmountController.dispose();
    _discountPercentageController.dispose();
    _isLoading.dispose();
    super.dispose();
  }

  void _addToRefundedItems(Map<String, dynamic> item, num reducedQty, int index) {
    if (reducedQty <= 0) {
      setState(() {
        _refundedItems.removeWhere((refundItem) => refundItem['invoice_item_id'] == item['invoice_item_id']);
      });
      return;
    }
    final refundAmount = reducedQty * double.parse(item['purchased_price'].toString());
    setState(() {
      _refundedItems.removeWhere((refundItem) => refundItem['invoice_item_id'] == item['invoice_item_id']);
      _refundedItems.add({
        'invoice_item_id': item['invoice_item_id'],
        'item_name': item['item_name'],
        'reduced_qty': reducedQty,
        'refund_amount': refundAmount,
        'index': index,
        'purchased_price': item['purchased_price'],
      });
    });
  }


  Future<void> _processRefund(BuildContext context, InvoiceDetailsProvider notifier) async {
    final totals = _calculateTotals(notifier.editedInvoiceItems, notifier.invoiceDetails);
    final refundAmount = totals['refund_amount']!;

    if (refundAmount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('No changes made to process'.tr)),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreditPaymentScreen(
          totalAmount: refundAmount.abs(),
          selectedInvoices: [],
          label: refundAmount >= 0
? "Refund for Invoice".tr + " #${notifier.invoiceDetails['invoice_number'] ?? 'N/A'}"
: "Payment for Invoice".tr + " #${notifier.invoiceDetails['invoice_number'] ?? 'N/A'}",          onPaymentComplete: (method, cash, upi, credit) async {
            final enteredAmount = cash + upi;
            if(refundAmount >= 0) {
              if (enteredAmount <= 0 || enteredAmount > refundAmount.abs()) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      enteredAmount <= 0
                          ? 'Please enter a valid amount'.tr
                          : 'Amount cannot exceed'.tr + ' ₹${refundAmount.abs().toStringAsFixed(2)}',

                    ),
                  ),
                );
                return;
              }
            }
            else {
              final enteredAmount2 = cash + upi +credit;
              if (enteredAmount2 <= 0 || enteredAmount > refundAmount.abs()) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      enteredAmount <= 0
                          ? 'Please enter a valid amount'.tr

                          : 'Amount cannot exceed ₹${refundAmount.abs()
                          .toStringAsFixed(2)}',
                    ),
                  ),
                );
                return;
              }
            }








            final paymentDetails = {
              'cash': cash,
              'upi': upi,
              'credit':credit
            };








            await notifier.updateInvoice(
              invoiceId: widget.invoiceId,
              customerId: notifier.invoiceDetails['customer_id'],
              paymentDetails: paymentDetails,
              customerName: notifier.invoiceDetails['customer_name']?.toString(),
              customerMobileNo: notifier.invoiceDetails['customer_contact']?.toString(),
              customerAddress: notifier.invoiceDetails['customer_address']?.toString(),
              customerEmailAddress: notifier.invoiceDetails['customer_email_address']?.toString(),
              discountPercentage: double.tryParse(_discountPercentageController.text) ?? 0.0,
              discountAmount: double.tryParse(_discountAmountController.text) ?? 0.0,
              invoiceStatus: refundAmount >=0 ? 'refunded' :'edited'
            );








            if (mounted) {
              setState(() {
                _refundedItems.clear();
                for (var item in notifier.editedInvoiceItems) {
                  _quantityControllers[item['invoice_item_id']]?.text = item['qty'].toString();
                }
              });
              Navigator.of(context).pop(); // Pop the CreditPaymentScreen
              Navigator.of(context).pop(true); // Pop back to InvoiceListScreen with reload signal
            }
          },
          SelectCustomerButtonEnable: false,
          buttonLabel: refundAmount >= 0 ? "Confirm Refund".tr : "Confirm Payment".tr,
          isCreditMode: refundAmount >= 0 ? false:true,
          isSeperateCrditMode: refundAmount >= 0 ? false:true,
        ),
      ),
    );
  }

  Future<void> _processCancelRefund(BuildContext context, InvoiceDetailsProvider notifier, num refundAmount) async {
    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Invoice Cancellation'.tr),
        content: Text(
          refundAmount == 0
              ? 'No payment was made for this invoice.\nDo you still want to cancel it?'.tr

              : 'This invoice has a paid amount of ₹${refundAmount.abs().toStringAsFixed(2)}.\nDo you want to cancel and refund?'.tr
,
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('No'.tr),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Yes'.tr),
          ),
        ],




      ),
    );




    if (shouldContinue != true) return; // User cancelled action




    if (refundAmount == 0) {
      // No payment, just cancel
      await notifier.cancelInvoice(widget.invoiceId, cash: 0, upi: 0);
       Navigator.of(context).pop(true); // Back to invoice list
      return;
    }




    // Payment exists → proceed to refund entry screen
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreditPaymentScreen(
          totalAmount: refundAmount.abs().toDouble(),
          selectedInvoices: [],
          label: "Refund for Invoice #${notifier.invoiceDetails['invoice_number'] ?? 'N/A'}",
          onPaymentComplete: (method, cash, upi, credit) async {
            final enteredAmount = cash + upi;
            if (enteredAmount <= 0 || enteredAmount > refundAmount.abs()) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    enteredAmount <= 0
                        ? 'Please enter a valid amount'.tr

                        : 'Refund cannot exceed ₹${refundAmount.abs().toStringAsFixed(2)}',
                  ),
                ),
              );
              return;
            }




            await notifier.cancelInvoice(widget.invoiceId, cash: cash, upi: upi);
            Navigator.of(context).pop(); // Close refund screen
            Navigator.of(context).pop(true); // Back to invoice list
          },
          SelectCustomerButtonEnable: false,
          buttonLabel: "Confirm Refund",
          isCreditMode: false,
          isSeperateCrditMode: false,
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Consumer<InvoiceDetailsProvider>(
      builder: (context, notifier, child) {
        final invoice = notifier.invoiceDetails;
        final items = notifier.editedInvoiceItems;

        if (_isLoading.value || invoice.isEmpty) {
          return PublicScaffold(
            title: 'Edit Invoice'.tr,
            body: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryDarkColor),
              ),
            ),
          );
        }
        return _buildInvoiceEditForm(context, notifier, invoice, items);
      },
    );
  }
  Widget _buildInvoiceEditForm(
      BuildContext context, InvoiceDetailsProvider notifier, Map<String, dynamic> invoice, List<Map<String, dynamic>> items) {
    final totals = _calculateTotals(items, invoice);
    final paidAmount = _calculatePaidAmount(invoice);
    return PublicScaffold(
title: 'Edit Invoice'.tr,
      body: Column(
        children: [
          _buildCancelButton(context, notifier, invoice),
          _buildInvoiceDetailsSection(invoice),
          const SizedBox(height: 16),
          _buildSectionHeader('Purchased Products'.tr),
          const SizedBox(height: 10),
          Expanded(
            child: _buildPurchasedProductsList(context, notifier, items),
          ),
          _buildTotalsAndRefundSection(context, notifier, totals, paidAmount),
        ],
      ),
    );
  }

  Widget _buildCancelButton(BuildContext context, InvoiceDetailsProvider notifier, Map<String, dynamic> invoice) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: GestureDetector(
        onTap: () async {
          await _processCancelRefund(
              context, notifier, (double.tryParse(invoice['paid_amount']?.toString() ?? '0.0') ?? 0.0));
        },
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.red[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child:  Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cancel, color: Colors.red, size: 30),
              SizedBox(height: 4),
              Text(
"Cancel Invoice".tr,                style: TextStyle(fontSize: 12, color: Colors.black),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Map<String, double> _calculateTotals(List<Map<String, dynamic>> items, Map<String, dynamic> invoice) {
    final subtotal = items.fold<double>(
      0.0,
          (sum, item) => sum + (double.parse(item['purchased_price'].toString()) * item['qty']),
    );
    final tax = items.fold<double>(
      0.0,
          (sum, item) => sum + (double.parse(item['tax_amount']?.toString() ?? '0.0') * item['qty']),
    );

    final DiscountAmount =
        double.tryParse(_discountAmountController.text.trim()) ?? 0.0;
    final DiscountPercentage =
        double.tryParse(_discountPercentageController.text.trim()) ?? 0.0;
    final total = (subtotal
        // + tax
    )-DiscountAmount;
    final roundedTotal = total - total.floor() >= 0.5
        ? (total.floor() + 1).toDouble()
        : total.floor().toDouble();
    final roundOff = roundedTotal - total;

    final paidAmount =
        (double.tryParse(invoice['paid_amount']?.toString() ?? '0.0') ?? 0.0) -
            (double.tryParse(invoice['refund_amount']?.toString() ?? '0.0') ?? 0.0);
    final refundAmount = ((paidAmount) - roundedTotal);


    return {
      'subtotal': subtotal+tax,
      'tax': tax,
      'total': roundedTotal,
      'refund_amount': refundAmount,
      'discount_amount': DiscountAmount,
      'discount_percentage': DiscountPercentage,
      'roundOff':roundOff
    };
  }
  double _calculatePaidAmount(Map<String, dynamic> invoice) {
    if (invoice.containsKey('paymentInfo') && invoice['paymentInfo'] is List && invoice['paymentInfo'].isNotEmpty) {
      final paymentInfo = invoice['paymentInfo'][0];
      final refundAmount = invoice['paymentInfo'][0];
      return (double.parse(paymentInfo['cash']?.toString() ?? '0.0') + double.parse(paymentInfo['upi']?.toString() ?? '0.0'));
    }
    return 0.0;
  }
  Widget _buildInvoiceDetailsSection(Map<String, dynamic> invoice) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            _buildDetailItem('Invoice Number'.tr, invoice['invoice_number']?.toString() ?? 'N/A'),
            _buildDetailItem('Customer'.tr, invoice['customer_name']?.toString().toUpperCase() ?? 'N/A'),
            _buildDetailItem('Inv. Amount'.tr, '₹${invoice['net_amount']?.toStringAsFixed(2) ?? '0.00'}'),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
  Widget _buildPurchasedProductsList(
      BuildContext context, InvoiceDetailsProvider notifier, List<Map<String, dynamic>> items) {
    return ReusableDataTable(
    columnNames: [
  'Item Name'.tr,
  'Quantity'.tr,
  'Price'.tr,
  'Action'.tr,
],
      rowValues: items.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        final totalPrice = (double.parse(item['purchased_price'].toString()) * item['qty']).toStringAsFixed(2);
        final num originalQty = item['originalQty'] ?? item['qty'];
        final itemId = item['invoice_item_id'];
        if (itemId != null && !_quantityControllers.containsKey(itemId)) {
          _quantityControllers[itemId] = TextEditingController(text: item['qty'].toString());
        }

        final controller = _quantityControllers[itemId] ?? TextEditingController(text: item['qty'].toString());
        return [
                Container(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        item['item_name']?.toString().toUpperCase() ?? 'N/A',
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        " (${item['stock_unit']?.toString() ?? ''})",
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, color: Colors.red),
                      onPressed: () {
                        if (item['qty'] > 1) { // Prevent quantity from going below 1
                          final newQty = item['qty'] - 1;
                          final reducedQty = originalQty - newQty;
                          notifier.updateQuantity(item['invoice_item_id'], newQty);
                          setState(() {
                            items[index]['qty'] = newQty;
                            controller.text = newQty.toString();
                            _addToRefundedItems(item, reducedQty, index);
                          });
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Quantity cannot be less than 1.'.tr)),
                          );
                        }
                      },
                    ),
                    if (item['stock_unit_data_type'] == null || item['stock_unit_data_type'] == "integer"  )
                      Container(
                        width: 90,
                        child: IntegerInputField(
                          controller: controller,
                          label: "",
                          onSubmit: (amount) async {
                            try {
                 final newQty = amount.toInt();
final stockQty = (item['stock_quantity'] as num? ?? 0);
final maxAllowed = originalQty + stockQty;

if (newQty >= 1 && newQty <= maxAllowed) {
  final reducedQty = originalQty - newQty;
  notifier.updateQuantity(item['invoice_item_id'], newQty);
  setState(() {
    items[index]['qty'] = newQty;
    controller.text = newQty.toString();
    _addToRefundedItems(item, reducedQty, index);
  });
} else if (newQty > maxAllowed) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
content: Text('Cannot exceed maximum quantity of'.tr + ' $maxAllowed.'),
    ),
  );
} else if (newQty < 1) {
  ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Quantity cannot be less than 1.'.tr)),
  );
}
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Invalid quantity entered.'.tr)),
                              );
                            }
                                                    },
                        ),
                      )
                    else
                      Container(
                        width: 90,
                        child: NumericInputField(
                          controller: controller,
                          label: "",
                          onSubmit: (amount) async {
                            try {if (kDebugMode) {
                              print('hi');
                            }
                              final newQty = double.parse(amount.toStringAsFixed(3));
                              if (newQty > 0 && newQty <= originalQty) {
                                final reducedQty = originalQty - newQty;
                                notifier.updateQuantity(item['invoice_item_id'], newQty);
                                setState(() {
                                  items[index]['qty'] = newQty;
                                  controller.text = newQty.toString();
                                  _addToRefundedItems(item, reducedQty, index);
                                });
                              } else if (newQty > originalQty) {
                                notifier.updateQuantity(item['invoice_item_id'], originalQty);
                                setState(() {
                                  items[index]['qty'] = originalQty;
                                  controller.text = originalQty.toString();
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
content: Text('Cannot exceed original quantity of $originalQty.'.tr),
                                  ),
                                );
                              } else if (newQty < 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Quantity cannot be less than 0.'.tr)),
                                );
                              }
                            } catch (e) {if (kDebugMode) {
                              print(e);
                            }
                              ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Invalid quantity entered'.tr + '. Error: $e')),
                              );
                            }
                                                    },
                        ),
                      ),
IconButton(
  icon: const Icon(Icons.add, color: Colors.green),
  onPressed: () {
    // ✅ original qty + remaining stock = max allowed
    final stockQty = (item['stock_quantity'] as num? ?? 0);
    final maxAllowed = originalQty + stockQty;
    
    if (item['qty'] < maxAllowed) {
      final newQty = item['qty'] + 1;
      final reducedQty = originalQty - newQty;
      notifier.updateQuantity(item['invoice_item_id'], newQty);
      setState(() {
        items[index]['qty'] = newQty;
        controller.text = newQty.toString();
        _addToRefundedItems(item, reducedQty, index);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:Text('Cannot exceed maximum quantity of $maxAllowed.'.tr),

        ),
      );
    }
  },
),
                  ],
                ),
                Container(
                  constraints: const BoxConstraints(maxWidth: 100),
                  child: Text(
                    '₹$totalPrice',
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                _buildDeleteButton(notifier, index, item, originalQty,items.length),
        ];
      }).toList(),
      headerColor: AppColors.primaryDarkColor,
      alternateRowColor: Colors.grey.shade200,
    );
  }
  Widget _buildRefundSection(BuildContext context, InvoiceDetailsProvider notifier, double refundAmount) {
    if (refundAmount==0) {
      return const SizedBox.shrink();
    }
    bool isRefund = refundAmount >= 0;

    // final num totalReducedQty = _refundedItems.fold<num>(
    //   0,
    //       (sum, item) => sum + (item['reduced_qty'] as num? ?? 0),
    // );
    // final double unitPrice = _refundedItems.isNotEmpty
    //     ? double.tryParse(_refundedItems.first['purchased_price'].toString()) ?? 0.0
    //     : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          decoration: BoxDecoration(
            color: isRefund ? Colors.red.shade50 : Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isRefund ? Colors.red.shade200 : Colors.blue.shade200),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
isRefund ? 'Refund Amount:'.tr : 'Amount to be Paid:'.tr,                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              ElevatedButton(
                onPressed: () => _processRefund(context, notifier),

                style: ElevatedButton.styleFrom(
                  backgroundColor: isRefund ? Colors.red.shade600 : AppColors.primaryDarkColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 2,
                ),
                // Using a simple ElevatedButton with a Text widget for the label
                child: Text(
                  isRefund
                      ? '₹ ${refundAmount.toStringAsFixed(2)}'
                      : '₹ ${(-refundAmount).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  Widget _buildDeleteButton(InvoiceDetailsProvider notifier, int index, Map<String, dynamic> item, num originalQty, int lengthOfItem) { // Removed unused context
    return GestureDetector(
      onTap: () {
      if(lengthOfItem>1) {
          setState(() {
            final reducedQty = originalQty;
            _addToRefundedItems(item, reducedQty, index);
            _quantityControllers.remove(item['invoice_item_id'])?.dispose();
            notifier.editedInvoiceItems.removeAt(index);
          });
        }
      else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please cancel this invoice'.tr)),
        );
      }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.transparent, // Make it transparent to act like an icon button
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Icon(
          Icons.delete,
          color: Colors.red,
        ),
      ),
    );
  }

  Widget _buildTotalsAndRefundSection(
      BuildContext context,
      InvoiceDetailsProvider notifier,
      Map<String, double> totals,
      double paidAmount) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: _buildTotalsSection(totals, paidAmount),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: _buildRefundSection(context, notifier, totals['refund_amount']!),
        ),
      ],
    );
  }

  Widget _buildTotalsSection(Map<String, double> totals, double paidAmount) {
    return Column(children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
             Text(
             'Subtotal'.tr,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              '₹${totals['subtotal']!.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             Text(
             'Discount'.tr,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _discountPercentageController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration:  InputDecoration(
                      labelText:'Discount %'.tr,
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) {
                      final percentage = double.tryParse(value) ?? 0.0;
                      final subtotal = totals['subtotal'] ?? 0.0;
                      final tax = totals['tax'] ?? 0.0;
                      final discountAmount = ((subtotal + tax) * percentage / 100).toDouble();
                      _discountAmountController.text = discountAmount.toStringAsFixed(2);
                      setState(() {});
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _discountAmountController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration:  InputDecoration(
                      labelText: 'Discount ₹'.tr,
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) {
                      final discount = double.tryParse(value) ?? 0.0;
                      final subtotal = totals['subtotal'] ?? 0.0;
                      final tax = totals['tax'] ?? 0.0;
                      final gross = subtotal + tax;
                      final percentage = gross == 0 ? 0 : (discount / gross) * 100;
                      _discountPercentageController.text = percentage.toStringAsFixed(2);
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
          ],
        ),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
              Text(
'Round Off'.tr,              style: TextStyle(fontWeight: FontWeight.bold,),
            ),
            Text(
              '₹${totals['roundOff']!.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
              Text(
'Grand Total'.tr,              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDarkColor),
            ),
            Text(
              '₹${totals['total']!.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
            ),
          ],
        ),
      ],
    );
  }
}

class ReusableDataTable extends StatelessWidget {
  final List<String> columnNames;
  final List<List<dynamic>> rowValues;
  final Color? headerColor;
  final Color? rowColor;
  final Color? alternateRowColor;
  const ReusableDataTable({
    Key? key,
    required this.columnNames,
    required this.rowValues,
    this.headerColor,
    this.rowColor,
    this.alternateRowColor,
  }) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(), // To avoid nested scroll conflicts
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
              headerColor ?? AppColors.primaryDarkColor),
          columns: columnNames
              .map((colName) =>
              DataColumn(
                label: Text(
                  colName,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ))
              .toList(),
          rows: List.generate(rowValues.length, (index) {
            final rowData = rowValues[index];
            return DataRow(
              color: WidgetStateProperty.all(
                index.isEven
                    ? (rowColor ?? Colors.white)
                    : (alternateRowColor ?? Colors.grey.shade200),
              ),
              cells: rowData
                  .map((cellValue) =>
                  DataCell(
                    Center(
                      child: cellValue is Widget
                          ? cellValue
                          : Text(
                        cellValue.toString(),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ))
                  .toList(),
            );
          }),
        ),
      ),
    );
  }
}

