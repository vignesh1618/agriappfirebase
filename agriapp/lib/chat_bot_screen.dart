import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:intl/intl.dart';
import 'package:flutter_markdown/flutter_markdown.dart'; // ⭐ Kandippa Step 1 pannanum
import 'api_service.dart';

class ChatBotScreen extends StatefulWidget {
  const ChatBotScreen({super.key});

  @override
  State<ChatBotScreen> createState() => _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ApiService _apiService = ApiService();
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  bool _isTyping = false;
  List<Content> _chatHistoryForAI = [];

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _clearChatHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Clear History?"),
        content: const Text("Chat history full-aa delete pannava?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("No")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Yes, Clear")),
        ],
      ),
    );

    if (confirm == true && _uid != null) {
      var snapshot = await FirebaseFirestore.instance.collection('users').doc(_uid).collection('ai_chats').get();
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
    }
  }

  Future<void> _sendMessage() async {
    String userText = _messageController.text.trim();
    if (userText.isEmpty || _uid == null) return;

    _messageController.clear();
    setState(() => _isTyping = true);

    await _apiService.saveChatMessage("user", userText);
    _scrollToBottom();

    String aiResponse = await _apiService.getAiResponse(userText, _chatHistoryForAI);
    await _apiService.saveChatMessage("model", aiResponse);

    if (mounted) {
      setState(() => _isTyping = false);
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Agri AI Assistant"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.delete_sweep), onPressed: _clearChatHistory, tooltip: "Clear Chat"),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(_uid)
                  .collection('ai_chats')
                  .orderBy('timestamp', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.green));

                final docs = snapshot.data!.docs;
                
                _chatHistoryForAI = docs.map((doc) {
                  String role = doc['role'] ?? 'user';
                  String msg = doc['message'] ?? '';
                  return role == 'user' 
                      ? Content.text(msg) 
                      : Content.model([TextPart(msg)]);
                }).toList();

                WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 80, color: Colors.green.shade100),
                        const SizedBox(height: 10),
                        const Text("How can I help you with farming today?", style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(15),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    bool isUser = data['role'] == 'user';
                    Timestamp? time = data['timestamp'] as Timestamp?;

                    return _buildChatBubble(data['message'] ?? "", isUser, time);
                  },
                );
              },
            ),
          ),
          
          if (_isTyping)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 5),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text("Agri AI is thinking...", style: TextStyle(fontSize: 12, color: Colors.green, fontStyle: FontStyle.italic)),
              ),
            ),

          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildChatBubble(String message, bool isUser, Timestamp? time) {
    String formattedTime = time != null ? DateFormat('hh:mm a').format(time.toDate()) : "";

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.all(12),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
            decoration: BoxDecoration(
              color: isUser ? Colors.green : Colors.grey[100],
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(15),
                topRight: const Radius.circular(15),
                bottomLeft: Radius.circular(isUser ? 15 : 2),
                bottomRight: Radius.circular(isUser ? 2 : 15),
              ),
            ),
            child: isUser 
              ? Text(message, style: const TextStyle(color: Colors.white, fontSize: 15))
              : MarkdownBody( // ⭐ Ippo idhu work aagum
                  data: message, 
                  selectable: true,
                  styleSheet: MarkdownStyleSheet(
                    p: const TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Text(formattedTime, style: const TextStyle(fontSize: 9, color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 25),
      decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: "Ask something...",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: Colors.green,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white, size: 20),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }
}