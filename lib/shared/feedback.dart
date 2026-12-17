import 'package:flutter/material.dart';

/// Exibe uma mensagem rápida no rodapé, substituindo qualquer mensagem anterior.
void showAppSnackBar(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
