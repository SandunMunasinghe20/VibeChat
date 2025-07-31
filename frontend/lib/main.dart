import 'package:flutter/material.dart';
import 'package:frontend/chat_screen/all_chats.dart';
import 'package:frontend/landing_screen.dart';
import 'package:frontend/splash_screen.dart';
import './auth_screens/register.dart';
import './auth_screens/login.dart';
import './chat_screen/chat_screen.dart';

final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();
void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorObservers: [routeObserver],
      home: SplashScreen(),
      title: "VibeChat",
      debugShowCheckedModeBanner: false,
      /*initialRoute: '/',

      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const Login(),
        '/register': (context) => const Register(),
        '/home': (context) => const AllChats(),
      },*/
    );
  }
}
