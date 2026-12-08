import 'package:flutter/material.dart';

import 'ai_service.dart';

class AskAiScreen extends StatefulWidget {
  const AskAiScreen({super.key});

  @override
  State<AskAiScreen> createState() => _AskAiScreenState();
}

class _AskAiScreenState extends State<AskAiScreen> {
  final _prompt = TextEditingController();
  final _api = AiService();
  Future<String>? _answer;

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final prompt = _prompt.text.trim();
    if (prompt.isEmpty) return;
    FocusScope.of(context).unfocus();
    final answer = _api.ask(prompt);
    setState(() {
      _answer = answer;
    });
    try {
      await answer;
    } catch (_) {
      // FutureBuilder displays the error from the same future.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ask AI')),
      body: SafeArea(
        child: FutureBuilder<String>(
          future: _answer,
          builder: (context, snapshot) {
            final waiting = snapshot.connectionState == ConnectionState.waiting;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _prompt,
                  decoration: const InputDecoration(
                    labelText: 'Your question',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: waiting ? null : _send,
                    child: const Text('Send'),
                  ),
                ),
                const SizedBox(height: 24),
                if (waiting)
                  const Center(child: CircularProgressIndicator())
                else if (snapshot.hasError)
                  Text('Error: ${snapshot.error}')
                else if (snapshot.hasData)
                  SelectableText(snapshot.data!),
              ],
            );
          },
        ),
      ),
    );
  }
}
