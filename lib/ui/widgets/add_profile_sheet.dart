import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_strings.dart';
import '../../models/vpn_profile.dart';
import '../../services/vpn_controller.dart';

Future<VpnProfileMeta?> showAddOrEditProfileSheet(
  BuildContext context, {
  required VpnController controller,
  required AppStrings strings,
  VpnProfileMeta? existing,
  String? initialConfig,
  String? initialFileName,
}) {
  return showModalBottomSheet<VpnProfileMeta>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _AddProfileSheetBody(
      controller: controller,
      strings: strings,
      existing: existing,
      initialConfig: initialConfig,
      initialFileName: initialFileName,
    ),
  );
}

class _AddProfileSheetBody extends StatefulWidget {
  final VpnController controller;
  final AppStrings strings;
  final VpnProfileMeta? existing;
  final String? initialConfig;
  final String? initialFileName;

  const _AddProfileSheetBody({
    required this.controller,
    required this.strings,
    this.existing,
    this.initialConfig,
    this.initialFileName,
  });

  @override
  State<_AddProfileSheetBody> createState() => _AddProfileSheetBodyState();
}

class _AddProfileSheetBodyState extends State<_AddProfileSheetBody> {
  final _nameCtrl = TextEditingController();
  final _configCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _keyPassCtrl = TextEditingController();

  bool _loadingExisting = false;
  bool _saving = false;
  bool _obscurePass = true;
  bool _obscureKeyPass = true;
  String? _fileError;
  OvpnParsedInfo _parsed = const OvpnParsedInfo(errorKey: 'empty');

  @override
  void initState() {
    super.initState();
    _configCtrl.addListener(_reparse);
    if (widget.existing != null) {
      _nameCtrl.text = widget.existing!.name;
      _loadExisting();
    } else if (widget.initialConfig != null) {
      _configCtrl.text = widget.initialConfig!;
      _reparse();
      _nameCtrl.text = OvpnParser.suggestName(widget.initialFileName, _parsed);
    }
  }

  Future<void> _loadExisting() async {
    setState(() => _loadingExisting = true);
    try {
      final cfg = await widget.controller.getProfileConfig(widget.existing!.id);
      final creds = await widget.controller.getProfileCredentials(widget.existing!.id);
      if (!mounted) return;
      _configCtrl.text = cfg ?? '';
      _userCtrl.text = creds.username;
      _passCtrl.text = creds.password;
      _keyPassCtrl.text = creds.privateKeyPassword;
      _reparse();
    } finally {
      if (mounted) setState(() => _loadingExisting = false);
    }
  }

  void _reparse() {
    final next = OvpnParser.parse(_configCtrl.text);
    setState(() {
      _parsed = next;
      _fileError = null;
    });
  }

  Future<void> _pickFile() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.any,
        dialogTitle: widget.strings.pickAnotherFile,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: false);
      if (!mounted) return;
      _configCtrl.text = text;
      final info = OvpnParser.parse(text);
      if (_nameCtrl.text.trim().isEmpty) {
        _nameCtrl.text = OvpnParser.suggestName(picked.name, info);
      }
      setState(() {
        _parsed = info;
        _fileError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _fileError = widget.strings.fileImportError);
      }
    }
  }

  String _validationMessage(String key) {
    final s = widget.strings;
    return switch (key) {
      'empty' => s.validationEmpty,
      'no_remote' => s.validationNoRemote,
      'no_auth_or_cert' => s.validationNoCertOrAuth,
      _ => s.validationEmpty,
    };
  }

  Future<void> _save() async {
    if (!_parsed.isValid) return;
    setState(() => _saving = true);
    try {
      final name = _nameCtrl.text.trim().isEmpty
          ? OvpnParser.suggestName(null, _parsed)
          : _nameCtrl.text.trim();
      final saved = await widget.controller.saveProfile(
        existingId: widget.existing?.id,
        name: name,
        config: _configCtrl.text.trim(),
        parsed: _parsed,
        credentials: VpnCredentials(
          username: _userCtrl.text.trim(),
          password: _passCtrl.text,
          privateKeyPassword: _keyPassCtrl.text,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _configCtrl.removeListener(_reparse);
    _nameCtrl.dispose();
    _configCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _keyPassCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (ctx, scrollCtrl) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.existing == null ? s.addServer : s.editServer,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: Text(s.importFile),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loadingExisting
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        children: [
                          TextField(
                            controller: _nameCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: s.serverName,
                              hintText: s.serverNameHint,
                              prefixIcon: const Icon(Icons.dns_outlined),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _configCtrl,
                            minLines: 5,
                            maxLines: 9,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                            decoration: InputDecoration(
                              labelText: s.ovpnConfig,
                              hintText: s.ovpnConfigHint,
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_fileError != null)
                            _StatusBanner(
                              icon: Icons.error_outline,
                              text: _fileError!,
                              color: cs.error,
                            )
                          else if (_configCtrl.text.trim().isNotEmpty && !_parsed.isValid)
                            _StatusBanner(
                              icon: Icons.warning_amber_rounded,
                              text: _validationMessage(_parsed.errorKey!),
                              color: const Color(0xFFD97706),
                            )
                          else if (_parsed.isValid)
                            _ParsedSummaryCard(strings: s, info: _parsed),
                          const SizedBox(height: 14),
                          if (_parsed.requiresAuth) ...[
                            _StatusBanner(
                              icon: Icons.info_outline,
                              text: s.authRequiredNote,
                              color: cs.primary,
                            ),
                            const SizedBox(height: 10),
                          ],
                          TextField(
                            controller: _userCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: s.username,
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passCtrl,
                            obscureText: _obscurePass,
                            enableSuggestions: false,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: s.password,
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscurePass = !_obscurePass),
                                icon: Icon(
                                  _obscurePass
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          if (_parsed.hasEncryptedKey || _keyPassCtrl.text.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            if (_parsed.hasEncryptedKey) ...[
                              _StatusBanner(
                                icon: Icons.vpn_key_outlined,
                                text: s.encryptedKeyNote,
                                color: cs.primary,
                              ),
                              const SizedBox(height: 8),
                            ],
                            TextField(
                              controller: _keyPassCtrl,
                              obscureText: _obscureKeyPass,
                              enableSuggestions: false,
                              autocorrect: false,
                              decoration: InputDecoration(
                                labelText: s.keyPassphrase,
                                prefixIcon: const Icon(Icons.key_outlined),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscureKeyPass = !_obscureKeyPass,
                                  ),
                                  icon: Icon(
                                    _obscureKeyPass
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Icon(Icons.shield_outlined, size: 16, color: cs.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.credsEncryptedNote,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _saving
                                      ? null
                                      : () => Navigator.of(context).pop(),
                                  child: Text(s.cancel),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: FilledButton.icon(
                                  onPressed: (!_parsed.isValid || _saving) ? null : _save,
                                  icon: _saving
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.check_rounded),
                                  label: Text(s.save),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _StatusBanner({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParsedSummaryCard extends StatelessWidget {
  final AppStrings strings;
  final OvpnParsedInfo info;

  const _ParsedSummaryCard({required this.strings, required this.info});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_outlined, size: 16, color: cs.primary),
              const SizedBox(width: 6),
              Text(
                strings.serverDetails,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Pill('${info.remoteHost}:${info.port}'),
              _Pill(info.protocol),
              if (info.cipher != null) _Pill(info.cipher!),
              if (info.hasClientCert) _Pill(strings.certBadge),
              if (info.requiresAuth) _Pill(strings.authBadge),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  const _Pill(this.label);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
