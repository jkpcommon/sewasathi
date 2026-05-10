import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class AskQuestionService {
  /// Ask a question using RAG model
  static Future<Map<String, dynamic>> askQuestion(String question) async {
    try {
      if (question.trim().isEmpty) {
        throw Exception('Question cannot be empty');
      }

      final response = await http
          .post(
            Uri.parse('${AuthService.baseUrl}/api/ask-question'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode({'question': question}),
          )
          .timeout(
            const Duration(seconds: 60),
            onTimeout:
                () => throw Exception('Request timeout after 60 seconds'),
          );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'answer': data['answer'] ?? 'No answer generated',
          'sources': data['sources'] ?? [],
        };
      } else {
        throw Exception(data['message'] ?? 'Failed to get answer from AI');
      }
    } catch (e) {
      return {
        'success': false,
        'answer': null,
        'error': e.toString(),
        'sources': [],
      };
    }
  }
}
