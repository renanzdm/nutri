import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

class WindowCloseGuard extends StatefulWidget {
  const WindowCloseGuard({required this.child, super.key});

  final Widget child;

  @override
  State<WindowCloseGuard> createState() => _WindowCloseGuardState();
}

class _WindowCloseGuardState extends State<WindowCloseGuard>
    with WindowListener {
  bool _dialogOpen = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows || Platform.isLinux) {
      windowManager.addListener(this);
      _enableCloseGuard();
    }
  }

  Future<void> _enableCloseGuard() async {
    await windowManager.setPreventClose(true);
  }

  @override
  void dispose() {
    if (Platform.isWindows || Platform.isLinux) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  void onWindowClose() {
    if (!mounted || _dialogOpen || _closing) return;
    _dialogOpen = true;
    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Fechar aplicativo?'),
        content: const Text(
          'Tem certeza de que deseja fechar o Boi 888?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Fechar aplicativo'),
          ),
        ],
      ),
    ).then((confirmed) async {
      _dialogOpen = false;
      if (confirmed == true) {
        _closing = true;
        await windowManager.setPreventClose(false);
        await windowManager.destroy();
        // Em algumas combinações de GTK/window_manager o callback retorna
        // sem destruir a janela. O encerramento explícito evita que o botão
        // de fechar fique sem efeito.
        exit(0);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
