import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// SharedPreferences key for the branch currency. The dashboard saves it, so
/// screens opened without one (Invoices after a delivery) can still show it.
const String kCurrencyKey = 'dashboardCurrency';

final NumberFormat _amountFormat = NumberFormat('#,##0.00', 'en_US');

/// 1234.5 -> "1,234.50"
String formatAmount(double amount) => _amountFormat.format(amount);

/// Reads an amount the API may send as a number or as text.
double toAmount(dynamic value) {
  if (value is num) return value.toDouble();
  final String text = '${value ?? ''}'.replaceAll(',', '').trim();
  return double.tryParse(text) ?? 0;
}

/// An amount with its currency mark: the riyal symbol for SAR, the code for
/// any other currency, and no mark while the currency is unknown.
class MoneyText extends StatelessWidget {
  final double amount;
  final String currency;
  final double fontSize;
  final FontWeight weight;
  final Color color;

  /// Equal-width digits, for amounts that line up in a list.
  final bool tabular;

  const MoneyText(
    this.amount, {
    super.key,
    this.currency = '',
    this.fontSize = 14,
    this.weight = FontWeight.w700,
    this.color = const Color(0xFF100B07),
    this.tabular = false,
  });

  @override
  Widget build(BuildContext context) {
    final String code = currency.trim().toUpperCase();
    final Widget figure = Text(
      formatAmount(amount),
      maxLines: 1,
      softWrap: false,
      style: GoogleFonts.inter(
        color: color,
        fontSize: fontSize,
        fontWeight: weight,
        letterSpacing: fontSize >= 24 ? -0.3 : 0,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      ),
    );
    if (code.isEmpty) return figure;

    final Widget mark = code == 'SAR'
        ? Image.asset(
            'assets/images/SAR.png',
            height: fontSize * 0.78,
            color: color,
            colorBlendMode: BlendMode.srcIn,
            semanticLabel: 'SAR',
          )
        : Text(
            code,
            style: GoogleFonts.inter(
              color: color.withValues(alpha: 0.72),
              fontSize: fontSize * 0.7,
              fontWeight: FontWeight.w600,
            ),
          );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: math.max(3.0, fontSize * 0.26)),
        figure,
      ],
    );
  }
}
