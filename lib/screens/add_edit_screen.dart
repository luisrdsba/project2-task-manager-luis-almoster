import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../widgets/dialogs.dart';

/// ECRÃ 2 — Formulário para criar OU editar uma tarefa.
///
/// O mesmo ecrã serve para as duas coisas (formulário reutilizável):
/// - sem [task]  -> modo "criar";
/// - com [task]  -> modo "editar" (o formulário vem preenchido).
/// A tarefa é passada pelo construtor (Lab 2, Task 3) e, ao guardar,
/// o ecrã devolve uma mensagem com Navigator.pop(context, mensagem).
///
/// É um StatefulWidget porque os valores do formulário (texto escrito,
/// data, prioridade...) são estado LOCAL deste ecrã: usamos setState.
class AddEditScreen extends StatefulWidget {
  final Task? task;

  const AddEditScreen({super.key, this.task});

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  // Chave do formulário: permite validar todos os campos de uma vez.
  final _formKey = GlobalKey<FormState>();

  // Controllers guardam o texto dos campos. TÊM de ser libertados no dispose.
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _dateController;

  late DateTime _dueDate;
  late Priority _priority;
  String? _category;
  bool _isSaving = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;

    // Pré-preencher o formulário com os dados atuais (modo editar)
    // ou com valores por defeito (modo criar).
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController =
        TextEditingController(text: task?.description ?? '');
    _dueDate = task?.dueDate ?? dateOnly(DateTime.now());
    _dateController = TextEditingController(text: formatDate(_dueDate));
    _priority = task?.priority ?? Priority.medium;
    // Só aceitamos categorias da lista (senão o Dropdown dava erro).
    _category = kCategories.contains(task?.category) ? task!.category : null;
  }

  @override
  void dispose() {
    // Libertar recursos para evitar fugas de memória.
    _titleController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  /// Abre o calendário para escolher a data de prazo.
  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    // Ao editar uma tarefa antiga, deixamos manter a data que já tinha.
    final firstDate = _dueDate.isBefore(today) ? _dueDate : today;

    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: firstDate,
      lastDate: DateTime(today.year + 5),
      helpText: 'Data de prazo',
    );

    if (picked != null) {
      setState(() {
        _dueDate = picked;
        _dateController.text = formatDate(picked);
      });
    }
  }

  /// Valida o formulário e guarda no Firestore.
  Future<void> _save() async {
    // 1) Validação no cliente: se algum campo for inválido, pára aqui
    //    e os erros aparecem por baixo de cada campo.
    if (!_formKey.currentState!.validate()) return;

    // 2) Ao editar, pedir confirmação antes de guardar.
    if (_isEditing) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Guardar alterações?',
        message: 'A tarefa vai ser atualizada com os novos dados.',
        confirmText: 'Guardar',
      );
      if (!confirmed || !mounted) return;
    }

    // 3) Construir o objeto Task com os dados do formulário.
    final base = widget.task ??
        Task(
          title: '',
          description: '',
          dueDate: _dueDate,
          priority: _priority,
          category: _category!,
        );
    final task = base.copyWith(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dueDate: _dueDate,
      priority: _priority,
      category: _category,
    );

    // 4) Enviar para o Firestore (através do provider).
    setState(() => _isSaving = true);
    final provider = context.read<TaskProvider>();

    try {
      final synced = _isEditing
          ? await provider.updateTask(task)
          : await provider.addTask(task);

      if (!mounted) return;
      // Fechar o formulário e DEVOLVER uma mensagem ao ecrã que o abriu
      // (Lab 2, Task 3). Esse ecrã mostra-a numa SnackBar.
      Navigator.pop(
        context,
        !synced
            ? kOfflineSavedMessage
            : _isEditing
                ? 'Tarefa atualizada com sucesso.'
                : 'Tarefa criada com sucesso.',
      );
    } on TaskException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showErrorDialog(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar tarefa' : 'Nova tarefa'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // ---- Título ----
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Título *',
                      prefixIcon: Icon(Icons.title),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 60,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'O título é obrigatório';
                      if (text.length < 3) {
                        return 'O título deve ter pelo menos 3 caracteres';
                      }
                      return null; // null = válido
                    },
                  ),
                  const SizedBox(height: 8),

                  // ---- Descrição ----
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Descrição *',
                      prefixIcon: Icon(Icons.notes),
                      alignLabelWithHint: true,
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: 500,
                    validator: (value) {
                      if ((value?.trim() ?? '').isEmpty) {
                        return 'A descrição é obrigatória';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),

                  // ---- Data de prazo ----
                  TextFormField(
                    controller: _dateController,
                    readOnly: true, // só se altera pelo calendário
                    onTap: _pickDate,
                    decoration: const InputDecoration(
                      labelText: 'Data de prazo *',
                      prefixIcon: Icon(Icons.event),
                      suffixIcon: Icon(Icons.arrow_drop_down),
                    ),
                    validator: (_) {
                      // Uma tarefa NOVA não pode ter prazo no passado.
                      final today = dateOnly(DateTime.now());
                      if (!_isEditing && _dueDate.isBefore(today)) {
                        return 'A data não pode ser anterior a hoje';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // ---- Categoria ----
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Categoria *',
                      prefixIcon: Icon(Icons.label_outline),
                    ),
                    items: kCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) => setState(() => _category = value),
                    validator: (value) =>
                        value == null ? 'Escolhe uma categoria' : null,
                  ),
                  const SizedBox(height: 16),

                  // ---- Prioridade ----
                  Text('Prioridade',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  SegmentedButton<Priority>(
                    segments: Priority.values
                        .map(
                          (p) => ButtonSegment(
                            value: p,
                            label: Text(p.label),
                            icon: Icon(Icons.flag, color: p.color),
                          ),
                        )
                        .toList(),
                    selected: {_priority},
                    onSelectionChanged: (selection) =>
                        setState(() => _priority = selection.first),
                  ),
                  const SizedBox(height: 32),

                  // ---- Botões Cancelar / Guardar ----
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                              _isSaving ? null : () => Navigator.pop(context),
                          child: const Text('Cancelar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : _save,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.save),
                          label: Text(_isSaving ? 'A guardar...' : 'Guardar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
