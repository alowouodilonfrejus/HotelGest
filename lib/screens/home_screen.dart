import 'package:flutter/material.dart';
import 'package:flutter_windows_app/models/task_model.dart';
import 'package:flutter_windows_app/widgets/add_task_dialog.dart';
import 'package:flutter_windows_app/widgets/task_item.dart';

/// Écran principal de l'application TaskWin
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Task> _tasks = [];
  bool _isLoading = true;
  String _filter = 'all'; // all, active, completed

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  /// Charge les tâches depuis le stockage Windows
  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
    });
    final tasks = await TaskStorage.loadTasks();
    setState(() {
      _tasks = tasks;
      _isLoading = false;
    });
  }

  /// Ajoute une nouvelle tâche
  Future<void> _addTask() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const AddTaskDialog(),
    );

    if (result != null && result['title'] != null && result['title'].isNotEmpty) {
      final newTask = Task(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: result['title'],
        description: result['description'] ?? '',
        priority: result['priority'] ?? TaskPriority.medium,
        createdAt: DateTime.now(),
      );
      await TaskStorage.addTask(newTask);
      _loadTasks();
    }
  }

  /// Supprime une tâche
  Future<void> _deleteTask(String id) async {
    await TaskStorage.deleteTask(id);
    _loadTasks();
  }

  /// Bascule le statut d'une tâche
  Future<void> _toggleTask(String id) async {
    await TaskStorage.toggleTask(id);
    _loadTasks();
  }

  /// Filtre les tâches selon le critère sélectionné
  List<Task> get _filteredTasks {
    switch (_filter) {
      case 'active':
        return _tasks.where((t) => !t.isCompleted).toList();
      case 'completed':
        return _tasks.where((t) => t.isCompleted).toList();
      default:
        return _tasks;
    }
  }

  /// Nombre de tâches actives
  int get _activeCount => _tasks.where((t) => !t.isCompleted).length;

  /// Nombre de tâches complétées
  int get _completedCount => _tasks.where((t) => t.isCompleted).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text('TaskWin', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: const Color(0xFF0078D7),
        foregroundColor: Colors.white,
        elevation: 4,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filtrer les tâches',
            onSelected: (value) {
              setState(() {
                _filter = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'all',
                child: Row(
                  children: [
                    Icon(Icons.list, size: 18),
                    SizedBox(width: 8),
                    Text('Toutes les tâches'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'active',
                child: Row(
                  children: [
                    Icon(Icons.radio_button_unchecked, size: 18),
                    SizedBox(width: 8),
                    Text('Actives'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'completed',
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 18),
                    SizedBox(width: 8),
                    Text('Terminées'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredTasks.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: [
                    _buildStatsBar(),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredTasks.length,
                        itemBuilder: (context, index) {
                          final task = _filteredTasks[index];
                          return TaskItem(
                            task: task,
                            onTaskChanged: () => _toggleTask(task.id),
                            onTaskDeleted: () => _deleteTask(task.id),
                          );
                        },
                      ),
                    ),
                  ],
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTask,
        backgroundColor: const Color(0xFF0078D7),
        child: const Icon(Icons.add, color: Colors.white),
        tooltip: 'Ajouter une tâche',
      ),
    );
  }

  /// Affiche l'état vide quand aucune tâche
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _filter == 'completed'
                ? Icons.check_circle_outline
                : (_filter == 'active' ? Icons.radio_button_unchecked : Icons.inbox),
            size: 80,
            color: Colors.grey400,
          ),
          const SizedBox(height: 24),
          Text(
            _filter == 'completed'
                ? 'Aucune tâche terminée'
                : (_filter == 'active' ? 'Aucune tâche active' : 'Aucune tâche'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey600,
                ),
          ),
          const SizedBox(height: 8),
          if (_filter == 'all')
            Text(
              'Cliquez sur + pour ajouter votre première tâche',
              style: TextStyle(color: Colors.grey500),
            ),
          const SizedBox(height: 24),
          if (_filter != 'all')
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _filter = 'all';
                });
              },
              icon: const Icon(Icons.list),
              label: const Text('Voir toutes les tâches'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0078D7),
                foregroundColor: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  /// Barre de statistiques en haut de la liste
  Widget _buildStatsBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey100,
        border: Border(
          bottom: BorderSide(color: Colors.grey300),
        ),
      ),
      child: Row(
        children: [
          _buildStatItem(
            icon: Icons.circle,
            label: '${_activeCount} active${_activeCount > 1 ? 'es' : ''}',
            color: Colors.blue,
          ),
          const SizedBox(width: 24),
          _buildStatItem(
            icon: Icons.check_circle,
            label: '${_completedCount} terminée${_completedCount > 1 ? 'es' : ''}',
            color: Colors.green,
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () async {
              await TaskStorage.saveTasks(
                _tasks.where((t) => t.isCompleted).toList(),
              );
              _loadTasks();
            },
            icon: const Icon(Icons.delete_sweep, size: 18),
            label: const Text('Vider les terminées'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey700,
          ),
        ),
      ],
    );
  }
}
