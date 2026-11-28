import 'package:flutter/services.dart';
import 'package:nahlatawsil/Util/Validation/sign_in_input.dart'
    show latinDigits;

/// Invoice numbers are digits only, at least one digit. This is the most
/// digits accepted (the server's invoice numbers are whole numbers).
const int kInvoiceNumberMaxLength = 20;

/// [input] with Arabic-Indic digits turned into 0-9 and the spaces around
/// it removed. Every other character is kept, so "-1" stays "-1" and is
/// rejected by [validateInvoiceNumber].
String normalizeInvoiceNumber(String input) {
  final out = StringBuffer();
  for (final c in input.trim().runes) {
    if (c >= 0x0660 && c <= 0x0669) {
      out.writeCharCode(0x30 + c - 0x0660);
    } else if (c >= 0x06F0 && c <= 0x06F9) {
      out.writeCharCode(0x30 + c - 0x06F0);
    } else {
      out.writeCharCode(c);
    }
  }
  return out.toString();
}

/// Null when [input] is a valid invoice number, otherwise the message to
/// show: it must have at least one digit, only digits, and not be all zeros.
String? validateInvoiceNumber(String? input) {
  final String value = normalizeInvoiceNumber(input ?? '');
  if (value.isEmpty) return 'Enter or scan the invoice number';
  if (!RegExp(r'^\d+$').hasMatch(value)) {
    return 'The invoice number can only have digits';
  }
  if (value.length > kInvoiceNumberMaxLength) {
    return 'The invoice number is too long';
  }
  if (RegExp(r'^0+$').hasMatch(value)) return 'Enter a valid invoice number';
  return null;
}

/// The invoice number to send to the server, or null when [input] isn't a
/// valid invoice number.
String? cleanInvoiceNumber(String? input) {
  if (validateInvoiceNumber(input) != null) return null;
  return normalizeInvoiceNumber(input ?? '');
}

/// Lets the user type only digits in an invoice number field, at most
/// [kInvoiceNumberMaxLength]. Arabic digits become 0-9, and anything else
/// (a minus sign, spaces, letters in pasted text) is dropped.
class InvoiceNumberInputFormatter extends TextInputFormatter {
  const InvoiceNumberInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final String digits = latinDigits(newValue.text);
    if (digits.length > kInvoiceNumberMaxLength) return oldValue;
    if (digits == newValue.text) return newValue;
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
