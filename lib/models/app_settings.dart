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
  final String languageCode; // 'ar' or 'en'
  final SplitTunnelMode splitTunnelMode;
  final Set<String> selectedPackages;
  final int autoDisconnectMinutes; // 0 = disabled
  final bool disconnectOnTaskRemoved;
  final bool showTrafficInNotification;
  final String? activeProfileId;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'ar',
    this.splitTunnelMode = SplitTunnelMode.all,
    this.selectedPackages = const {},
    this.autoDisconnectMinutes = 0,
    this.disconnectOnTaskRemoved = false,
    this.showTrafficInNotification = true,
    this.activeProfileId,
  });

  bool get isArabic => languageCode == 'ar';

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
