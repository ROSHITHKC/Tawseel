import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Screens/Login%20Screen/otp_verification.dart';
import 'package:nahlatawsil/Util/Firebase/firebase_api.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Validation/sign_in_input.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Screens/Dashboard screen/zoomDrawer.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';

/// Sign-in with mobile number and OTP.
///
/// Step 1, LoginPage: [sendOtp] asks the server to send a code to the mobile
/// number and opens the OTP screen. Step 2, OtpVerificationPage: [verifyOtp]
/// checks the code; when it is right the UserToken is saved and the
/// dashboard opens.
class LoginCntrl extends GetxController {
  /// Seconds before another code can be requested.
  static const int resendWaitSeconds = 60;

  /// Same application token the other API calls send.
  static const String _applicationToken =
      "8F1f84St4PGif2rrfZd7e/*3662293u09mfwdscmNLPO]77lUa73Q57";

  final TextEditingController mobileController = TextEditingController();
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  final RxBool isSendingOtp = false.obs;
  final RxBool isResendingOtp = false.obs;
  final RxBool isVerifyingOtp = false.obs;

  /// Countdown until "Resend code" is available; 0 when it is.
  final RxInt resendSeconds = 0.obs;

  /// The number the last code was sent to (05XXXXXXXX).
  String otpMobile = '';

  /// OTPToken from getLoginOTP for the last code sent; the verify call sends
  /// it back with the code.
  String _otpToken = '';

  String _deviceID = '';
  Timer? _resendTimer;

  @override
  void onInit() {
    FireBaseAPI().initNotifications();
    super.onInit();
  }

  @override
  void onClose() {
    _resendTimer?.cancel();
    super.onClose();
  }

//-------- Step 1: send the code

  /// Sends a code to the number on the login screen and opens the OTP screen.
  /// Coming back and pressing Send OTP again for the same number while the
  /// resend countdown is running reopens the OTP screen without a new SMS.
  Future<void> sendOtp(String deviceID) async {
    if (isSendingOtp.value) return;
    final mobile = normalizeMobile(mobileController.text);
    if (mobileController.text != mobile) {
      mobileController.value = TextEditingValue(
        text: mobile,
        selection: TextSelection.collapsed(offset: mobile.length),
      );
    }
    _deviceID = deviceID;
    if (mobile == otpMobile && resendSeconds.value > 0) {
      _openOtpScreen();
      return;
    }
    isSendingOtp.value = true;
    try {
      final apiUrl = await _savedApiUrl();
      if (apiUrl == null) {
        errorSnackBar("API URL is missing.");
        return;
      }
      final reply = await _requestOtp(apiUrl: apiUrl, mobile: mobile);
      if (!reply.ok) {
        errorSnackBar(reply.message);
        return;
      }
      otpMobile = mobile;
      _otpToken = reply.otpToken ?? '';
      _startResendTimer();
      _openOtpScreen();
    } catch (e) {
      errorSnackBar(friendlyErrorMessage(e), onRetry: () => sendOtp(deviceID));
    } finally {
      isSendingOtp.value = false;
    }
  }

  void _openOtpScreen() {
    Get.to(() => const OtpVerificationPage(),
        transition: Transition.rightToLeft);
  }

//-------- Step 2: resend and check the code

  /// Sends a new code to [otpMobile] once the countdown has finished.
  /// Returns true when it was sent.
  Future<bool> resendOtp() async {
    if (isResendingOtp.value || resendSeconds.value > 0 || otpMobile.isEmpty) {
      return false;
    }
    isResendingOtp.value = true;
    try {
      final apiUrl = await _savedApiUrl();
      if (apiUrl == null) {
        errorSnackBar("API URL is missing.");
        return false;
      }
      final reply = await _requestOtp(apiUrl: apiUrl, mobile: otpMobile);
      if (!reply.ok) {
        errorSnackBar(reply.message);
        return false;
      }
      _otpToken = reply.otpToken ?? '';
      _startResendTimer();
      return true;
    } catch (e) {
      errorSnackBar(friendlyErrorMessage(e));
      return false;
    } finally {
      isResendingOtp.value = false;
    }
  }

  /// Checks [otp] for [otpMobile]. When it is right the UserToken is saved
  /// and the dashboard opens. Returns the message to show under the code
  /// boxes, or null when there is nothing to show.
  Future<String?> verifyOtp(String otp) async {
    if (isVerifyingOtp.value) return null;
    isVerifyingOtp.value = true;
    try {
      final apiUrl = await _savedApiUrl();
      if (apiUrl == null) return "API URL is missing.";
      final reply = await _confirmOtp(
        apiUrl: apiUrl,
        mobile: otpMobile,
        otp: otp,
        otpToken: _otpToken,
        deviceID: _deviceID,
        fcmToken: await _pushToken(),
        platform: Platform.isAndroid ? "A" : "I",
      );
      if (!reply.ok) return reply.message;
      final String userToken = reply.userToken ?? '';
      if (userToken.isEmpty) return "Sign-in failed. Please try again.";
      // A new sign-in: forget the name saved for the home screen, so it is
      // loaded again ("hard") and never greets this user with the name of
      // whoever signed in on this phone before.
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('dashboardUserName');
      // Save before leaving: this controller goes away with the login screens.
      await saveToken(userToken);
      await saveDeviceID(_deviceID);
      _resendTimer?.cancel();
      Get.offAll(() => DashboardScreen(userToken: userToken),
          transition: Transition.circularReveal);
      return null;
    } catch (e) {
      return friendlyErrorMessage(e);
    } finally {
      isVerifyingOtp.value = false;
    }
  }

//------------------------------

