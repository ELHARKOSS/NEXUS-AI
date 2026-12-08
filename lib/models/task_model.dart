
class NexusTask {
  final String id;
  String title;
  bool isCompleted;
  final DateTime createdAt;
  DateTime? reminderAt;

  NexusTask({
    required this.id,
    required this.title,
    this.isCompleted = false,
    required this.createdAt,
    this.reminderAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
      'reminderAt': reminderAt?.toIso8601String(),
    };
  }

  factory NexusTask.fromJson(Map<String, dynamic> json) {
    return NexusTask(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      isCompleted: json['isCompleted'] ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ??
          DateTime.now(),
      reminderAt: json['reminderAt'] == null
          ? null
          : DateTime.tryParse(json['reminderAt']),
    );
  }
}
