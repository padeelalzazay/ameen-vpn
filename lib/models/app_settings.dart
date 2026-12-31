import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';

enum SplitTunnelMode {
  all,
  bypass,
  allow;

  static SplitTunnelMode fromName(String? name) {
    for (final mode in values) {
      if (mode.name == name) return mode;
    }
    return all;
  }
}

class AppSettings {
  final ThemeMode themeMode;
  final String languageCode; // 'system', 'ar', or 'en'
  final SplitTunnelMode splitTunnelMode;
  final Set<String> selectedPackages;
  final int autoDisconnectMinutes; // 0 = disabled
  final bool disconnectOnTaskRemoved;
  final bool showTrafficInNotification;
  final String? activeProfileId;
  final bool useVpnGateActive;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'system',
    this.splitTunnelMode = SplitTunnelMode.all,
    this.selectedPackages = const {},
    this.autoDisconnectMinutes = 0,
    this.disconnectOnTaskRemoved = false,
    this.showTrafficInNotification = true,
    this.activeProfileId,
    this.useVpnGateActive = false,
  });

  bool resolveIsArabic(Locale systemLocale) {
    if (languageCode == 'ar') return true;
    if (languageCode == 'en') return false;
    return systemLocale.languageCode.toLowerCase().startsWith('ar');
  }

  Locale resolveLocale(Locale systemLocale) {
    return Locale(resolveIsArabic(systemLocale) ? 'ar' : 'en');
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    SplitTunnelMode? splitTunnelMode,
    Set<String>? selectedPackages,
    int? autoDisconnectMinutes,
    bool? disconnectOnTaskRemoved,
    bool? showTrafficInNotification,
    String? activeProfileId,
    bool clearActiveProfile = false,
    bool? useVpnGateActive,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      splitTunnelMode: splitTunnelMode ?? this.splitTunnelMode,
      selectedPackages: selectedPackages ?? this.selectedPackages,
      autoDisconnectMinutes: autoDisconnectMinutes ?? this.autoDisconnectMinutes,
      disconnectOnTaskRemoved: disconnectOnTaskRemoved ?? this.disconnectOnTaskRemoved,
      showTrafficInNotification: showTrafficInNotification ?? this.showTrafficInNotification,
      activeProfileId: clearActiveProfile ? null : (activeProfileId ?? this.activeProfileId),
      useVpnGateActive: useVpnGateActive ?? this.useVpnGateActive,
    );
  }
}

class InstalledApp {
  final String packageName;
  final String label;
  final Uint8List? icon;

  const InstalledApp({
    required this.packageName,
    required this.label,
    this.icon,
  });
}
