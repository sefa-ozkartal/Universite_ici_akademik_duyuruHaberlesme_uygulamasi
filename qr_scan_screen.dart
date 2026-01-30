import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  bool _isProcessing = false; // Aynı kodu defalarca okumasın diye kilit

  void _handleQrCode(String groupId) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final String userId = FirebaseAuth.instance.currentUser!.uid;

    try {
      // 1. Grup var mı diye kontrol et
      var groupDoc = await FirebaseFirestore.instance.collection('groups').doc(groupId).get();

      if (groupDoc.exists) {
        // 2. Gruba öğrenciyi ekle
        await FirebaseFirestore.instance.collection('groups').doc(groupId).update({
          'members': FieldValue.arrayUnion([userId])
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Gruba başarıyla katıldınız!"), backgroundColor: Colors.green),
          );
          Navigator.pop(context); // Ana sayfaya dön
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Geçersiz Karekod."), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Karekod Tara")),
      body: MobileScanner(
        // QR Kod algılandığında çalışır
        onDetect: (capture) {
          final List<Barcode> barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            if (barcode.rawValue != null) {
              _handleQrCode(barcode.rawValue!);
              break; // İlk bulduğunu al ve çık
            }
          }
        },
      ),
    );
  }
}