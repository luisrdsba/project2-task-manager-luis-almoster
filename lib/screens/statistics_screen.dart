import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';
import '../utils/formatters.dart';
import '../widgets/state_views.dart';
import 'detail_screen.dart';

/// PAINEL "Estatísticas" (mostrado dentro do HomeScreen).
///
/// - Resumo calculado a partir de todas as tarefas do Firestore.
/// - Próximos prazos (consulta com where + orderBy + limit).
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  // As Streams são criadas uma só vez, no initState (e não em cada build).
  late final Stream<List<Task>> _allTasksStream;
  late final Stream<List<Task>> _upcomingStream;

  @override
  void initState() {
    super.initState();
    final provider = context.read<TaskProvider>();
    _allTasksStream = provider.allTasksStream;
    _upcomingStream = provider.upcomingTasksStream(limit: 5);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ---------------- Resumo ----------------
            Text('Resumo', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            StreamBuilder<List<Task>>(
              stream: _allTasksStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(friendlyFirestoreMessage(snapshot.error!));
                }
                if (!snapshot.hasData) {
                  return const SizedBox(height: 100, child: LoadingView());
                }
                return _StatsGrid(tasks: snapshot.data!);
              },
            ),
            const SizedBox(height: 24),

            // ---------------- Próximos prazos ----------------
            Text('Próximos prazos', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: StreamBuilder<List<Task>>(
                stream: _upcomingStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return ListTile(
                      title: Text(friendlyFirestoreMessage(snapshot.error!)),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const SizedBox(height: 80, child: LoadingView());
                  }
                  final tasks = snapshot.data!;
                  if (tasks.isEmpty) {
                    return const ListTile(
                      leading: Icon(Icons.event_available),
                      title: Text('Sem prazos a partir de hoje.'),
                    );
                  }
                  return Column(
                    children: tasks
                        .map(
                          (task) => ListTile(
                            leading: Icon(
                              task.isCompleted
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: task.priority.color,
                            ),
                            title: Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${formatDate(task.dueDate)} · '
                              '${relativeDueText(task.dueDate)}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    DetailScreen(taskId: task.id!),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grelha com os números das estatísticas.
class _StatsGrid extends StatelessWidget {
  final List<Task> tasks;

  const _StatsGrid({required this.tasks});

  @override
  Widget build(BuildContext context) {
    final total = tasks.length;
    final completed = tasks.where((t) => t.isCompleted).length;
    final pending = total - completed;
    final overdue = tasks.where((t) => t.isOverdue).length;
    // Evitar divisão por zero quando ainda não há tarefas.
    final progress = total == 0 ? 0.0 : completed / total;

    return Column(
      children: [
        Row(
          children: [
            _StatTile(label: 'Total', value: total, icon: Icons.list_alt),
            _StatTile(label: 'Pendentes', value: pending, icon: Icons.schedule),
          ],
        ),
        Row(
          children: [
            _StatTile(
                label: 'Concluídas', value: completed, icon: Icons.task_alt),
            _StatTile(
              label: 'Atrasadas',
              value: overdue,
              icon: Icons.warning_amber,
              highlight: overdue > 0,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'Progresso: ${(progress * 100).toStringAsFixed(0)}% concluído'),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Um quadrado com um número e uma etiqueta.
class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final bool highlight;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = highlight ? colorScheme.error : colorScheme.primary;

    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(color: color, fontWeight: FontWeight.bold),
                  ),
                  Text(label),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
