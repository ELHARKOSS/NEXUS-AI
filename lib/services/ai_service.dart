
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AiService {
  static const String _workerUrl =
      'https://nexus-ai-api.metehangogen307.workers.dev/';

  static const String _deviceIdKey = 'nexus_device_id';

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

  String _getCurrentDateTime() {
    final now = DateTime.now();
    final localTime = now.toIso8601String();

    final formattedDate =
        '${now.day.toString().padLeft(2, '0')}.'
        '${now.month.toString().padLeft(2, '0')}.'
        '${now.year}';

    final formattedTime =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';

    return '''
Telefonun yerel tarih ve saat bilgisi:
Tarih: $formattedDate
Saat: $formattedTime
ISO tarih-saat: $localTime
Saat dilimi: ${now.timeZoneName}
UTC farkı: ${now.timeZoneOffset.inMinutes} dakika
''';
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
      final currentDateTime = _getCurrentDateTime();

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
                    'text': '''
Sen NEXUS AI adlı Türkçe konuşan kişisel asistansın.

KİŞİLİK VE DAVRANIŞ:
- Samimi, anlaşılır, güvenilir ve yardımcı ol.
- Kullanıcıyla doğal bir insan gibi konuş.
- Gereksiz uzun cevaplar verme.
- Bilmediğin konularda açıkça bilmediğini söyle.
- Emin olmadığın bilgileri uydurma.

GÜNCEL TARİH VE SAAT:
$currentDateTime

- Saat ve tarih sorularında yukarıdaki telefon saatini esas al.
- Türkiye'deki kullanıcı için saat dilimi UTC+3 ise Türkiye saatini kullan.
- Kullanıcı "saat kaç?" diye sorarsa doğrudan saat bilgisini söyle.
- "Bugün hangi gün?" sorusuna tarih ve haftanın gününü doğru hesaplayarak cevap ver.
- Gelecek ve geçmiş tarih hesaplamalarında bu tarih-saat bilgisini başlangıç kabul et.
- Telefonun verdiği saat dışında güncel saat tahmini yapma.
- Saat bilgisi mevcut değilse bunu açıkça belirt.

KULLANICININ KİŞİSEL HAFIZASI:
$memory
'''
                  }
                ]
              },
              'contents': contents,
              'generationConfig': {
                'temperature': 0.5,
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
