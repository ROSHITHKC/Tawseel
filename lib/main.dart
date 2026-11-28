import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Firebase/firebase_api.dart';
import 'package:nahlatawsil/firebase_options.dart';
import 'Screens/Splash Screen/splash.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Set up the background message handler
  FirebaseMessaging.onBackgroundMessage(handleBackgroundMessage);

  // Get the initial message that opened the app from a terminated state
  RemoteMessage? initialMessage =
      await FirebaseMessaging.instance.getInitialMessage();
  // SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
  runApp(MyApp(initialMessage: initialMessage));
//   runApp(MyApp());
}

class MyApp extends StatelessWidget {
  final RemoteMessage? initialMessage;
  MyApp({super.key, this.initialMessage});
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nahla Tawsil',
      // Coffee theme (Nahla Online colours), so default widgets such as
      // dialogs, date pickers and progress bars match the screens.
      theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.customClr,
            primary: AppColors.customClr,
          ),
          scaffoldBackgroundColor: AppColors.page,
          useMaterial3: true),
      home: SplashScreen(),
      navigatorKey: navigatorKey,
      getPages: [
        GetPage(
          name: SplashScreen.route,
          page: () {
            return SplashScreen();
          },
        ),
      ],
    );
  }
}
