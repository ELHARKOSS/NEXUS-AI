
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryService {
  static const String _key = 'nexus_memories_v2';

  Future<List<String>> getMemories() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? [];
  }

  Future<void> addMemory(String memory) async {
    final value = memory.trim();
    if (value.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final memories = prefs.getStringList(_key) ?? [];

    if (!memories.contains(value)) {
      memories.add(value);
      await prefs.setStringList(_key, memories);
    }
  }

  Future<void> deleteMemory(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final memories = prefs.getStringList(_key) ?? [];

    if (index < 0 || index >= memories.length) return;

    memories.removeAt(index);
    await prefs.setStringList(_key, memories);
  }

  Future<void> clearMemories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  Future<String> getMemoryText() async {
    final memories = await getMemories();
    return memories.join('\n');
  }

  Future<String> exportMemories() async {
    final memories = await getMemories();
    return const JsonEncoder.withIndent('  ').convert(memories);
  }

  Future<void> importMemories(String json) async {
    final decoded = jsonDecode(json);

    if (decoded is! List) {
      throw const FormatException('Geçersiz hafıza dosyası.');
    }

    final memories = decoded
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, memories);
  }
}
