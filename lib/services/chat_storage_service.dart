
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_model.dart';

class ChatStorageService {
  static const String _key = 'nexus_chats_v2';
  static const String _oldKey = 'nexus_messages_v1';

  Future<List<NexusChat>> loadChats() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);

    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as List;
        return decoded
            .map((item) => NexusChat.fromJson(
                  Map<String, dynamic>.from(item),
                ))
            .toList();
      } catch (_) {
        return [];
      }
    }

    // Eski tek sohbet geçmişini yeni sisteme taşı.
    final oldMessages = prefs.getString(_oldKey);

    if (oldMessages != null) {
      try {
        final decoded = jsonDecode(oldMessages) as List;

        final messages = decoded
            .map((item) => ChatMessage.fromJson(
                  Map<String, dynamic>.from(item),
                ))
            .toList();

        final now = DateTime.now();

        final migratedChat = NexusChat(
          id: now.microsecondsSinceEpoch.toString(),
          title: 'Eski sohbet',
          createdAt: now,
          updatedAt: now,
          messages: messages,
        );

        await saveChats([migratedChat]);
        return [migratedChat];
      } catch (_) {
        return [];
      }
    }

    return [];
  }

  Future<void> saveChats(List<NexusChat> chats) async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      chats.map((chat) => chat.toJson()).toList(),
    );

    await prefs.setString(_key, encoded);
  }

  Future<void> deleteChat(String id) async {
    final chats = await loadChats();
    chats.removeWhere((chat) => chat.id == id);
    await saveChats(chats);
  }

  Future<void> clearAllChats() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
