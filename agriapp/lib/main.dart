import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'notification_service.dart';
import 'login_screen.dart'; 
import 'product_list_screen.dart';
import 'splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize Local Notifications for Weather Alerts
  NotificationService.initialize();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Uzhavanin Nanban',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      // ⭐ Format updated: Uses StreamBuilder to manage Auth State automatically
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // While checking for the user's session (Loading state)
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator(color: Colors.green)),
            );
          }

          // 1. If user is logged in, go directly to Marketplace
          if (snapshot.hasData && snapshot.data != null) {
            return const ProductListScreen();
          }

          // 2. If user is NOT logged in, show the Login Screen
          // (You can change this to SplashScreen() if you want the logo to show first)
          return const LoginScreen();
        },
      ),
    );
  }
}