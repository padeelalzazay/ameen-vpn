import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:openvpn_flutter/openvpn_flutter.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../services/vpn_controller.dart';

class LogsScreen extends StatefulWidget {
  final VpnController controller;
  final AppStrings strings;

  const LogsScreen({
    super.key,
    required this.controller,
    required this.strings,
  });

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  final _searchCtrl = TextEditingController();
  String _filter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<VpnLog> _filteredLogs() {
    final query = _searchCtrl.text.trim().toLowerCase();
    return widget.controller.logs.where((log) {
      if (_filter == 'info' &&
          log.level != VpnLogLevel.info &&
          log.level != VpnLogLevel.debug &&
          log.level != VpnLogLevel.verbose) {
        return false;
      }
      if (_filter == 'warning' && log.level != VpnLogLevel.warning) return false;
      if (_filter == 'error' && log.level != VpnLogLevel.error) return false;
      if (query.isNotEmpty && !log.message.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();
  }

  Color _levelColor(VpnLogLevel level, ColorScheme cs) {
    return switch (level) {
      VpnLogLevel.error => AppTheme.danger,
      VpnLogLevel.warning => AppTheme.amber,
      VpnLogLevel.info => AppTheme.emerald,
      VpnLogLevel.debug || VpnLogLevel.verbose => cs.onSurfaceVariant,
    };
  }

  String _formatTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final items = _filteredLogs().reversed.toList();
        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.logsTitle,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              IconButton(
                tooltip: s.copyLogs,
                onPressed: widget.controller.logs.isEmpty
                    ? null
                    : () async {
                        final text = widget.controller.logs
                            .map((l) =>
                                '[${_formatTime(l.time)}] [${l.level.name}] ${l.message}')
                            .join('\n');
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.logsCopied)),
                          );
                        }
                      },
                icon: const Icon(Icons.copy_all_rounded),
              ),
              IconButton(
                tooltip: s.clearLogs,
                onPressed: widget.controller.logs.isEmpty
                    ? null
                    : () => widget.controller.clearLogs(),
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: s.searchLogs,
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
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    for (final entry in [
                      ('all', s.filterAll),
                      ('info', s.filterInfo),
                      ('warning', s.filterWarning),
                      ('error', s.filterError),
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: FilterChip(
                          label: Text(entry.$2),
                          selected: _filter == entry.$1,
                          onSelected: (_) => setState(() => _filter = entry.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.terminal_rounded,
                                size: 46,
                                color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                s.logsEmpty,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Directionality(
                        textDirection: TextDirection.ltr,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 4),
                          itemBuilder: (context, index) {
                            final log = items[index];
                            final color = _levelColor(log.level, cs);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: cs.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.2),
                                ),
                              ),
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11.5,
                                    height: 1.35,
                                    color: cs.onSurface,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: '${_formatTime(log.time)} ',
                                      style: TextStyle(color: cs.onSurfaceVariant),
                                    ),
                                    TextSpan(
                                      text: '[${log.level.name.toUpperCase()}] ',
                                      style: TextStyle(
                                        color: color,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextSpan(text: log.message),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
