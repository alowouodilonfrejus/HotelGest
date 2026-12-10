import 'package:flutter/material.dart';
import 'package:flutter_windows_app/models/task_model.dart';
import 'package:flutter_windows_app/screens/home_screen.dart';

/// Affiche une tâche individuelle avec case à cocher, titre, priorité et bouton supprimer
class TaskItem extends StatefulWidget {
  final Task task;
  final VoidCallback onTaskChanged;
  final VoidCallback onTaskDeleted;

  const TaskItem({
    super.key,
    required this.task,
    required this.onTaskChanged,
    required this.onTaskDeleted,
  });

  @override
  State<TaskItem> createState() => _TaskItemState();
}

class _TaskItemState extends State<TaskItem> {
  @override
  Widget build(BuildContext context) {
    final Color priorityColor = Color(widget.task.priority.colorValue);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Checkbox(
          value: widget.task.isCompleted,
          onChanged: (_) {
            widget.onTaskChanged();
          },
          activeColor: priorityColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        title: Text(
          widget.task.title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: widget.task.isCompleted ? Colors.grey : Colors.black87,
            decoration: widget.task.isCompleted
                ? TextDecoration.lineThrough
                : TextDecoration.none,
          ),
        ),
        subtitle: widget.task.description.isNotEmpty
            ? Text(
                widget.task.description,
                style: TextStyle(
                  fontSize: 14,
                  color: widget.task.isCompleted ? Colors.grey : Colors.grey600,
                  decoration: widget.task.isCompleted
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: priorityColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: priorityColor.withOpacity(0.5)),
              ),
              child: Text(
                widget.task.priority.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: priorityColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            IconButton(
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.red,
                size: 20,
              ),
              onPressed: widget.onTaskDeleted,
              tooltip: 'Supprimer la tâche',
            ),
          ],
        ),
        onTap: widget.onTaskChanged,
      ),
    );
  }
}
