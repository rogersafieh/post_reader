import 'dart:convert';

import 'package:http/http.dart' as http;

class AiService {
  static const _endpoint = String.fromEnvironment(
    'AI_ENDPOINT',
    defaultValue: 'http://localhost:11434/api/chat',
  );
  static const _apiKey = String.fromEnvironment('AI_API_KEY');
  static const _model = String.fromEnvironment(
    'AI_MODEL',
    defaultValue: 'qwen2.5vl:3b',
  );

  Future<String> ask(String prompt) async {
    final uri = Uri.parse(_endpoint);
    if (_apiKey.isNotEmpty && uri.scheme != 'https') {
      throw Exception('An API key requires an HTTPS endpoint.');
    }

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            if (_apiKey.isNotEmpty) 'Authorization': 'Bearer $_apiKey',
          },
          body: jsonEncode({
            'model': _model,
            'messages': [
              {'role': 'system', 'content': 'Answer directly and briefly.'},
              {'role': 'user', 'content': prompt},
            ],
            'stream': false,
            'options': {'num_predict': 256},
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      throw Exception('Failed to get an AI answer (${response.statusCode}).');
    }

    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final message = data['message'] as Map<String, dynamic>?;
    final answer = (message?['content'] as String?)?.trim();
    if (answer == null || answer.isEmpty) {
      throw Exception('Ollama returned an empty answer.');
    }
    return answer;
  }
}
