// lib/main.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:myapp/pages/profile_page.dart';

import 'cubits/auth_cubit.dart';
import 'cubits/user_cubit.dart';
import 'cubits/rating_cubit.dart';
import 'cubits/discovery_cubit.dart';
import 'pages/auth_page.dart';
import 'pages/signup_page.dart';
import 'pages/reset_password_page.dart';
import 'pages/main_page.dart';
import 'web_firebase_options.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("Background message: ${message.messageId}");
}

// =================== YOUR CODE + ERROR CAPTURE ===================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // CATCH ALL FLUTTER ERRORS
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
    
  };

  try {
    if (kIsWeb) {
      await Firebase.initializeApp(options: webFirebaseOptions);
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      print("Initializing Firebase for Android...");
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: "AIzaSyAErD7oG3owrkSuGcjWMP9_HnZi9FcYZBs",
          appId: "1:1018540097624:android:810ab649a493f70bf24a2d",
          messagingSenderId: "1018540097624",
          projectId: "b-fh-bbc87",
          storageBucket: "b-fh-bbc87.appspot.com",
        ),
      );
    } else {
      await Firebase.initializeApp();
    }

    print("Firebase initialized successfully");
  } catch (e, s) {
    print("Firebase init FAILED: $e");
    print("Stacktrace: $s");
  }

  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  runApp(const RatingApp());
}
// ==================================================================

class RatingApp extends StatefulWidget {
  const RatingApp({super.key});

  @override
  State<RatingApp> createState() => _RatingAppState();
}

class _RatingAppState extends State<RatingApp> {
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) _setupFCM();
  }

  Future<void> _setupFCM() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    final token = await messaging.getToken();
    print("FCM Token: $token");

    final user = FirebaseAuth.instance.currentUser;
    if (token != null && user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'fcmToken': token}, SetOptions(merge: true));
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message.notification?.title ?? 'New Notification'),
          backgroundColor: const Color(0xFF4F46E5),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(create: (_) => AuthCubit()),
        BlocProvider<UserCubit>(create: (_) => UserCubit()),
        BlocProvider<RatingCubit>(create: (_) => RatingCubit()),
        BlocProvider<DiscoveryCubit>(create: (_) => DiscoveryCubit()),
      ],
      child: MaterialApp(
        title: 'KnowOthers',
        themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        home:
            AuthWrapper(onThemeChanged: (v) => setState(() => _isDarkMode = v)),
        // Inside MaterialApp routes:
        routes: {
          '/main': (_) => const MainPage(),
          '/profile': (_) => ProfilePage(onThemeChanged: (v) => setState(() => _isDarkMode = v)),
          '/signup': (_) => const SignUpPage(),
          '/reset': (_) => const ResetPasswordPage(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

// FULL ERROR UI — NEVER MISS A FLASH ERROR
class AuthWrapper extends StatelessWidget {
  final Function(bool) onThemeChanged;
  const AuthWrapper({super.key, required this.onThemeChanged});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // LOADING
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 20),
                  Text("Connecting to Firebase..."),
                ],
              ),
            ),
          );
        }

        // ERROR — SHOW FOREVER
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text("Login Error")),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error, color: Colors.red, size: 64),
                    const SizedBox(height: 16),
                    const Text(
                      "Authentication Failed",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    SelectableText(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.red, fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () {
                        FirebaseAuth.instance.signOut();
                        Navigator.pushReplacementNamed(context, '/');
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text("Retry Login"),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // SUCCESS → GO TO MAIN
        if (snapshot.hasData) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacementNamed(context, '/main');
          });
          return const SizedBox.shrink();
        }

        // NO USER → SHOW LOGIN
        return AuthPage(onThemeChanged: onThemeChanged);
      },
    );
  }
}


const _brand = Color(0xFF4F46E5); // indigo
const _accent = Color(0xFF06B6D4); // cyan

ThemeData _buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: _brand,
    secondary: _accent,
    brightness: b,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF121226) : const Color(0xFFF4F5FF),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF1B1B3A) : _brand,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: const TextStyle(
          color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      elevation: dark ? 0 : 3,
      color: dark ? const Color(0xFF1E1E3F) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: _brand.withOpacity(.18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _brand,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: shape,
        side: BorderSide(color: dark ? Colors.white30 : _brand.withOpacity(.5)),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: _accent,
      foregroundColor: Colors.white,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: dark ? const Color(0xFFC7C4FF) : _brand,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF26264D) : Colors.white,
      // The label used to collapse into the box and read as a placeholder once
      // the field was filled. Keep it above the input at all times.
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: TextStyle(
        color: dark ? Colors.white70 : const Color(0xFF3F3D6E),
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: TextStyle(
        color: dark ? Colors.white70 : _brand,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dark ? Colors.white12 : const Color(0xFFE0E2F5))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _brand, width: 2)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: dark ? const Color(0xFF26264D) : const Color(0xFFE9E8FF),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: shape,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
