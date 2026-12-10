import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Modèle représentant une tâche dans l'application TaskWin
class Task {
  final String id;
  final String title;
  final String description;
  final bool isCompleted;
  final DateTime createdAt;
  final TaskPriority priority;

  Task({
    required this.id,
    required this.title,
    required this.description,
    this.isCompleted = false,
    required this.createdAt,
    this.priority = TaskPriority.medium,
  });

  /// Crée une copie de la tâche avec des modifications optionnelles
  Task copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    DateTime? createdAt,
    TaskPriority? priority,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      priority: priority ?? this.priority,
    );
  }

  /// Convertit la tâche en Map pour stockage JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
      'priority': priority.index,
    };
  }

  /// Crée une tâche à partir d'une Map JSON
  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      isCompleted: json['isCompleted'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
      priority: TaskPriority.values[json['priority'] ?? 1],
    );
  }

  @override
  String toString() {
    return 'Task(id: $id, title: $title, completed: $isCompleted)';
  }
}

/// Niveaux de priorité pour les tâches
enum TaskPriority {
  low,
  medium,
  high,
}

/// Extension pour afficher la priorité avec couleur et libellé
extension TaskPriorityExtension on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Basse';
      case TaskPriority.medium:
        return 'Moyenne';
      case TaskPriority.high:
        return 'Haute';
    }
  }

  int get colorValue {
    switch (this) {
      case TaskPriority.low:
        return 0xFF4CAF50;   // Vert
      case TaskPriority.medium:
        return 0xFFFFA726;   // Orange
      case TaskPriority.high:
        return 0xFFF44336;   // Rouge
    }
  }
}

/// Gestionnaire de stockage des tâches via SharedPreferences (registre Windows)
class TaskStorage {
  static const String _tasksKey = 'taskwin_tasks';

  /// Charge toutes les tâches depuis le stockage Windows
  static Future<List<Task>> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final String? tasksJson = prefs.getString(_tasksKey);

    if (tasksJson == null || tasksJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decoded = jsonDecode(tasksJson);
      return decoded.map((e) => Task.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  /// Sauvegarde toutes les tâches dans le stockage Windows
  static Future<void> saveTasks(List<Task> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final String tasksJson = jsonEncode(tasks.map((e) => e.toJson()).toList());
    await prefs.setString(_tasksKey, tasksJson);
  }

  /// Ajoute une nouvelle tâche
  static Future<void> addTask(Task task) async {
    final tasks = await loadTasks();
    tasks.add(task);
    await saveTasks(tasks);
  }

  /// Supprime une tâche par son ID
  static Future<void> deleteTask(String id) async {
    final tasks = await loadTasks();
    tasks.removeWhere((task) => task.id == id);
    await saveTasks(tasks);
  }

  /// Met à jour une tâche existante
  static Future<void> updateTask(Task updatedTask) async {
    final tasks = await loadTasks();
    final index = tasks.indexWhere((task) => task.id == updatedTask.id);
    if (index != -1) {
      tasks[index] = updatedTask;
      await saveTasks(tasks);
    }
  }

  /// Bascule le statut complété d'une tâche
  static Future<void> toggleTask(String id) async {
    final tasks = await loadTasks();
    final index = tasks.indexWhere((task) => task.id == id);
    if (index != -1) {
      tasks[index] = tasks[index].copyWith(
        isCompleted: !tasks[index].isCompleted,
      );
      await saveTasks(tasks);
    }
  }
}
