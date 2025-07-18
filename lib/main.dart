import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';

import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/create_party_screen.dart';
import 'screens/available_parties_screen.dart';
import 'screens/join_party_screen.dart';
import 'screens/video_player_screen.dart';
import 'screens/friend_request_screen.dart';
import 'screens/friend_list_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/downloads.dart';
import 'screens/offline_video_player.dart';

import 'providers/theme_provider.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Handle background notification
  print("Handling background message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  const AndroidInitializationSettings initializationSettingsAndroid =
  AndroidInitializationSettings('@drawable/ic_stat_ic_notification');

  const InitializationSettings initializationSettings =
  InitializationSettings(android: initializationSettingsAndroid);

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    // FCM foreground message listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'default_channel',
              'Default',
              icon: '@drawable/ic_stat_ic_notification',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
        );
      }
    });

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AuraPlay Watch Party',
      theme: themeProvider.themeData,
      initialRoute: '/',
      onGenerateRoute: (RouteSettings settings) {
        switch (settings.name) {
          case '/':
            return MaterialPageRoute(builder: (_) => const SplashScreen());

          case '/login':
            return MaterialPageRoute(builder: (_) => LoginScreen());

          case '/signup':
            return MaterialPageRoute(builder: (_) => SignupScreen());

          case '/home':
            return MaterialPageRoute(builder: (_) => HomeScreen());

          case '/createOrJoin':
            return MaterialPageRoute(builder: (_) => CreatePartyScreen());

          case '/availableParties':
            return MaterialPageRoute(builder: (_) => const AvailablePartiesScreen());

          case '/joinParty':
            return MaterialPageRoute(builder: (_) => JoinPartyScreen());

          case '/videoPlayer':
            final args = settings.arguments as Map<String, dynamic>?;
            if (args == null || !args.containsKey('partyId')) {
              return MaterialPageRoute(
                builder: (_) => const Scaffold(
                  body: Center(child: Text('Missing partyId')),
                ),
              );
            }
            return MaterialPageRoute(
              builder: (_) => VideoPlayerScreen(
                partyId: args['partyId'],
              ),
            );

          case '/friendRequests':
            return MaterialPageRoute(builder: (_) => FriendRequestsScreen());

          case '/friends':
            return MaterialPageRoute(builder: (_) => const FriendListScreen());

          case '/chat':
            final args = settings.arguments as Map<String, dynamic>?;
            if (args == null || !args.containsKey('friendId') || !args.containsKey('friendName')) {
              return MaterialPageRoute(
                builder: (_) => const Scaffold(
                  body: Center(child: Text('Missing chat arguments')),
                ),
              );
            }
            return MaterialPageRoute(
              builder: (_) => ChatScreen(
                friendId: args['friendId'],
                friendName: args['friendName'],
              ),
            );

          case '/downloads':
            return MaterialPageRoute(builder: (_) => DownloadsScreen());

          default:
            return MaterialPageRoute(
              builder: (_) => Scaffold(
                body: Center(child: Text('Page not found: ${settings.name}')),
              ),
            );
        }
      },
    );
  }
}
