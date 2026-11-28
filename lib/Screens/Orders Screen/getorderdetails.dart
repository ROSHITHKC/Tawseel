import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Controllers/getorderdetailscontroller.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc_details.dart';

/// One order: customer, total and status from the list, then its items.
/// The page itself is [SalesDocDetailsPage], shared with Invoice details.
// ignore: must_be_immutable
class GetOrdersDetailsScreen extends StatefulWidget {
  int? ordERNO;
  String? orderType;

  /// The order as the list showed it (customer, total, time, status).
  final SalesDoc? doc;
  final String? currency;

  GetOrdersDetailsScreen({
    super.key,
    this.ordERNO,
    this.orderType,
    this.doc,
    this.currency,
  });

  @override
  State<GetOrdersDetailsScreen> createState() => _GetOrdersDetailsScreenState();
}

class _GetOrdersDetailsScreenState extends State<GetOrdersDetailsScreen> {
  final getOrdRctrl = Get.put(GetOrderDetailScreenCntrl());

  @override
  void initState() {
    super.initState();
    // Load once when the page opens (and again on pull to refresh)
    _load();
  }

  Future<void> _load() =>
      getOrdRctrl.fetchGetOrderDetails(widget.ordERNO, widget.orderType);

  @override
  Widget build(BuildContext context) {
    return GetBuilder<GetOrderDetailScreenCntrl>(builder: (_) {
      return Obx(() => SalesDocDetailsPage(
            kind: SalesDocKind.order,
            number: widget.ordERNO?.toString() ?? '',
            doc: widget.doc,
            currency: widget.currency ?? '',
            loading: getOrdRctrl.isLoading.value,
            failed: getOrdRctrl.loadFailed,
            items: getOrdRctrl.invoiceItems,
            onRefresh: _load,
          ));
    });
  }
}
