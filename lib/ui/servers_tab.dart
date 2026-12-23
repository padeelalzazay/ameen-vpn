import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../models/vpn_profile.dart';
import '../services/vpn_controller.dart';
import 'widgets/add_profile_sheet.dart';

class ServersTab extends StatelessWidget {
  final VpnController controller;
  final AppStrings strings;
  final VoidCallback onConnectedNavigateHome;

  const ServersTab({
    super.key,
    required this.controller,
    required this.strings,
    required this.onConnectedNavigateHome,
  });

  Future<void> _importFile(BuildContext context) async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.any,
        dialogTitle: strings.pickAnotherFile,
      );
      if (picked == null || !context.mounted) return;
      final bytes = await picked.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: false);
      if (!context.mounted) return;
      final saved = await showAddOrEditProfileSheet(
        context,
        controller: controller,
        strings: strings,
        initialConfig: text,
        initialFileName: picked.name,
      );
      if (saved != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.configSaved)),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.fileImportError),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    }
  }

  Future<void> _addManual(BuildContext context) async {
    final saved = await showAddOrEditProfileSheet(
      context,
      controller: controller,
      strings: strings,
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.configSaved)),
      );
    }
  }

  Future<void> _editProfile(BuildContext context, VpnProfileMeta profile) async {
    final saved = await showAddOrEditProfileSheet(
      context,
      controller: controller,
      strings: strings,
      existing: profile,
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.configSaved)),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, VpnProfileMeta profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.deleteConfirmTitle),
        content: Text(strings.deleteConfirmBody(profile.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteProfile(profile.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.configDeleted)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final cs = Theme.of(context).colorScheme;
    final profiles = controller.profiles;
    final activeId = controller.activeProfile?.id;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            s.serversTitle,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            IconButton(
              tooltip: s.importFile,
              onPressed: () => _importFile(context),
              icon: const Icon(Icons.upload_file_outlined),
            ),
            IconButton(
              tooltip: s.pasteConfig,
              onPressed: () => _addManual(context),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        body: profiles.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.dns_outlined,
                        size: 56,
                        color: cs.primary.withValues(alpha: 0.7),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        s.noServerTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.noServerSubtitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _importFile(context),
                            icon: const Icon(Icons.upload_file_outlined, size: 18),
                            label: Text(s.importFile),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () => _addManual(context),
                            icon: const Icon(Icons.content_paste_rounded, size: 18),
                            label: Text(s.pasteConfig),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                itemCount: profiles.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () => _importFile(context),
                              icon: const Icon(Icons.upload_file_outlined, size: 18),
                              label: Text(s.importFile),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _addManual(context),
                              icon: const Icon(Icons.content_paste_rounded, size: 18),
                              label: Text(s.pasteConfig),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  final p = profiles[index - 1];
                  final isActive = p.id == activeId;
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isActive
                            ? AppTheme.emerald
                            : cs.outlineVariant.withValues(alpha: 0.35),
                        width: isActive ? 1.6 : 1,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () async {
                        await controller.selectActiveProfile(p.id);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isActive
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: isActive
                                      ? AppTheme.emerald
                                      : cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${p.remoteHost}:${p.port}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: cs.onSurfaceVariant,
                                              fontFamily: 'monospace',
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    if (value == 'connect') {
                                      onConnectedNavigateHome();
                                      await controller.connect(profile: p);
                                    } else if (value == 'edit') {
                                      await _editProfile(context, p);
                                    } else if (value == 'delete') {
                                      await _confirmDelete(context, p);
                                    }
                                  },
                                  itemBuilder: (ctx) => [
                                    PopupMenuItem(
                                      value: 'connect',
                                      child: Row(
                                        children: [
                                          const Icon(Icons.play_arrow_rounded, size: 18),
                                          const SizedBox(width: 8),
                                          Text(s.connect),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          const Icon(Icons.edit_outlined, size: 18),
                                          const SizedBox(width: 8),
                                          Text(s.edit),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: AppTheme.danger,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            s.delete,
                                            style: const TextStyle(color: AppTheme.danger),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _MiniBadge(p.protocol, cs.primary),
                                if (p.cipher != null)
                                  _MiniBadge(p.cipher!, cs.secondary),
                                if (p.hasClientCert)
                                  _MiniBadge(s.certBadge, AppTheme.emerald),
                                if (p.requiresAuth)
                                  _MiniBadge(s.authBadge, AppTheme.amber),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String text;
  final Color color;
  const _MiniBadge(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
