import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';
import '../utils/formatters.dart';
import '../widgets/dialogs.dart';
import '../widgets/state_views.dart';
import '../widgets/task_card.dart';
import 'add_edit_screen.dart';

/// ECRÃ 3 — Detalhe de uma tarefa.
///
/// Mostra toda a informação da tarefa e permite editar, apagar e
/// marcar como concluída. Os dados chegam em tempo real: se a tarefa
/// for alterada noutro dispositivo, este ecrã atualiza-se sozinho.
class DetailScreen extends StatefulWidget {
  final String taskId;

  const DetailScreen({super.key, required this.taskId});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final Stream<Task?> _taskStream;
  bool _isBusy = false; // true enquanto apaga/atualiza

  @override
  void initState() {
    super.initState();
    // Criamos a Stream uma só vez (e não em cada build).
    _taskStream = context.read<TaskProvider>().taskStream(widget.taskId);
  }

  Future<void> _toggleCompleted(Task task) async {
    setState(() => _isBusy = true);
    try {
      final synced = await context.read<TaskProvider>().toggleCompleted(task);
      if (!mounted) return;
      showSnackMessage(
        context,
        !synced
            ? kOfflineSavedMessage
            : task.isCompleted
                ? 'Tarefa marcada como pendente.'
                : 'Tarefa concluída. Bom trabalho!',
      );
    } on TaskException catch (e) {
      if (!mounted) return;
      showErrorDialog(context, e.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _delete(Task task) async {
    // Pedir confirmação antes de apagar (ação irreversível).
    final confirmed = await showConfirmDialog(
      context,
      title: 'Apagar tarefa?',
      message: 'A tarefa "${task.title}" vai ser apagada permanentemente.',
      confirmText: 'Apagar',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final synced = await context.read<TaskProvider>().deleteTask(task.id!);
      if (!mounted) return;
      // Voltar à lista e devolver a mensagem (Lab 2, Task 3);
      // a lista mostra-a numa SnackBar.
      Navigator.pop(context, synced ? 'Tarefa apagada.' : kOfflineSavedMessage);
    } on TaskException catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showErrorDialog(context, e.message);
    }
  }

  /// Abre o formulário em modo "editar", passando a tarefa pelo construtor,
  /// e mostra a mensagem que o formulário devolver.
  Future<void> _edit(Task task) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => AddEditScreen(task: task)),
    );
    if (result != null && mounted) showSnackMessage(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Task?>(
      stream: _taskStream,
      builder: (context, snapshot) {
        final task = snapshot.data;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalhe da tarefa'),
            // Só mostramos os botões quando a tarefa já carregou.
            actions: task == null
                ? null
                : [
                    IconButton(
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit),
                      onPressed: _isBusy ? null : () => _edit(task),
                    ),
                    IconButton(
                      tooltip: 'Apagar',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: _isBusy ? null : () => _delete(task),
                    ),
                  ],
          ),
          body: _buildBody(context, snapshot),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, AsyncSnapshot<Task?> snapshot) {
    if (snapshot.hasError) {
      return ErrorView(message: friendlyFirestoreMessage(snapshot.error!));
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const LoadingView();
    }

    final task = snapshot.data;
    if (task == null) {
      // O documento deixou de existir (foi apagado, talvez noutro dispositivo).
      return const EmptyView(
        icon: Icons.delete_sweep,
        title: 'Tarefa não encontrada',
        message: 'Esta tarefa foi apagada.',
      );
    }

    final theme = Theme.of(context);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Título
              Text(
                task.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  decoration:
                      task.isCompleted ? TextDecoration.lineThrough : null,
                ),
              ),
              const SizedBox(height: 12),

              // Prioridade + estado
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PriorityBadge(priority: task.priority),
                  Chip(
                    avatar: Icon(
                      task.isCompleted
                          ? Icons.check_circle
                          : task.isOverdue
                              ? Icons.warning_amber
                              : Icons.schedule,
                      size: 18,
                    ),
                    label: Text(
                      task.isCompleted
                          ? 'Concluída'
                          : task.isOverdue
                              ? 'Atrasada'
                              : 'Pendente',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Informações
              Card(
                child: Column(
                  children: [
                    _InfoTile(
                      icon: Icons.event,
                      label: 'Prazo',
                      value: '${formatDate(task.dueDate)} '
                          '(${relativeDueText(task.dueDate)})',
                    ),
                    _InfoTile(
                      icon: Icons.label_outline,
                      label: 'Categoria',
                      value: task.category,
                    ),
                    if (task.createdAt != null)
                      _InfoTile(
                        icon: Icons.add_circle_outline,
                        label: 'Criada em',
                        value: formatDateTime(task.createdAt!),
                      ),
                    if (task.updatedAt != null)
                      _InfoTile(
                        icon: Icons.update,
                        label: 'Última alteração',
                        value: formatDateTime(task.updatedAt!),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Descrição
              Text('Descrição', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(task.description,
                      style: theme.textTheme.bodyLarge),
                ),
              ),
              const SizedBox(height: 24),

              // Botão concluir / reabrir
              FilledButton.icon(
                onPressed: _isBusy ? null : () => _toggleCompleted(task),
                icon: Icon(task.isCompleted ? Icons.undo : Icons.check),
                label: Text(
                  task.isCompleted
                      ? 'Marcar como pendente'
                      : 'Marcar como concluída',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Linha de informação: ícone, etiqueta e valor.
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
      dense: true,
    );
  }
}
