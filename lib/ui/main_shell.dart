import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../services/vpn_controller.dart';
import 'home_tab.dart';
import 'logs_tab.dart';
import 'servers_tab.dart';
import 'settings_tab.dart';

class MainShell extends StatefulWidget {
  final VpnController controller;
  final AppStrings strings;

  const MainShell({
    super.key,
    required this.controller,
    required this.strings,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final c = widget.controller;

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          HomeTab(
            controller: c,
            strings: s,
            onOpenServers: () => setState(() => _tabIndex = 1),
          ),
          ServersTab(
            controller: c,
            strings: s,
            onConnectedNavigateHome: () => setState(() => _tabIndex = 0),
          ),
          LogsTab(controller: c, strings: s),
          SettingsTab(controller: c, strings: s),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.shield_outlined),
            selectedIcon: const Icon(Icons.shield_rounded),
            label: s.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.dns_outlined),
            selectedIcon: const Icon(Icons.dns_rounded),
            label: s.navServers,
          ),
          NavigationDestination(
            icon: const Icon(Icons.terminal_outlined),
            selectedIcon: const Icon(Icons.terminal_rounded),
            label: s.navLogs,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: s.navSettings,
          ),
        ],
      ),
    );
  }
}
