import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../shared/widgets/app_shell.dart';

class MigrationOverviewPage extends StatelessWidget {
  const MigrationOverviewPage({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedIndex: 0,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Nutribovinos Desktop',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Fundacao Flutter criada para operar offline, com licenca por maquina.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _StatusCard(
                label: 'Ambiente',
                value: config.environmentName,
                icon: Icons.tune,
              ),
              const _StatusCard(
                label: 'Plataforma inicial',
                value: 'Windows',
                icon: Icons.desktop_windows_outlined,
              ),
              const _StatusCard(
                label: 'Modo',
                value: 'Offline',
                icon: Icons.cloud_off_outlined,
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _SectionTitle('Fases em execucao'),
          const SizedBox(height: 12),
          const _MigrationPhase(
            title: 'Fase 0 - Escopo offline',
            description:
                'API, login e cadastro foram removidos do alvo desktop.',
            done: true,
          ),
          const _MigrationPhase(
            title: 'Fase 1 - Fundacao Flutter Desktop',
            description:
                'App shell, tema, configuracao local e formatadores estao preparados.',
            done: true,
          ),
          const _MigrationPhase(
            title: 'Fase 2 - Licenciamento offline',
            description:
                'Licenca assinada e vinculada ao fingerprint da maquina.',
            done: true,
          ),
          const _MigrationPhase(
            title: 'Fase 3 - Motor nutricional local',
            description:
                'Proxima etapa: portar calculos e telas para execucao 100% local.',
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.titleLarge);
  }
}

class _MigrationPhase extends StatelessWidget {
  const _MigrationPhase({
    required this.title,
    required this.description,
    this.done = false,
  });

  final String title;
  final String description;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          done ? Icons.check_circle_outline : Icons.radio_button_unchecked,
          color: done ? Theme.of(context).colorScheme.primary : null,
        ),
        title: Text(title),
        subtitle: Text(description),
      ),
    );
  }
}
