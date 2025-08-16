// ✅ UPDATED main.dart WITH ALL SCREEN IMPORTS AND GLOBAL THEME

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
import 'package:auraplay/providers/user_provider.dart';
import 'screens/offline_video_player.dart';

import 'screens/add_friend_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/friends_screen.dart';
import 'screens/party_joined_screen.dart';
import 'screens/party_lobby_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/see_all_screen.dart';
import 'screens/theme_selection_screen.dart';
import 'screens/user_list_screen.dart';
import 'screens/watch_now_screen.dart';
import 'screens/WatchPartyOptionsScreen.dart';
import 'screens/chat_hub_screen.dart';
import 'screens/offline_downloads_screen.dart';

import 'providers/theme_provider.dart';
import 'services/notification_service.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  final notification = message.notification;
  if (notification != null) {
    NotificationService.showLocalNotification(
      notification.title ?? 'No Title',
      notification.body ?? 'No Body',
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService.init();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    initFCM();
  }

  Future<void> initFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.subscribeToTopic('allUsers');
    await messaging.requestPermission();
    String? token = await messaging.getToken();
    print("🔔 FCM Token: $token");

    final user = FirebaseAuth.instance.currentUser;
    if (user != null && token != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'fcmToken': token});
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        NotificationService.showLocalNotification(
          notification.title ?? 'No Title',
          notification.body ?? 'No Body',
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("🔔 App opened from notification: ${message.notification?.title}");
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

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
              builder: (_) => VideoPlayerScreen(partyId: args['partyId']),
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
