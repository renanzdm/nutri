import 'package:flutter/material.dart';

import '../../shared/widgets/app_shell.dart';
import 'domain/machine_fingerprint.dart';

class OfflineLicensePage extends StatelessWidget {
  const OfflineLicensePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedIndex: 1,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Licenca offline',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Este computador gera uma identidade local. A licenca emitida para esse fingerprint nao valida em outra maquina.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fingerprint desta maquina',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  FutureBuilder<String>(
                    future: MachineFingerprint.current(),
                    builder: (context, snapshot) => SelectableText(
                      snapshot.data ?? 'Lendo identificador...',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Proxima etapa: instalar/importar arquivo de licenca assinado e liberar o modulo nutricional quando a validacao local passar.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
