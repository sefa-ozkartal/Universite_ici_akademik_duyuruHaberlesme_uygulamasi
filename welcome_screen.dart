import 'package:flutter/material.dart';
import 'package:akademik_duyuru_app/screens/login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _navigateToLogin(BuildContext context, bool isAcademic) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LoginScreen(isAcademic: isAcademic),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- LOGO ALANI ---
              Container(
                height: 160,
                width: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white, // Arka plan beyaz
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 5,
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  // RESİM BURADA ÇAĞRILIYOR
                  child: Image.asset(
                    'assets/images/logo.png', // Resim dosyasının adı
                    fit: BoxFit.contain,
                    // HATA KORUMASI:
                    // Eğer resim bulunamazsa uygulama çökmez, bu ikon görünür.
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.account_balance, // Üniversite ikonu
                        size: 80,
                        color: Color(0xFF1565C0),
                      );
                    },
                  ),
                ),
              ),
              
              const SizedBox(height: 30),

              const Text(
                "Ahi Evran Üniversitesi",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Akademik Duyuru Sistemi",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              
              const SizedBox(height: 60),

              // --- AKADEMİSYEN BUTONU ---
              ElevatedButton.icon(
                onPressed: () => _navigateToLogin(context, true),
                icon: const Icon(Icons.person_outline),
                label: const Text("Akademisyen Girişi"),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              
              const SizedBox(height: 16),

              // --- ÖĞRENCİ BUTONU ---
              ElevatedButton.icon(
                onPressed: () => _navigateToLogin(context, false),
                icon: const Icon(Icons.school_outlined),
                label: const Text("Öğrenci Girişi"),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1565C0),
                  elevation: 0,
                  side: const BorderSide(color: Color(0xFF1565C0), width: 2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              
              const Spacer(),
              
              const Padding(
                padding: EdgeInsets.only(bottom: 24.0),
                child: Text(
                  "© 2025 Mühendislik Fakültesi",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}