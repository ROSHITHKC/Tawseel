import 'package:flutter/services.dart';

/// Mobile numbers are typed in local form: 05XXXXXXXX.
const int kMobileLength = 10;

/// Number of digits in the sign-in code (OTP).
const int kOtpLength = 6;

/// Only the digits of [input], with Arabic-Indic and Eastern Arabic-Indic
/// digits turned into 0-9.
String latinDigits(String input) {
  final out = StringBuffer();
  for (final c in input.runes) {
    if (c >= 0x30 && c <= 0x39) {
      out.writeCharCode(c);
    } else if (c >= 0x0660 && c <= 0x0669) {
      out.writeCharCode(0x30 + c - 0x0660);
    } else if (c >= 0x06F0 && c <= 0x06F9) {
      out.writeCharCode(0x30 + c - 0x06F0);
    }
  }
  return out.toString();
}

/// The digits of a typed or pasted mobile number. An international Saudi
/// number (+966 5X XXX XXXX or 00966 5X XXX XXXX) becomes 05XXXXXXXX.
String mobileDigits(String input) {
  final digits = latinDigits(input);
  if (digits.length == 12 && digits.startsWith('9665')) {
    return '0${digits.substring(3)}';
  }
  if (digits.length == 14 && digits.startsWith('009665')) {
    return '0${digits.substring(5)}';
  }
  return digits;
}

/// The mobile number to send to the server (05XXXXXXXX). A number typed
/// without the leading 0 (5XXXXXXXX) gets it added.
String normalizeMobile(String input) {
  final digits = mobileDigits(input);
  if (digits.length == kMobileLength - 1 && digits.startsWith('5')) {
    return '0$digits';
  }
  return digits;
}

/// Null when [input] is a valid mobile number, otherwise the message to show.
String? validateMobile(String? input) {
  final mobile = normalizeMobile(input ?? '');
  if (mobile.isEmpty) return "Mobile number can't be empty";
  if (!RegExp(r'^05\d{8}$').hasMatch(mobile)) {
    return 'Enter a valid mobile number (05XXXXXXXX)';
  }
  return null;
}

/// 0501234567 -> "050 123 4567", for showing the number back to the user.
String formatMobileForDisplay(String mobile) {
  if (mobile.length != kMobileLength) return mobile;
  return '${mobile.substring(0, 3)} ${mobile.substring(3, 6)} '
      '${mobile.substring(6)}';
}

/// Keeps the mobile field to digits only, at most [kMobileLength]. Arabic
/// digits are turned into 0-9, and a pasted or auto-filled number (also in
/// +966 form) replaces what was typed.
class MobileInputFormatter extends TextInputFormatter {
  const MobileInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final inserted = mobileDigits(_insertedText(oldValue.text, newValue.text));
    if (inserted.length >= kMobileLength - 1) {
      return _collapsed(_clip(inserted, kMobileLength));
    }
    final digits = latinDigits(newValue.text);
    if (digits.length > kMobileLength) return oldValue;
    if (digits == newValue.text) return newValue;
    return _collapsed(digits);
  }
}

/// Keeps the code field to digits only, at most [kOtpLength]. A pasted or
/// auto-filled code replaces what was typed, so pasting a whole SMS such as
/// "Your code is 123456" fills the boxes.
class OtpInputFormatter extends TextInputFormatter {
  const OtpInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final inserted = latinDigits(_insertedText(oldValue.text, newValue.text));
    if (inserted.length >= kOtpLength) {
      return _collapsed(_clip(inserted, kOtpLength));
    }
    final digits = latinDigits(newValue.text);
    if (digits.length > kOtpLength) return oldValue;
    if (digits == newValue.text) return newValue;
    return _collapsed(digits);
  }
}

/// The text that an edit put in, between the parts it left unchanged.
String _insertedText(String before, String after) {
  var start = 0;
  while (start < before.length &&
      start < after.length &&
      before[start] == after[start]) {
    start++;
  }
  var end = 0;
  while (end < before.length - start &&
      end < after.length - start &&
      before[before.length - 1 - end] == after[after.length - 1 - end]) {
    end++;
  }
  return after.substring(start, after.length - end);
}

String _clip(String text, int maxLength) =>
    text.length > maxLength ? text.substring(0, maxLength) : text;

TextEditingValue _collapsed(String text) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
