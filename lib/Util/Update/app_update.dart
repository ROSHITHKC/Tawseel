import 'dart:io';

import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;

/// Nahla Tawseel in the stores, opened when the server says this version is
/// too old ("Application outdated").
const String kAppStoreUrl =
    'https://apps.apple.com/sa/app/nahla-tawseel-sales-man-app/id6472577935';
const String kPlayStoreUrl =
    'https://play.google.com/store/apps/details?id=com.nahlaonline.tawsil';

/// The store this phone updates from, for messages: "the App Store" on
/// iPhone, "Google Play" on Android.
String get storeName => Platform.isIOS ? 'the App Store' : 'Google Play';

/// What [updateApp] managed to do.
enum AppUpdateOutcome {
  /// Google Play's own update screen came up inside the app (Android). It
  /// downloads, installs and restarts the app; if the user closed it, Update
  /// now brings it back.
  updateShown,

  /// The app's page in the App Store / Google Play was opened.
  storeOpened,

  /// Neither worked (no store app and no browser).
  failed,
}

/// Gets the latest version. On Android, Google Play's in-app update when Play
/// has a newer version for this phone; otherwise, and on iPhone, the app's
/// store page.
Future<AppUpdateOutcome> updateApp() async {
  if (Platform.isAndroid && await _playInAppUpdate()) {
    return AppUpdateOutcome.updateShown;
  }
  return await openStorePage()
      ? AppUpdateOutcome.storeOpened
      : AppUpdateOutcome.failed;
}

/// Google Play's full-screen update. False when it can't be used: the app
/// wasn't installed from Google Play (an APK), Play has nothing newer yet
/// (the release is still rolling out), or Play's update failed.
Future<bool> _playInAppUpdate() async {
  try {
    final AppUpdateInfo info = await InAppUpdate.checkForUpdate();
    // An update started earlier and left half way: bring it back.
    final bool resuming = info.updateAvailability ==
        UpdateAvailability.developerTriggeredUpdateInProgress;
    final bool available =
        info.updateAvailability == UpdateAvailability.updateAvailable &&
            info.immediateUpdateAllowed;
    if (!resuming && !available) return false;
    final AppUpdateResult result = await InAppUpdate.performImmediateUpdate();
    // Closed by the user counts as shown: no store page on top of it.
    return result != AppUpdateResult.inAppUpdateFailed;
  } catch (_) {
    return false;
  }
}

/// Opens Nahla Tawseel's page in the App Store (iPhone) or Google Play
/// (Android). False when nothing could open it.
Future<bool> openStorePage() async {
  final Uri url = Uri.parse(Platform.isIOS ? kAppStoreUrl : kPlayStoreUrl);
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
