import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Controllers/invoice_controller.dart';
import 'package:nahlatawsil/Util/Network/delivery_api.dart';
import 'package:nahlatawsil/Util/Validation/invoice_input.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc_details.dart';
import '../../Controllers/getinvoicedetails_controller.dart';

/// One invoice: customer, total and status from the list, then its items.
/// The page itself is [SalesDocDetailsPage], shared with Order details.
/// Invoices that aren't scanned yet get Mark as scanned.
// ignore: must_be_immutable
class GetInvoicesDetailsScreen extends StatefulWidget {
  int? invoiceNO;
  String? invoiceType;

  /// The invoice as the list showed it (customer, total, time, status).
  final SalesDoc? doc;
  final String? currency;

  GetInvoicesDetailsScreen({
    super.key,
    this.invoiceNO,
    this.invoiceType,
    this.doc,
    this.currency,
  });

  @override
  State<GetInvoicesDetailsScreen> createState() =>
      _GetInvoicesDetailsScreenState();
}

class _GetInvoicesDetailsScreenState extends State<GetInvoicesDetailsScreen> {
  final getInvoicesCntrl = Get.put(GetInvoiceDetailScreenCntrl());

  /// The invoice as shown: the list's, then the reloaded one once Mark as
  /// scanned has saved the delivery.
  SalesDoc? _doc;

  /// The delivery was saved from this page, so Mark as scanned is gone.
  bool _delivered = false;

  @override
  void initState() {
    super.initState();
    _doc = widget.doc;
    // Load once when the page opens (and again on pull to refresh)
    _load();
  }

  Future<void> _load() => getInvoicesCntrl.fetchGetInvoiceDetails(
      widget.invoiceNO, widget.invoiceType);

  /// Mark as scanned: saves the delivery with how it was paid ("Other" or
  /// "Shop") through postDeliveryInvoices, the same call as My Delivery.
  /// Then the day's invoices load again, so the list and this page show the
  /// new status.
  Future<DeliveryReply?> _markScanned(String paymentType) async {
    final SalesDoc? doc = _doc;
    if (doc == null) return null;
    final DeliveryReply? reply = await saveDelivery(
      invoiceNumber: normalizeInvoiceNumber(doc.number),
      paymentType: paymentType,
    );
    if (reply != null && reply.saved && mounted) {
      setState(() => _delivered = true);
      _showNewStatus(doc.number);
    }
    return reply;
  }

  /// Reloads the Invoices & Orders window's invoices (the same day) and
  /// shows this invoice's status from them.
  Future<void> _showNewStatus(String number) async {
    if (!Get.isRegistered<InvoiceScreenCntrl>()) return;
    final InvoiceScreenCntrl invoices = Get.find<InvoiceScreenCntrl>();
    await invoices.refreshInvoices();
    if (!mounted) return;
    for (final dynamic invoice in invoices.newInvoices) {
      final SalesDoc updated = SalesDoc.fromInvoice(invoice);
      if (updated.number == number) {
        setState(() => _doc = updated);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<GetInvoiceDetailScreenCntrl>(builder: (_) {
      return Obx(() => SalesDocDetailsPage(
            kind: SalesDocKind.invoice,
            number: widget.invoiceNO?.toString() ?? '',
            doc: _doc,
            currency: widget.currency ?? '',
            loading: getInvoicesCntrl.isLoading.value,
            failed: getInvoicesCntrl.loadFailed,
            items: getInvoicesCntrl.invoiceItems,
            onRefresh: _load,
            onMarkScanned: _delivered ? null : _markScanned,
          ));
    });
  }
}
