import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {

  FlutterTts tts = FlutterTts();

  TextEditingController controller = TextEditingController();
  TextEditingController domainController = TextEditingController();

  bool interviewStarted = false;
  int questionCount = 0;
  bool interviewEnded = false;
  String feedbackText = "";

  List<Map<String, String>> chatMessages = [];
  ScrollController _scrollController = ScrollController();

  String selectedDomain = "";
  bool showCustomDomainInput = false;

  List<String> domains = [
    "Web Dev", "AI/ML", "HR",
    "Data Sci", "Cyber Sec", "Other"
  ];

  int? hoveredIndex;
  bool inputHovered = false;

  List messages = [];

  final apiKey = key;

  void scrollToBottom() {
    Future.delayed(Duration(milliseconds: 200), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<String> getAIResponse(String text) async {

    messages.add({"role": "user", "content": text});

    final response = await http.post(
      Uri.parse("https://openrouter.ai/api/v1/chat/completions"),
      headers: {
        "Authorization": "Bearer $apiKey",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "model": "meta-llama/llama-3.1-8b-instruct",
        "messages": messages
      }),
    );

    final data = jsonDecode(response.body);

    String reply = data["choices"]?[0]?["message"]?["content"] ?? "Error";

    messages.add({"role": "assistant", "content": reply});

    return reply;
  }

  void speak(String text) async {
    if (!interviewEnded) {
      await tts.speak(text);
    }
  }

  void startInterview() async {

    if (selectedDomain.isEmpty) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text("Select Domain"),
          content: Text("Please select a domain first."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("OK"),
            )
          ],
        ),
      );
      return;
    }

    messages = [
      {
        "role": "system",
        "content": """
You are an experienced professional job interviewer.

The interview domain is: $selectedDomain

Interview rules:
- Ask exactly ONE question at a time
- Ask questions ONLY related to the domain
- Keep questions short and professional
- Do NOT give feedback during interview
- After 7 questions, STOP asking questions
- Appreciate good answers and cross-question weak answers
- Act like a real interviewer
"""
      }
    ];

    String reply = await getAIResponse("");

    setState(() {
      interviewStarted = true;
      questionCount = 1;

      chatMessages.clear();
      chatMessages.add({"role": "ai", "text": reply});
    });

    speak(reply);
    scrollToBottom();
  }

  void sendText() async {

    if (interviewEnded) return;

    String text = controller.text;
    if (text.isEmpty) return;

    setState(() {
      chatMessages.add({"role": "user", "text": text});
      controller.clear();
    });

    if (questionCount >= 7) {
      generateFeedback();
      return;
    }

    String reply = await getAIResponse(text);

    setState(() {
      chatMessages.add({"role": "ai", "text": reply});
      questionCount++;
    });

    speak(reply);
    scrollToBottom();
  }

  Future<void> generateFeedback() async {

    interviewEnded = true;

    messages.add({
      "role": "user",
      "content": """
    The interview is now complete.

    Give feedback:

    1. Overall performance
    2. Strengths
    3. Weaknesses
    4. Suggestions
    5. Rating out of 10

    Do NOT ask questions.
    Do NOT continue interview.
    """
    });

    final response = await http.post(
      Uri.parse("https://openrouter.ai/api/v1/chat/completions"),
      headers: {
        "Authorization": "Bearer $apiKey",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "model": "meta-llama/llama-3.1-8b-instruct",
        "messages": messages
      }),
    );

    final data = jsonDecode(response.body);

    setState(() {
      feedbackText = data["choices"]?[0]?["message"]?["content"] ?? "";
    });
  }

  @override
  Widget build(BuildContext context) {

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.grey.shade100,
        body: Column(
          children: [

            /// HEADER
            Container(
              padding: EdgeInsets.all(20),
              width: double.infinity,
              color: Colors.blue,
              child: Text(
                "AI Mock Interview",
                style: TextStyle(color: Colors.white, fontSize: 22),
                textAlign: TextAlign.center,
              ),
            ),

            /// DOMAIN GRID
            if (!interviewStarted)
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [

                    GridView.builder(
                      shrinkWrap: true,
                      itemCount: domains.length,
                      gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 2.8,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemBuilder: (context, index) {

                        String domain = domains[index];
                        bool isSelected = selectedDomain == domain;
                        bool isHovered = hoveredIndex == index;

                        return MouseRegion(
                          onEnter: (_) => setState(() => hoveredIndex = index),
                          onExit: (_) => setState(() => hoveredIndex = null),

                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                if (domain == "Other") {
                                  showCustomDomainInput = true;
                                  selectedDomain = "";
                                } else {
                                  selectedDomain = domain;
                                  showCustomDomainInput = false;
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: Duration(milliseconds: 200),
                              alignment: Alignment.center,
                              padding: EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.blue
                                    : isHovered
                                    ? Colors.blue.shade50
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.blue
                                      : isHovered
                                      ? Colors.blue
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: Text(
                                domain,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.black,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    SizedBox(height: 20),

                    if (showCustomDomainInput)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: TextField(
                          controller: domainController,
                          decoration: InputDecoration(
                            hintText: "Enter domain",
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) {
                            selectedDomain = val;
                          },
                        ),
                      ),
                  ],
                ),
              ),

            /// CHAT
            if (interviewStarted)
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: chatMessages.length,
                  itemBuilder: (context, index) {
                    final msg = chatMessages[index];
                    bool isUser = msg["role"] == "user";

                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: EdgeInsets.all(8),
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isUser ? Colors.blue : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          msg["text"]!,
                          style: TextStyle(
                            color: isUser ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

            /// INPUT
            Padding(
              padding: EdgeInsets.all(12),
              child: Column(
                children: [

                  if (!interviewStarted)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          onPressed: startInterview,
                          child: Text("Start Interview"),
                        ),
                        SizedBox(width: 10),
                        Text(selectedDomain),
                      ],
                    ),

                  if (interviewStarted && !interviewEnded)
                    Row(
                      children: [

                        /// HOVER INPUT FIELD
                        Expanded(
                          child: MouseRegion(
                            onEnter: (_) => setState(() => inputHovered = true),
                            onExit: (_) => setState(() => inputHovered = false),
                            child: AnimatedContainer(
                              duration: Duration(milliseconds: 200),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: inputHovered
                                      ? Colors.blue
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: TextField(
                                controller: controller,
                                decoration: InputDecoration(
                                  hintText: "Type your answer...",
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10),
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(width: 8),

                        Container(
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: IconButton(
                            icon: Icon(Icons.send, color: Colors.white),
                            onPressed: sendText,
                          ),
                        )
                      ],
                    ),

                  if (interviewEnded)
                    Text("Interview Completed"),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}