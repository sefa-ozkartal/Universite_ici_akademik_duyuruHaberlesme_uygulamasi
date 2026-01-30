import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:akademik_duyuru_app/screens/welcome_screen.dart';
import 'package:akademik_duyuru_app/services/theme_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Bildirim izni (İsteğe bağlı)
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService(), 
      builder: (context, _) {
        return MaterialApp(
          title: 'Akademik Duyuru',
          debugShowCheckedModeBanner: false,
          
          // TEMA MODU
          themeMode: ThemeService().themeMode,

          // --- AYDINLIK TEMA ---
          theme: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue, 
              brightness: Brightness.light
            ),
            scaffoldBackgroundColor: Colors.white,
            useMaterial3: true,
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.black),
            ),
            // Sorunsuz çalışması için CardTheme'i varsayılan bırakıyoruz
          ),

          // --- KARANLIK TEMA ---
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue, 
              brightness: Brightness.dark
            ),
            scaffoldBackgroundColor: const Color(0xFF121212), 
            useMaterial3: true,
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1F1F1F),
              foregroundColor: Colors.white,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.white),
            ),
            // HATA VEREN CardTheme KISMI KALDIRILDI
            // Varsayılan karanlık kart renkleri kullanılacak (Gayet şıktır)
            
            drawerTheme: const DrawerThemeData(
              backgroundColor: Color(0xFF1F1F1F),
            ),
          ),

          home: const WelcomeScreen(),
        );
      },
    );
  }
}