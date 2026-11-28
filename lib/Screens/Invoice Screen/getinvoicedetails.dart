import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc_details.dart';
import '../../Controllers/getinvoicedetails_controller.dart';

/// One invoice: customer, total and status from the list, then its items.
/// The page itself is [SalesDocDetailsPage], shared with Order details.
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

  @override
  void initState() {
    super.initState();
    // Load once when the page opens (and again on pull to refresh)
    _load();
  }

  Future<void> _load() => getInvoicesCntrl.fetchGetInvoiceDetails(
      widget.invoiceNO, widget.invoiceType);

  @override
  Widget build(BuildContext context) {
    return GetBuilder<GetInvoiceDetailScreenCntrl>(builder: (_) {
      return Obx(() => SalesDocDetailsPage(
            kind: SalesDocKind.invoice,
            number: widget.invoiceNO?.toString() ?? '',
            doc: widget.doc,
            currency: widget.currency ?? '',
            loading: getInvoicesCntrl.isLoading.value,
            failed: getInvoicesCntrl.loadFailed,
            items: getInvoicesCntrl.invoiceItems,
            onRefresh: _load,
          ));
    });
  }
}
