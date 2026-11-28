import 'package:flutter/material.dart';
import 'package:nahlatawsil/Screens/Invoices%20Orders%20Screen/invoices_orders.dart';

/// Opens the Invoices & Orders window on the Orders tab. The dashboard's
/// Orders tile uses it. The window itself is [InvoicesOrdersScreen].
class OrdersScreen extends StatelessWidget {
  final String? userToken;

  /// Branch currency from the dashboard. When it isn't given, the window
  /// uses the one the dashboard saved.
  final String? currencY;

  const OrdersScreen({super.key, this.userToken, this.currencY});

  @override
  Widget build(BuildContext context) {
    return InvoicesOrdersScreen(
      initialTab: InvoicesOrdersScreen.ordersTab,
      currencY: currencY,
    );
  }
}
