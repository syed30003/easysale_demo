import 'package:flutter/material.dart';
import 'package:pos/config/Approutes.dart';
import 'package:pos/screens/homeScreen.dart';
import '../Providers/HomeProvider.dart';
import '../Services/CommonService.dart';
import '../config/AppColors.dart';
import '../widgets/buttonsWidget.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';

import 'invoice_view_screen.dart';
import 'invoices_screen.dart';
import 'package:pos/config/language_provider.dart';




class PaymentSuccessScreen extends StatefulWidget {
  final dynamic invoice_id;
  final String billNumber;
  final String paymentMode;
  final String billAmount;
  final String totalAmountPaid;
  final String payableAmount;
  final bool isOffline;
  final String? cashAmount;
  final String? creditAmount;
  final String? upiAmount;

  const PaymentSuccessScreen({
    Key? key,
    this.invoice_id,
    required this.billNumber,
    required this.paymentMode,
    required this.billAmount,
    required this.totalAmountPaid,
    required this.payableAmount,
    required this.isOffline,
    this.cashAmount,
    this.creditAmount,
    this.upiAmount,
  }) : super(key: key);

  @override
  _PaymentSuccessScreenState createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen> with TickerProviderStateMixin {
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WillPopScope(
        onWillPop: () async => false,
        child: ValueListenableBuilder<bool>(
          valueListenable: _isLoading,
          builder: (context, isLoading, child) {
            return AbsorbPointer(
              absorbing: isLoading,
              child: Stack(
                children: [
                  if (child != null) child,
                  if (isLoading)
                    const Center(
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            );
          },
          child:  SafeArea(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Center(
                child: _PaymentSuccessCard(
                  widget: widget,
                  printInvoice: _printInvoice,
                  printA4Invoice: _printA4Invoice,
                  downloadAndSharePDF: _downloadAndSharePDF,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _runAsync(Future<void> Function() action) async {
    _isLoading.value = true;
    try {
      await action();
    } catch (e) {
      if (kDebugMode) {
        print("Error: $e");
      }
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> _printInvoice() => _runAsync(() async {
    final notifier = Provider.of<InvoiceNotifier>(context, listen: false);
    await notifier.PrintInvoice(context, widget.invoice_id);
  });

  Future<void> _printA4Invoice() => _runAsync(() async {
    final notifier = Provider.of<InvoiceNotifier>(context, listen: false);
    await notifier.PrintA4Inovice(widget.invoice_id);
  });

  Future<void> _downloadAndSharePDF() => _runAsync(() async {
    final notifier = Provider.of<InvoiceNotifier>(context, listen: false);
    await notifier.downloadAndSharePDF(widget.billNumber, widget.invoice_id);
  });

  @override
  void dispose() {
    _isLoading.dispose();
    super.dispose();
  }
}

class _PaymentSuccessCard extends StatelessWidget {
  final PaymentSuccessScreen widget;
  final Future<void> Function() printInvoice;
  final Future<void> Function() printA4Invoice;
  final Future<void> Function() downloadAndSharePDF;

  const _PaymentSuccessCard({
    required this.widget,
    required this.printInvoice,
    required this.printA4Invoice,
    required this.downloadAndSharePDF,
  });

  @override
  Widget build(BuildContext context) {
    final homeNotifier = Provider.of<HomeNotifier>(context, listen: false);

    return Container(
      width: 370,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 55),
          const SizedBox(height: 12),
           Text(
            'payment_successful'.tr,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 20),

          if (widget.isOffline) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade400),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange.shade600),
                  const SizedBox(width: 8),
                   Expanded(
                    child: Text(
                      'offline_invoice_pending'.tr,
                      style: TextStyle(color: Colors.orange, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

           Text(
            'payment_summary'.tr,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
          ),
          const SizedBox(height: 8),

          _PaymentDetailRow(label: 'bill_number'.tr, value: widget.billNumber),
          _PaymentDetailRow(label: 'payment_mode'.tr, value: widget.paymentMode),
          _PaymentDetailRow(label: 'bill_amount'.tr, value: Commonservice.toTwoDecimal(widget.billAmount)),
          _PaymentDetailRow(label: 'total_paid'.tr, value: Commonservice.toTwoDecimal(widget.totalAmountPaid)),

          if (widget.paymentMode.toLowerCase() == "split") ...[
            const SizedBox(height: 16),
             Text(
              'split_payment_details'.tr,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
            if (widget.cashAmount != null) _PaymentDetailRow(label: 'cash'.tr, value: Commonservice.toTwoDecimal(widget.cashAmount!)),
            if (widget.upiAmount != null) _PaymentDetailRow(label: 'upi'.tr, value: Commonservice.toTwoDecimal(widget.upiAmount!)),
            if (widget.creditAmount != null) _PaymentDetailRow(label: 'credit'.tr, value: Commonservice.toTwoDecimal(widget.creditAmount!)),
          ],

          const SizedBox(height: 24),

          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: AppColors.successColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 30),
              elevation: 0,
            ),
            onPressed: () {
              if (homeNotifier.goToBarcodeScreen == true) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => BarcodeScannerScreen()),
                  (route) => route.settings.name == Approutes.home,
                );
              } else {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => HomePage()),
                  (route) => route.settings.name == Approutes.menus_screen,
                );
              }
            },
            child:  Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.receipt_long, size: 22, color: Colors.white),
                SizedBox(width: 10),
                Text(
                  'new_bill'.tr,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          if (!widget.isOffline) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (homeNotifier.selectedUserBranchDetails['enable_receipt_print'] == 'Y') ...[
                  MyStyleButton.buildActionButton(Icons.print, "Print", Colors.green, printInvoice),
                  const SizedBox(width: 12),
                  MyStyleButton.buildActionButton(Icons.print, "Print A4", Colors.green, printA4Invoice),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MyStyleButton.buildActionButton(Icons.remove_red_eye_sharp, 'view'.tr, AppColors.primaryDarkColor, () {
                  if (widget.invoice_id != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => InvoiceDetailsScreen(
                          invoiceId: int.parse(widget.invoice_id.toString()),
                        ),
                      ),
                    );
                  }
                }),
                if (homeNotifier.selectedUserBranchDetails['enable_invoice_sharing'] == 'Y') ...[
                  const SizedBox(width: 12),
                  MyStyleButton.buildActionButton(Icons.share, 'share'.tr, Colors.blue, downloadAndSharePDF),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _PaymentDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: Colors.black54)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
        ],
      ),
    );
  }
}