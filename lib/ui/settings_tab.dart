import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../core/app_theme.dart';
import '../services/vpn_controller.dart';
import 'logs_tab.dart';
import 'split_tunnel_screen.dart';
import 'widgets/timer_sheet.dart';

class SettingsTab extends StatelessWidget {
  final VpnController controller;
  final AppStrings strings;

  const SettingsTab({
    super.key,
    required this.controller,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final cs = Theme.of(context).colorScheme;
    final settings = controller.settings;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            s.settingsTitle,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _SectionHeader(s.sectionAppearance),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.palette_outlined, size: 20, color: cs.primary),
                        const SizedBox(width: 10),
                        Text(
                          s.themeTitle,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text(s.themeSystem),
                            icon: const Icon(Icons.brightness_auto_outlined, size: 16),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text(s.themeDark),
                            icon: const Icon(Icons.dark_mode_outlined, size: 16),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text(s.themeLight),
                            icon: const Icon(Icons.light_mode_outlined, size: 16),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (selection) {
                          controller.updateSettings(
                            settings.copyWith(themeMode: selection.first),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.language_rounded, size: 20, color: cs.primary),
                        const SizedBox(width: 10),
                        Text(
                          s.languageTitle,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(value: 'system', label: Text(s.langSystem)),
                          const ButtonSegment(value: 'ar', label: Text('العربية')),
                          const ButtonSegment(value: 'en', label: Text('English')),
                        ],
                        selected: {settings.languageCode},
                        onSelectionChanged: (selection) {
                          controller.updateSettings(
                            settings.copyWith(languageCode: selection.first),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            _SectionHeader(s.sectionSecurity),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.call_split_rounded, color: cs.primary),
                    title: Text(s.splitTunnelTitle),
                    subtitle: Text(
                      s.splitSummary(
                        settings.splitTunnelMode.name,
                        settings.selectedPackages.length,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SplitTunnelScreen(
                          controller: controller,
                          strings: s,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.gpp_good_outlined, color: cs.primary),
                    title: Text(s.killSwitchTitle),
                    subtitle: Text(s.killSwitchSubtitle),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () async {
                      final ok = await controller.openSystemVpnSettings();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(s.openVpnSettingsFailed),
                            backgroundColor: AppTheme.danger,
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.timer_outlined, color: cs.primary),
                    title: Text(s.defaultTimerTitle),
                    subtitle: Text(s.formatTimerMinutes(settings.autoDisconnectMinutes)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final picked = await showAutoDisconnectTimerSheet(
                        context,
                        strings: s,
                        currentMinutes: settings.autoDisconnectMinutes,
                      );
                      if (picked != null) {
                        await controller.updateSettings(
                          settings.copyWith(autoDisconnectMinutes: picked),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(Icons.exit_to_app_rounded, color: cs.primary),
                    title: Text(s.disconnectOnCloseTitle),
                    subtitle: Text(s.disconnectOnCloseSubtitle),
                    value: settings.disconnectOnTaskRemoved,
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(disconnectOnTaskRemoved: value),
                        reinitEngine: true,
                      );
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(Icons.speed_rounded, color: cs.primary),
                    title: Text(s.trafficNotifTitle),
                    subtitle: Text(s.trafficNotifSubtitle),
                    value: settings.showTrafficInNotification,
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(showTrafficInNotification: value),
                        reinitEngine: true,
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.terminal_rounded, color: cs.primary),
                    title: Text(s.logsTitle),
                    subtitle: Text(s.logsSettingsSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LogsScreen(
                          controller: controller,
                          strings: s,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            _SectionHeader(s.sectionAbout),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.shield_rounded, color: cs.primary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          s.engineInfoTitle,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.engineInfoValue,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                            color: cs.onSurfaceVariant,
                          ),
                    ),
                    const Divider(height: 22),
                    Text(
                      s.privacyTitle,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.privacyValue,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            height: 1.45,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.noteClientOnly,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            height: 1.45,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
