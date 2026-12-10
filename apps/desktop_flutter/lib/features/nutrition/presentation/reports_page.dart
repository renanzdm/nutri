import 'dart:io';

import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../data/generated_report_store.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, this.store});

  final GeneratedReportStore? store;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late final GeneratedReportStore _store;
  List<GeneratedReport> _reports = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? GeneratedReportStore.defaultStore();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() => _loading = true);
    final reports = await _store.list();
    if (!mounted) return;
    setState(() {
      _reports = reports;
      _loading = false;
    });
  }

  Future<void> _openReport(GeneratedReport report) async {
    if (!File(report.path).existsSync()) {
      _showMessage('O arquivo deste relatório não foi encontrado.');
      return;
    }

    try {
      final command = switch (Platform.operatingSystem) {
        'windows' => 'explorer.exe',
        'macos' => 'open',
        'linux' => 'xdg-open',
        _ => null,
      };

      if (command == null) {
        _showMessage('Não foi possível abrir o relatório neste sistema.');
        return;
      }

      final result = await Process.run(command, [report.path]);
      if (result.exitCode != 0) {
        final details = result.stderr.toString().trim();
        _showMessage(
          details.isEmpty
              ? 'Não foi possível abrir o relatório.'
              : 'Não foi possível abrir o relatório: $details',
        );
      }
    } on Object catch (error) {
      _showMessage('Não foi possível abrir o relatório: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _removeReport(GeneratedReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remover relatório da lista?'),
        content: Text(
          'O PDF "${report.fileName}" será removido apenas desta lista. '
          'O arquivo salvo no computador continuará disponível.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _store.remove(report.id);
      if (!mounted) return;
      setState(() {
        _reports = _reports
            .where((current) => current.id != report.id)
            .toList(growable: false);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório removido da lista.')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível remover o relatório: $error')),
      );
    }
  }

  Future<void> _renameReport(GeneratedReport report) async {
    final controller = TextEditingController(text: report.fileName);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String? error;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Renomear relatório'),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Nome do arquivo',
                hintText: 'Ex.: relatorio_novembro.pdf',
                errorText: error,
              ),
              onSubmitted: (_) {
                final value = controller.text.trim();
                if (value.isEmpty) {
                  setDialogState(() => error = 'Informe um nome.');
                } else {
                  Navigator.of(dialogContext).pop(value);
                }
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  final value = controller.text.trim();
                  if (value.isEmpty) {
                    setDialogState(() => error = 'Informe um nome.');
                  } else {
                    Navigator.of(dialogContext).pop(value);
                  }
                },
                child: const Text('Renomear'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (newName == null || !mounted) return;

    final normalizedName =
        newName.toLowerCase().endsWith('.pdf') ? newName : '$newName.pdf';
    try {
      await _store.rename(report.id, normalizedName);
      if (!mounted) return;
      setState(() {
        _reports = _reports
            .map((current) => current.id == report.id
                ? GeneratedReport(
                    id: current.id,
                    fileName: normalizedName,
                    path:
                        '${File(current.path).parent.path}${Platform.pathSeparator}$normalizedName',
                    generatedAt: current.generatedAt,
                  )
                : current)
            .toList(growable: false);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório renomeado com sucesso.')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Não foi possível renomear o relatório: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(34, 28, 34, 26),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Relatórios',
                      style:
                          TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                  SizedBox(height: 6),
                  Text('Consulte os relatórios PDF gerados nesta estação.'),
                ])),
            IconButton(
                tooltip: 'Atualizar lista',
                onPressed: _loadReports,
                icon: const Icon(Icons.refresh)),
          ]),
          const SizedBox(height: 26),
          Expanded(child: _content()),
        ]),
      );

  Widget _content() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_reports.isEmpty)
      return const Center(
          child: Card(
              child: Padding(
        padding: EdgeInsets.all(34),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.description_outlined, size: 54, color: AppTheme.muted),
          SizedBox(height: 14),
          Text('Nenhum relatório gerado ainda',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text(
              'Gere um PDF na aba Rentabilidade para ele aparecer aqui.'),
        ]),
      )));

    return ListView.separated(
      itemCount: _reports.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final report = _reports[index];
        return Card(
            child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          leading: const CircleAvatar(
              backgroundColor: AppTheme.goldSoft,
              child: Icon(Icons.picture_as_pdf_outlined, color: AppTheme.gold)),
          title: Text(report.fileName,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${_formatDate(report.generatedAt)}\n${report.path}'),
          isThreeLine: true,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => _renameReport(report),
                tooltip: 'Renomear relatório',
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                onPressed: () => _removeReport(report),
                tooltip: 'Remover da lista',
                icon: const Icon(Icons.delete_outline),
              ),
              FilledButton.icon(
                onPressed: () => _openReport(report),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('Abrir'),
              ),
            ],
          ),
        ));
      },
    );
  }

  String _formatDate(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Gerado em ${two(value.day)}/${two(value.month)}/${value.year} às ${two(value.hour)}:${two(value.minute)}';
  }
}
