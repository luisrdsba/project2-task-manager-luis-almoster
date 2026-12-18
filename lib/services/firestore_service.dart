import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/task.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

/// Toda a comunicação com o Firestore passa por aqui.
///
/// Os ecrãs nunca falam diretamente com o Firestore: falam com o
/// TaskProvider, que usa este serviço. Assim, se um dia mudarmos de base
/// de dados, só temos de alterar este ficheiro.
class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Atalho para a coleção 'tasks'.
  CollectionReference<Map<String, dynamic>> get _tasksCollection =>
      _firestore.collection(kTasksCollection);

  /// Converte o resultado de uma consulta (QuerySnapshot) numa lista de Task,
  /// tal como no Lab 5: doc.data() + doc.id -> Task.fromFirestore.
  List<Task> _toTaskList(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.docs
        .map((doc) => Task.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // READ (leitura em tempo real com .snapshots())
  // ---------------------------------------------------------------------------

  /// Stream com as tarefas, que se atualiza sozinha sempre que algo muda
  /// no Firestore (em qualquer dispositivo).
  ///
  /// - [isCompleted]: null = todas; true = só concluídas; false = só pendentes.
  /// - [category]: null = todas as categorias.
  Stream<List<Task>> streamTasks({bool? isCompleted, String? category}) {
    Query<Map<String, dynamic>> query = _tasksCollection;

    final hasFilters = isCompleted != null || category != null;

    if (hasFilters) {
      // Filtros 'where' de igualdade.
      if (isCompleted != null) {
        query = query.where('isCompleted', isEqualTo: isCompleted);
      }
      if (category != null) {
        query = query.where('category', isEqualTo: category);
      }
      // Nota: juntar 'where' com 'orderBy' noutro campo obrigaria a criar um
      // índice composto no Firestore. Para evitar isso, quando há filtros
      // ordenamos a lista aqui na app (ver _sortByDueDate).
    } else {
      // Sem filtros, o próprio Firestore ordena por data de prazo.
      query = query.orderBy('dueDate');
    }

    return query.snapshots().map(
          (snapshot) => _sortByDueDate(_toTaskList(snapshot)),
        );
  }

  /// Stream de uma única tarefa (usada no ecrã de detalhe para mostrar
  /// sempre os dados mais recentes). Emite null se a tarefa for apagada.
  Stream<Task?> streamTask(String id) {
    return _tasksCollection.doc(id).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return Task.fromFirestore(data, doc.id);
    });
  }

  /// Próximos prazos: tarefas com prazo a partir de hoje, ordenadas pela
  /// data, limitadas a [limit] resultados. Demonstra where + orderBy + limit
  /// no mesmo campo (não precisa de índice composto).
  Stream<List<Task>> streamUpcomingTasks({int limit = 5}) {
    final startOfToday = dateOnly(DateTime.now());

    return _tasksCollection
        .where(
          'dueDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday),
        )
        .orderBy('dueDate')
        .limit(limit)
        .snapshots()
        .map(_toTaskList);
  }

  // ---------------------------------------------------------------------------
  // CREATE / UPDATE / DELETE
  // ---------------------------------------------------------------------------
  // Estes métodos podem lançar FirebaseException (ex.: sem permissão) ou
  // TimeoutException (sem internet). Quem os chama (o TaskProvider) trata
  // desses erros.

  /// Cria uma nova tarefa com .add() (o Firestore gera o ID automaticamente).
  Future<void> addTask(Task task) async {
    await _tasksCollection.add({
      ...task.toFirestore(),
      // serverTimestamp = a data é preenchida pelo servidor, não pelo telemóvel.
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }).timeout(kFirestoreTimeout);
  }

  /// Atualiza todos os campos editáveis de uma tarefa existente.
  Future<void> updateTask(Task task) async {
    if (task.id == null) {
      throw ArgumentError('Não é possível atualizar uma tarefa sem ID');
    }

    await _tasksCollection.doc(task.id).update({
      ...task.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    }).timeout(kFirestoreTimeout);
  }

  /// Marca uma tarefa como concluída ou pendente (atualiza só esse campo).
  Future<void> setCompleted(String id, bool isCompleted) async {
    await _tasksCollection.doc(id).update({
      'isCompleted': isCompleted,
      'updatedAt': FieldValue.serverTimestamp(),
    }).timeout(kFirestoreTimeout);
  }

  /// Apaga uma tarefa.
  Future<void> deleteTask(String id) async {
    await _tasksCollection.doc(id).delete().timeout(kFirestoreTimeout);
  }

  // ---------------------------------------------------------------------------
  // Auxiliares
  // ---------------------------------------------------------------------------

  /// Ordena as tarefas pela data de prazo (mais próxima primeiro).
  List<Task> _sortByDueDate(List<Task> tasks) {
    tasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return tasks;
  }
}
