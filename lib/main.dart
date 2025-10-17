// lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'message_model.dart'; // Import model pesan yang baru dibuat

// --- Bagian 1: Inisialisasi API dan Model (Sama seperti sebelumnya) ---
final String? apiKey = dotenv.env['GEMINI_API_KEY'];

// Inisialisasi model di luar widget
final model = GenerativeModel(
  model: 'gemini-2.5-flash',
  apiKey: apiKey ?? '',
);

// Inisialisasi Chat Session
// Ini penting agar model mengingat konteks percakapan sebelumnya
final chatSession = model.startChat(); 

Future<String> getGeminiResponse(String prompt) async {
  try {
    // Gunakan chatSession untuk mengirim pesan
    final response = await chatSession.sendMessage(Content.text(prompt));
    return response.text ?? "Gagal mendapatkan respons";
  } catch (e) {
    return "Terjadi error: $e";
  }
}

// --- Bagian 2: Main App Configuration ---

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // PASTIKAN Anda sudah memindahkan .env ke folder assets/ dan mendaftarkannya di pubspec.yaml
  await dotenv.load(fileName: "assets/.env"); 
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Cek jika API Key hilang
    if (apiKey == null || apiKey!.isEmpty) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Error: GEMINI_API_KEY tidak ditemukan di .env'),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'Gemini Chat Bot',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const ChatScreen(),
    );
  }
}

// --- Bagian 3: Chat Screen dan UI Mirip WA/Telegram ---

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Message> _messages = [
    Message("Halo! Saya adalah AI Bot yang didukung oleh Gemini. Mari mulai mengobrol!", MessageSender.bot)
  ];
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  // Fungsi untuk scroll otomatis ke bawah
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() async {
    final prompt = _controller.text.trim();
    if (prompt.isEmpty || _isLoading) return;

    // 1. Tambahkan pesan user ke daftar
    setState(() {
      _messages.add(Message(prompt, MessageSender.user));
      _isLoading = true;
    });
    _controller.clear();
    _scrollToBottom();

    // 2. Dapatkan respons dari Gemini
    final responseText = await getGeminiResponse(prompt);

    // 3. Tambahkan respons bot ke daftar
    setState(() {
      _messages.add(Message(responseText, MessageSender.bot));
      _isLoading = false;
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gemini Chat Bot'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: <Widget>[
          // Riwayat Pesan
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 10.0),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return _buildMessageBubble(message, context);
              },
            ),
          ),
          
          // Indikator Loading Bot
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(),
            ),

          // Input Area (Mirip WA/Telegram)
          const Divider(height: 1.0),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(left: 8.0, right: 8.0, bottom: 8.0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 5,
                        decoration: const InputDecoration.collapsed(
                          hintText: "Tanyakan pada Gemini...",
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  FloatingActionButton(
                    onPressed: _sendMessage,
                    mini: true,
                    backgroundColor: Theme.of(context).primaryColor,
                    child: Icon(
                      Icons.send,
                      color: Theme.of(context).colorScheme.onPrimary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget untuk membuat Chat Bubble
  Widget _buildMessageBubble(Message message, BuildContext context) {
    final isUser = message.sender == MessageSender.user;
    final color = isUser 
        ? Theme.of(context).colorScheme.primary 
        : Colors.grey.shade300;
    final textColor = isUser 
        ? Theme.of(context).colorScheme.onPrimary 
        : Colors.black87;
    final alignment = isUser 
        ? CrossAxisAlignment.end 
        : CrossAxisAlignment.start;
    final bubbleAlignment = isUser 
        ? MainAxisAlignment.end 
        : MainAxisAlignment.start;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
      child: Column(
        crossAxisAlignment: alignment,
        children: <Widget>[
          Row(
            mainAxisAlignment: bubbleAlignment,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(12.0),
                  margin: const EdgeInsets.only(top: 3.0),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(15),
                      topRight: const Radius.circular(15),
                      bottomLeft: isUser 
                          ? const Radius.circular(15) 
                          : const Radius.circular(0), // Sudut lancip di kiri bawah
                      bottomRight: isUser 
                          ? const Radius.circular(0) 
                          : const Radius.circular(15), // Sudut lancip di kanan bawah
                    ),
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(color: textColor, fontSize: 16.0),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}