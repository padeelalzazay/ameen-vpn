import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../models/vpn_profile.dart';
import '../models/vpngate_server.dart';
import '../services/vpn_controller.dart';
import 'widgets/add_profile_sheet.dart';

class ServersTab extends StatefulWidget {
  final VpnController controller;
  final AppStrings strings;
  final VoidCallback onConnectedNavigateHome;

  const ServersTab({
    super.key,
    required this.controller,
    required this.strings,
    required this.onConnectedNavigateHome,
  });

  @override
  State<ServersTab> createState() => _ServersTabState();
}

class _ServersTabState extends State<ServersTab> {
  // 0 = VPN Gate free auto-loaded servers, 1 = private encrypted .ovpn profiles
  int _section = 0;
  final _searchCtrl = TextEditingController();
  String _sortMode = 'speed'; // 'speed', 'ping', 'score'
  String? _countryFilter; // null = all countries

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _importFile(BuildContext context) async {
    final s = widget.strings;
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.any,
        dialogTitle: s.pickAnotherFile,
      );
      if (picked == null || !context.mounted) return;
      final bytes = await picked.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: false);
      if (!context.mounted) return;
      final saved = await showAddOrEditProfileSheet(
        context,
        controller: widget.controller,
        strings: s,
        initialConfig: text,
        initialFileName: picked.name,
      );
      if (saved != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.configSaved)),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.fileImportError),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    }
  }

  Future<void> _addManual(BuildContext context) async {
    final s = widget.strings;
    final saved = await showAddOrEditProfileSheet(
      context,
      controller: widget.controller,
      strings: s,
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.configSaved)),
      );
    }
  }

  Future<void> _editProfile(BuildContext context, VpnProfileMeta profile) async {
    final s = widget.strings;
    final saved = await showAddOrEditProfileSheet(
      context,
      controller: widget.controller,
      strings: s,
      existing: profile,
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.configSaved)),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, VpnProfileMeta profile) async {
    final s = widget.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteConfirmTitle),
        content: Text(s.deleteConfirmBody(profile.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.deleteProfile(profile.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.configDeleted)),
        );
      }
    }
  }

  List<String> _topCountries(List<VpnGateServer> servers) {
    final counts = <String, int>{};
    for (final s in servers) {
      if (s.countryShort.isEmpty) continue;
      counts[s.countryShort] = (counts[s.countryShort] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.map((e) => e.key).toList();
  }

  List<VpnGateServer> _filteredGateServers(List<VpnGateServer> servers) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = servers.where((sv) {
      if (_countryFilter != null && sv.countryShort != _countryFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return sv.countryLong.toLowerCase().contains(q) ||
          sv.countryShort.toLowerCase().contains(q) ||
          sv.ip.contains(q);
    }).toList();

    switch (_sortMode) {
      case 'ping':
        filtered.sort((a, b) {
          final ap = a.pingMs <= 0 ? 999999 : a.pingMs;
          final bp = b.pingMs <= 0 ? 999999 : b.pingMs;
          return ap.compareTo(bp);
        });
      case 'score':
        filtered.sort((a, b) => b.score.compareTo(a.score));
      default:
        filtered.sort((a, b) => b.speedBps.compareTo(a.speedBps));
    }
    return filtered;
  }

  Color _pingColor(int pingMs) {
    if (pingMs <= 0) return Colors.grey;
    if (pingMs < 80) return AppTheme.emerald;
    if (pingMs < 180) return AppTheme.amber;
    return AppTheme.danger;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final cs = Theme.of(context).colorScheme;
    final c = widget.controller;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            s.serversTitle,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            if (_section == 0)
              IconButton(
                tooltip: s.refresh,
                onPressed: c.isFetchingServers
                    ? null
                    : () => c.fetchVpnGateServers(),
                icon: c.isFetchingServers
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              )
            else ...[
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
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 0,
                      label: Text(s.tabFreeServers),
                      icon: const Icon(Icons.public_rounded, size: 17),
                    ),
                    ButtonSegment(
                      value: 1,
                      label: Text(s.tabMyProfiles),
                      icon: const Icon(Icons.lock_outline_rounded, size: 17),
                    ),
                  ],
                  selected: {_section},
                  onSelectionChanged: (sel) => setState(() => _section = sel.first),
                ),
              ),
            ),
            Expanded(
              child: _section == 0
                  ? _buildVpnGateList(context, c, s, cs)
                  : _buildMyProfilesList(context, c, s, cs),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVpnGateList(
    BuildContext context,
    VpnController c,
    AppStrings s,
    ColorScheme cs,
  ) {
    final allServers = c.vpnGateServers;
    final countries = _topCountries(allServers);
    if (_countryFilter != null && !countries.contains(_countryFilter)) {
      _countryFilter = null;
    }
    final items = _filteredGateServers(allServers);
    final selectedIp =
        c.isUsingVpnGate ? c.selectedVpnGateServer?.ip : null;

    if (c.isFetchingServers && allServers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppTheme.emerald),
              const SizedBox(height: 14),
              Text(
                s.loadingServers,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    if (c.serversError != null && allServers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 48, color: cs.error),
              const SizedBox(height: 12),
              Text(
                s.serversLoadError,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                c.serversError!,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => c.fetchVpnGateServers(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(s.retry),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: s.searchServers,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
        ),
        // Sort chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final entry in [
                ('speed', s.sortSpeed, Icons.speed_rounded),
                ('ping', s.sortPing, Icons.network_ping_rounded),
                ('score', s.sortScore, Icons.star_outline_rounded),
              ])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    avatar: Icon(entry.$3, size: 15),
                    label: Text(entry.$2),
                    selected: _sortMode == entry.$1,
                    onSelected: (_) => setState(() => _sortMode = entry.$1),
                  ),
                ),
            ],
          ),
        ),
        if (countries.isNotEmpty) ...[
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: FilterChip(
                    label: Text(s.allCountries),
                    selected: _countryFilter == null,
                    onSelected: (_) => setState(() => _countryFilter = null),
                  ),
                ),
                for (final code in countries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: FilterChip(
                      label: Text('${VpnGateServer.countryCodeToFlag(code)} $code'),
                      selected: _countryFilter == code,
                      onSelected: (_) => setState(() {
                        _countryFilter = _countryFilter == code ? null : code;
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 14, color: cs.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.publicServersNote,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontSize: 11.2,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                s.serverCountLabel(items.length),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: c.fetchVpnGateServers,
            child: items.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 60),
                      Center(child: Text(s.noMatchingServers)),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final sv = items[index];
                      final isActive = selectedIp == sv.ip;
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
                            await c.selectVpnGateServer(sv);
                            widget.onConnectedNavigateHome();
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                            child: Row(
                              children: [
                                Text(
                                  sv.flagEmoji,
                                  style: const TextStyle(fontSize: 28),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              sv.countryLong.isNotEmpty
                                                  ? sv.countryLong
                                                  : sv.countryShort,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          if (isActive) ...[
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.check_circle_rounded,
                                              size: 16,
                                              color: AppTheme.emerald,
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        sv.ip,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontFamily: 'monospace',
                                              color: cs.onSurfaceVariant,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          _MiniBadge(
                                            sv.speedLabel,
                                            AppTheme.emerald,
                                          ),
                                          if (sv.pingMs > 0)
                                            _MiniBadge(
                                              '${sv.pingMs} ms',
                                              _pingColor(sv.pingMs),
                                            ),
                                          _MiniBadge(
                                            '${sv.numSessions} ${s.sessionsLabel}',
                                            cs.onSurfaceVariant,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    if (value == 'connect') {
                                      widget.onConnectedNavigateHome();
                                      await c.connect(vpnGateServer: sv);
                                    } else if (value == 'save') {
                                      await c.saveVpnGateAsProfile(sv);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(s.savedToMyFiles)),
                                        );
                                      }
                                    }
                                  },
                                  itemBuilder: (_) => [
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
                                      value: 'save',
                                      child: Row(
                                        children: [
                                          const Icon(Icons.bookmark_add_outlined, size: 18),
                                          const SizedBox(width: 8),
                                          Text(s.saveToMyFiles),
                                        ],
                                      ),
                                    ),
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
        ),
      ],
    );
  }

  Widget _buildMyProfilesList(
    BuildContext context,
    VpnController c,
    AppStrings s,
    ColorScheme cs,
  ) {
    final profiles = c.profiles;
    final activeId = c.isUsingVpnGate ? null : c.activeProfile?.id;

    if (profiles.isEmpty) {
      return Center(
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
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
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
              await c.selectActiveProfile(p.id);
              widget.onConnectedNavigateHome();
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
                        color: isActive ? AppTheme.emerald : cs.onSurfaceVariant,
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
                            widget.onConnectedNavigateHome();
                            await c.connect(profile: p);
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
                      if (p.cipher != null) _MiniBadge(p.cipher!, cs.secondary),
                      if (p.hasClientCert) _MiniBadge(s.certBadge, AppTheme.emerald),
                      if (p.requiresAuth) _MiniBadge(s.authBadge, AppTheme.amber),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
      ),
    );
  }
}
