import 'package:flutter/material.dart';

// Diálogos e mensagens reutilizados em vários ecrãs (princípio DRY).

/// Mostra um diálogo de confirmação e devolve true se o utilizador aceitar.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Confirmar',
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          // Botões de ações perigosas (apagar) ficam a vermelho.
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                  foregroundColor: Theme.of(dialogContext).colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  // Se o utilizador fechar o diálogo tocando fora, result é null -> false.
  return result ?? false;
}

/// Mostra um diálogo de erro com uma mensagem amigável.
Future<void> showErrorDialog(BuildContext context, String message) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(
        Icons.error_outline,
        color: Theme.of(dialogContext).colorScheme.error,
      ),
      title: const Text('Ocorreu um erro'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Mostra uma mensagem curta no fundo do ecrã (SnackBar).
void showSnackMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Mensagem usada quando uma operação ficou guardada só localmente.
const String kOfflineSavedMessage =
    'Sem ligação: a alteração ficou guardada no telemóvel e será '
    'sincronizada quando voltares a estar online.';
