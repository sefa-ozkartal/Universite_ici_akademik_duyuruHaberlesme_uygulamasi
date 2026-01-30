import 'package:flutter/material.dart';
import 'package:akademik_duyuru_app/services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  // Servisimizi çağırıyoruz
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleRegister() async {
    // Form kurallara uygun mu kontrol et
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        // Kayıt işlemini başlat
        var user = await _authService.registerWithEmail(
          _emailController.text.trim(),
          _passwordController.text.trim(),
          _nameController.text.trim(),
        );

        if (user != null && mounted) {
          // Başarılı olursa dialog göster
          showDialog(
            context: context,
            barrierDismissible: false, // Boşluğa basınca kapanmasın
            builder: (ctx) => AlertDialog(
              title: const Text("Kayıt Başarılı"),
              content: const Text("Hesabınız başarıyla oluşturuldu! Şimdi giriş yapabilirsiniz."),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx); // Dialogu kapat
                    Navigator.pop(context); // Giriş ekranına dön
                  },
                  child: const Text("Tamam"),
                )
              ],
            ),
          );
        }
      } catch (e) {
        // Hata olursa göster
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text("Hata"),
              content: Text(e.toString()),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx), 
                  child: const Text("Kapat")
                )
              ],
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Hesap Oluştur"),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.person_add, size: 80, color: Colors.blue),
                const SizedBox(height: 20),
                
                // Ad Soyad Alanı
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: "Ad Soyad",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Ad Soyad gereklidir.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // E-posta Alanı
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: "Üniversite E-posta",
                    hintText: "ornek@...edu.tr",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'E-posta gereklidir.';
                    }
                    if (!value.endsWith('.edu.tr')) {
                      return 'Sadece .edu.tr uzantılı adresler geçerlidir.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Şifre Alanı
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: "Şifre",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Şifre gereklidir.';
                    }
                    if (value.length < 6) {
                      return 'Şifre en az 6 karakter olmalıdır.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                
                // Kayıt Butonu veya Yükleniyor Göstergesi
                _isLoading
                    ? const CircularProgressIndicator()
                    : SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _handleRegister,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(fontSize: 18),
                          ),
                          child: const Text("Kayıt Ol"),
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}