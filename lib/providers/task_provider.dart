import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/task.dart';
import '../services/firestore_service.dart';

/// Filtro de estado mostrado na lista de tarefas.
enum StatusFilter {
  all('Todas'),
  pending('Pendentes'),
  completed('Concluídas');

  final String label;
  const StatusFilter(this.label);
}

/// Erro com uma mensagem já pronta para mostrar ao utilizador.
class TaskException implements Exception {
  final String message;
  const TaskException(this.message);

  @override
  String toString() => message;
}

/// Estado partilhado das tarefas (usado em vários ecrãs através do Provider).
///
/// Guarda:
/// - os filtros escolhidos (estado e categoria);
/// - a Stream de tarefas que a lista mostra;
/// - os métodos de criar/editar/apagar, com tratamento de erros.
///
/// Quando algo muda, chama notifyListeners() e os ecrãs que estão a
/// "ouvir" este provider redesenham-se automaticamente.
class TaskProvider extends ChangeNotifier {
  final FirestoreService _service;

  TaskProvider({FirestoreService? service})
      : _service = service ?? FirestoreService() {
    _rebuildStream();
  }

  StatusFilter _statusFilter = StatusFilter.all;
  String? _categoryFilter; // null = todas as categorias

  /// Guardamos a Stream numa variável para não criar uma nova a cada
  /// redesenho do ecrã (isso faria a lista "piscar" e repetir leituras).
  late Stream<List<Task>> _tasksStream;

  StatusFilter get statusFilter => _statusFilter;
  String? get categoryFilter => _categoryFilter;
  Stream<List<Task>> get tasksStream => _tasksStream;

  /// Todas as tarefas sem filtros (usado nas estatísticas).
  Stream<List<Task>> get allTasksStream => _service.streamTasks();

  /// Próximos prazos (usado no ecrã de estatísticas).
  Stream<List<Task>> upcomingTasksStream({int limit = 5}) =>
      _service.streamUpcomingTasks(limit: limit);

  /// Uma só tarefa em tempo real (ecrã de detalhe).
  Stream<Task?> taskStream(String id) => _service.streamTask(id);

  // ---------------------------------------------------------------------------
  // Filtros
  // ---------------------------------------------------------------------------

  void setStatusFilter(StatusFilter filter) {
    if (filter == _statusFilter) return;
    _statusFilter = filter;
    _rebuildStream();
    notifyListeners();
  }

  void setCategoryFilter(String? category) {
    if (category == _categoryFilter) return;
    _categoryFilter = category;
    _rebuildStream();
    notifyListeners();
  }

  /// Volta a criar a Stream (usado no botão "Tentar novamente").
  void refresh() {
    _rebuildStream();
    notifyListeners();
  }

  /// Cria a Stream de acordo com os filtros atuais.
  void _rebuildStream() {
    final bool? isCompleted = switch (_statusFilter) {
      StatusFilter.all => null,
      StatusFilter.pending => false,
      StatusFilter.completed => true,
    };

    _tasksStream = _service.streamTasks(
      isCompleted: isCompleted,
      category: _categoryFilter,
    );
  }

  // ---------------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------------
  // Cada método devolve:
  //   true  -> guardado e confirmado pelo servidor;
  //   false -> sem internet: ficou guardado no telemóvel e será
  //            sincronizado automaticamente quando houver ligação.
  // Em caso de erro real, lança TaskException com uma mensagem amigável.

  Future<bool> addTask(Task task) => _run(() => _service.addTask(task));

  Future<bool> updateTask(Task task) => _run(() => _service.updateTask(task));

  Future<bool> toggleCompleted(Task task) =>
      _run(() => _service.setCompleted(task.id!, !task.isCompleted));

  Future<bool> deleteTask(String id) => _run(() => _service.deleteTask(id));

  /// Executa uma operação do Firestore e converte os erros em mensagens
  /// fáceis de perceber. Assim não repetimos try/catch em todos os métodos.
  Future<bool> _run(Future<void> Function() operation) async {
    try {
      await operation();
      return true;
    } on TimeoutException {
      // O Firestore guarda a alteração localmente e envia-a mais tarde.
      return false;
    } on FirebaseException catch (e) {
      debugPrint('Erro Firestore: ${e.code} - ${e.message}');
      throw TaskException(friendlyFirestoreMessage(e));
    } catch (e) {
      debugPrint('Erro inesperado: $e');
      throw const TaskException('Ocorreu um erro inesperado. Tenta novamente.');
    }
  }
}

/// Traduz os códigos de erro do Firestore para mensagens em português.
/// É pública porque também é usada para erros das Streams (na lista).
String friendlyFirestoreMessage(Object error) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Sem permissão para aceder aos dados. Verifica as regras do Firestore.';
      case 'unavailable':
        return 'Servidor indisponível. Verifica a tua ligação à internet.';
      case 'not-found':
        return 'A tarefa já não existe.';
      case 'failed-precondition':
        return 'A consulta precisa de um índice no Firestore.';
      default:
        return 'Erro do Firestore: ${error.message ?? error.code}';
    }
  }
  return 'Ocorreu um erro inesperado.';
}
