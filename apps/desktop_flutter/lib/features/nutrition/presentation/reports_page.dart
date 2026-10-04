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
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('O arquivo deste relatório não foi encontrado.')),
        );
      return;
    }
    if (Platform.isWindows) await Process.run('explorer.exe', [report.path]);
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
      return Center(
          child: Card(
              child: Padding(
        padding: const EdgeInsets.all(34),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.description_outlined, size: 54, color: AppTheme.muted),
          const SizedBox(height: 14),
          const Text('Nenhum relatório gerado ainda',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text(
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
          trailing: FilledButton.icon(
              onPressed: () => _openReport(report),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Abrir')),
        ));
      },
    );
  }

  String _formatDate(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Gerado em ${two(value.day)}/${two(value.month)}/${value.year} às ${two(value.hour)}:${two(value.minute)}';
  }
}
