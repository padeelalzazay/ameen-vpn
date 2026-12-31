import 'package:material_ui/material_ui.dart';

import '../core/app_strings.dart';
import '../services/vpn_controller.dart';
import 'home_tab.dart';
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
  // Default to the center Connect tab (0: Servers, 1: Connect, 2: Settings).
  int _tabIndex = 1;

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final c = widget.controller;

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          ServersTab(
            controller: c,
            strings: s,
            onConnectedNavigateHome: () => setState(() => _tabIndex = 1),
          ),
          HomeTab(
            controller: c,
            strings: s,
            onOpenServers: () => setState(() => _tabIndex = 0),
          ),
          SettingsTab(controller: c, strings: s),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.public_outlined),
            selectedIcon: const Icon(Icons.public_rounded),
            label: s.navServers,
          ),
          NavigationDestination(
            icon: const Icon(Icons.shield_outlined),
            selectedIcon: const Icon(Icons.shield_rounded),
            label: s.navHome,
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
