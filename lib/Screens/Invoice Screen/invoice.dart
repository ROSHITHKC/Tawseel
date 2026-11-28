import 'package:flutter/material.dart';
import 'package:nahlatawsil/Screens/Invoices%20Orders%20Screen/invoices_orders.dart';

/// Opens the Invoices & Orders window on the Invoices tab. The dashboard's
/// Invoices tile and My Delivery (after a delivery is saved) use it. The
/// window itself is [InvoicesOrdersScreen].
class InvoiceScreen extends StatelessWidget {
  final String? userToken;

  /// Not used any more; kept so existing calls still work.
  final int? initialInd;

  /// Branch currency from the dashboard. When it isn't given, the window
  /// uses the one the dashboard saved.
  final String? currencY;

  const InvoiceScreen({
    super.key,
    this.userToken,
    this.initialInd,
    this.currencY,
  });

  @override
  Widget build(BuildContext context) {
    return InvoicesOrdersScreen(
      initialTab: InvoicesOrdersScreen.invoicesTab,
      currencY: currencY,
    );
  }
}
