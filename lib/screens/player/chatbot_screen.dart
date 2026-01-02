import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../main.dart';
import '../../utils/constants.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];

  bool _sending = false;

  late final GenerativeModel model;
  late final ChatSession chat;

  @override
  void initState() {
    super.initState();

    model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: GEMINI_API_KEY,
    );

    chat = model.startChat(history: [
      Content.text(
        "You are a friendly AI assistant for pickleball players. "
            "Answer questions clearly about: rules, scoring, strategies, and tournament info.",
      )
    ]);
  }

  Future<void> sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({"user": text});
      _sending = true;
      _controller.clear();
    });

    try {
      final response = await chat.sendMessage(Content.text(text));

      setState(() {
        _messages.add({"bot": response.text ?? "No response"});
      });
    } catch (e) {
      setState(() {
        _messages.add({"bot": "Error: $e"});
      });
    }

    setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Pickleball Assistant"),
        backgroundColor: AppColors.primary,
      ),

      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];

                final isUser = msg.containsKey("user");
                final text = isUser ? msg["user"]! : msg["bot"]!;

                return Align(
                  alignment:
                  isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppColors.primary.withOpacity(.85)
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      text,
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          /// input bar
          SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: "Ask about pickleball rules, scoring, etc...",
                      contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                IconButton(
                  icon: _sending
                      ? const CircularProgressIndicator()
                      : const Icon(Icons.send),
                  onPressed: _sending ? null : sendMessage,
                  color: AppColors.primary,
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}
