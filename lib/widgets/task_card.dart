import 'package:flutter/material.dart';

import '../models/task.dart';
import '../utils/formatters.dart';

/// Cartão que mostra uma tarefa na lista do ecrã principal.
///
/// É um StatelessWidget: não guarda estado próprio. Recebe a tarefa e
/// funções (callbacks) para quando o utilizador toca no cartão ou na checkbox.
class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;
  final VoidCallback onToggleCompleted;

  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onToggleCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Cor do texto do prazo: vermelho se atrasada.
    final dueColor =
        task.isOverdue ? colorScheme.error : colorScheme.onSurfaceVariant;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Barra colorida à esquerda = indicador visual da prioridade.
              Container(width: 6, color: task.priority.color),
              Checkbox(
                value: task.isCompleted,
                onChanged: (_) => onToggleCompleted(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          // Tarefas concluídas aparecem riscadas.
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.isCompleted
                              ? colorScheme.onSurfaceVariant
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _InfoChip(
                            icon: Icons.event,
                            text: task.isCompleted
                                ? formatDate(task.dueDate)
                                : '${formatDate(task.dueDate)} · '
                                    '${relativeDueText(task.dueDate)}',
                            color: dueColor,
                          ),
                          _InfoChip(
                            icon: Icons.label_outline,
                            text: task.category,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ícone pequeno + texto (usado para data e categoria).
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _InfoChip({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: color);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(text, style: style),
      ],
    );
  }
}

/// Etiqueta colorida com a prioridade (usada no ecrã de detalhe).
class PriorityBadge extends StatelessWidget {
  final Priority priority;

  const PriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: priority.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: priority.color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag, size: 16, color: priority.color),
          const SizedBox(width: 4),
          Text(
            'Prioridade ${priority.label}',
            style: TextStyle(color: priority.color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
