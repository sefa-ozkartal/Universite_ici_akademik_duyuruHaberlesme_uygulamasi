import 'dart:convert';
import 'package:akademik_duyuru_app/screens/group_detail_screen.dart';
import 'package:akademik_duyuru_app/screens/private_chat_screen.dart';
import 'package:akademik_duyuru_app/screens/profile_screen.dart';
import 'package:akademik_duyuru_app/screens/qr_scan_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:akademik_duyuru_app/screens/welcome_screen.dart';
import 'package:akademik_duyuru_app/services/auth_service.dart';
import 'package:akademik_duyuru_app/screens/create_group_screen.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final String? userId = FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    if (userId == null) return const WelcomeScreen();

    return DefaultTabController(
      length: 2, 
      child: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          
          if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 60, color: Colors.orange),
                    const SizedBox(height: 20),
                    const Text("Kullanıcı Profili Bulunamadı", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    const Text("Lütfen çıkış yapıp tekrar giriş yapın.", textAlign: TextAlign.center),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: () async {
                        await AuthService().signOut();
                        if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const WelcomeScreen()), (route) => false);
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                      child: const Text("Çıkış Yap"),
                    ),
                  ],
                ),
              ),
            );
          }

          var userData = snapshot.data!.data() as Map<String, dynamic>;
          String role = userData['role'] ?? 'ogrenci';
          String fullName = userData['fullName'] ?? 'Kullanıcı';
          String email = userData['email'] ?? '';
          String? profileImage = userData['profileImage'];

          return Scaffold(
            appBar: AppBar(
              title: const Text("Akademik Platform"),
              bottom: const TabBar(
                tabs: [
                  Tab(icon: Icon(Icons.class_), text: "Dersler"),
                  Tab(icon: Icon(Icons.chat), text: "Sohbetler"),
                ],
              ),
              actions: [
                if (role != 'akademisyen')
                  IconButton(icon: const Icon(Icons.qr_code_scanner), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const QrScanScreen()))),
              ],
            ),
            
            drawer: Drawer(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  UserAccountsDrawerHeader(
                    accountName: Text(fullName),
                    accountEmail: Text(email),
                    currentAccountPicture: CircleAvatar(
                      backgroundColor: Colors.white,
                      backgroundImage: profileImage != null ? MemoryImage(base64Decode(profileImage)) : null,
                      child: profileImage == null ? Text(fullName.isNotEmpty ? fullName[0] : "A") : null,
                    ),
                    decoration: BoxDecoration(color: role == 'akademisyen' ? Colors.blue[800] : Colors.green[700]),
                  ),
                  ListTile(leading: const Icon(Icons.person), title: const Text("Profilim"), onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen())).then((_) => setState(() {})); }),
                  const Divider(),
                  ListTile(leading: const Icon(Icons.exit_to_app, color: Colors.red), title: const Text("Çıkış Yap", style: TextStyle(color: Colors.red)), onTap: () async { await AuthService().signOut(); if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const WelcomeScreen()), (route) => false); }),
                ],
              ),
            ),

            body: TabBarView(
              children: [
                role == 'akademisyen' ? _buildAcademicGroupsView() : _buildStudentGroupsView(),
                _buildChatsList(), 
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildChatsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .where('participants', arrayContains: userId)
          .orderBy('lastMessageTime', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        
        // HATA VARSA DETAYLI GÖSTER
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.warning, color: Colors.red, size: 40),
                  const SizedBox(height: 10),
                  const Text("Sohbetler Yüklenemedi", style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  SelectableText(
                    "Hata: ${snapshot.error}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  const Text("Lütfen Firebase Konsolu'ndan İndeksleri kontrol edin.", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          );
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.chat_bubble_outline, size: 60, color: Colors.grey), SizedBox(height: 10), Text("Henüz hiç mesajlaşma yok.")]));
        }

        var chats = snapshot.data!.docs;

        return ListView.builder(
          itemCount: chats.length,
          itemBuilder: (context, index) {
            var chatData = chats[index].data() as Map<String, dynamic>;
            List participants = chatData['participants'];
            Map names = chatData['userNames'] ?? {};
            String otherUserId = participants.firstWhere((id) => id != userId, orElse: () => "");
            String otherUserName = names[otherUserId] ?? "Kullanıcı";
            String lastMsg = chatData['lastMessage'] ?? "";

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: Colors.indigo, child: Text(otherUserName.isNotEmpty ? otherUserName[0] : "?", style: const TextStyle(color: Colors.white))),
                title: Text(otherUserName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(lastMsg, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PrivateChatScreen(receiverId: otherUserId, receiverName: otherUserName))),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAcademicGroupsView() {
    return Column(children: [Padding(padding: const EdgeInsets.all(16), child: ElevatedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateGroupScreen())), icon: const Icon(Icons.add), label: const Text("Yeni Ders Grubu Oluştur"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)))), const Divider(), Expanded(child: StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('groups').where('academicId', isEqualTo: userId).orderBy('createdAt', descending: true).snapshots(), builder: (context, snapshot) { if (!snapshot.hasData) return const Center(child: CircularProgressIndicator()); if (snapshot.data!.docs.isEmpty) return const Center(child: Text("Grup yok.")); return ListView.builder(itemCount: snapshot.data!.docs.length, itemBuilder: (context, index) => _buildGroupCard(snapshot.data!.docs[index].data() as Map<String, dynamic>, snapshot.data!.docs[index].id, true)); }))]);
  }

  Widget _buildStudentGroupsView() {
    return StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('groups').where('members', arrayContains: userId).snapshots(), builder: (context, snapshot) { if (!snapshot.hasData) return const Center(child: CircularProgressIndicator()); if (snapshot.data!.docs.isEmpty) return const Center(child: Text("Henüz derse eklenmediniz.")); return ListView.builder(itemCount: snapshot.data!.docs.length, itemBuilder: (context, index) => _buildGroupCard(snapshot.data!.docs[index].data() as Map<String, dynamic>, snapshot.data!.docs[index].id, false)); });
  }

  Widget _buildGroupCard(Map<String, dynamic> group, String docId, bool isAcademic) {
    return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: ListTile(leading: CircleAvatar(child: Text(group['courseCode']?.substring(0, 1) ?? "D")), title: Text(group['groupName'] ?? ''), subtitle: Text(group['courseCode'] ?? ''), trailing: const Icon(Icons.arrow_forward_ios), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => GroupDetailScreen(groupId: docId, groupName: group['groupName'] ?? '', isAcademic: isAcademic)))));
  }
}