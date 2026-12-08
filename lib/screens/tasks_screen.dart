
import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final TaskService _service = TaskService();
  final TextEditingController _controller = TextEditingController();

  List<NexusTask> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final tasks = await _service.loadTasks();
    if (!mounted) return;

    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _addTask() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;

    final task = NexusTask(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      createdAt: DateTime.now(),
    );

    await _service.addTask(task);
    _controller.clear();
    await _loadTasks();
  }

  Future<void> _toggleTask(NexusTask task) async {
    await _service.toggleTask(task.id);
    await _loadTasks();
  }

  Future<void> _deleteTask(NexusTask task) async {
    await _service.deleteTask(task.id);
    await _loadTasks();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final completed = _tasks.where((task) => task.isCompleted).length;

    return Scaffold(
      backgroundColor: const Color(0xFF090B18),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Görevlerim',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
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
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF7545FF),
                            Color(0xFF426BFF),
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'İlerlemem',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$completed / ${_tasks.length} görev tamamlandı',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          LinearProgressIndicator(
                            value: _tasks.isEmpty
                                ? 0
                                : completed / _tasks.length,
                            backgroundColor: Colors.white24,
                            valueColor:
                                const AlwaysStoppedAnimation(Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Yeni görev',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Ne yapman gerekiyor?',
                              hintStyle:
                                  const TextStyle(color: Colors.white38),
                              filled: true,
                              fillColor: const Color(0xFF191B30),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onSubmitted: (_) => _addTask(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          onPressed: _addTask,
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF7545FF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(15),
                          ),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Görev listem',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: _tasks.isEmpty
                          ? const Center(
                              child: Text(
                                'Henüz görevin yok.\nİlk görevini ekleyebilirsin!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white54,
                                  height: 1.6,
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _tasks.length,
                              itemBuilder: (context, index) {
                                final task = _tasks[index];

                                return Card(
                                  color: const Color(0xFF191B30),
                                  margin:
                                      const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    leading: Checkbox(
                                      value: task.isCompleted,
                                      activeColor:
                                          const Color(0xFF7545FF),
                                      onChanged: (_) =>
                                          _toggleTask(task),
                                    ),
                                    title: Text(
                                      task.title,
                                      style: TextStyle(
                                        color: Colors.white,
                                        decoration: task.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                        decorationColor: Colors.white54,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () =>
                                          _deleteTask(task),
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
