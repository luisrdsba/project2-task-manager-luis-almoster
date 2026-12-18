// Funções pequenas de formatação reutilizadas em vários ecrãs (princípio DRY).

/// Formata uma data como dd/mm/aaaa (ex.: 05/11/2026).
String formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

/// Formata data e hora como dd/mm/aaaa hh:mm.
String formatDateTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${formatDate(date)} $hour:$minute';
}

/// Devolve a data sem horas (meia-noite), útil para comparar só dias.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// Texto relativo ao prazo: "Hoje", "Amanhã", "Atrasada 3 dias", "Daqui a 5 dias".
String relativeDueText(DateTime dueDate) {
  final today = dateOnly(DateTime.now());
  final difference = dateOnly(dueDate).difference(today).inDays;

  if (difference == 0) return 'Hoje';
  if (difference == 1) return 'Amanhã';
  if (difference == -1) return 'Atrasada 1 dia';
  if (difference < 0) return 'Atrasada ${-difference} dias';
  return 'Daqui a $difference dias';
}
