import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Responsive/responsive.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:nahlatawsil/Util/Widgets/brand_header.dart';

class APIURLScreens extends StatelessWidget {
  APIURLScreens({super.key});
  final iPCntrl = Get.put(APIURLScreensCntrl());

  // ---- Design tokens (clean & minimal 2026) ----
  static const Color _bg = Color(0xFFF8F5F0);
  static const Color _ink = Color(0xFF1E150E);
  static const Color _muted = Color(0xFF6E655C);
  static const Color _hairline = Color(0xFFE6DFD4);

  @override
  Widget build(BuildContext context) {
    bool keyboardIsOpened = MediaQuery.of(context).viewInsets.bottom != 0.0;
    // Dark coffee header (new logo) behind the status bar: light icons.
    // The "Dear Customers" popup shows once the screen has opened.
    return CoffeeStatusBar(
        strip: false,
        child: _CustomerNoticeOnOpen(
            child: Scaffold(
      backgroundColor: _bg,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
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
      body: GetBuilder<APIURLScreensCntrl>(
        builder: (_) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 600;
              final headerSize = isMobile ? 24.0 : 30.0;
              return SafeArea(
                top: false,
                child: ListView(
                  // The header runs behind the status bar. The bottom space
                  // keeps the form clear of the footer.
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // ----------------------- Heading
                            Center(
                              child: Text(
                                'Activate Device'.tr,
                                style: GoogleFonts.spaceGrotesk(
                                  color: _ink,
                                  fontSize: headerSize,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: Text(
                                'Enter your activation code to continue',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  color: _muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),

                            SizedBox(height: isMobile ? 40.0 : 56.0),

                            // ----------------------- Input label
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.only(left: 4, bottom: 8),
                                  child: Text(
                                    'Activation Code'.tr,
                                    style: GoogleFonts.inter(
                                      color: _ink,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // ----------------------- Input card
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border:
                                      Border.all(color: _hairline, width: 1),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.03),
                                      blurRadius: 12,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.pin_rounded,
                                      color: iPCntrl.ipController.text.isEmpty
                                          ? _muted
                                          : AppColors.customClr,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        autocorrect: false,
                                        enableSuggestions: false,
                                        controller: iPCntrl.ipController,
                                        textInputAction: TextInputAction.done,
                                        textCapitalization:
                                            TextCapitalization.characters,
                                        keyboardType: TextInputType.text,
                                        textDirection: TextDirection.ltr,
                                        style: GoogleFonts.inter(
                                          color: _ink,
                                          fontSize: 15,
                                          decoration: TextDecoration.none,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 1.0,
                                        ),
                                        validator: (value) {
                                          if (value != null &&
                                              value.isNotEmpty) {
                                            return null;
                                          }
                                          return "Field can't be empty".tr;
                                        },
                                        onFieldSubmitted: (_) {
                                          if (!iPCntrl.isAPIURLLoads.value) {
                                            iPCntrl.activateBranch(
                                                iPCntrl.ipController.text);
                                          }
                                        },
                                        onChanged: (text) {},
                                        textAlign: TextAlign.start,
                                        decoration: InputDecoration(
                                          hintText: 'e.g. 548775',
                                          hintStyle: GoogleFonts.inter(
                                            color: const Color(0xFFA3998E),
                                            fontSize: 14,
                                            letterSpacing: 0.5,
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  vertical: 16),
                                          fillColor: Colors.white,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            SizedBox(
                                height: Responsive.isMobile(context) ? 44 : 70),

                            // ----------------------- Activate button
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: InkWell(
                                highlightColor: Colors.transparent,
                                splashColor: Colors.transparent,
                                onTap: iPCntrl.isAPIURLLoads.value
                                    ? null
                                    : () {
                                        iPCntrl.activateBranch(
                                            iPCntrl.ipController.text);
                                      },
                                child: iPCntrl.isAPIURLLoads.value
                                    ? const Center(
                                        child: CupertinoActivityIndicator(
                                          color: AppColors.customClr,
                                        ),
                                      )
                                    : Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          gradient: const LinearGradient(
                                            colors: AppColors.coffeeGradient,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.customClr
                                                  .withValues(alpha: .35),
                                              blurRadius: 16,
                                              offset: const Offset(0, 8),
                                            )
                                          ],
                                        ),
                                        height: 54,
                                        width: double.infinity,
                                        child: Center(
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                'Activate',
                                                style: GoogleFonts.spaceGrotesk(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: 0.3,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(
                                                Icons.arrow_forward_rounded,
                                                color: Colors.white,
                                                size: 19,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    )));
  }
}

/// Shows the "Dear Customers" popup when the Activate Device screen opens,
/// once per visit. It waits for the page transition to finish, so the popup
/// doesn't appear over a half-faded screen.
class _CustomerNoticeOnOpen extends StatefulWidget {
  final Widget child;
  const _CustomerNoticeOnOpen({required this.child});

  @override
  State<_CustomerNoticeOnOpen> createState() => _CustomerNoticeOnOpenState();
}

class _CustomerNoticeOnOpenState extends State<_CustomerNoticeOnOpen> {
  Animation<double>? _routeAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final Animation<double>? animation = ModalRoute.of(context)?.animation;
      if (animation == null || animation.isCompleted) {
        _show();
      } else {
        _routeAnimation = animation;
        animation.addStatusListener(_onRouteStatus);
      }
    });
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _routeAnimation = null;
    _show();
  }

  void _show() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => const _CustomerNoticeDialog(),
    );
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "Dear Customers" popup. This app is only for Nahla staff, so a customer
/// who installed it by mistake is pointed to the Nahla Online app. OK, or a
/// tap outside, closes it.
class _CustomerNoticeDialog extends StatelessWidget {
  const _CustomerNoticeDialog();

  @override
  Widget build(BuildContext context) {
    final bodyStyle = GoogleFonts.inter(
      color: APIURLScreens._muted,
      fontSize: 13.5,
      height: 1.5,
    );
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.beige,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.customClr,
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Dear Customers',
                textAlign: TextAlign.center,
                style: GoogleFonts.spaceGrotesk(
                  color: APIURLScreens._ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  style: bodyStyle,
                  children: [
                    const TextSpan(
                      text: "This app is only for Nahla's sales and delivery "
                          "teams. If you're a Nahla customer, please use the ",
                    ),
                    TextSpan(
                      text: 'Nahla Online',
                      style: bodyStyle.copyWith(
                        color: APIURLScreens._ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const TextSpan(text: ' app instead.'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              // Same coffee gradient as the Activate button
              Material(
                color: Colors.transparent,
                child: Ink(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: AppColors.coffeeGradient,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(context).pop(),
                    child: Center(
                      child: Text(
                        'OK',
                        style: GoogleFonts.spaceGrotesk(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
