import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Runs [task] while a blocking loading dialog is shown and always closes
/// that same dialog afterwards, also when the task fails.
///
/// The back button can't dismiss the dialog, and closing it removes only this
/// dialog's route, so the screen underneath is never popped by mistake.
Future<T> runWithLoadingDialog<T>(
  Future<T> Function() task, {
  BuildContext? context,
  WidgetBuilder? builder,
}) async {
  final ctx = context ?? Get.context;
  if (ctx == null) return task();

  final navigator = Navigator.of(ctx, rootNavigator: true);
  final route = DialogRoute<void>(
    context: ctx,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: (builder ?? _defaultLoader)(dialogContext),
    ),
  );
  navigator.push(route);
  try {
    return await task();
  } finally {
    if (route.isCurrent) {
      // Still on top: close it normally (with its fade-out).
      navigator.pop();
    } else if (route.isActive) {
      // Something was opened above it: remove just this dialog.
      navigator.removeRoute(route);
    }
  }
}

Widget _defaultLoader(BuildContext context) {
  return const AlertDialog(
    content: Padding(
      padding: EdgeInsets.all(8.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 10),
          Text("Loading..."),
        ],
      ),
    ),
  );
}
