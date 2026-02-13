import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:push_msg_notification/firebase_options.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static final FirebaseMessaging _firebaseMessaging =
      FirebaseMessaging.instance;

  // handles message when the app is in the background or terminated
  @pragma('vm:entry-point')
  static Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
  ) async {
    // firebase must be initialized in background isolate
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // initialize local notification plugin and show notification
    await _initializeLocalNotification();
    await _showFlutterNotification(message);
  }

  // Initializes Firebase messaging and local notification
  static Future<void> initializeNotification() async {
    // request permission
    await _firebaseMessaging.requestPermission();

    //called when message is received while app is in foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      await _showFlutterNotification(message);
    });

    // called when app is brought to foreground from background by tapping a notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("App opened from background notification: ${message.data}");
    });

    // get and print fcm token
    await _getFcmToken();

    // initialize the local notification plugin
    await _initializeLocalNotification();

    // check if app was launched by tapping on a notification
    await _getInitialNotification();
  }

  //fetches and print fcm token
  static Future<void> _getFcmToken() async {
    String? token = await _firebaseMessaging.getToken();
    print('FCM token: $token');
    // use this token to send message to this device
  }

  // shows a local notification when a message is received
  static Future<void> _showFlutterNotification(RemoteMessage message) async {
    RemoteNotification? notification = message.notification;
    Map<String, dynamic>? data = message.data;

    String title = notification?.title ?? data['title'] ?? 'No Title';
    String body = notification?.body ?? data['body'] ?? 'No Body';

    // Android notification config
    AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'CHANNEL ID',
      'CHANNEL_NAME',
      channelDescription: "Notification channel for basic tests",
      priority: Priority.high,
      importance: Importance.high,
    );

    // ios notification config
    DarwinNotificationDetails iosDetails = const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    // combine platform-specific settings
    NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // show notification
    await flutterLocalNotificationsPlugin.show(
      0,  // notification id
      title,
      body,
      notificationDetails,
    );
  }

  // initialize local notification system both android and ios
  static Future<void> _initializeLocalNotification() async {
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@drawable/ic_launcher');

    const DarwinInitializationSettings iOSInit = DarwinInitializationSettings();

    final InitializationSettings initSettings = InitializationSettings(
      android: androidInit,
      iOS: iOSInit,
    );
    await flutterLocalNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveBackgroundNotificationResponse:
          (NotificationResponse response) {
            print("User tapped notification: ${response.payload}");
          },
    );
  }

  //handles notification top when app is terminated
  static Future<void> _getInitialNotification() async {
    RemoteMessage? message = await FirebaseMessaging.instance
        .getInitialMessage();

    if (message != null) {
      print(
        "App launched from terminated state via notification: ${message.data}",
      );
    }
  }
}
