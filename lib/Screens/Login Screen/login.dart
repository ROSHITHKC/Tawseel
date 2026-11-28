import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Controllers/login_controller.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Validation/sign_in_input.dart';
import 'package:nahlatawsil/Util/Widgets/brand_header.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_button.dart';
import 'package:url_launcher/url_launcher.dart';

/// Sign-in, step 1: the user enters their mobile number and a code is sent
/// to it. Step 2 is the OTP screen (OtpVerificationPage).
// ignore: must_be_immutable
class LoginPage extends StatelessWidget {
  String? deviceID;
  LoginPage({super.key, this.deviceID});
  final formKey = GlobalKey<FormState>();

  final loginCntrl = Get.put(LoginCntrl());

  // ---- Design tokens (clean & minimal 2026) ----
  static const Color _bg = Color(0xFFF8F5F0);
  static const Color _ink = Color(0xFF1E150E);
  static const Color _muted = Color(0xFF6E655C);
  static const Color _hairline = Color(0xFFE6DFD4);
  static const Color _fieldFill = Colors.white;

  // Shared field decoration for a clean, minimal look.
  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: 1.2),
        );

    return InputDecoration(
      prefixIcon: Icon(icon, color: _muted, size: 21),
      suffixIcon: suffix,
      hintText: hint,
      hintStyle: GoogleFonts.inter(
        color: const Color(0xFFA3998E),
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.5,
      ),
      contentPadding:
          const EdgeInsets.only(left: 8, right: 18, top: 16, bottom: 16),
      border: border(_hairline),
      enabledBorder: border(_hairline),
      focusedBorder: border(AppColors.customClr),
      errorBorder: border(const Color(0xFFE53E3E)),
      focusedErrorBorder: border(const Color(0xFFE53E3E)),
      filled: true,
      fillColor: _fieldFill,
    );
  }

  void _sendOtp() {
    if (loginCntrl.isSendingOtp.value) return;
    if (formKey.currentState?.validate() ?? false) {
      loginCntrl.sendOtp(deviceID.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    bool keyboardIsOpened = MediaQuery.of(context).viewInsets.bottom != 0.0;
    // Dark coffee header (new logo) behind the status bar: light icons.
    return CoffeeStatusBar(
        strip: false,
        child: Scaffold(
          key: loginCntrl.scaffoldKey,
          backgroundColor: _bg,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
          floatingActionButton: SafeArea(
            bottom: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: keyboardIsOpened
                  ? null
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Powered By',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            color: _muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.3,
                          ),
                        ),
                        InkWell(
                          highlightColor: Colors.transparent,
                          splashColor: Colors.transparent,
                          onTap: () async {
                            final Uri url =
                                Uri.parse('https://www.novasoftech.com');
                            launchUrl(url);
                          },
                          child: Text(
                            'Novasoft Technologies',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.customClr,
                              color: AppColors.customClr,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          body: Form(
            key: formKey,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 600;
                return SafeArea(
                  top: false,
                  child: ListView(
                    // The header runs behind the status bar. The bottom space
                    // keeps the form clear of the footer on small screens.
                    padding: const EdgeInsets.only(bottom: 40),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      // ----------------------- Brand header (new logo)
                      BrandHeader(
                        topInset: MediaQuery.of(context).padding.top,
                        compact: keyboardIsOpened,
                      ),
                      SizedBox(
                          height: keyboardIsOpened
                              ? 20.0
                              : (isMobile ? 32.0 : 48.0)),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // ----------------------- Heading
                                Text(
                                  "Welcome back",
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.spaceGrotesk(
                                    color: _ink,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  "Sign in with your mobile number",
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    color: _muted,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),

                                SizedBox(height: isMobile ? 36.0 : 48.0),

                                // ----------------------- Mobile number
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                        left: 4, bottom: 8),
                                    child: Text(
                                      "Mobile Number",
                                      style: GoogleFonts.inter(
                                        color: _ink,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                TextFormField(
                                  controller: loginCntrl.mobileController,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [
                                    AutofillHints.telephoneNumberNational
                                  ],
                                  inputFormatters: const [
                                    MobileInputFormatter()
                                  ],
                                  textDirection: TextDirection.ltr,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  style: GoogleFonts.inter(
                                    color: _ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.0,
                                  ),
                                  validator: validateMobile,
                                  onFieldSubmitted: (_) => _sendOtp(),
                                  textAlign: TextAlign.start,
                                  decoration: _fieldDecoration(
                                    hint: '05XXXXXXXX',
                                    icon: Icons.phone_iphone_rounded,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 15,
                                      color: _muted,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        "We'll send a $kOtpLength-digit code to this number.",
                                        style: GoogleFonts.inter(
                                          color: _muted,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 36),

                                // ----------------------- Send OTP button
                                Obx(
                                  () => CoffeeButton(
                                    label: 'Send OTP',
                                    icon: Icons.arrow_forward_rounded,
                                    loading: loginCntrl.isSendingOtp.value,
                                    onTap: _sendOtp,
                                  ),
                                ),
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
        ));
  }
}
