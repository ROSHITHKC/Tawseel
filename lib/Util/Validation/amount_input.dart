import 'package:flutter/services.dart';

/// Turns Arabic-Indic and Eastern Arabic-Indic digits into 0-9, and the Arabic
/// decimal separator or a comma into a dot. Every character maps to exactly
/// one character, so cursor positions stay valid.
String normalizeAmountDigits(String input) {
  final out = StringBuffer();
  for (final c in input.runes) {
    if (c >= 0x0660 && c <= 0x0669) {
      out.writeCharCode(0x30 + c - 0x0660);
    } else if (c >= 0x06F0 && c <= 0x06F9) {
      out.writeCharCode(0x30 + c - 0x06F0);
    } else if (c == 0x066B || c == 0x2C) {
      out.write('.');
    } else {
      out.writeCharCode(c);
    }
  }
  return out.toString();
}

/// The amount as plain text ("1250" or "1250.5"), or null when it isn't a
/// non-negative number with at most two decimals. No signs, exponents or
/// thousands separators are accepted.
String? normalizeAmountText(String input) {
  var s = normalizeAmountDigits(input.trim());
  if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  if (s.startsWith('.')) s = '0$s';
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(s)) return null;
  // Drop leading zeros ("007" -> "7", "000.5" -> "0.5").
  return s.replaceFirst(RegExp(r'^0+(?=\d)'), '');
}

/// The amount as a number when it is valid and greater than zero, else null.
double? parseAmount(String input) {
  final s = normalizeAmountText(input);
  if (s == null) return null;
  final value = double.tryParse(s);
  if (value == null || !value.isFinite || value <= 0) return null;
  return value;
}

/// Lets the user type only an amount: digits and one decimal separator with
/// at most [decimals] digits after it. Arabic-Indic digits are converted as
/// they are typed.
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter({this.decimals = 2});

  final int decimals;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = normalizeAmountDigits(newValue.text);
    if (!RegExp('^\\d*(\\.\\d{0,$decimals})?\$').hasMatch(text)) {
      return oldValue;
    }
    if (text == newValue.text) return newValue;
    return newValue.copyWith(text: text);
  }
}
