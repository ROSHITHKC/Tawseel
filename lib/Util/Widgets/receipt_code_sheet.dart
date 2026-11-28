import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart' show DocColors;
import 'package:pinput/pinput.dart';

/// The server's answer to a code check or to "send a new code".
class CodeSheetReply {
  final bool ok;

  /// The server's message (or the app's own when it sent none).
  final String message;

  const CodeSheetReply.ok([this.message = '']) : ok = true;
  const CodeSheetReply.failed(this.message) : ok = false;
}

/// Asks for the code the customer got by SMS, to confirm a cash receipt:
/// after saving one (Cash Receipts) and for a pending one (Receipt History).
///
/// [verify] sends the code; [resend], when given, asks the server to send
/// the customer a new code. The sheet
/// - can't be closed while a check or a resend is running (the back button
///   and taps outside wait for it, and it can't be dragged down), so the
///   reply always finds it open;
/// - shows the server's messages inside itself, above the keyboard;
/// - clears the boxes and puts the cursor back after a wrong code;
/// - closes itself, and only itself, when the code is accepted.
///
/// Returns the server's message once the code was accepted, or null when the
/// sheet was closed without it ([closeLabel]).
Future<String?> showReceiptCodeSheet(
  BuildContext context, {
  required Future<CodeSheetReply> Function(String code) verify,
  Future<CodeSheetReply> Function()? resend,
  String closeLabel = 'Close',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _ReceiptCodeSheet(
      verify: verify,
      resend: resend,
      closeLabel: closeLabel,
    ),
  );
}

class _ReceiptCodeSheet extends StatefulWidget {
  final Future<CodeSheetReply> Function(String code) verify;
  final Future<CodeSheetReply> Function()? resend;
  final String closeLabel;

  const _ReceiptCodeSheet({
    required this.verify,
    required this.resend,
    required this.closeLabel,
  });

  @override
  State<_ReceiptCodeSheet> createState() => _ReceiptCodeSheetState();
}

class _ReceiptCodeSheetState extends State<_ReceiptCodeSheet> {
  /// Digits in the code.
  static const int _length = 6;
  static const double _gap = 8;

  final TextEditingController _code = TextEditingController();
  final FocusNode _focus = FocusNode();

  bool _checking = false;
  bool _resending = false;

  /// Shown under the boxes: why the code wasn't accepted, or that a new one
  /// was sent.
  String? _message;
  bool _messageIsError = true;

  bool get _busy => _checking || _resending;

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final String code = _code.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() {
      _checking = true;
      _message = null;
    });
    final CodeSheetReply reply = await widget.verify(code);
    if (!mounted) return;
    if (reply.ok) {
      _closeWith(reply.message);
      return;
    }
    // Ready for the right code. Cleared first: the box's change handler
    // removes the message, and this message must stay.
    _code.clear();
    setState(() {
      _checking = false;
      _message = reply.message;
      _messageIsError = true;
    });
    _focus.requestFocus();
  }

  Future<void> _resend() async {
    final Future<CodeSheetReply> Function()? resend = widget.resend;
    if (resend == null || _busy) return;
    setState(() {
      _resending = true;
      _message = null;
    });
    final CodeSheetReply reply = await resend();
    if (!mounted) return;
    // The old digits go with the old code (cleared before the message is
    // set, as in _verify)
    if (reply.ok) _code.clear();
    setState(() {
      _resending = false;
      _message = reply.message;
      _messageIsError = !reply.ok;
    });
    if (reply.ok) _focus.requestFocus();
  }

  /// Closes this sheet only, with [message] as its result.
  void _closeWith(String message) {
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route == null) return;
    if (route.isCurrent) {
      Navigator.of(context).pop(message);
    } else if (route.isActive) {
      // Something was opened over it: take out just the sheet
      Navigator.of(context).removeRoute(route);
    }
  }

  PinTheme _theme(double width, {required Color fill, required Color border}) {
    return PinTheme(
      width: width,
      height: 56,
      textStyle: GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: DocColors.ink,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final String? message = _message;
    final bool showError = message != null && _messageIsError;
    return PopScope(
      // Stays open while a check or a resend is running
      canPop: !_busy,
      child: Padding(
        // Above the keyboard
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 10, 20, 12 + media.padding.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: DocColors.chipBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: AppColors.coffeeGradient,
                      ),
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Confirm with the code',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    color: DocColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Enter the code from the customer's phone to confirm the "
                  'cash payment.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    color: DocColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),
                LayoutBuilder(
                  builder: (context, constraints) {
                    // Six boxes that fit narrow phones too
                    final double box = math.min(
                      48,
                      (constraints.maxWidth - _gap * (_length - 1)) / _length,
                    );
                    final PinTheme idle = _theme(
                      box,
                      fill: DocColors.beige,
                      border: showError ? DocColors.alert : DocColors.chipBorder,
                    );
                    return Directionality(
                      textDirection: TextDirection.ltr,
                      child: Pinput(
                        length: _length,
                        controller: _code,
                        focusNode: _focus,
                        autofocus: true,
                        hapticFeedbackType: HapticFeedbackType.lightImpact,
                        closeKeyboardWhenCompleted: true,
                        separatorBuilder: (index) =>
                            const SizedBox(width: _gap),
                        onChanged: (_) {
                          // Typing again clears the old message
                          if (_message != null) {
                            setState(() => _message = null);
                          }
                        },
                        // A full code is checked by itself
                        onCompleted: (_) => _verify(),
                        cursor: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(bottom: 11),
                              width: 18,
                              height: 2,
                              color: AppColors.customClr,
                            ),
                          ],
                        ),
                        defaultPinTheme: idle,
                        focusedPinTheme: _theme(
                          box,
                          fill: Colors.white,
                          border: AppColors.customClr,
                        ),
                        submittedPinTheme: _theme(
                          box,
                          fill: Colors.white,
                          border: showError
                              ? DocColors.alert
                              : AppColors.customClr,
                        ),
                        errorPinTheme: _theme(
                          box,
                          fill: Colors.white,
                          border: DocColors.alert,
                        ),
                      ),
                    );
                  },
                ),
                if (message != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: showError ? DocColors.alert : DocColors.bronze,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                // Can be tapped once something is typed; a full code is
                // sent by itself
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _code,
                  builder: (context, value, _) => CoffeeActionButton(
                    icon: Icons.check_rounded,
                    label: 'Verify',
                    busyLabel: 'Verifying…',
                    busy: _checking,
                    onTap: value.text.trim().isEmpty || _resending
                        ? null
                        : _verify,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.resend != null)
                      _SheetTextButton(
                        label: _resending
                            ? 'Sending a new code…'
                            : 'Send a new code',
                        onTap: _busy ? null : _resend,
                      ),
                    _SheetTextButton(
                      label: widget.closeLabel,
                      onTap: _busy ? null : () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet text button under the Verify button.
class _SheetTextButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _SheetTextButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.customClr,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: onTap == null ? DocColors.hint : AppColors.customClr,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
