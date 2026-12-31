import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvpn_flutter/openvpn_flutter.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../services/vpn_controller.dart';
import 'split_tunnel_screen.dart';
import 'widgets/add_profile_sheet.dart';
import 'widgets/timer_sheet.dart';

class HomeTab extends StatefulWidget {
  final VpnController controller;
  final AppStrings strings;
  final VoidCallback onOpenServers;

  const HomeTab({
    super.key,
    required this.controller,
    required this.strings,
    required this.onOpenServers,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _onToggleConnection() async {
    final c = widget.controller;
    final s = widget.strings;
    if (c.isBusy) return;

    if (c.stage.isConnected || c.stage.isConnecting) {
      await c.disconnect();
      return;
    }

    if (!c.hasActiveServer) {
      if (c.vpnGateServers.isNotEmpty) {
        await c.selectVpnGateServer(c.vpnGateServers.first);
      } else {
        widget.onOpenServers();
        return;
      }
    }

    final err = await c.connect();
    if (!mounted || err == null) return;
    if (err == 'denied') {
      _showSnack(s.stageLabel(VPNStage.denied), isError: true);
    } else if (err == 'no_profile') {
      widget.onOpenServers();
    } else {
      _showSnack(err, isError: true);
    }
  }

  Future<void> _quickImportFile() async {
    final s = widget.strings;
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.any,
        dialogTitle: s.pickAnotherFile,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: false);
      if (!mounted) return;
      final saved = await showAddOrEditProfileSheet(
        context,
        controller: widget.controller,
        strings: s,
        initialConfig: text,
        initialFileName: picked.name,
      );
      if (saved != null && mounted) _showSnack(s.configSaved);
    } catch (_) {
      if (mounted) _showSnack(s.fileImportError, isError: true);
    }
  }

  Future<void> _openPasteConfig() async {
    final s = widget.strings;
    final saved = await showAddOrEditProfileSheet(
      context,
      controller: widget.controller,
      strings: s,
    );
    if (saved != null && mounted) _showSnack(s.configSaved);
  }

