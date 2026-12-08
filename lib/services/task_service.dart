
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_model.dart';

class TaskService {
  static const String _key = 'nexus_tasks_v2';

  Future<List<NexusTask>> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);

    if (data == null) return [];

    try {
      final decoded = jsonDecode(data) as List;

      return decoded
          .map((item) => NexusTask.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveTasks(List<NexusTask> tasks) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _key,
      jsonEncode(tasks.map((task) => task.toJson()).toList()),
    );
  }

  Future<void> addTask(NexusTask task) async {
    final tasks = await loadTasks();
    tasks.add(task);
    await saveTasks(tasks);
  }

  Future<void> deleteTask(String id) async {
    final tasks = await loadTasks();
    tasks.removeWhere((task) => task.id == id);
    await saveTasks(tasks);
  }

  Future<void> toggleTask(String id) async {
    final tasks = await loadTasks();

    for (final task in tasks) {
      if (task.id == id) {
        task.isCompleted = !task.isCompleted;
        break;
      }
    }

    await saveTasks(tasks);
  }
}
