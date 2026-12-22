import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/signing_key_store.dart';
import '../domain/license_issuer.dart';
import '../domain/signing_keys.dart';
import '../domain/windows_build_request.dart';
import '../services/windows_build_service.dart';
import '../services/github_release_service.dart';
import '../services/license_audit_service.dart';

class BuildManagerPage extends StatefulWidget {
  const BuildManagerPage({super.key});

  @override
  State<BuildManagerPage> createState() => _BuildManagerPageState();
}

class _BuildManagerPageState extends State<BuildManagerPage> {
  static const _repositoryUrl = 'https://github.com/renanzdm/nutri';
  static const _releaseRepositoryUrl =
      'https://github.com/renanzdm/nutri-releases';

  final _branchController = TextEditingController(text: 'main');
  final _projectPathController =
      TextEditingController(text: 'apps/desktop_flutter');
  final _versionController = TextEditingController(text: '1.0.0');
  final _buildNumberController = TextEditingController(text: '1');
  final _releaseNotesController = TextEditingController();
  final _customerIdController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _fingerprintController = TextEditingController();
  final _logController = ScrollController();
  final List<String> _logs = [];
  late final SigningKeyStore _keyStore;
  SigningKeys? _keys;
  bool _busy = false;
  String? _lastArtifact;
  DateTime? _expiresAt;

  @override
  void initState() {
    super.initState();
    _keyStore = SigningKeyStore();
    _loadExistingKeys();
  }

