import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Screens/Splash%20Screen/splash.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart'
    show DocColors, docCardDecoration;

/// The server's "please update" message (sent by getServerStatus).
const String kAppOutdatedMessage =
    'Application outdated, Please update to latest version.';

/// Shown when the start-up check fails: why, and Try again, which starts
/// again from the splash. "Application outdated" asks for the latest
/// version first. There is always a way on (it used to have no button for
/// some messages, and could show the word "null").
class ServerErrorScreen extends StatelessWidget {
  final String? responseMsg;
  const ServerErrorScreen({super.key, this.responseMsg});

  @override
  Widget build(BuildContext context) {
    final String text = (responseMsg ?? '').trim();
    final bool outdated = text == kAppOutdatedMessage;
    final String message =
        text.isEmpty ? 'Something went wrong. Please try again.' : text;
    return LightStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
                  decoration: docCardDecoration(radius: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: outdated
                                ? DocColors.beige
                                : DocColors.alertFill,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            outdated
                                ? Icons.system_update_rounded
                                : Icons.cloud_off_rounded,
                            size: 34,
                            color:
                                outdated ? DocColors.bronze : DocColors.alert,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        outdated ? 'Update needed' : "Can't reach the server",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: DocColors.ink,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: DocColors.muted,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          height: 1.45,
                        ),
                      ),
                      if (outdated) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Install the latest Nahla Tawseel, then tap '
                          'Check again.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            color: DocColors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1.45,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      CoffeeActionButton(
                        icon: Icons.refresh_rounded,
                        label: outdated ? 'Check again' : 'Try again',
                        onTap: () {
                          Get.offAll(() => SplashScreen());
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
