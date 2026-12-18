// Testes simples às partes da app que não precisam do Firebase.

import 'package:flutter_test/flutter_test.dart';
import 'package:task_manager/models/task.dart';
import 'package:task_manager/models/weather.dart';
import 'package:task_manager/utils/formatters.dart';

void main() {
  test('formatDate formata como dd/mm/aaaa', () {
    expect(formatDate(DateTime(2026, 3, 5)), '05/03/2026');
  });

  test('Priority.fromName devolve medium para valores desconhecidos', () {
    expect(Priority.fromName('high'), Priority.high);
    expect(Priority.fromName('???'), Priority.medium);
    expect(Priority.fromName(null), Priority.medium);
  });

  test('Tarefa pendente com prazo no passado está atrasada', () {
    final task = Task(
      title: 'Teste',
      description: 'Descrição',
      dueDate: DateTime.now().subtract(const Duration(days: 2)),
      priority: Priority.low,
      category: 'Escola',
    );
    expect(task.isOverdue, isTrue);
    expect(task.copyWith(isCompleted: true).isOverdue, isFalse);
  });

  test('Weather.fromJson lê a resposta da Open-Meteo', () {
    final weather = Weather.fromJson({
      'current_weather': {'temperature': 18.4, 'windspeed': 12, 'weathercode': 0},
    });
    expect(weather.temperature, 18.4);
    expect(weather.description, 'Céu limpo');
    expect(weather.isGoodForOutdoorTasks, isTrue);
  });
}
