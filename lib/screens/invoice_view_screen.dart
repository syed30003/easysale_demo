import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/ThermalPrinterconfigurationScreen.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:pos/config/language_provider.dart';
// Assuming this exists for ToastService
// Assuming this exists for PublicScaffold
// Assuming navigatorKey is defined here
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
// Import for ESC/POS utilities
import 'invoices_screen.dart';

class InvoiceDetailsScreen extends StatefulWidget {
  final int? invoiceId;
  const InvoiceDetailsScreen({Key? key, required this.invoiceId}) : super(key: key);

  @override
  State<InvoiceDetailsScreen> createState() => _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState extends State<InvoiceDetailsScreen> {
  final ValueNotifier<bool> _isPrinting = ValueNotifier(false);
  final ValueNotifier<bool> _isPrintingA4 = ValueNotifier(false);
  final ValueNotifier<bool> _isPrintingTransport = ValueNotifier(false);
  final TextEditingController _dispatchedThroughController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final TextEditingController _vehicleNoController = TextEditingController();
  final TextEditingController _billOfLadingController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InvoiceDetailsProvider>(context, listen: false)
          .fetchInvoiceDetails(widget.invoiceId!);
    });
  }

  @override
  void dispose() {
    _isPrinting.dispose();
    _isPrintingA4.dispose();
    _isPrintingTransport.dispose();
    _dispatchedThroughController.dispose();
    _destinationController.dispose();
    _vehicleNoController.dispose();
    _billOfLadingController.dispose();
    super.dispose();
  }

  Future<void> _showTransportDialog(
    BuildContext context,
    Map<String, dynamic> invoice,
    List<Map<String, dynamic>> items,
  ) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Transport Details'.tr),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _dispatchedThroughController,
                decoration: InputDecoration(labelText: 'Dispatched Through'.tr),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _destinationController,
                decoration: InputDecoration(labelText: 'Destination'.tr),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _vehicleNoController,
                decoration: InputDecoration(labelText: 'Motor Vehicle No'.tr),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _billOfLadingController,
                decoration: InputDecoration(labelText: 'Bill of Lading No'.tr),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'.tr),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F6E56),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              _isPrintingTransport.value = true;
              try {
                final transportDetails = {
                  'dispatched_through': _dispatchedThroughController.text,
                  'destination': _destinationController.text,
                  'vehicle_no': _vehicleNoController.text,
                  'bill_of_lading': _billOfLadingController.text,
                };
                final List<int> pdfBytes = await A4TransportInvoiceStructure(
                  invoice, items, transportDetails,
                );
                await Printing.layoutPdf(
                  onLayout: (PdfPageFormat format) async =>
                      Uint8List.fromList(pdfBytes),
                );
              } finally {
                _isPrintingTransport.value = false;
              }
            },
            child: Text('Print / Share'.tr, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Logic to generate the thermal printer bytes for printing.
  Future<void> _testPrint(
      BuildContext context,
      Map<String, dynamic> invoice,
      List<Map<String, dynamic>> items,
      ) async {
    await PrintService.invoiceBillPrint(context, invoice, items);
  }

  Future<void> _printA4(
      BuildContext context,
      Map<String, dynamic> invoice,
      List<Map<String, dynamic>> items,
      ) async {
    if (kDebugMode) {
      print("=== INVOICE DATA ===");
      print("gross_amount: ${invoice['gross_amount']}");
      print("taxable_amount: ${invoice['taxable_amount']}");
      print("=== ITEMS TAXES ===");
      for (var item in items) {
        print("Item: ${item['item_name']}");
        print("  taxes key: ${item['taxes']}");
        print("  price_taxes key: ${item['price_taxes']}");
        print("  tax_amount key: ${item['tax_amount']}");
      }
    }
    final List<int> pdfBytes = await A4InvoiceStructure(invoice, items);
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => Uint8List.fromList(pdfBytes));
  }

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: 'View Receipt'.tr,
      body: Consumer<InvoiceDetailsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final invoice = provider.invoiceDetails;
          final items = provider.invoiceItemsList;

          return Column(
            children: [
              Expanded(
                child: _InvoicePreviewBody(
                  invoice: invoice,
                  items: items,
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _isPrinting,
                builder: (context, isPrinting, child) {
                  return _PrintButton(
                    label: 'Print'.tr,
                    isPrinting: isPrinting,
                    onPressed: () async {
                      _isPrinting.value = true;
                      try {
                        await _testPrint(context, invoice, items);
                      } finally {
                        _isPrinting.value = false;
                      }
                    },
                  );
                },
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _isPrintingA4,
                builder: (context, isPrinting, child) {
                  return _PrintButton(
                    label: 'Print A4'.tr,
                    isPrinting: isPrinting,
                    onPressed: () async {
                      _isPrintingA4.value = true;
                      try {
                        await _printA4(context, invoice, items);
                      } finally {
                        _isPrintingA4.value = false;
                      }
                    },
                  );
                },
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _isPrintingTransport,
                builder: (context, isPrinting, child) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F6E56),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        minimumSize: const Size(150, 44),
                      ),
                      icon: isPrinting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.local_shipping),
                      label: Text('Print Transport Invoice'.tr, style: const TextStyle(fontSize: 16)),
                      onPressed: isPrinting
                          ? null
                          : () => _showTransportDialog(context, invoice, items),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PrintButton extends StatelessWidget {
  final String label;
  final bool isPrinting;
  final VoidCallback onPressed;

  const _PrintButton({
    Key? key,
    required this.label,
    required this.isPrinting,
    required this.onPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryDarkColor,
          foregroundColor: AppColors.secondaryDarkColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          minimumSize: const Size(150, 44),
        ),
        icon: isPrinting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.print),
        label: Text(label, style: const TextStyle(fontSize: 16)),
        onPressed: isPrinting ? null : onPressed,
      ),
    );
  }
}

