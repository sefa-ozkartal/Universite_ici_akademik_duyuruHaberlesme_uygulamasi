import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:akademik_duyuru_app/screens/private_chat_screen.dart';

class GroupDetailScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final bool isAcademic;

  const GroupDetailScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.isAcademic,
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  bool _isUploading = false;
  bool _isOpeningFile = false;

  // ---------------------------------------------------
  // 1. ANKET OLUŞTURMA VE OYLAMA
  // ---------------------------------------------------
  void _showPollDialog() {
    TextEditingController questionController = TextEditingController();
    List<TextEditingController> optionControllers = [TextEditingController(), TextEditingController()];

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text("Anket Oluştur"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: questionController, decoration: const InputDecoration(labelText: "Soru", hintText: "Örn: Sınav tarihi?")),
                  const SizedBox(height: 15),
                  ...List.generate(optionControllers.length, (index) => Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: TextField(
                      controller: optionControllers[index],
                      decoration: InputDecoration(
                        labelText: "${index + 1}. Seçenek",
                        suffixIcon: index > 1 ? IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () => setState(() => optionControllers.removeAt(index))) : null
                      ),
                    ),
                  )),
                  TextButton.icon(onPressed: () => setState(() => optionControllers.add(TextEditingController())), icon: const Icon(Icons.add), label: const Text("Seçenek Ekle"))
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal")),
              ElevatedButton(
                onPressed: () {
                  String question = questionController.text.trim();
                  List<String> options = optionControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
                  if (question.isNotEmpty && options.length >= 2) {
                    _sendPoll(question, options);
                    Navigator.pop(context);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("En az 2 seçenek girin.")));
                  }
                },
                child: const Text("Oluştur"),
              )
            ],
          );
        });
      },
    );
  }

  void _sendPoll(String question, List<String> options) async {
    var userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
    String userName = userDoc['fullName'] ?? 'Kullanıcı';
    
    Map<String, List<String>> votes = {};
    for (int i = 0; i < options.length; i++) votes[i.toString()] = [];

    await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').add({
      'isPoll': true,
      'question': question,
      'options': options,
      'votes': votes,
      'authorId': currentUserId,
      'authorName': userName,
      'createdAt': FieldValue.serverTimestamp(),
      'isAcademicPost': widget.isAcademic,
      'isPinned': false,
    });
  }

  void _handleVote(String messageId, Map<String, dynamic> currentVotes, int optionIndex) async {
    String indexStr = optionIndex.toString();
    currentVotes.forEach((key, value) { (value as List).remove(currentUserId); }); // Eski oyu sil
    List targetVotes = currentVotes[indexStr] ?? [];
    targetVotes.add(currentUserId); // Yeni oyu ekle
    currentVotes[indexStr] = targetVotes;
    await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').doc(messageId).update({'votes': currentVotes});
  }

  // ---------------------------------------------------
  // 2. DOSYA VE RESİM İŞLEMLERİ (Base64)
  // ---------------------------------------------------
  void _pickAndUploadFile() async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Wrap(
        children: [
          if (widget.isAcademic) // Sadece hoca anket açabilsin
            ListTile(leading: const Icon(Icons.poll, color: Colors.purple), title: const Text("Anket Oluştur"), onTap: () { Navigator.pop(ctx); _showPollDialog(); }),
          ListTile(leading: const Icon(Icons.image, color: Colors.blue), title: const Text("Galeri'den Resim"), onTap: () async { Navigator.pop(ctx); final ImagePicker picker = ImagePicker(); final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 25); if (image != null) _processFile(File(image.path), image.name); }),
          ListTile(leading: const Icon(Icons.attach_file, color: Colors.orange), title: const Text("Belge (PDF/Word)"), onTap: () async { Navigator.pop(ctx); FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt']); if (result != null) _processFile(File(result.files.single.path!), result.files.single.name); }),
        ],
      ),
    );
  }

  void _processFile(File file, String fileName) async {
    setState(() => _isUploading = true);
    try {
      int size = await file.length();
      if (size > 1024 * 1024) { 
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dosya çok büyük (Max 1MB)."), backgroundColor: Colors.red));
        return;
      }
      List<int> bytes = await file.readAsBytes();
      await _sendMessage(fileBase64: base64Encode(bytes), fileName: fileName);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
    } finally {
      if(mounted) setState(() => _isUploading = false);
    }
  }

  void _openFile(String base64String, String fileName) async {
    setState(() => _isOpeningFile = true);
    try {
      Uint8List bytes = base64Decode(base64String);
      final output = await getTemporaryDirectory();
      final file = File("${output.path}/$fileName");
      await file.writeAsBytes(bytes);
      await OpenFilex.open(file.path);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
    } finally {
      if(mounted) setState(() => _isOpeningFile = false);
    }
  }

  // ---------------------------------------------------
  // 3. MESAJ GÖNDERME
  // ---------------------------------------------------
  Future<void> _sendMessage({String? fileBase64, String? fileName}) async {
    String content = _messageController.text.trim();
    if (content.isEmpty && fileBase64 == null) return;

    var userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
    String userName = userDoc['fullName'] ?? 'Kullanıcı';
    
    await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').add({
      'content': content,
      'imageBase64': fileBase64,
      'fileName': fileName,
      'authorId': currentUserId,
      'authorName': userName,
      'createdAt': FieldValue.serverTimestamp(),
      'isAcademicPost': widget.isAcademic,
      'isPinned': false,
      'isPoll': false,
    });
    _messageController.clear();
  }

  // ---------------------------------------------------
  // 4. YARDIMCI METODLAR (QR, Üye, Silme vb.)
  // ---------------------------------------------------
  void _showQrDialog() {
    showDialog(context: context, builder: (c) => AlertDialog(title: const Text("Ders Karekodu"), content: Column(mainAxisSize: MainAxisSize.min, children: [SizedBox(height: 200, width: 200, child: QrImageView(data: widget.groupId, size: 200)), const SizedBox(height: 10), const Text("Öğrenciler bu kodu okutarak derse katılabilir.", textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey))]), actions: [TextButton(onPressed: ()=>Navigator.pop(c), child: const Text("Kapat"))]));
  }

  void _showMembersDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Grup Üyeleri"),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('groups').doc(widget.groupId).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text("Hata oluştu"));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              var groupData = snapshot.data!.data() as Map<String, dynamic>;
              List members = groupData['members'] ?? [];

              if (members.isEmpty) return const Center(child: Text("Henüz üye yok."));

              return ListView.builder(
                itemCount: members.length,
                itemBuilder: (context, index) {
                  String memberId = members[index];
                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('users').doc(memberId).get(),
                    builder: (ctx, userSnap) {
                      if (!userSnap.hasData) return const ListTile(leading: Icon(Icons.person), title: Text("Yükleniyor..."));
                      
                      if (!userSnap.data!.exists) {
                         return ListTile(
                           title: const Text("Silinmiş Hesap", style: TextStyle(color: Colors.red)),
                           trailing: widget.isAcademic ? IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _removeMember(memberId)) : null,
                         );
                      }

                      var userData = userSnap.data!.data() as Map<String, dynamic>;
                      return ListTile(
                        leading: const Icon(Icons.person, color: Colors.blue),
                        title: Text(userData['fullName'] ?? 'Bilinmeyen'),
                        subtitle: Text(userData['email'] ?? ''),
                        trailing: widget.isAcademic ? IconButton(
                          icon: const Icon(Icons.remove_circle, color: Colors.red),
                          onPressed: () => _removeMember(memberId),
                        ) : null,
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Kapat"))],
      ),
    );
  }

  void _removeMember(String memberId) async {
    await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).update({'members': FieldValue.arrayRemove([memberId])});
    if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Üye çıkarıldı.")));
  }

  void _addStudentByEmail() {
    TextEditingController ec = TextEditingController();
    showDialog(context: context, builder: (c) => AlertDialog(title: const Text("Öğrenci Ekle"), content: TextField(controller: ec, decoration: const InputDecoration(hintText: "Email")), actions: [ElevatedButton(onPressed: () async { var q = await FirebaseFirestore.instance.collection('users').where('email', isEqualTo: ec.text.trim()).get(); if(q.docs.isNotEmpty) { await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).update({'members': FieldValue.arrayUnion([q.docs.first.id])}); Navigator.pop(c); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Eklendi"))); } else { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Bulunamadı"))); } }, child: const Text("Ekle"))]));
  }

  void _showMessageOptions(String messageId, bool isMyMessage, bool isPinned) {
    if (!isMyMessage && !widget.isAcademic) return;
    showModalBottomSheet(context: context, builder: (ctx) => Wrap(children: [
      if (widget.isAcademic) ListTile(leading: Icon(Icons.push_pin, color: isPinned ? Colors.blue : Colors.grey), title: Text(isPinned ? "Sabitlemeyi Kaldır" : "Mesajı Sabitle"), onTap: () async { Navigator.pop(ctx); var batch = FirebaseFirestore.instance.batch(); var pinnedDocs = await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').where('isPinned', isEqualTo: true).get(); for(var doc in pinnedDocs.docs) { batch.update(doc.reference, {'isPinned': false}); } await batch.commit(); if(!isPinned) { await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').doc(messageId).update({'isPinned': true}); } }),
      ListTile(leading: const Icon(Icons.delete, color: Colors.red), title: const Text("Mesajı Sil"), onTap: () async { Navigator.pop(ctx); await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').doc(messageId).delete(); }),
    ]));
  }

  void _deleteGroup() async { bool confirm = await showDialog(context: context, builder: (c) => AlertDialog(title: const Text("Grubu Sil"), actions: [TextButton(onPressed: ()=>Navigator.pop(c, false), child: const Text("İptal")), ElevatedButton(onPressed: ()=>Navigator.pop(c, true), child: const Text("Sil"))])) ?? false; if(confirm) { await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).delete(); if(mounted) Navigator.pop(context); } }
  void _togglePostingPermission(bool val) async { await FirebaseFirestore.instance.collection('groups').doc(widget.groupId).update({'allowStudentPosts': !val}); if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(!val ? "Öğrenciler mesaj yazabilir." : "Kapalı."))); }
  IconData _getFileIcon(String? name) { if (name == null) return Icons.insert_drive_file; String ext = name.split('.').last.toLowerCase(); if (ext == 'pdf') return Icons.picture_as_pdf; if (['doc', 'docx'].contains(ext)) return Icons.description; return Icons.insert_drive_file; }

  // ---------------------------------------------------
  // ARAYÜZ (BUILD)
  // ---------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('groups').doc(widget.groupId).snapshots(),
      builder: (context, groupSnapshot) {
        if (!groupSnapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        if (!groupSnapshot.data!.exists) return const Scaffold(body: Center(child: Text("Grup silinmiş")));

        var groupData = groupSnapshot.data!.data() as Map<String, dynamic>;
        bool allowStudentPosts = groupData['allowStudentPosts'] ?? false;
        String academicId = groupData['academicId'];

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.groupName),
            actions: [
              if (widget.isAcademic)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.settings),
                  onSelected: (val) {
                    if (val == 'qr') _showQrDialog();
                    if (val == 'add') _addStudentByEmail();
                    if (val == 'delete') _deleteGroup();
                    if (val == 'members') _showMembersDialog();
                    if (val == 'toggle') _togglePostingPermission(allowStudentPosts);
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(value: 'qr', child: Row(children: [Icon(Icons.qr_code, color: Colors.black), SizedBox(width: 8), Text("Karekod Göster")])),
                    const PopupMenuItem(value: 'add', child: Text("Öğrenci Ekle")),
                    const PopupMenuItem(value: 'members', child: Text("Üyeleri Yönet")),
                    PopupMenuItem(value: 'toggle', child: Text(allowStudentPosts ? "Öğrenci Yazamasın" : "Öğrenci Yazabilsin")),
                    const PopupMenuItem(value: 'delete', child: Text("Grubu Sil", style: TextStyle(color: Colors.red))),
                  ],
                ),
              if (!widget.isAcademic)
                IconButton(icon: const Icon(Icons.message), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PrivateChatScreen(receiverId: academicId, receiverName: "Akademisyen")))),
            ],
          ),
          body: Column(
            children: [
              // SABİT MESAJ BANTI
              StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').where('isPinned', isEqualTo: true).snapshots(), builder: (context, pinnedSnap) { if (!pinnedSnap.hasData || pinnedSnap.data!.docs.isEmpty) return const SizedBox.shrink(); var pinnedMsg = pinnedSnap.data!.docs.first.data() as Map<String, dynamic>; return Container(width: double.infinity, color: Colors.amber[100], padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Row(children: [const Icon(Icons.push_pin, color: Colors.orange), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("Önemli Duyuru", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange, fontSize: 12)), Text(pinnedMsg['isPoll'] == true ? "ANKET: ${pinnedMsg['question']}" : (pinnedMsg['fileName'] ?? pinnedMsg['content'] ?? '...'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500))])), if(widget.isAcademic) IconButton(icon: const Icon(Icons.close, size: 20), onPressed: () { FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').doc(pinnedSnap.data!.docs.first.id).update({'isPinned': false}); })])); }),
              
              // MESAJ LİSTESİ
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('groups').doc(widget.groupId).collection('announcements').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    var docs = snapshot.data!.docs;
                    if(docs.isEmpty) return const Center(child: Text("Henüz duyuru yok."));

                    return ListView.builder(
                      reverse: true, itemCount: docs.length,
                      itemBuilder: (context, index) {
                        var msg = docs[index].data() as Map<String, dynamic>;
                        String msgId = docs[index].id;
                        bool isMe = msg['authorId'] == currentUserId;
                        bool isPinned = msg['isPinned'] ?? false;
                        bool isPoll = msg['isPoll'] ?? false;

                        // --- ANKET GÖRÜNÜMÜ ---
                        if (isPoll) {
                          String question = msg['question'];
                          List options = msg['options'];
                          Map votes = msg['votes'] ?? {};
                          int totalVotes = 0;
                          votes.forEach((k, v) => totalVotes += (v as List).length);

                          return Align(alignment: isMe ? Alignment.centerRight : Alignment.centerLeft, child: GestureDetector(onLongPress: () => _showMessageOptions(msgId, isMe, isPinned), child: Container(width: MediaQuery.of(context).size.width * 0.75, margin: const EdgeInsets.all(8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.purple.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 4, spreadRadius: 1)]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const Icon(Icons.poll, color: Colors.purple), const SizedBox(width: 8), Expanded(child: Text(question, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))), if(isPinned) const Icon(Icons.push_pin, color: Colors.orange, size: 16)]), const Divider(), ...List.generate(options.length, (optIndex) { List votesForOption = votes[optIndex.toString()] ?? []; int voteCount = votesForOption.length; double percentage = totalVotes == 0 ? 0 : voteCount / totalVotes; bool iVoted = votesForOption.contains(currentUserId); return Padding(padding: const EdgeInsets.symmetric(vertical: 4.0), child: InkWell(onTap: () => _handleVote(msgId, Map<String, dynamic>.from(votes), optIndex), child: Stack(children: [Container(height: 40, decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: Colors.grey[100]), child: FractionallySizedBox(widthFactor: percentage, child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: Colors.purple.withOpacity(0.2))))), Container(height: 40, padding: const EdgeInsets.symmetric(horizontal: 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Row(children: [Icon(iVoted ? Icons.check_circle : Icons.circle_outlined, color: iVoted ? Colors.purple : Colors.grey, size: 20), const SizedBox(width: 8), Text(options[optIndex])]), Text("${(percentage * 100).toStringAsFixed(0)}%")]))]))); }), const SizedBox(height: 5), Text("Toplam Oy: $totalVotes", style: const TextStyle(fontSize: 10, color: Colors.grey))]))));
                        }

                        // --- NORMAL MESAJ ---
                        String? fileBase64 = msg['imageBase64'];
                        String? fileName = msg['fileName'];
                        bool isImage = false;
                        if(fileName != null && ['jpg','png','jpeg'].contains(fileName.split('.').last.toLowerCase())) isImage = true;

                        return GestureDetector(
                          onLongPress: () => _showMessageOptions(msgId, isMe, isPinned),
                          child: Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.all(8), padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: isMe ? Colors.blue[100] : Colors.grey[200], borderRadius: BorderRadius.circular(12), border: isPinned ? Border.all(color: Colors.orange, width: 2) : null),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(msg['authorName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                if(fileBase64 != null) Padding(padding: const EdgeInsets.only(top: 8), child: isImage ? Image.memory(base64Decode(fileBase64), height: 150, fit: BoxFit.cover) : InkWell(onTap: () => _openFile(fileBase64, fileName!), child: Row(children: [Icon(_getFileIcon(fileName), color: Colors.red), const SizedBox(width: 5), Flexible(child: Text(fileName ?? "Dosya", style: const TextStyle(color: Colors.blue, decoration: TextDecoration.underline)))])),),
                                if(msg['content'] != null && msg['content'].isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(msg['content'])),
                              ]),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              if (_isUploading || _isOpeningFile) const LinearProgressIndicator(),
              if (widget.isAcademic || allowStudentPosts)
                Container(
                  padding: const EdgeInsets.all(8), color: Colors.white,
                  child: Row(children: [IconButton(icon: const Icon(Icons.attach_file), onPressed: _pickAndUploadFile), Expanded(child: TextField(controller: _messageController, decoration: const InputDecoration(hintText: "Mesaj...", border: OutlineInputBorder()))), IconButton(icon: const Icon(Icons.send, color: Colors.blue), onPressed: () => _sendMessage())]),
                )
              else
                Container(padding: const EdgeInsets.all(12), color: Colors.grey[200], width: double.infinity, child: const Text("Sadece akademisyen yazabilir.", textAlign: TextAlign.center)),
            ],
          ),
        );
      },
    );
  }
}