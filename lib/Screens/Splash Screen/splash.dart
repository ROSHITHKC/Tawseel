import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Screens/API%20URL%20Screen/apiurl.dart';
import 'package:nahlatawsil/Screens/Server%20Error%20Screen/server.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Dashboard screen/zoomDrawer.dart';
import '../Login Screen/login.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Util/Network/network_helper.dart';

class SplashScreen extends StatefulWidget {
  static const route = '/splash';

  SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String userNAme = '';
  String passWrd = '';
  String userTOKEN = '';
  String? deviceID;
  String? tokenValidity;
  String? responseMsg;
  String locationMessage = "";
  String? errorMessage;

  /// The device ID, read once at start; the login page sends it.
  late final Future<void> _deviceIdReady;

  @override
  void initState() {
    super.initState();
    _deviceIdReady = getDeviceId();
    checkServerStatus();
  }

  // Gold of the Nahla Tawseel logo, for text on the dark splash.
  static const Color _gold = Color(0xFFC49A6C);

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    // The new logo is made for dark backgrounds, so the splash is dark coffee
    // (light status bar icons).
    return CoffeeStatusBar(
        strip: false,
        child: Scaffold(
          backgroundColor: AppColors.espresso,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
          floatingActionButton: SafeArea(
            bottom: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Powered By',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.rubik(
                        color: const Color(0x8CFFFFFF),
                        fontSize: 9,
                        fontWeight: FontWeight.w400),
                  ),
                  Text(
                    'Novasoft Technologies',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                        decoration: TextDecoration.underline,
                        decorationColor: _gold,
                        color: _gold,
                        fontWeight: FontWeight.w600,
                        fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
          body: Stack(
            children: [
              const Positioned.fill(child: _SplashBackground()),
              Center(
                child: Image.asset(
                  "assets/images/nahla-tawseel-stacked-reverse.png",
                  width: 230,
                  // Decode at screen size, not the 2000 px original.
                  cacheWidth: (230 * dpr).round(),
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
        ));
  }

//----------------------------------------------- getDeviceId
  Future<void> getDeviceId() async {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();

    /// Android , iOS & Unknown Device ID
    try {
      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        deviceID = androidInfo.id;
      } else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        deviceID = iosInfo.identifierForVendor;
      } else {
        deviceID = 'null';
      }
    } catch (e) {}
  }

  //----------------------------------- ServerStatus

  Future<void> checkServerStatus() async {
    const String applicationToken =
        "8F1f84St4PGif2rrfZd7e/*3662293u09mfwdscmNLPO]77lUa73Q57";
    // The version the server checks ("Application outdated"). Keep it the
    // same as the version in pubspec.yaml, and set the server to match.
    const String currentAppVersion = "6.0.0";
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiUrl = prefs.getString('apiUrl') ?? "";
      final token = prefs.getString('UserToken');
      if (apiUrl.isEmpty) {
        Get.offAll(() => APIURLScreens(), transition: Transition.fade);
        return;
      }
      final url = apiUri(apiUrl, 'getServerStatus');
      final body = {
        "ApplicationToken": applicationToken,
        "Platform": Platform.isAndroid ? "A" : "I",
        "ApplicationVersion": currentAppVersion,
        "UserToken": token,
      };
      final response = await http
          .post(url,
              headers: {'Content-Type': 'application/json; charset=UTF-8'},
              body: jsonEncode(body))
          .timeout(kApiTimeout);
      final dynamic jsonResponse = tryDecodeJson(response.body);
      if (response.statusCode != 200) {
        // The error screen always has Try again (the splash used to stay
        // with only a toast).
        _showServerError(serverMessage(
            jsonResponse, serverErrorMessage(response.statusCode)));
        return;
      }
      if (jsonResponse is! Map) {
        throw const FormatException('Unexpected getServerStatus reply');
      }
      responseMsg = (jsonResponse["message"] ?? "").toString();
      tokenValidity = jsonResponse["TokenValidity"]?.toString();
      if (responseMsg == kAppOutdatedMessage) {
        _showServerError(responseMsg);
      } else if (tokenValidity == "Valid") {
        Get.offAll(() => DashboardScreen(userToken: token),
            transition: Transition.circularReveal);
      } else {
        // "Expired", or any other answer (the splash used to stay for good):
        // sign in again, once the device ID is read.
        await Future.wait<void>([
          _deviceIdReady,
          Future<void>.delayed(const Duration(seconds: 1)),
        ]);
        Get.offAll(() => LoginPage(deviceID: deviceID),
            transition: Transition.circularReveal);
      }
    } catch (e) {
      // A plain message for every kind of failure, including the timeout.
      _showServerError(friendlyErrorMessage(e));
    }
  }

  /// The error screen with [message] (it says something itself when the
  /// message is empty) and Try again.
  void _showServerError(String? message) {
    errorMessage = message;
    Get.offAll(() => ServerErrorScreen(responseMsg: message),
        transition: Transition.fade);
  }

  //-----------------------------------
  checkLoginStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    userTOKEN = prefs.getString("UserToken") ?? "";
    setState(() {});
  }

  //----------------------------------
}

/// Full-screen coffee background with a soft warm glow behind the logo.
class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.espresso,
            AppColors.espresso1,
            AppColors.espresso2,
          ],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.05),
            radius: 0.8,
            colors: [Color(0x596D573F), Color(0x00231A11)],
          ),
        ),
        child: SizedBox.expand(),
      ),
    );
  }
}
