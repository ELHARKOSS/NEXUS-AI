
import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  static const String _workerUrl =
      'https://nexus-ai-api.metehangogen307.workers.dev/';

  Future<String> sendMessage({
    required List<Map<String, dynamic>> history,
    required String message,
    required String memory,
  }) async {
    try {
      final contents = <Map<String, dynamic>>[];

      for (final item in history) {
        final text = item['text']?.toString() ?? '';

        if (text.trim().isEmpty) continue;

        contents.add({
          'role': item['isUser'] == true ? 'user' : 'model',
          'parts': [
            {'text': text}
          ],
        });
      }

      contents.add({
        'role': 'user',
        'parts': [
          {'text': message}
        ],
      });

      final response = await http
          .post(
            Uri.parse(_workerUrl),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {
                    'text':
                        'Sen NEXUS AI adlı Türkçe konuşan kişisel asistansın. '
                        'Samimi, anlaşılır, güvenilir ve yardımcı ol. '
                        'Bilmediğin konularda bunu açıkça belirt. '
                        'Kullanıcının hafıza notları: $memory'
                  }
                ]
              },
              'contents': contents,
              'generationConfig': {
                'temperature': 0.7,
                'maxOutputTokens': 2048,
              },
            }),
          )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode != 200) {
        String serverMessage = response.body;

        try {
          final decoded = jsonDecode(response.body);

          if (decoded is Map) {
            serverMessage = const JsonEncoder.withIndent('  ')
                .convert(decoded);
          }
        } catch (_) {}

        throw Exception(
          'HTTP DURUMU: ${response.statusCode}\n'
          'SUNUCU CEVABI:\n$serverMessage',
        );
      }

      final data = jsonDecode(response.body);

      final text =
          data['candidates']?[0]?['content']?['parts']?[0]?['text'];

      if (text == null || text.toString().trim().isEmpty) {
        throw Exception(
          'Yapay zekâ boş yanıt verdi.\n'
          'Sunucu cevabı: ${response.body}',
        );
      }

      return text.toString().trim();
    } on http.ClientException catch (e) {
      throw Exception('İnternet bağlantı hatası: $e');
    } catch (e) {
      throw Exception('NEXUS AI bağlantı hatası: $e');
    }
  }
}
