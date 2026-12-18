import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Níveis de prioridade de uma tarefa.
/// No Firestore guardamos o nome do enum como texto ('low', 'medium', 'high').
enum Priority {
  low('Baixa', Colors.green),
  medium('Média', Colors.orange),
  high('Alta', Colors.red);

  final String label;
  final Color color;

  const Priority(this.label, this.color);

  /// Converte o texto vindo do Firestore de volta para o enum.
  /// Se o valor for desconhecido, usa 'medium' em vez de dar erro.
  static Priority fromName(String? name) {
    return Priority.values.firstWhere(
      (p) => p.name == name,
      orElse: () => Priority.medium,
    );
  }
}

/// Modelo de dados de uma tarefa.
///
/// Esta classe representa um documento da coleção 'tasks' no Firestore.
/// - [fromFirestore] converte um documento do Firestore num objeto Task.
/// - [toFirestore] converte um objeto Task num Map para guardar no Firestore.
class Task {
  /// ID do documento no Firestore (null quando a tarefa ainda não foi criada).
  final String? id;
  final String title;
  final String description;
  final DateTime dueDate;
  final Priority priority;
  final String category;
  final bool isCompleted;

  /// Datas preenchidas pelo servidor. Podem ser null logo após criar a
  /// tarefa, enquanto o servidor ainda não respondeu.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Task({
    this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.priority,
    required this.category,
    this.isCompleted = false,
    this.createdAt,
    this.updatedAt,
  });

  /// Uma tarefa está atrasada se não está concluída e o prazo já passou
  /// (comparamos só o dia, sem as horas).
  bool get isOverdue =>
      !isCompleted && dateOnly(dueDate).isBefore(dateOnly(DateTime.now()));

  /// Cria um Task a partir dos dados de um documento do Firestore
  /// (mesmo formato do Note.fromFirestore do Lab 5).
  /// - [data]: os campos do documento;
  /// - [documentId]: o ID do documento, que guardamos em [id].
  factory Task.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Task(
      id: documentId,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      // O Firestore guarda datas como Timestamp; .toDate() converte para DateTime.
      dueDate: (data['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      priority: Priority.fromName(data['priority'] as String?),
      category: data['category'] ?? 'Outros',
      isCompleted: data['isCompleted'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Converte a tarefa num Map para enviar ao Firestore.
  /// Não incluímos o 'id' porque ele é o nome do documento, não um campo.
  /// As datas createdAt/updatedAt são tratadas no FirestoreService.
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'dueDate': Timestamp.fromDate(dueDate),
      'priority': priority.name,
      'category': category,
      'isCompleted': isCompleted,
    };
  }

  /// Cria uma cópia da tarefa alterando só alguns campos.
  /// Útil para editar sem modificar o objeto original (objetos imutáveis).
  Task copyWith({
    String? title,
    String? description,
    DateTime? dueDate,
    Priority? priority,
    String? category,
    bool? isCompleted,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
