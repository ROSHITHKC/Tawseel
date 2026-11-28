import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Responsive/responsive.dart';
import 'package:url_launcher/url_launcher.dart';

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
    return LightStatusBar(child: Scaffold(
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
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    SizedBox(height: isMobile ? 60.0 : 110.0),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // ----------------------- Icon badge
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: AppColors.coffeeGradient,
                                ),
                                borderRadius: BorderRadius.circular(26),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.customClr.withOpacity(0.3),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.dns_rounded,
                                color: Colors.white,
                                size: 38,
                              ),
                            ),

                            SizedBox(height: isMobile ? 28.0 : 36.0),

                            // ----------------------- Heading
                            Center(
                              child: Text(
                                'API URL'.tr,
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
                                'Eg: http://192.16.1.200:84/api/',
                                style: GoogleFonts.inter(
                                  color: _muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),

                            SizedBox(height: isMobile ? 40.0 : 56.0),

                            // ----------------------- Input card
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.only(left: 4, bottom: 8),
                                  child: Text(
                                    'IP Address'.tr,
                                    style: GoogleFonts.inter(
                                      color: _ink,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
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
                                      color: Colors.black.withOpacity(0.03),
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
                                      Icons.link_rounded,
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
                                            TextCapitalization.none,
                                        keyboardType: TextInputType.url,
                                        textDirection: TextDirection.ltr,
                                        style: GoogleFonts.inter(
                                          color: _ink,
                                          fontSize: 15,
                                          decoration: TextDecoration.none,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        validator: (value) {
                                          if (value != null &&
                                              value.isNotEmpty) {
                                            return null;
                                          }
                                          return "Field can't be empty".tr;
                                        },
                                        onChanged: (text) {},
                                        textAlign: TextAlign.start,
                                        decoration: InputDecoration(
                                          hintText: 'IP Address'.tr,
                                          hintStyle: GoogleFonts.inter(
                                            color: const Color(0xFFA3998E),
                                            fontSize: 14,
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

                            // ----------------------- Register button
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: InkWell(
                                highlightColor: Colors.transparent,
                                splashColor: Colors.transparent,
                                onTap: iPCntrl.isAPIURLLoads.value
                                    ? null
                                    : () {
                                        iPCntrl.saveApiUrl(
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
                                                  .withOpacity(.35),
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
                                                'Register',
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
    ));
  }
}
