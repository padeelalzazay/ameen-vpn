import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../models/app_settings.dart';
import '../services/device_apps_service.dart';
import '../services/vpn_controller.dart';

class SplitTunnelScreen extends StatefulWidget {
  final VpnController controller;
  final AppStrings strings;

  const SplitTunnelScreen({
    super.key,
    required this.controller,
    required this.strings,
  });

  @override
  State<SplitTunnelScreen> createState() => _SplitTunnelScreenState();
}

class _SplitTunnelScreenState extends State<SplitTunnelScreen> {
  final _appsService = DeviceAppsService();
  final _searchCtrl = TextEditingController();

  late SplitTunnelMode _mode;
  late Set<String> _selected;
  List<InstalledApp> _apps = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _mode = widget.controller.settings.splitTunnelMode;
    _selected = Set<String>.from(widget.controller.settings.selectedPackages);
    _loadApps();
  }

  Future<void> _loadApps() async {
    try {
      final list = await _appsService.getInstalledApps();
      if (!mounted) return;
      setState(() {
        _apps = list;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _persist() async {
    await widget.controller.updateSettings(
      widget.controller.settings.copyWith(
        splitTunnelMode: _mode,
        selectedPackages: _selected,
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final cs = Theme.of(context).colorScheme;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _apps.where((app) {
      if (q.isEmpty) return true;
      return app.label.toLowerCase().contains(q) ||
          app.packageName.toLowerCase().contains(q);
    }).toList();

    // Put selected apps at top for clarity
    filtered.sort((a, b) {
      final aSel = _selected.contains(a.packageName) ? 0 : 1;
      final bSel = _selected.contains(b.packageName) ? 0 : 1;
      if (aSel != bSel) return aSel.compareTo(bSel);
      return a.label.toLowerCase().compareTo(b.label.toLowerCase());
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.splitTunnelTitle,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_mode != SplitTunnelMode.all && _selected.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() => _selected.clear());
                _persist();
              },
              child: Text(s.clearSelection),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Card(
              child: Column(
                children: [
                  _ModeRadio(
                    title: s.splitAll,
                    subtitle: s.splitAllDesc,
                    selected: _mode == SplitTunnelMode.all,
                    onTap: () {
                      setState(() => _mode = SplitTunnelMode.all);
                      _persist();
                    },
                  ),
                  const Divider(height: 1),
                  _ModeRadio(
                    title: s.splitBypass,
                    subtitle: s.splitBypassDesc,
                    selected: _mode == SplitTunnelMode.bypass,
                    onTap: () {
                      setState(() => _mode = SplitTunnelMode.bypass);
                      _persist();
                    },
                  ),
                  const Divider(height: 1),
                  _ModeRadio(
                    title: s.splitAllow,
                    subtitle: s.splitAllowDesc,
                    selected: _mode == SplitTunnelMode.allow,
                    onTap: () {
                      setState(() => _mode = SplitTunnelMode.allow);
                      _persist();
                    },
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 15, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.splitReconnectHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_mode != SplitTunnelMode.all) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: s.searchApps,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 10),
                          Text(s.loadingApps),
                        ],
                      ),
                    )
                  : filtered.isEmpty
                      ? Center(child: Text(s.noAppsFound))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final app = filtered[index];
                            final checked = _selected.contains(app.packageName);
                            return CheckboxListTile(
                              value: checked,
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selected.add(app.packageName);
                                  } else {
                                    _selected.remove(app.packageName);
                                  }
                                });
                                _persist();
                              },
                              secondary: app.icon != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.memory(
                                        app.icon!,
                                        width: 36,
                                        height: 36,
                                        gaplessPlayback: true,
                                      ),
                                    )
                                  : const CircleAvatar(
                                      radius: 18,
                                      child: Icon(Icons.android_rounded, size: 20),
                                    ),
                              title: Text(
                                app.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                app.packageName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontFamily: 'monospace',
                                      color: cs.onSurfaceVariant,
                                    ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeRadio extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ModeRadio({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected ? cs.primary : cs.onSurfaceVariant,
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
      ),
      subtitle: Text(subtitle),
    );
  }
}
