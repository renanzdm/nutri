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
    final fingerprint = await (widget.fingerprintLoader?.call() ?? MachineFingerprint.current());
    final token = await _store.load();
    if (!mounted) return;
    _fingerprint = fingerprint;
    if (token == null) {
      setState(() {
        _checking = false;
        _message = 'Cole a licença recebida para ativar este computador.';
      });
      return;
    }
    _tokenController.text = token;
    await _validateAndActivate(save: false);
  }

  Future<void> _validateAndActivate({bool save = true}) async {
    final fingerprint = _fingerprint;
    if (fingerprint == null) return;
    setState(() {
      _checking = true;
      _message = null;
    });
    final result = await LicenseVerifier(publicKeyBase64: widget.config.licensePublicKey).verify(
      token: _tokenController.text,
      currentFingerprint: fingerprint,
      requiredFeatures: const ['nutrition'],
    );
    if (result.isValid && save) await _store.save(_tokenController.text);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _authorized = result.isValid;
      _message = result.isValid ? 'Licença ativada para ${result.license?.customerName}.' : result.errorMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_authorized) return widget.child;
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Row(
          children: [
            Expanded(flex: 6, child: _buildBrandPanel()),
            Expanded(flex: 7, child: _buildActivationPanel(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandPanel() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.soil,
        image: DecorationImage(
          image: AssetImage('assets/branding/boi888_sidebar_background.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0x99043C2D))),
          Positioned(
            right: 40,
            top: 70,
            child: Row(
              children: [
                Image.asset(
                  'assets/branding/boi888_logo_transparent.png',
                  height: 130,
                  alignment: Alignment.centerLeft,
                ),
                const Text(
                  'BOI 888',
                  style: TextStyle(color: Colors.white, fontSize: 70, height: 1.08, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          Positioned(
            left: -1550,
            top: MediaQuery.of(context).size.height / 6,
            child: Opacity(
              opacity: 0.55,
              child: Image.asset(
                'assets/branding/boi888_cattle_header.png',
                alignment: Alignment.centerLeft,
              ),
            ),
          ),
          Positioned(
            right: 36,
            top: MediaQuery.of(context).size.height / 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 74, height: 4, color: AppTheme.accentStrong),
                const SizedBox(height: 26),
                const Text(
                  'Nutrição\nde precisão\npara bovinos\nde corte',
                  style: TextStyle(color: Colors.white, fontSize: 52, height: 1.08, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Formule dietas, avalie\nresultados e tome decisões\ncom segurança.',
                  style: TextStyle(color: Colors.white, fontSize: 17, height: 1.35),
                ),
                const SizedBox(height: 26),
                Container(width: 74, height: 4, color: AppTheme.accentStrong),
              ],
            ),
          ),
          Positioned(
            right: 20,
            bottom: 10,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Em parceria com',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.35),
                ),
                Image.asset(
                  'assets/branding/nutribovinos_logo_transparente.png',
                  height: 100,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivationPanel(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 42, vertical: 34),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  'Bem-vindo',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 8),
              const Center(child: Text('Ative este computador para começar a usar o Boi 888.')),
              const SizedBox(height: 30),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ativação deste computador',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      const Text('Este código identifica exclusivamente este computador.'),
                      const SizedBox(height: 18),
                      Text('Código do computador', style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 7),
                      _buildFingerprintField(),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _tokenController,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Licença assinada',
                          hintText: 'Cole aqui o código recebido',
                        ),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _message!,
                          style: TextStyle(color: _authorized ? AppTheme.accent : Theme.of(context).colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _checking || _fingerprint == null ? null : () => _validateAndActivate(),
                          icon: _checking
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.verified_user_outlined),
                          label: const Text('Ativar licença'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),
                      const Text('Ainda não possui uma licença? Solicite a ativação à equipe Boi 888.'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Center(
                child: Text('Boi 888  •  Ativação offline', style: Theme.of(context).textTheme.bodySmall),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFingerprintField() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.cardAlt,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: SelectableText(
                _fingerprint ?? 'Lendo identificador...',
                style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.1),
              ),
            ),
          ),
          IconButton(
            onPressed: _fingerprint == null ? null : () => Clipboard.setData(ClipboardData(text: _fingerprint!)),
            tooltip: 'Copiar código',
            icon: const Icon(Icons.copy_outlined),
          ),
        ],
      ),
    );
  }
}
