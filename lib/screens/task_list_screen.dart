import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/settings_provider.dart';
import '../providers/task_provider.dart';
import '../utils/constants.dart';
import '../widgets/dialogs.dart';
import '../widgets/state_views.dart';
import '../widgets/task_card.dart';
import '../widgets/weather_card.dart';
import 'detail_screen.dart';

/// PAINEL "Tarefas" — lista de tarefas (mostrado dentro do HomeScreen).
///
/// Não tem Scaffold próprio: o Scaffold (AppBar, menu, tabs e botão "+")
/// é do HomeScreen. Aqui só está o conteúdo: meteorologia, filtros e a
/// lista de tarefas vinda do Firestore em tempo real (StreamBuilder).
class TaskListScreen extends StatelessWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Center + ConstrainedBox: em ecrãs largos (tablets) a lista não
    // estica até às bordas, fica com uma largura confortável.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              // Consumer (Lab 3): só o cartão da meteorologia é redesenhado
              // quando a cidade muda nas definições.
              child: Consumer<SettingsProvider>(
                builder: (context, settings, child) =>
                    WeatherCard(city: settings.city),
              ),
            ),
            const _FiltersBar(),
            const Expanded(child: _TaskList()),
          ],
        ),
      ),
    );
  }
}

/// Barra com os filtros de estado e de categoria.
class _FiltersBar extends StatelessWidget {
  const _FiltersBar();

  @override
  Widget build(BuildContext context) {
    // context.watch: redesenha a barra quando um filtro muda.
    final provider = context.watch<TaskProvider>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          // Filtro de estado: Todas / Pendentes / Concluídas.
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<StatusFilter>(
              segments: StatusFilter.values
                  .map((f) => ButtonSegment(value: f, label: Text(f.label)))
                  .toList(),
              selected: {provider.statusFilter},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  provider.setStatusFilter(selection.first),
            ),
          ),
          const SizedBox(height: 8),
          // Filtro de categoria: chips que se podem deslizar na horizontal.
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _categoryChip(provider, null, 'Todas'),
                for (final category in kCategories)
                  _categoryChip(provider, category, category),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryChip(TaskProvider provider, String? value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: provider.categoryFilter == value,
        onSelected: (_) => provider.setCategoryFilter(value),
      ),
    );
  }
}

/// Lista de tarefas em tempo real.
class _TaskList extends StatelessWidget {
  const _TaskList();

  /// Marca/desmarca uma tarefa como concluída diretamente na lista.
  Future<void> _toggleTask(BuildContext context, Task task) async {
    try {
      final synced = await context.read<TaskProvider>().toggleCompleted(task);
      if (!context.mounted) return;
      if (!synced) showSnackMessage(context, kOfflineSavedMessage);
    } on TaskException catch (e) {
      if (!context.mounted) return;
      showErrorDialog(context, e.message);
    }
  }

  /// Abre o detalhe da tarefa, passando o ID pelo construtor (Lab 2, Task 3).
  /// Se a tarefa for apagada lá, o detalhe devolve uma mensagem que
  /// mostramos aqui numa SnackBar.
  Future<void> _openDetail(BuildContext context, Task task) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => DetailScreen(taskId: task.id!)),
    );
    if (result != null && context.mounted) showSnackMessage(context, result);
  }

  @override
  Widget build(BuildContext context) {
    // Consumer (Lab 3): a lista é redesenhada quando o provider muda
    // (por exemplo, quando se escolhe outro filtro).
    return Consumer<TaskProvider>(
      builder: (context, provider, child) {
        // StreamBuilder: sempre que o Firestore envia dados novos, a lista
        // é redesenhada automaticamente (sincronização em tempo real).
        return StreamBuilder<List<Task>>(
          stream: provider.tasksStream,
          builder: (context, snapshot) {
            // 1) Erro (ex.: sem permissões no Firestore)
            if (snapshot.hasError) {
              return ErrorView(
                message: friendlyFirestoreMessage(snapshot.error!),
                // Recria a Stream para tentar ligar outra vez ao Firestore.
                onRetry: provider.refresh,
              );
            }

            // 2) A carregar (ainda não chegaram dados)
            if (!snapshot.hasData) {
              return const LoadingView();
            }

            final tasks = snapshot.data!;

            // 3) Lista vazia
            if (tasks.isEmpty) {
              final hasFilters = provider.statusFilter != StatusFilter.all ||
                  provider.categoryFilter != null;
              return EmptyView(
                icon: hasFilters ? Icons.filter_alt_off : Icons.task_alt,
                title: hasFilters ? 'Nada encontrado' : 'Ainda não tens tarefas',
                message: hasFilters
                    ? 'Nenhuma tarefa corresponde aos filtros escolhidos.'
                    : 'Toca em "Nova tarefa" para criares a primeira.',
              );
            }

            // 4) Mostrar as tarefas com ListView.builder
            return ListView.builder(
              // Espaço no fundo para o botão "+" não tapar o último cartão.
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
              itemCount: tasks.length,
              itemBuilder: (context, index) {
                final task = tasks[index];
                return TaskCard(
                  key: ValueKey(task.id),
                  task: task,
                  onToggleCompleted: () => _toggleTask(context, task),
                  onTap: () => _openDetail(context, task),
                );
              },
            );
          },
        );
      },
    );
  }
}
