import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/firebase_options.dart';
import '../../Screens/Splash Screen/splash.dart';

@pragma('vm:entry-point')
Future handleBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> backgroundHandler(
    NotificationResponse notificationResponse) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class FireBaseAPI {
  final FirebaseMessaging firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final AndroidNotificationChannel _androidChannel =
      const AndroidNotificationChannel(
    'your_channel_id',
    'Your Channel Name',
    importance: Importance.high,
    enableLights: true,
    playSound: true,
    enableVibration: true,
    showBadge: true,
  );

  Future<void> initNotifications() async {
    await firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      announcement: false,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
          critical: false,
          provisional: false,
        );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
          critical: false,
          provisional: false,
        );
    FirebaseMessaging.onBackgroundMessage(handleBackgroundMessage);
    initPushNotifications();
    initLocalNotifications();
  }

  void handleMessage(RemoteMessage? message) {
    if (message == null) return;
    Get.toNamed(SplashScreen.route, arguments: message);
  }

  Future<void> initLocalNotifications() async {
    final DarwinInitializationSettings iOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      requestCriticalPermission: true,
      requestProvisionalPermission: true,
      defaultPresentAlert: true,
      defaultPresentSound: true,
      defaultPresentBadge: true,
      // onDidReceiveLocalNotification: (id, title, body, payload) async {
      //   if (payload != null) {
      //     try {
      //       final data = jsonDecode(payload) as Map<String, dynamic>;
      //       final dataMessage = RemoteMessage(data: data);
      //       handleMessage(dataMessage);
      //     } catch (e) {
      //       //  print("Error decoding payload: $e");
      //     }
      //   }
      // },
    );

    const AndroidInitializationSettings android =
        AndroidInitializationSettings('@drawable/ic_launcher');

    final InitializationSettings settings =
        InitializationSettings(android: android, iOS: iOS, macOS: iOS);

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse details) async {
        if (details.payload != null && details.payload!.isNotEmpty) {
          try {
            final message = RemoteMessage.fromMap(
              jsonDecode(details.payload!),
            );
            handleMessage(message);
          } catch (e) {
            //  debugPrint(e.toString());
          }
        }
      },
      onDidReceiveBackgroundNotificationResponse: backgroundHandler,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_androidChannel);
  }

  Future<void> initPushNotifications() async {
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.instance.getInitialMessage().then((handleMessage));
    FirebaseMessaging.onMessageOpenedApp.listen((handleMessage));

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null && notification.title != null) {
        if (Platform.isAndroid) {
          _localNotifications.show(
            id: notification.hashCode,
            title: notification.title,
            body: notification.body,
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                _androidChannel.id,
                _androidChannel.name,
                channelDescription: _androidChannel.description,
                icon: '@mipmap/ic_launcher',
                importance: Importance.max,
                priority: Priority.high,
                enableLights: true,
                enableVibration: true,
                playSound: true,
              ),
            ),
            payload: jsonEncode(message.toMap()),
          );
          // _localNotifications.show(
          //   notification.hashCode,
          //   notification.title!,
          //   notification.body ?? '',
          //   NotificationDetails(
          //     android: AndroidNotificationDetails(
          //       _androidChannel.id,
          //       _androidChannel.name,
          //       channelDescription: _androidChannel.description,
          //       icon: '@drawable/ic_launcher',
          //       importance: Importance.max,
          //       priority: Priority.high,
          //       enableLights: true,
          //       enableVibration: true,
          //       playSound: true,
          //     ),
          //   ),
          //   payload: jsonEncode(message.toMap()),
          // );
        } else if (Platform.isIOS) {
          /// Prevent duplicate notification when the app is in the foreground
          if (message.data.isNotEmpty) {}
        }
      }
    });
  }
}