  @override
  void dispose() {
    _branchController.dispose();
    _projectPathController.dispose();
    _versionController.dispose();
    _buildNumberController.dispose();
    _releaseNotesController.dispose();
    _customerIdController.dispose();
    _customerNameController.dispose();
    _fingerprintController.dispose();
    _logController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingKeys() async {
    try {
      final keys = await _keyStore.load();
      if (!mounted) return;
      setState(() => _keys = keys);
      if (keys != null) {
        _appendLog('Chaves de assinatura carregadas.');
      }
    } on Object catch (error) {
      _appendLog('Erro ao carregar chaves: $error');
    }
  }

  Future<void> _createKeys() async {
    await _guard(() async {
      final keys = await _keyStore.loadOrCreate();
      setState(() => _keys = keys);
      _appendLog('Chaves prontas. Guarde backup de: ${_keyStore.keyFilePath}');
    });
  }

  Future<void> _buildWindows({required bool publish}) async {
    await _guard(() async {
      final keys = _keys ?? await _keyStore.loadOrCreate();
      setState(() => _keys = keys);
      final service = WindowsBuildService(onLog: _appendLog);
      final result = await service.build(
        WindowsBuildRequest(
          repositoryUrl: _repositoryUrl,
          releaseRepositoryUrl: _releaseRepositoryUrl,
          branch: _branchController.text,
          flutterProjectPath: _projectPathController.text,
          versionName: _versionController.text,
          buildNumber: _buildNumberController.text,
          publicKeyBase64: keys.publicKeyBase64,
          releaseNotes: _releaseNotesController.text,
        ),
      );
      setState(() => _lastArtifact = result.artifactPath);
      _appendLog(
        result.isInstaller
            ? 'Instalador gerado: ${result.artifactPath}'
            : 'Pacote ZIP gerado: ${result.artifactPath}',
      );
      if (publish) {
        await GitHubReleaseService(onLog: _appendLog).publishWindows(
          request: WindowsBuildRequest(
            repositoryUrl: _repositoryUrl,
            releaseRepositoryUrl: _releaseRepositoryUrl,
            branch: _branchController.text,
            flutterProjectPath: _projectPathController.text,
            versionName: _versionController.text,
            buildNumber: _buildNumberController.text,
            publicKeyBase64: keys.publicKeyBase64,
            releaseNotes: _releaseNotesController.text,
          ),
          build: result,
        );
      }
    });
  }

  Future<void> _issueLicense() async {
    await _guard(() async {
      final keys = _keys ?? await _keyStore.loadOrCreate();
      setState(() => _keys = keys);
      final customerId = _customerIdController.text.trim();
      final customerName = _customerNameController.text.trim();
      final fingerprint = _fingerprintController.text.trim();
      if (customerId.isEmpty || customerName.isEmpty) {
        throw const FormatException('Informe codigo e nome do cliente.');
      }
      if (!RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(fingerprint)) {
        throw const FormatException(
          'O fingerprint deve conter 64 caracteres hexadecimais.',
        );
      }
      final expiresAt = _expiresAt == null
          ? null
          : DateTime(
              _expiresAt!.year,
              _expiresAt!.month,
              _expiresAt!.day,
              23,
              59,
              59,
            );
      final issuedAt = DateTime.now();

      final token = await const LicenseIssuer().issue(
        request: LicenseIssueRequest(
          customerId: customerId,
          customerName: customerName,
          machineFingerprint: fingerprint,
          issuedAt: issuedAt,
          expiresAt: expiresAt,
        ),
        keys: keys,
      );
      await LicenseAuditService().record(
        customerId: customerId,
        customerName: customerName,
        machineFingerprint: fingerprint,
        issuedAt: issuedAt,
        expiresAt: expiresAt,
        version: _versionController.text.trim(),
      );
      final licenseDirectory = Directory(
        '${_keyStore.baseDirectory}${Platform.pathSeparator}outputs${Platform.pathSeparator}licenses',
      );
      await licenseDirectory.create(recursive: true);
      final safeCustomer =
          customerId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final file = File(
        '${licenseDirectory.path}${Platform.pathSeparator}$safeCustomer.nbl',
      );
      await file.writeAsString(token, flush: true);
      await Clipboard.setData(ClipboardData(text: token));
      setState(() => _lastArtifact = file.path);
      _appendLog('Licenca gerada e copiada: ${file.path}');
    });
  }

  Future<void> _guard(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on Object catch (error) {
      _appendLog('ERRO: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectExpirationDate() async {
    if (_busy) return;
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _expiresAt ?? today.add(const Duration(days: 365)),
      firstDate: today,
      lastDate: DateTime(today.year + 20, 12, 31),
      helpText: 'Selecione a validade da licenca',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (selected != null && mounted) {
      setState(() => _expiresAt = selected);
    }
  }

  String _formatDate(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year}';
  }

  void _appendLog(String message) {
    if (!mounted) return;
    setState(() => _logs.add(message));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_logController.hasClients) {
        _logController.animateTo(
          _logController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _openArtifact() async {
    final artifact = _lastArtifact;
    if (artifact == null) return;
    await Process.start('explorer.exe', ['/select,', artifact]);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Gerenciador de Builds Boi 888'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.build_outlined), text: 'Build Windows'),
              Tab(icon: Icon(Icons.verified_user_outlined), text: 'Licencas'),
            ],
          ),
        ),
        body: Row(
          children: [
            Expanded(
              flex: 3,
              child: TabBarView(
                children: [
                  _buildReleaseForm(),
                  _buildLicenseForm(),
                ],
              ),
            ),
            SizedBox(
              width: 430,
              child: _buildLogPanel(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReleaseForm() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Origem do projeto',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        TextFormField(
          initialValue: _repositoryUrl,
          readOnly: true,
          decoration: const InputDecoration(
            labelText: 'Repositorio GitHub',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _branchController,
                decoration: const InputDecoration(labelText: 'Branch'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _projectPathController,
                decoration: const InputDecoration(
                  labelText: 'Pasta Flutter dentro do repositorio',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Versao', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _versionController,
                decoration: const InputDecoration(labelText: 'Versao'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _buildNumberController,
                decoration: const InputDecoration(labelText: 'Numero do build'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _keyStatus(),
        const SizedBox(height: 12),
        const Text(
          'O resultado sera um instalador em portugues, pronto para ser '
          'enviado ao cliente. Requer Inno Setup 6 instalado neste computador.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _releaseNotesController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Notas da release (opcional)',
            hintText: 'Correcoes e melhorias desta versao',
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : () => _buildWindows(publish: false),
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.install_desktop_outlined),
              label: const Text('Gerar Windows'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _buildWindows(publish: true),
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Gerar e publicar no GitHub'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLicenseForm() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Emitir licenca', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Cole o identificador exibido no computador do cliente. A licenca sera valida somente naquela instalacao do Windows.',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customerIdController,
                decoration:
                    const InputDecoration(labelText: 'Codigo do cliente'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _customerNameController,
                decoration: const InputDecoration(labelText: 'Nome do cliente'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _fingerprintController,
          decoration: const InputDecoration(
            labelText: 'Fingerprint do computador',
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _busy ? null : _selectExpirationDate,
          borderRadius: BorderRadius.circular(4),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Validade opcional',
              suffixIcon: _expiresAt == null
                  ? const Icon(
                      Icons.calendar_month_outlined,
                      semanticLabel: 'Selecionar validade',
                    )
                  : IconButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() => _expiresAt = null),
                      tooltip: 'Remover validade',
                      icon: const Icon(Icons.close),
                    ),
            ),
            child: Text(
              _expiresAt == null ? 'Sem vencimento' : _formatDate(_expiresAt!),
              style: TextStyle(
                color: _expiresAt == null
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _keyStatus(),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _busy ? null : _issueLicense,
          icon: const Icon(Icons.workspace_premium_outlined),
          label: const Text('Gerar e copiar licenca'),
        ),
      ],
    );
  }

  Widget _keyStatus() {
    final keys = _keys;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              keys == null ? Icons.key_off_outlined : Icons.key_outlined,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                keys == null
                    ? 'Nenhuma chave de assinatura encontrada.'
                    : 'Chave publica: ${keys.publicKeyBase64}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: _busy ? null : _createKeys,
              child: Text(keys == null ? 'Criar chaves' : 'Verificar chaves'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogPanel() {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFF1E2A20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Execucao',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (_lastArtifact != null)
                  IconButton(
                    onPressed: _openArtifact,
                    tooltip: 'Abrir arquivo gerado',
                    color: Colors.white,
                    icon: const Icon(Icons.folder_open_outlined),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white24),
          Expanded(
            child: ListView.builder(
              controller: _logController,
              padding: const EdgeInsets.all(16),
              itemCount: _logs.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: SelectableText(
                  _logs[index],
                  style: const TextStyle(
                    color: Color(0xFFDCE8D8),
                    fontFamily: 'Consolas',
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