  Future<void> _openTimerSheet() async {
    final selected = await showAutoDisconnectTimerSheet(
      context,
      strings: widget.strings,
      currentMinutes: widget.controller.settings.autoDisconnectMinutes,
    );
    if (selected != null) {
      await widget.controller.updateSettings(
        widget.controller.settings.copyWith(autoDisconnectMinutes: selected),
      );
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : null,
      ),
    );
  }

  String _formatCountdown(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = widget.strings;
    final cs = Theme.of(context).colorScheme;
    final stage = c.stage;
    final connected = stage.isConnected;
    final connecting = stage.isConnecting;
    final hasError = stage == VPNStage.error ||
        stage == VPNStage.auth_failed ||
        stage == VPNStage.denied;

    final accentColor = connected
        ? AppTheme.emerald
        : connecting
            ? AppTheme.amber
            : hasError
                ? AppTheme.danger
                : cs.primary;

    final activeProfile = c.activeProfile;
    final status = c.status;
    final bytesIn = int.tryParse(status.byteIn ?? '0') ?? 0;
    final bytesOut = int.tryParse(status.byteOut ?? '0') ?? 0;
    final remaining = c.remainingSession;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.emerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  color: AppTheme.emerald,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.appName,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                    ),
                    Text(
                      s.appTagline,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_rounded, size: 13, color: cs.primary),
                    const SizedBox(width: 5),
                    Text(
                      s.encryptedBadge,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),

          // Big Connect Button with pulsing halo
          Center(
            child: _PowerButton(
              animation: _pulseCtrl,
              accentColor: accentColor,
              connected: connected,
              connecting: connecting,
              busy: c.isBusy,
              onTap: _onToggleConnection,
            ),
          ),
          const SizedBox(height: 22),

          // Status Pill + Duration
          Center(
            child: Column(
              children: [
                Text(
                  s.stageLabel(stage),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: connected
                            ? AppTheme.emerald
                            : hasError
                                ? AppTheme.danger
                                : cs.onSurface,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  connected
                      ? (status.duration ?? '00:00:00')
                      : connecting
                          ? s.tapToCancel
                          : s.tapToConnect,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontFeatures: connected
                            ? const [FontFeature.tabularFigures()]
                            : null,
                        fontWeight: connected ? FontWeight.w600 : FontWeight.normal,
                      ),
                ),
                if (connected && remaining != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined, size: 14, color: AppTheme.amber),
                        const SizedBox(width: 5),
                        Text(
                          '${s.remaining}: ${_formatCountdown(remaining)}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppTheme.amber,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (c.lastError != null && hasError) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      c.lastError!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.danger,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 26),

          // Live traffic stats row
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.arrow_downward_rounded,
                  iconColor: AppTheme.emerald,
                  label: s.download,
                  value: s.formatSpeed(connected ? (status.speedIn ?? 0) : 0),
                  subvalue: s.formatBytes(connected ? bytesIn : 0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.arrow_upward_rounded,
                  iconColor: const Color(0xFF0EA5E9),
                  label: s.upload,
                  value: s.formatSpeed(connected ? (status.speedOut ?? 0) : 0),
                  subvalue: s.formatBytes(connected ? bytesOut : 0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Active server card (VPN Gate OR private .ovpn profile) or loading/empty state
          if (c.isUsingVpnGate && c.selectedVpnGateServer != null)
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onOpenServers,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Text(
                        c.selectedVpnGateServer!.flagEmoji,
                        style: const TextStyle(fontSize: 32),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.freeBadge,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppTheme.emerald,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c.selectedVpnGateServer!.countryLong,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${c.selectedVpnGateServer!.speedLabel}'
                              '${c.selectedVpnGateServer!.pingMs > 0 ? ' • ${c.selectedVpnGateServer!.pingMs} ms' : ''}'
                              ' • ${c.selectedVpnGateServer!.ip}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                    fontFamily: 'monospace',
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onOpenServers,
                        child: Text(s.switchServer),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (activeProfile != null)
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onOpenServers,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.dns_rounded, color: cs.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.activeServer,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              activeProfile.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${activeProfile.remoteHost}:${activeProfile.port} • ${activeProfile.protocol}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                    fontFamily: 'monospace',
                                  ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onOpenServers,
                        child: Text(s.switchServer),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (c.isFetchingServers)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppTheme.emerald,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        s.fetchingAutoStatus,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Icon(Icons.public_rounded, size: 34, color: cs.primary),
                    const SizedBox(height: 8),
                    Text(
                      c.serversError != null ? s.serversLoadError : s.noServerTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.noServerSubtitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => c.fetchVpnGateServers(),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(s.tapRefreshServers),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _quickImportFile,
                            icon: const Icon(Icons.upload_file_outlined, size: 18),
                            label: Text(s.importFile),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _openPasteConfig,
                      icon: const Icon(Icons.content_paste_rounded, size: 16),
                      label: Text(s.pasteConfig),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),

          // Quick action tiles
          Row(
            children: [
              Expanded(
                child: _QuickTile(
                  icon: Icons.timer_outlined,
                  label: s.autoDisconnect,
                  value: s.formatTimerMinutes(c.settings.autoDisconnectMinutes),
                  onTap: _openTimerSheet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickTile(
                  icon: Icons.call_split_rounded,
                  label: s.splitTunnel,
                  value: c.settings.splitTunnelMode.name == 'all'
                      ? s.splitAll
                      : '${c.settings.selectedPackages.length}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SplitTunnelScreen(
                        controller: c,
                        strings: s,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickTile(
                  icon: Icons.gpp_good_outlined,
                  label: s.killSwitch,
                  value: 'VPN',
                  onTap: () async {
                    final ok = await c.openSystemVpnSettings();
                    if (!ok && mounted) {
                      _showSnack(s.openVpnSettingsFailed, isError: true);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PowerButton extends StatelessWidget {
  final AnimationController animation;
  final Color accentColor;
  final bool connected;
  final bool connecting;
  final bool busy;
  final VoidCallback onTap;

  const _PowerButton({
    required this.animation,
    required this.accentColor,
    required this.connected,
    required this.connecting,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        final pulse = connecting ? t : (connected ? 0.35 + (t < 0.5 ? t : 1 - t) * 0.3 : 0.0);
        return SizedBox(
          width: 210,
          height: 210,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer animated ring
              Container(
                width: 162 + pulse * 44,
                height: 162 + pulse * 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor.withValues(
                    alpha: connecting ? (1 - t) * 0.24 : (connected ? 0.12 : 0.05),
                  ),
                ),
              ),
              // Static soft halo
              Container(
                width: 174,
                height: 174,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accentColor.withValues(alpha: connected ? 0.45 : 0.2),
                    width: 2,
                  ),
                ),
              ),
              child!,
            ],
          ),
        );
      },
      child: Material(
        color: connected ? accentColor : cs.surface,
        elevation: connected ? 10 : 2,
        shadowColor: accentColor.withValues(alpha: 0.45),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: busy ? null : onTap,
          child: Container(
            width: 146,
            height: 146,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: connected
                  ? null
                  : Border.all(
                      color: accentColor.withValues(alpha: 0.35),
                      width: 2.5,
                    ),
            ),
            child: Center(
              child: busy || connecting
                  ? SizedBox(
                      width: 46,
                      height: 46,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        color: connected ? Colors.white : accentColor,
                      ),
                    )
                  : Icon(
                      Icons.power_settings_new_rounded,
                      size: 62,
                      color: connected ? Colors.white : accentColor,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String subvalue;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subvalue,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              subvalue,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            children: [
              Icon(icon, size: 22, color: cs.primary),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
