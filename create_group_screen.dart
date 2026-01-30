import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(); // Ders Adı
  final _codeController = TextEditingController(); // Ders Kodu
  bool _isLoading = false;

  void _createGroup() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        String userId = FirebaseAuth.instance.currentUser!.uid;

        // 1. Veritabanına grubu kaydet
        await FirebaseFirestore.instance.collection('groups').add({
          'groupName': _nameController.text.trim(),
          'courseCode': _codeController.text.trim(),
          'academicId': userId, // Grubu kuran hocanın ID'si
          'createdAt': FieldValue.serverTimestamp(),
          'members': [], // Başlangıçta öğrenci yok
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ders Grubu Oluşturuldu!')),
          );
          Navigator.pop(context); // Ana sayfaya dön
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Yeni Ders Grubu")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: "Ders Adı (Örn: Matematik 1)",
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v!.isEmpty ? 'Ders adı giriniz' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _codeController,
                decoration: const InputDecoration(
                  labelText: "Ders Kodu (Örn: MAT101)",
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v!.isEmpty ? 'Ders kodu giriniz' : null,
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _createGroup,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: const Text("Oluştur"),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}