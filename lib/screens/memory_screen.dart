
import 'package:flutter/material.dart';
import '../services/memory_service.dart';

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  final MemoryService _service = MemoryService();
  final TextEditingController _controller = TextEditingController();

  List<String> _memories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMemories();
  }

  Future<void> _loadMemories() async {
    final memories = await _service.getMemories();
    if (!mounted) return;

    setState(() {
      _memories = memories;
      _loading = false;
    });
  }

  Future<void> _addMemory() async {
    final value = _controller.text.trim();
    if (value.isEmpty) return;

    await _service.addMemory(value);
    _controller.clear();
    await _loadMemories();
  }

  Future<void> _deleteMemory(int index) async {
    await _service.deleteMemory(index);
    await _loadMemories();
  }

  Future<void> _clearAll() async {
    if (_memories.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF191B30),
        title: const Text(
          'Tüm hafızayı sil?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Kaydedilmiş bütün hafıza notları silinecek.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hepsini sil',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _service.clearMemories();
      await _loadMemories();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090B18),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'NEXUS Hafızası',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _clearAll,
            tooltip: 'Tüm hafızayı sil',
            icon: const Icon(
              Icons.delete_sweep_outlined,
              color: Colors.redAccent,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF191B30),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFF7545FF)
                              .withOpacity(0.35),
                        ),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.psychology_alt,
                            color: Color(0xFFAA8CFF),
                            size: 30,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Senin kontrolündeki hafıza',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'NEXUS AI burada kaydettiğin notları '
                            'sohbetlerinde bağlam olarak kullanabilir. '
                            'İstediğin zaman not ekleyebilir veya silebilirsin.',
                            style: TextStyle(
                              color: Colors.white60,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Yeni hafıza notu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Örneğin: Türkçe cevapları tercih ederim.',
                        hintStyle:
                            const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: const Color(0xFF191B30),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _addMemory,
                        icon: const Icon(Icons.add),
                        label: const Text('Hafızaya ekle'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7545FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Kayıtlı notlar (${_memories.length})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: _memories.isEmpty
                          ? const Center(
                              child: Text(
                                'Henüz kayıtlı hafıza notu yok.',
                                style: TextStyle(color: Colors.white54),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _memories.length,
                              itemBuilder: (context, index) {
                                return Card(
                                  color: const Color(0xFF191B30),
                                  margin:
                                      const EdgeInsets.only(bottom: 9),
                                  child: ListTile(
                                    leading: const Icon(
                                      Icons.lightbulb_outline,
                                      color: Color(0xFFAA8CFF),
                                    ),
                                    title: Text(
                                      _memories[index],
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                        Icons.close,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () =>
                                          _deleteMemory(index),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
