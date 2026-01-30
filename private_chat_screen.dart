import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PrivateChatScreen extends StatefulWidget {
  final String receiverId; // Mesaj atılacak kişinin ID'si
  final String receiverName; // Mesaj atılacak kişinin İsmi

  const PrivateChatScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  late String chatId;

  @override
  void initState() {
    super.initState();
    // Chat ID'yi alfabetik sıraya göre oluşturuyoruz ki her iki taraf için de aynı olsun
    List<String> ids = [currentUserId, widget.receiverId];
    ids.sort(); 
    chatId = ids.join("_");
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    String content = _messageController.text.trim();
    _messageController.clear();

    var userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
    String myName = userDoc['fullName'] ?? 'Kullanıcı';

    // 1. Mesajı 'messages' koleksiyonuna ekle
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add({
      'content': content,
      'senderId': currentUserId,
      'receiverId': widget.receiverId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 2. Sohbetin "Kapak Bilgilerini" güncelle (Listeleme ekranı için)
    // participants: Kimler konuşuyor?
    // lastMessage: Son mesaj ne? (Listede göstermek için)
    await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
      'participants': [currentUserId, widget.receiverId],
      'lastMessage': content,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'userNames': { // İsimleri de kaydedelim ki her defasında aramayalım
        currentUserId: myName,
        widget.receiverId: widget.receiverName
      }
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.receiverName),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(chatId)
                  .collection('messages')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("Henüz mesaj yok. Merhaba de!"));
                }

                var docs = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var msg = docs[index].data() as Map<String, dynamic>;
                    bool isMe = msg['senderId'] == currentUserId;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.indigo[100] : Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(msg['content'] ?? '', style: const TextStyle(fontSize: 16)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(child: TextField(controller: _messageController, decoration: const InputDecoration(hintText: "Mesaj yaz...", border: OutlineInputBorder()))),
                IconButton(icon: const Icon(Icons.send, color: Colors.indigo), onPressed: _sendMessage),
              ],
            ),
          ),
        ],
      ),
    );
  }
}