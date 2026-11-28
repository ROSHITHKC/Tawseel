import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' as foundation show compute;
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Screens/Splash%20Screen/splash.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How long a normal API call may run before the app gives up on it.
const Duration kApiTimeout = Duration(seconds: 30);

/// Requests that upload a photo (vehicle tracking) get more time.
const Duration kUploadTimeout = Duration(seconds: 90);

/// The address of API [endpoint] on the branch server [base] (the saved
/// apiUrl), with exactly one "/" between them whether or not [base] ends
/// with one. (Most calls put the name straight after the saved address and
/// three added a "/" as well, which made "…//getLoginOTP".)
Uri apiUri(String? base, String endpoint) {
  final String root = (base ?? '').trim();
  final String path =
      endpoint.startsWith('/') ? endpoint.substring(1) : endpoint;
  return Uri.parse(root.endsWith('/') ? '$root$path' : '$root/$path');
}

/// A short message for the user when a request fails. It never contains the
/// server address, tokens or exception details.
String friendlyErrorMessage(Object error) {
  if (error is TimeoutException) {
    return "The server is taking too long to respond. Please try again.";
  }
  if (error is SocketException ||
      error is HandshakeException ||
      error is http.ClientException) {
    return "Couldn't reach the server. Check your internet connection and try again.";
  }
  if (error is FormatException) {
    return "The server sent an unexpected response. Please try again.";
  }
  return "Something went wrong. Please try again.";
}

/// Like [friendlyErrorMessage], for requests that save something. After a
/// timeout the server may still have saved it, so the user is asked to check
/// [checkIn] before sending it again.
String friendlySaveErrorMessage(Object error, {required String checkIn}) {
  if (error is TimeoutException) {
    return "No reply from the server. It may still have been saved, so check "
        "$checkIn before trying again.";
  }
  return friendlyErrorMessage(error);
}

/// Message for a reply that is not HTTP 200.
String serverErrorMessage(int statusCode) =>
    "Server error ($statusCode). Please try again later.";

/// The decoded JSON body, or null when the body isn't JSON.
dynamic tryDecodeJson(String body) {
  try {
    return jsonDecode(body);
  } catch (_) {
    return null;
  }
}

/// Decodes a large JSON reply (such as the full customer list) on a
/// background isolate. Since Flutter 3.29, Dart runs on Android's main
/// thread, so parsing a big reply there can make Android report that the app
/// isn't responding. Throws a [FormatException] when [body] isn't JSON.
Future<dynamic> decodeJsonInBackground(String body) =>
    foundation.compute(jsonDecode, body);

/// The server's own message from a JSON reply, or [fallback] when it has none.
String serverMessage(dynamic json, String fallback) {
  if (json is Map) {
    final msg = (json['message'] ?? json['Message'] ?? '').toString().trim();
    if (msg.isNotEmpty) return msg;
  }
  return fallback;
}

/// True when the reply says the login session is no longer valid.
bool isSessionExpired(int statusCode, [dynamic json]) {
  if (statusCode == 401) return true;
  if (json is Map) {
    if ((json['TokenValidity'] ?? '').toString().toLowerCase() == 'expired') {
      return true;
    }
    final msg =
        (json['message'] ?? json['Message'] ?? '').toString().toLowerCase();
    if (msg.contains('session expired') || msg.contains('token expired')) {
      return true;
    }
  }
  return false;
}

DateTime? _lastSessionRedirect;

/// Clears the saved login and restarts from the splash screen, which checks
/// the session again and opens the login page. Several screens can detect
/// the expiry at the same moment, so repeat calls within a few seconds are
/// ignored.
Future<void> handleSessionExpired() async {
  final now = DateTime.now();
  final last = _lastSessionRedirect;
  if (last != null && now.difference(last) < const Duration(seconds: 10)) {
    return;
  }
  _lastSessionRedirect = now;
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('UserToken');
  // The next person to sign in may be someone else: the home screen loads
  // the name again.
  await prefs.remove('dashboardUserName');
  toastMessage("Your session has expired. Please log in again.");
  Get.offAll(() => SplashScreen());
}
