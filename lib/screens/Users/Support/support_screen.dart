import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:form_field_validator/form_field_validator.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';
import '../FAQs/faq_screen.dart';

class SupportScreen extends StatefulWidget {
  SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final CollectionReference products =
      FirebaseFirestore.instance.collection("Contact");
  final _formKey = GlobalKey<FormState>();
  final _inputController = TextEditingController();
  final TextEditingController name = TextEditingController();
  final TextEditingController Email = TextEditingController();
  final TextEditingController describe = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      'from': 'agent',
      'text': 'Hi! Welcome to WatchHub support. How can we help you today?',
    },
  ];
  bool _sent = false;

  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();

    if (text.isEmpty) return;

    setState(() {
      _messages.add({
        "from": "user",
        "text": text,
      });
    });

    _inputController.clear();

    await saveMessage("user", text);

    final reply = await getAIResponse(text);

    setState(() {
      _messages.add({
        "from": "agent",
        "text": reply,
      });
    });

    await saveMessage("bot", reply);
  }

  Future<String> getAIResponse(String message) async {
    const apiKey =
          "YOUR_API_KEY_HERE";

    try {
      final response = await http.post(
        Uri.parse("https://api.groq.com/openai/v1/chat/completions"),
        headers: {
          "Authorization": "Bearer $apiKey",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "model": "llama-3.1-8b-instant",
          "messages": [
            {
              "role": "system",
              "content":
                  "You are WatchHub Customer Support. Answer politely and briefly."
            },
            {"role": "user", "content": message}
          ]
        }),
      );

      if (response.statusCode != 200) {
        print("STATUS: ${response.statusCode}");
        print("BODY: ${response.body}");
        return "Sorry, kuch masla ho gaya hai. Please try again.";
      }

      final data = jsonDecode(response.body);
      return data["choices"][0]["message"]["content"] ?? "Sorry, no response.";
    } catch (e) {
      debugPrint("Exception: $e");
      return "Sorry, network issue aa gaya hai.";
    }
  }

  Future<void> saveMessage(String sender, String text) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? "guest";

    await FirebaseFirestore.instance.collection("chat_history").add({
      "userId": uid,
      "sender": sender,
      "message": text,
      "timestamp": FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Customer Support'),
          bottom: TabBar(
            labelColor: AppColors.ink,
            unselectedLabelColor: AppColors.slate,
            indicatorColor: AppColors.gold,
            tabs: const [
              Tab(text: 'Live Chat'),
              Tab(text: 'Contact Form'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildChat(),
            _buildForm(),
          ],
        ),
      ),
    );
  }

  Widget _buildChat() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              final isUser = msg['from'] == 'user';
              return Align(
                alignment:
                    isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: const BoxConstraints(maxWidth: 260),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.ink : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05), blurRadius: 8),
                    ],
                  ),
                  child: Text(
                    msg['text'] ?? '',
                    style: TextStyle(
                      color: isUser ? Colors.white : AppColors.ink,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  decoration:
                      const InputDecoration(hintText: 'Type a message...'),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _sendMessage,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppColors.ink, shape: BoxShape.circle),
                  child: const Icon(Icons.send_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => FaqScreen()),
          ),
          child: const Text('Looking for quick answers? View FAQs'),
        ),
      ],
    );
  }

  Widget _buildForm() {
    if (_sent) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mark_email_read_outlined,
                  color: AppColors.success, size: 48),
              const SizedBox(height: 16),
              Text(
                'Your message has been sent. We\'ll get back to you within 24 hours.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.slate),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            CustomTextField(
              label: 'Your name',
              controller: name,
              icon: Icons.person_outline,
              validator: MultiValidator(
                [
                  RequiredValidator(errorText: "name is required"),
                  MinLengthValidator(3,
                      errorText: "name must be at least 3 characters"),
                  MaxLengthValidator(20,
                      errorText: "name must not exceed 20 characters"),
                ],
              ).call,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Email address',
              controller: Email,
              keyboardType: TextInputType.emailAddress,
              icon: Icons.email_outlined,
              validator: MultiValidator(
                [
                  RequiredValidator(errorText: "Email is required"),
                  EmailValidator(errorText: "Email should be valid"),
                ],
              ).call,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: describe,
              maxLines: 4,
              validator: (value) {
                print("Validator Called");
                if (value == null || value.isEmpty) {
                  return "Required";
                }
                return null;
              },
              decoration: const InputDecoration(
                hintText: "Describe your issue...",
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Submit',
              onPressed: () async {
                if (!_formKey.currentState!.validate()) {
                  return;
                }

                try {
                  await products.add({
                    "name": name.text.trim(),
                    "email": Email.text.trim(),
                    "description": describe.text.trim(),
                    "createdAt": FieldValue.serverTimestamp(),
                  });

                  name.clear();
                  Email.clear();
                  describe.clear();

                  setState(() {
                    _sent = true;
                  });

                  // ignore: use_build_context_synchronously
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content:
                            Text("Support request submitted successfully")),
                  );
                } catch (e) {
                  // ignore: use_build_context_synchronously
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error: $e")),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    name.dispose();
    Email.dispose();
    describe.dispose();
    super.dispose();
  }
}
