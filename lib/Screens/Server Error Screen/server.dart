import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Screens/Splash%20Screen/splash.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Update/app_update.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart'
    show DocColors, docCardDecoration;

/// The server's "please update" message (sent by getServerStatus).
const String kAppOutdatedMessage =
    'Application outdated, Please update to latest version.';

/// Whether the server's [message] says this version is too old. Not an exact
/// match with [kAppOutdatedMessage], so a change of capitals or punctuation
/// on the server still leads to the update.
bool isAppOutdatedMessage(String? message) =>
    (message ?? '').toLowerCase().contains('application outdated');

/// Shown when the start-up check fails: why, and Try again, which starts
/// again from the splash. There is always a way on (it used to have no
/// button for some messages, and could show the word "null").
///
/// "Application outdated" makes it the update screen: after a moment it
/// opens the update by itself (Google Play's in-app update on Android when
/// Play has the new version, otherwise the App Store / Google Play page),
/// with Update now to open it again and Check again to start over once
/// updated.
class ServerErrorScreen extends StatefulWidget {
  final String? responseMsg;
  const ServerErrorScreen({super.key, this.responseMsg});

  @override
  State<ServerErrorScreen> createState() => _ServerErrorScreenState();
}

class _ServerErrorScreenState extends State<ServerErrorScreen> {
  /// The update opening on its own, long enough after the screen appears for
  /// the message to be read.
  Timer? _autoUpdate;
  bool _updating = false;

  String get _text => (widget.responseMsg ?? '').trim();
  bool get _outdated => isAppOutdatedMessage(_text);

  @override
  void initState() {
    super.initState();
    if (_outdated) {
      _updating = true;
      _autoUpdate = Timer(const Duration(milliseconds: 1200), _runUpdate);
    }
  }

  @override
  void dispose() {
    _autoUpdate?.cancel();
    super.dispose();
  }

  void _updateNow() {
    if (_updating) return;
    setState(() => _updating = true);
    _runUpdate();
  }

  Future<void> _runUpdate() async {
    if (!mounted) return;
    final AppUpdateOutcome outcome = await updateApp();
    if (!mounted) return;
    setState(() => _updating = false);
    if (outcome == AppUpdateOutcome.failed) {
      toastMessage(
          "Couldn't open $storeName. Update Nahla Tawseel there, then tap "
          'Check again.',
          false);
    }
  }

  void _startOver() {
    _autoUpdate?.cancel();
    Get.offAll(() => SplashScreen());
  }

  @override
  Widget build(BuildContext context) {
    final bool outdated = _outdated;
    final String message =
        _text.isEmpty ? 'Something went wrong. Please try again.' : _text;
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
                          'Get the latest Nahla Tawseel from $storeName. If '
                          'it is already updated, tap Check again.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            color: DocColors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 24),
                        CoffeeActionButton(
                          icon: Icons.system_update_rounded,
                          label: 'Update now',
                          busyLabel: 'Opening $storeName…',
                          busy: _updating,
                          onTap: _updateNow,
                        ),
                        const SizedBox(height: 10),
                        CoffeeSecondaryButton(
                          label: 'Check again',
                          onTap: _startOver,
                        ),
                      ] else ...[
                        const SizedBox(height: 24),
                        CoffeeActionButton(
                          icon: Icons.refresh_rounded,
                          label: 'Try again',
                          onTap: _startOver,
                        ),
                      ],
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
