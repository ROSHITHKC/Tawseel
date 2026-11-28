import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Controllers/invoice_controller.dart';
import 'package:nahlatawsil/Controllers/order_controller.dart';
import 'package:nahlatawsil/Screens/Invoice%20Screen/getinvoicedetails.dart';
import 'package:nahlatawsil/Screens/Orders%20Screen/getorderdetails.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc_list.dart';

/// Invoices and Orders in one window, with a tab for each.
///
/// The dashboard's Invoices and Orders tiles still open it, each on its own
/// tab (`InvoiceScreen` and `OrdersScreen` wrap this screen). Both tabs show
/// the same day: picking a date loads invoices and orders for it, and pull
/// to refresh reloads both. The page itself is [SalesDocTabsPage].
class InvoicesOrdersScreen extends StatefulWidget {
  static const int invoicesTab = 0;
  static const int ordersTab = 1;

  /// The tab shown first: [invoicesTab] or [ordersTab].
  final int initialTab;

  /// Branch currency from the dashboard. When it isn't given, the
  /// controllers use the one the dashboard saved.
  final String? currencY;

  const InvoicesOrdersScreen({
    super.key,
    this.initialTab = invoicesTab,
    this.currencY,
  });

  @override
  State<InvoicesOrdersScreen> createState() => _InvoicesOrdersScreenState();
}

class _InvoicesOrdersScreenState extends State<InvoicesOrdersScreen>
    with SingleTickerProviderStateMixin {
  // Each loads today's documents when created
  final InvoiceScreenCntrl _invoices = Get.put(InvoiceScreenCntrl());
  final OrdersScreenCntrl _orders = Get.put(OrdersScreenCntrl());

  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab == InvoicesOrdersScreen.ordersTab ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  /// Opens the calendar on the day shown; the picked day loads in both tabs.
  Future<void> _pickDate() async {
    if (!await _invoices.chooseDate(context)) return;
    if (!mounted) return;
    final DateTime day = _invoices.selectedDate.value;
    _invoices.showDay(day);
    _orders.showDay(day);
  }

  /// Pull to refresh: reloads both tabs, keeping them on screen meanwhile.
  Future<void> _refresh() async {
    await Future.wait<void>([
      _invoices.refreshInvoices(),
      _orders.refreshOrders(),
    ]);
  }

  String _currency(String saved) {
    final String given = (widget.currencY ?? '').trim();
    return given.isNotEmpty ? given : saved;
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<InvoiceScreenCntrl>(builder: (_) {
      return GetBuilder<OrdersScreenCntrl>(builder: (_) {
        return Obx(() {
          final bool invoicesLoading = _invoices.isLoading.value;
          final bool ordersLoading = _orders.isORderLoadings.value;
          final DateTime date = _invoices.selectedDate.value;
          final String invoiceCurrency = _currency(_invoices.currency);
          final String orderCurrency = _currency(_orders.currency);
          return SalesDocTabsPage(
            title: 'Invoices & Orders',
            controller: _tabs,
            date: date,
            onPickDate: _pickDate,
            onRefresh: _refresh,
            tabs: [
              SalesDocTab(
                kind: SalesDocKind.invoice,
                docs: [
                  for (final invoice in _invoices.newInvoices)
                    SalesDoc.fromInvoice(invoice),
                ],
                loading: invoicesLoading,
                failed: _invoices.loadFailed,
                currency: invoiceCurrency,
                onRetry: _invoices.fetchgetInvoicesDataLoading,
                onOpen: (doc) {
                  Get.to(
                    () => GetInvoicesDetailsScreen(
                      invoiceNO: doc.id,
                      invoiceType: "SI",
                      doc: doc,
                      currency: invoiceCurrency,
                    ),
                    transition: Transition.cupertinoDialog,
                  );
                },
              ),
              SalesDocTab(
                kind: SalesDocKind.order,
                docs: [
                  for (final order in _orders.allOrders)
                    SalesDoc.fromOrder(order),
                ],
                loading: ordersLoading,
                failed: _orders.loadFailed,
                currency: orderCurrency,
                onRetry: _orders.fetchOrdersDataLoading,
                onOpen: (doc) {
                  Get.to(
                    () => GetOrdersDetailsScreen(
                      ordERNO: doc.id,
                      orderType: "SO",
                      doc: doc,
                      currency: orderCurrency,
                    ),
                    transition: Transition.cupertinoDialog,
                  );
                },
              ),
            ],
          );
        });
      });
    });
  }
}