class _InvoicePreviewBody extends StatelessWidget {
  final Map<String, dynamic> invoice;
  final List<Map<String, dynamic>> items;

  const _InvoicePreviewBody({
    Key? key,
    required this.invoice,
    required this.items,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8.0),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            _buildCompanyHeader(),
            const _DashedDivider(),
            _buildInvoiceInfo(),
            const _DashedDivider(),
            _buildCustomerInfo(),
            const Divider(color: Colors.black, thickness: 1.0, height: 1),
            const _ItemsHeader(),
            const Divider(color: Colors.black, thickness: 1.0, height: 1),
            ...items.map((item) => _ItemRow(item: item)).toList(),
            const Divider(color: Colors.black, thickness: 1.0, height: 1),
            _buildTotals(),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanyHeader() {
    final companyName = (invoice['company_name'] ?? 'Your Company'.tr).toString().toUpperCase();
    final companyPAN = invoice['company_pan_number'];
    final branchName = (invoice['branch_name'] ?? 'Your Branch'.tr).toString().toUpperCase();
    final companyAddress = invoice['branch_address'] ?? invoice['company_address'] ?? '';
    final companyContact = invoice['branch_contact'] ?? invoice['company_mobile_number'] ?? '';
    final companyGST = invoice['company_gst_number'] ?? '';
    final companyFSSAINo = invoice['company_fssai_number'] ?? '';

    return Column(
      children: [
        Text(
          companyName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black),
          textAlign: TextAlign.center,
        ),
        if (branchName.isNotEmpty) Text("Branch".tr + ": $branchName", textAlign: TextAlign.center, style: const TextStyle(color: Colors.black)),
        if (companyAddress.isNotEmpty) Text(companyAddress, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black)),
        if (companyContact.isNotEmpty) Text("Contact".tr + ": $companyContact", textAlign: TextAlign.center, style: const TextStyle(color: Colors.black)),
        if (companyGST.isNotEmpty) Text("GSTIN".tr + ": $companyGST", textAlign: TextAlign.center, style: const TextStyle(color: Colors.black)),
        if (companyPAN != null && companyPAN.isNotEmpty) Text("PAN".tr + ": $companyPAN", textAlign: TextAlign.center, style: const TextStyle(color: Colors.black)),
        if (companyFSSAINo.isNotEmpty) Text("FSSAI No".tr + ": $companyFSSAINo", textAlign: TextAlign.center, style: const TextStyle(color: Colors.black)),
      ],
    );
  }

  Widget _buildInvoiceInfo() {
    final invoiceNo = invoice['invoice_number'] ?? 'N/A';
    final invoiceDate = invoice['invoice_datetime_ist'] ?? 'Unknown';
    final createdBy = invoice['created_by_name'] ?? 'N/A';

    String formattedDate = invoiceDate;
    try {
      final parsed = DateFormat('yyyy-MM-dd HH:mm:ss').parse(invoiceDate);
      formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(parsed);
    } catch (e) {
      if (kDebugMode) { print('Error parsing invoice date: $e'); }
    }

    return Column(
      children: [
        _InfoRow('Inv. No'.tr + ':', invoiceNo),
        _InfoRow('Date'.tr + ':', formattedDate),
        _InfoRow('Biller Name'.tr + ':', createdBy),
      ],
    );
  }

  Widget _buildCustomerInfo() {
    final customerName = invoice['customer_name'] ?? 'Walk-in Customer'.tr;
    final customerContact = invoice['customer_contact'] ?? '';

    if (customerName == 'Walk-in Customer'.tr) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        _InfoRow('Customer'.tr + ':', customerName),
        if (customerContact.isNotEmpty) _InfoRow('Contact'.tr + ':', customerContact),
      ],
    );
  }

  Widget _buildTotals() {
    final totalCash = double.tryParse(invoice['init_cash_amount']?.toString() ?? '0') ?? 0;
    final totalUpi = double.tryParse(invoice['init_upi_amount']?.toString() ?? '0') ?? 0;
    final totalCredit = double.tryParse(invoice['init_credit_amount']?.toString() ?? '0') ?? 0;
    final outstanding = double.tryParse(invoice['total_outstanding_amount_of_bill']?.toString() ?? '0') ?? 0;
    final previousOutstanding = outstanding - totalCredit;
    final grossAmount = double.tryParse(invoice['gross_amount']?.toString() ?? '0') ?? 0;
    final discountAmount = double.tryParse(invoice['discount_amount']?.toString() ?? '0') ?? 0;
    final netAmount = double.tryParse(invoice['net_amount']?.toString() ?? '0') ?? 0;
    final refundAmount = double.tryParse(invoice['refund_amount']?.toString() ?? '0') ?? 0;
    final roundOff = double.tryParse(invoice['rounded_amount']?.toString() ?? '0') ?? 0;

    num totalQty = 0;
    for (final item in items) {
      totalQty += num.tryParse(item['qty']?.toString() ?? '0') ?? 0;
    }

    Map<String, double> taxSummary = {};
    for (final item in items) {
      final taxes = item['taxes'] as List<dynamic>? ?? [];
      for (final tax in taxes) {
        final name = tax['tax_name'] as String? ?? 'No Tax'.tr;
        final amount = double.tryParse(tax['tax_amount']?.toString() ?? '0') ?? 0;
        taxSummary[name] = (taxSummary[name] ?? 0) + amount;
      }
    }

    return Column(
      children: [
        _InfoRow('Total Units'.tr + ':', totalQty.toStringAsFixed(totalQty.truncateToDouble() == totalQty ? 0 : 3).replaceAll(RegExp(r"([.]*0+)(?!.*\d)"), "")),
        _InfoRow('Subtotal'.tr + ':', grossAmount.toStringAsFixed(2)),
        if (discountAmount > 0) _InfoRow('Discount'.tr + ':', '-${discountAmount.toStringAsFixed(2)}'),
        if (roundOff != 0) _InfoRow('Round Off'.tr + ':', roundOff.toStringAsFixed(2)),
        const SizedBox(height: 8.0),
        const Divider(color: Colors.black, thickness: 2.0, height: 2),
        _TotalRow(label: 'NET TOTAL'.tr + ':', value: netAmount.toStringAsFixed(2)),
        const Divider(color: Colors.black, thickness: 2.0, height: 2),
        const SizedBox(height: 8.0),
        if (totalCash > 0) _InfoRow('Cash Paid'.tr + ':', totalCash.toStringAsFixed(2)),
        if (totalUpi > 0) _InfoRow('UPI Paid'.tr + ':', totalUpi.toStringAsFixed(2)),
        if (refundAmount > 0) _InfoRow('Return'.tr + ':', '-${refundAmount.toStringAsFixed(2)}'),
        if (totalCredit > 0) _InfoRow('Credit'.tr + ':', totalCredit.toStringAsFixed(2)),
        if (taxSummary.isNotEmpty) ...[
          const _DashedDivider(),
          ...taxSummary.entries.map((entry) => _InfoRow(entry.key, entry.value.toStringAsFixed(2))),
        ],
        if (previousOutstanding > 0 || outstanding > 0) ...[
          const _DashedDivider(),
          _InfoRow('Previous Out'.tr + ':', previousOutstanding.toStringAsFixed(2)),
          _InfoRow('Total Out'.tr + ':', outstanding.toStringAsFixed(2)),
        ],
      ],
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: List.generate(30, (index) {
          return Expanded(
            child: Container(
              color: index % 2 == 0 ? Colors.transparent : Colors.grey,
              height: 1,
            ),
          );
        }),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
          const Spacer(),
          Text(value, style: const TextStyle(color: Colors.black)),
        ],
      ),
    );
  }
}