  Future<String?> _savedApiUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final apiUrl = prefs.getString('apiUrl');
    return (apiUrl == null || apiUrl.isEmpty) ? null : apiUrl;
  }

  /// The push token must not block or break sign-in: it gives up after a
  /// few seconds and signs in without it. On iOS, Firebase can only make the
  /// token once Apple's push token (APNs) has arrived, which can take a
  /// moment after the app starts, so it waits up to 5 seconds for that first.
  Future<String?> _pushToken() async {
    try {
      final FirebaseMessaging messaging = FirebaseMessaging.instance;
      if (Platform.isIOS) {
        String? apnsToken = await messaging.getAPNSToken();
        for (int i = 0; apnsToken == null && i < 10; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          apnsToken = await messaging.getAPNSToken();
        }
        if (apnsToken == null) return null;
      }
      return await messaging.getToken().timeout(const Duration(seconds: 10));
    } catch (_) {
      return null;
    }
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    resendSeconds.value = resendWaitSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendSeconds.value <= 1) {
        resendSeconds.value = 0;
        timer.cancel();
      } else {
        resendSeconds.value--;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // OTP API: getLoginOTP sends the code, getUserLogin checks it and returns
  // the UserToken.
  // ---------------------------------------------------------------------------

  /// Asks the server to send a code to [mobile] (05XXXXXXXX).
  ///
  /// POST {apiUrl}/getLoginOTP with ApplicationToken and MobileNumber. The
  /// reply is { "error": false, "OTPToken": "...", "message": "..." }; on
  /// success the OTPToken is returned for the verify call.
  Future<OtpReply> _requestOtp({
    required String apiUrl,
    required String mobile,
  }) async {
    final response = await http
        .post(
          apiUri(apiUrl, 'getLoginOTP'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            "ApplicationToken": _applicationToken,
            "MobileNumber": mobile,
          }),
        )
        .timeout(kApiTimeout);
    final data = tryDecodeJson(response.body);
    if (response.statusCode != 200) {
      return OtpReply.failed(
          serverMessage(data, serverErrorMessage(response.statusCode)));
    }
    if (data is! Map) {
      throw const FormatException('Unexpected getLoginOTP reply');
    }
    if (data['error'] == true) {
      return OtpReply.failed(
          serverMessage(data, "Couldn't send the code. Please try again."));
    }
    final String otpToken = (data['OTPToken'] ?? '').toString().trim();
    if (otpToken.isEmpty) {
      return const OtpReply.failed("Couldn't send the code. Please try again.");
    }
    return OtpReply.ok(otpToken: otpToken);
  }

  /// Checks [otp] for [mobile], with the [otpToken] from getLoginOTP.
  ///
  /// POST {apiUrl}/getUserLogin with ApplicationToken, OTP, MobileNumber,
  /// OTPToken, DeviceID, DeviceFCM and Platform. The reply is
  /// { "error": false, "UserToken": "...", "message": "..." }; on success
  /// the UserToken is returned.
  Future<OtpReply> _confirmOtp({
    required String apiUrl,
    required String mobile,
    required String otp,
    required String otpToken,
    required String deviceID,
    required String? fcmToken,
    required String platform,
  }) async {
    final response = await http
        .post(
          apiUri(apiUrl, 'getUserLogin'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            "ApplicationToken": _applicationToken,
            "OTP": otp,
            "MobileNumber": mobile,
            "OTPToken": otpToken,
            "DeviceID": deviceID,
            "DeviceFCM": fcmToken,
            "Platform": platform,
          }),
        )
        .timeout(kApiTimeout);
    final data = tryDecodeJson(response.body);
    if (response.statusCode != 200) {
      return OtpReply.failed(
          serverMessage(data, serverErrorMessage(response.statusCode)));
    }
    if (data is! Map) {
      throw const FormatException('Unexpected getUserLogin reply');
    }
    if (data['error'] == true) {
      // Wrong or expired code, or another refusal: show the server's message.
      return OtpReply.failed(serverMessage(
          data, "Sign-in failed. Please check the code and try again."));
    }
    // verifyOtp treats a missing UserToken as a failed sign-in.
    return OtpReply.ok(userToken: (data['UserToken'] ?? '').toString().trim());
  }

//------------------------------

  Future<void> saveToken(userToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('UserToken', userToken ?? '');
    update();
  }

  //------------
  Future<void> saveDeviceID(String deviceID) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('deviceID', deviceID);
    update();
  }
}

/// The server's answer to a send-code or check-code request.
class OtpReply {
  final bool ok;
  final String message;

  /// From getLoginOTP: identifies the code that was sent.
  final String? otpToken;

  /// From the verify call: the login session token.
  final String? userToken;

  const OtpReply.ok({this.otpToken, this.userToken})
      : ok = true,
        message = '';

  const OtpReply.failed(this.message)
      : ok = false,
        otpToken = null,
        userToken = null;
}
