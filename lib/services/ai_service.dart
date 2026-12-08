
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AiService {
  static const String _workerUrl =
      'https://nexus-ai-api.metehangogen307.workers.dev/';

  static const String _deviceIdKey = 'nexus_device_id';

  // Aynı anda birden fazla istek gelirse aynı kimliği kullan.
  static Future<String>? _deviceIdFuture;

  Future<String> _getDeviceId() {
    return _deviceIdFuture ??= _loadOrCreateDeviceId();
  }

  Future<String> _loadOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();

    final savedId = prefs.getString(_deviceIdKey);

    if (savedId != null && savedId.isNotEmpty) {
      return savedId;
    }

    final random = Random.secure();

    final bytes = List<int>.generate(
      16,
      (_) => random.nextInt(256),
    );

    // UUID v4 biçimi.
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();

    final deviceId =
        '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';

    await prefs.setString(_deviceIdKey, deviceId);

    return deviceId;
  }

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

      final deviceId = await _getDeviceId();

      final response = await http
          .post(
            Uri.parse(_workerUrl),
            headers: {
              'Content-Type': 'application/json',
              'X-Nexus-Device-Id': deviceId,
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