class _ItemsHeader extends StatelessWidget {
  const _ItemsHeader({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(flex: 6, child: Text('Item'.tr, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black))),
        Expanded(flex: 2, child: Text('Qty'.tr, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black), textAlign: TextAlign.right)),
        Expanded(flex: 2, child: Text('Rate'.tr, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black), textAlign: TextAlign.right)),
        Expanded(flex: 2, child: Text('Amt'.tr, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black), textAlign: TextAlign.right)),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  final Map<String, dynamic> item;

  const _ItemRow({required this.item, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final name = item['item_name'] ?? 'N/A';
    final price = double.tryParse(item['purchased_price']?.toString() ?? '0') ?? 0;
    final qty = num.tryParse(item['qty']?.toString() ?? '0') ?? 0;
    final total = price * qty;

    String formatQuantity(num quantity) {
      if (quantity.truncateToDouble() == quantity) {
        return quantity.toInt().toString();
      } else {
        return quantity.toStringAsFixed(3).replaceAll(RegExp(r"([.]*0+)(?!.*\d)"), "");
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Expanded(flex: 6, child: Text(name, style: const TextStyle(color: Colors.black))),
          Expanded(flex: 2, child: Text(formatQuantity(qty), textAlign: TextAlign.right, style: const TextStyle(color: Colors.black))),
          Expanded(flex: 2, child: Text(price.toStringAsFixed(2), textAlign: TextAlign.right, style: const TextStyle(color: Colors.black))),
          Expanded(flex: 2, child: Text(total.toStringAsFixed(2), textAlign: TextAlign.right, style: const TextStyle(color: Colors.black))),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;

  const _TotalRow({required this.label, required this.value, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black),
        ),
      ],
    );
  }
}