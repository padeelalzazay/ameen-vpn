import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/vpn_profile.dart';
import '../models/vpngate_server.dart';

class SecureStorageService {
  static const _metaKey = 'ameen_profiles_meta_v1';
  static const _vpnGateActiveKey = 'ameen_vpngate_active_v1';
  static String _configKey(String id) => 'ameen_ovpn_cfg_$id';
  static String _credsKey(String id) => 'ameen_ovpn_cred_$id';

  static const _prefTheme = 'theme_mode';
  static const _prefLang = 'language_code';
  static const _prefSplitMode = 'split_tunnel_mode';
  static const _prefSplitPkgs = 'split_tunnel_packages';
  static const _prefTimer = 'auto_disconnect_minutes';
  static const _prefDisconnectOnClose = 'disconnect_on_task_removed';
  static const _prefTrafficNotif = 'show_traffic_notification';
  static const _prefActiveId = 'active_profile_id';
  static const _prefUseVpnGate = 'use_vpngate_active';

  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: true,
      migrateOnAlgorithmChange: true,
    ),
  );

  Future<List<VpnProfileMeta>> loadProfilesMeta() async {
    final raw = await _secure.read(key: _metaKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(VpnProfileMeta.fromJson)
        .toList();
  }

  Future<void> saveProfilesMeta(List<VpnProfileMeta> profiles) async {
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await _secure.write(key: _metaKey, value: encoded);
  }

  Future<String?> loadConfig(String profileId) {
    return _secure.read(key: _configKey(profileId));
  }

  Future<void> saveConfig(String profileId, String config) {
    return _secure.write(key: _configKey(profileId), value: config);
  }

  Future<VpnCredentials> loadCredentials(String profileId) async {
    final raw = await _secure.read(key: _credsKey(profileId));
    if (raw == null || raw.isEmpty) return const VpnCredentials();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return VpnCredentials.fromJson(decoded);
  }

  Future<void> saveCredentials(String profileId, VpnCredentials creds) {
    return _secure.write(key: _credsKey(profileId), value: jsonEncode(creds.toJson()));
  }

  Future<void> deleteProfileSecrets(String profileId) async {
    await _secure.delete(key: _configKey(profileId));
    await _secure.delete(key: _credsKey(profileId));
  }

  Future<VpnGateServer?> loadSelectedVpnGateServer() async {
    final raw = await _secure.read(key: _vpnGateActiveKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return VpnGateServer.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSelectedVpnGateServer(VpnGateServer? server) async {
    if (server == null) {
      await _secure.delete(key: _vpnGateActiveKey);
      return;
    }
    await _secure.write(key: _vpnGateActiveKey, value: jsonEncode(server.toJson()));
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString(_prefTheme) ?? 'system';
    final themeMode = switch (themeStr) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };
    return AppSettings(
      themeMode: themeMode,
      languageCode: prefs.getString(_prefLang) ?? 'system',
      splitTunnelMode: SplitTunnelMode.fromName(prefs.getString(_prefSplitMode)),
      selectedPackages: (prefs.getStringList(_prefSplitPkgs) ?? const []).toSet(),
      autoDisconnectMinutes: prefs.getInt(_prefTimer) ?? 0,
      disconnectOnTaskRemoved: prefs.getBool(_prefDisconnectOnClose) ?? false,
      showTrafficInNotification: prefs.getBool(_prefTrafficNotif) ?? true,
      activeProfileId: prefs.getString(_prefActiveId),
      useVpnGateActive: prefs.getBool(_prefUseVpnGate) ?? false,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTheme, settings.themeMode.name);
    await prefs.setString(_prefLang, settings.languageCode);
    await prefs.setString(_prefSplitMode, settings.splitTunnelMode.name);
    await prefs.setStringList(_prefSplitPkgs, settings.selectedPackages.toList()..sort());
    await prefs.setInt(_prefTimer, settings.autoDisconnectMinutes);
    await prefs.setBool(_prefDisconnectOnClose, settings.disconnectOnTaskRemoved);
    await prefs.setBool(_prefTrafficNotif, settings.showTrafficInNotification);
    await prefs.setBool(_prefUseVpnGate, settings.useVpnGateActive);
    if (settings.activeProfileId == null) {
      await prefs.remove(_prefActiveId);
    } else {
      await prefs.setString(_prefActiveId, settings.activeProfileId!);
    }
  }
}
