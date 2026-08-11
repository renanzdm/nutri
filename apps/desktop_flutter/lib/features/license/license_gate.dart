import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_config.dart';
import '../../shared/theme/app_theme.dart';
import 'data/license_store.dart';
import 'domain/license_verifier.dart';
import 'domain/machine_fingerprint.dart';

class LicenseGate extends StatefulWidget {
  const LicenseGate({
    required this.config,
    required this.child,
    this.store,
    this.fingerprintLoader,
    super.key,
  });

  final AppConfig config;
  final Widget child;
  final LicenseStore? store;
  final Future<String> Function()? fingerprintLoader;

  @override
  State<LicenseGate> createState() => _LicenseGateState();
}

class _LicenseGateState extends State<LicenseGate> {
  final _tokenController = TextEditingController();
  String? _fingerprint;
  String? _message;
  bool _checking = true;
  bool _authorized = false;

  LicenseStore get _store => widget.store ?? LicenseStore.defaultStore();

  @override
  void initState() {
    super.initState();
    if (widget.config.licensePublicKey.trim().isEmpty) {
      _checking = false;
      _authorized = true;
    } else {
      _loadLicense();
    }
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _loadLicense() async {
    final fingerprint = await (widget.fingerprintLoader?.call() ??
        MachineFingerprint.current());
    final token = await _store.load();

    if (!mounted) {
      return;
    }

    _fingerprint = fingerprint;
    if (token == null) {
      setState(() {
        _checking = false;
        _message = 'Informe a licenca emitida para este computador.';
      });
      return;
    }

    _tokenController.text = token;
    await _validateAndActivate(save: false);
  }

  Future<void> _validateAndActivate({bool save = true}) async {
    final fingerprint = _fingerprint;
    if (fingerprint == null) {
      return;
    }

    setState(() {
      _checking = true;
      _message = null;
    });

    final result = await LicenseVerifier(
      publicKeyBase64: widget.config.licensePublicKey,
    ).verify(
      token: _tokenController.text,
      currentFingerprint: fingerprint,
      requiredFeatures: const ['nutrition'],
    );

    if (result.isValid && save) {
      await _store.save(_tokenController.text);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _checking = false;
      _authorized = result.isValid;
      _message = result.isValid
          ? 'Licenca ativada para ${result.license?.customerName}.'
          : result.errorMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_authorized) {
      return widget.child;
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: 720,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ativacao do Nutribovinos',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Envie o identificador abaixo para a equipe Nutribovinos e cole a licenca recebida.',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Identificador deste computador',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppTheme.cardAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: SelectableText(
                                _fingerprint ?? 'Lendo identificador...',
                              ),
                            ),
                            IconButton(
                              onPressed: _fingerprint == null
                                  ? null
                                  : () => Clipboard.setData(
                                        ClipboardData(text: _fingerprint!),
                                      ),
                              tooltip: 'Copiar identificador',
                              icon: const Icon(Icons.copy_outlined),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _tokenController,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Licenca assinada',
                        hintText: 'Cole aqui o codigo de licenca recebido',
                      ),
                    ),
                    if (_message != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _message!,
                        style: TextStyle(
                          color: _authorized
                              ? AppTheme.accent
                              : Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _checking || _fingerprint == null
                          ? null
                          : () => _validateAndActivate(),
                      icon: _checking
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.verified_user_outlined),
                      label: const Text('Ativar licenca'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
