import 'package:akademik_duyuru_app/services/auth_service.dart';
import 'package:akademik_duyuru_app/screens/register_screen.dart';
import 'package:akademik_duyuru_app/screens/home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Şifre sıfırlama için gerekli
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  final bool isAcademic; 

  const LoginScreen({super.key, required this.isAcademic});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  void _handleLogin() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen e-posta ve şifrenizi girin.')));
      return;
    }

    // Rol Kontrolleri
    if (widget.isAcademic && email.contains('ogr')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Akademisyen girişinde öğrenci maili kullanamazsınız!'), backgroundColor: Colors.red),
        );
      }
      return;
    }

    if (!widget.isAcademic && !email.contains('ogr')) {
       if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Öğrenci girişinde akademisyen maili kullanamazsınız!'), backgroundColor: Colors.red),
        );
       }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = await _authService.signInWithEmail(email, password);

      if (user != null && mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- ŞİFRE SIFIRLAMA PENCERESİ ---
  void _showForgotPasswordDialog() {
    TextEditingController resetEmailController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Şifre Sıfırla"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("E-posta adresinizi girin, size sıfırlama bağlantısı gönderelim."),
            const SizedBox(height: 10),
            TextField(
              controller: resetEmailController,
              decoration: const InputDecoration(
                hintText: "E-posta adresi",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: const Text("İptal")
          ),
          ElevatedButton(
            onPressed: () async {
              String email = resetEmailController.text.trim();
              if (email.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen e-posta girin.")));
                return;
              }
              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Sıfırlama e-postası gönderildi! Spam klasörünü kontrol edin."),
                      backgroundColor: Colors.green,
                    )
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
                }
              }
            },
            child: const Text("Gönder"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String title = widget.isAcademic ? "Akademisyen Girişi" : "Öğrenci Girişi";
    Color themeColor = widget.isAcademic ? const Color(0xFF1565C0) : const Color(0xFF2E7D32); // Koyu Mavi / Koyu Yeşil
    IconData icon = widget.isAcademic ? Icons.school : Icons.backpack;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: themeColor,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: themeColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 80, color: themeColor),
              ),
              const SizedBox(height: 30),
              
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: "E-posta",
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.email),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: themeColor, width: 2),
                  ),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              
              TextField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: "Şifre",
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: themeColor, width: 2),
                  ),
                ),
                obscureText: true,
              ),
              
              // Şifremi Unuttum Linki
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _showForgotPasswordDialog,
                  child: Text("Şifremi Unuttum?", style: TextStyle(color: themeColor)),
                ),
              ),

              const SizedBox(height: 10),
              
              _isLoading
                  ? CircularProgressIndicator(color: themeColor)
                  : SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: themeColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        child: const Text("Giriş Yap"),
                      ),
                    ),
                    
              const SizedBox(height: 20),
              
              TextButton(
                onPressed: () {
                   Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const RegisterScreen()),
                  );
                },
                child: RichText(
                  text: TextSpan(
                    text: "Hesabın yok mu? ",
                    style: const TextStyle(color: Colors.grey),
                    children: [
                      TextSpan(
                        text: "Kayıt Ol",
                        style: TextStyle(color: themeColor, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}