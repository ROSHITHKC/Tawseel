import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';

toastMessage(String message, [isShort = true, int gravity = 2]) {
  return Fluttertoast.showToast(
      msg: message,
      toastLength: isShort ? Toast.LENGTH_SHORT : Toast.LENGTH_LONG,
      gravity: gravity == 2
          ? ToastGravity.BOTTOM
          : (gravity == 1 ? ToastGravity.CENTER : ToastGravity.TOP),
      backgroundColor: AppColors.espresso,
      textColor: Colors.white,
      fontSize: 16.0);
}

snackBars(String message) {
  ScaffoldMessenger.of(Get.context!).showSnackBar(SnackBar(
    content: Text(message),
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 1),
    backgroundColor: AppColors.customClr,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
    ),
  ));
}

/// An error message that stays up long enough to read, with an optional
/// Retry button. Replaces any snackbar already showing, so several failures
/// at once don't queue up.
void errorSnackBar(String message, {VoidCallback? onRetry}) {
  final context = Get.context;
  if (context == null) {
    toastMessage(message);
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    behavior: SnackBarBehavior.floating,
    duration: Duration(seconds: onRetry == null ? 3 : 5),
    backgroundColor: AppColors.espresso,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
    ),
    action: onRetry == null
        ? null
        : SnackBarAction(
            label: 'Retry',
            textColor: AppColors.beige,
            onPressed: onRetry,
          ),
  ));
}
