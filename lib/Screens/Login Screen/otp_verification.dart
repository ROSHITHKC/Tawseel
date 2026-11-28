import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Controllers/login_controller.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Validation/sign_in_input.dart';
import 'package:nahlatawsil/Util/Widgets/brand_header.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_button.dart';

/// Sign-in, step 2: the user types the code sent to their mobile number.
/// Opened by [LoginCntrl.sendOtp]; the right code opens the dashboard.
class OtpVerificationPage extends StatefulWidget {
  const OtpVerificationPage({super.key});

  @override
  State<OtpVerificationPage> createState() => _OtpVerificationPageState();
}

class _OtpVerificationPageState extends State<OtpVerificationPage>
    with SingleTickerProviderStateMixin {
  // ---- Design tokens (same as the login screen) ----
  static const Color _bg = Color(0xFFF8F5F0);
  static const Color _ink = Color(0xFF1E150E);
  static const Color _muted = Color(0xFF6E655C);
  static const Color _hairline = Color(0xFFE6DFD4);
  static const Color _red = Color(0xFFE53E3E);

  final LoginCntrl _cntrl = Get.find<LoginCntrl>();
  final TextEditingController _code = TextEditingController();
  final FocusNode _focus = FocusNode();

  /// Blinking caret in the box that takes the next digit.
  late final AnimationController _caret;
  late final Animation<double> _caretOpacity;

  /// Message under the boxes after a failed check; cleared on the next edit.
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _caret = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _caretOpacity = _caret.drive(CurveTween(curve: const _BlinkCurve()));
    _focus.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _caret.dispose();
    _focus.dispose();
    _code.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focus.hasFocus) {
      _caret.repeat();
    } else {
      _caret.stop();
    }
    setState(() {});
  }

  void _onCodeChanged(String code) {
    setState(() => _errorText = null);
    // Check the code as soon as the last digit is in (typed, pasted or
    // filled in from the SMS).
    if (code.length == kOtpLength) _verify();
  }

  Future<void> _verify() async {
    final code = _code.text;
    if (code.length != kOtpLength || _cntrl.isVerifyingOtp.value) return;
    final error = await _cntrl.verifyOtp(code);
    if (!mounted || error == null) return;
    setState(() => _errorText = error);
  }

  Future<void> _resend() async {
    final sent = await _cntrl.resendOtp();
    if (!mounted || !sent) return;
    _code.clear();
    setState(() => _errorText = null);
    _focus.requestFocus();
    toastMessage("A new code has been sent");
  }

  static String _minutesSeconds(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final bool keyboardIsOpened =
        MediaQuery.of(context).viewInsets.bottom != 0.0;
    // Dark coffee header (new logo) behind the status bar: light icons.
    return CoffeeStatusBar(
      strip: false,
      child: Scaffold(
        backgroundColor: _bg,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;
            return SafeArea(
              top: false,
              child: ListView(
                // The header runs behind the status bar.
                padding: const EdgeInsets.only(bottom: 40),
                physics: const BouncingScrollPhysics(),
                children: [
                  // ----------------------- Brand header with back button
                  BrandHeader(
                    topInset: MediaQuery.of(context).padding.top,
                    compact: keyboardIsOpened,
                    leading: IconButton(
                      tooltip: 'Change number',
                      onPressed: () => Get.back(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  SizedBox(
                      height: keyboardIsOpened
                          ? 24.0
                          : (isMobile ? 32.0 : 48.0)),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // ----------------------- Heading
                            Text(
                              'Verify your number',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.spaceGrotesk(
                                color: _ink,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Enter the $kOtpLength-digit code sent to',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                color: _muted,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  formatMobileForDisplay(_cntrl.otpMobile),
                                  textDirection: TextDirection.ltr,
                                  style: GoogleFonts.inter(
                                    color: _ink,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: () => Get.back(),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 4),
                                    child: Text(
                                      'Change',
                                      style: GoogleFonts.inter(
                                        color: AppColors.customClr,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                        decorationColor: AppColors.customClr,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 28),

                            // ----------------------- Code boxes
                            _codeInput(),
                            if (_errorText != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _errorText!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  color: _red,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],

                            const SizedBox(height: 28),

                            // ----------------------- Verify button
                            Obx(
                              () => CoffeeButton(
                                label: 'Verify',
                                icon: Icons.arrow_forward_rounded,
                                loading: _cntrl.isVerifyingOtp.value,
                                onTap: _code.text.length == kOtpLength
                                    ? _verify
                                    : null,
                              ),
                            ),

                            const SizedBox(height: 22),

                            // ----------------------- Resend
                            _resendRow(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// The code boxes, with the real text field invisible on top of them:
  /// tapping the boxes opens the keyboard, and paste and the keyboard's
  /// "code from SMS" suggestion both work.
  Widget _codeInput() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const double gap = 8;
        final double boxWidth =
            ((constraints.maxWidth - gap * (kOtpLength - 1)) / kOtpLength)
                .clamp(36.0, 52.0);
        final String code = _code.text;
        final bool focused = _focus.hasFocus;
        return Stack(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < kOtpLength; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  _box(i, code, focused, boxWidth),
                ],
              ],
            ),
            Positioned.fill(
              child: TextSelectionTheme(
                data: const TextSelectionThemeData(
                  cursorColor: Colors.transparent,
                  selectionColor: Colors.transparent,
                  selectionHandleColor: Colors.transparent,
                ),
                child: Semantics(
                  label: 'Verification code',
                  child: TextField(
                    controller: _code,
                    focusNode: _focus,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: const [OtpInputFormatter()],
                    showCursor: false,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: const TextStyle(color: Colors.transparent),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: _onCodeChanged,
                    onSubmitted: (_) => _verify(),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _box(int index, String code, bool focused, double width) {
    final bool filled = index < code.length;
    final bool active = focused && index == code.length;
    final bool hasError = _errorText != null;
    final Color borderColor = hasError
        ? _red
        : active
            ? AppColors.customClr
            : filled
                ? AppColors.bronzeGlow.withValues(alpha: 0.45)
                : _hairline;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: width,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor,
          width: active || hasError ? 1.6 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: active
                ? AppColors.customClr.withValues(alpha: 0.14)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: active ? 12 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: filled
          ? Text(
              code[index],
              style: GoogleFonts.inter(
                color: _ink,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            )
          : active
              ? FadeTransition(
                  opacity: _caretOpacity,
                  child: Container(
                    width: 2,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppColors.customClr,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                )
              : null,
    );
  }

  Widget _resendRow() {
    return Obx(() {
      final int seconds = _cntrl.resendSeconds.value;
      final bool resending = _cntrl.isResendingOtp.value;
      final TextStyle style = GoogleFonts.inter(
        color: _muted,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      );
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text("Didn't get the code? ", style: style),
          if (resending)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.customClr,
              ),
            )
          else if (seconds > 0)
            Text(
              'Resend in ${_minutesSeconds(seconds)}',
              style: style.copyWith(
                color: _ink,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )
          else
            InkWell(
              onTap: _resend,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text(
                  'Resend code',
                  style: style.copyWith(
                    color: AppColors.customClr,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.customClr,
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

/// On for the first half of each cycle and off for the second, like a text
/// cursor.
class _BlinkCurve extends Curve {
  const _BlinkCurve();

  @override
  double transformInternal(double t) => t < 0.5 ? 1.0 : 0.0;
}
