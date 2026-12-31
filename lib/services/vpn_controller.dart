import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:openvpn_flutter/openvpn_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../models/app_settings.dart';
import '../models/vpn_profile.dart';
import '../models/vpngate_server.dart';
import 'secure_storage_service.dart';
import 'vpngate_service.dart';

class VpnController extends ChangeNotifier {
  static const _maxLogs = 500;
  static final _secretPattern = RegExp(
    r'(password|passphrase|auth-token|private-key-password)\s*[:=]\s*\S+',
    caseSensitive: false,
  );

  final SecureStorageService _storage = SecureStorageService();
  final VpnGateService _vpnGateService = VpnGateService();
  final _uuid = const Uuid();

  OpenVPN? _engine;
  StreamSubscription<VPNStage>? _stageSub;
  StreamSubscription<VpnStatus>? _statusSub;
  StreamSubscription<VpnLog>? _logSub;
  Timer? _countdownTimer;

  bool _loading = true;
  bool _engineReady = false;
  bool _busy = false;
  bool _fetchingServers = false;
  String? _serversError;
  DateTime? _lastServersFetch;
  String? _lastError;
  DateTime? _sessionExpiresAt;
  Duration? _remainingSession;

  AppSettings _settings = const AppSettings();
  List<VpnProfileMeta> _profiles = [];
  List<VpnGateServer> _vpnGateServers = [];
  VpnGateServer? _selectedVpnGate;
  VPNStage _stage = VPNStage.disconnected;
  VpnStatus _status = VpnStatus.empty();
  final List<VpnLog> _logs = [];

  bool get isLoading => _loading;
  bool get isBusy => _busy;
  bool get isFetchingServers => _fetchingServers;
  String? get serversError => _serversError;
  DateTime? get lastServersFetch => _lastServersFetch;
  AppSettings get settings => _settings;
  List<VpnProfileMeta> get profiles => List.unmodifiable(_profiles);
  List<VpnGateServer> get vpnGateServers => List.unmodifiable(_vpnGateServers);
  VpnGateServer? get selectedVpnGateServer => _selectedVpnGate;
  VPNStage get stage => _stage;
  VpnStatus get status => _status;
  List<VpnLog> get logs => List.unmodifiable(_logs);
  String? get lastError => _lastError;
  Duration? get remainingSession => _remainingSession;

  bool get hasActiveServer => activeProfile != null || _selectedVpnGate != null;

  bool get isUsingVpnGate =>
      (_settings.useVpnGateActive && _selectedVpnGate != null) ||
      (activeProfile == null && _selectedVpnGate != null);

  VpnProfileMeta? get activeProfile {
    if (_profiles.isEmpty) return null;
    final id = _settings.activeProfileId;
    if (id != null) {
      for (final p in _profiles) {
        if (p.id == id) return p;
      }
    }
    return _profiles.first;
  }

  Future<void> init() async {
    try {
      _settings = await _storage.loadSettings();
      _profiles = await _storage.loadProfilesMeta();
      _selectedVpnGate = await _storage.loadSelectedVpnGateServer();
      if (_profiles.isNotEmpty &&
          (_settings.activeProfileId == null ||
              !_profiles.any((p) => p.id == _settings.activeProfileId))) {
        _settings = _settings.copyWith(activeProfileId: _profiles.first.id);
        await _storage.saveSettings(_settings);
      }
    } catch (e) {
      _appendLocalLog(VpnLogLevel.error, 'Failed to load local storage: $e');
    }

    await _initEngine();
    _loading = false;
    notifyListeners();

    // Auto-fetch live VPN Gate servers in background without blocking startup.
    unawaited(fetchVpnGateServers());
  }

  Future<void> fetchVpnGateServers() async {
    if (_fetchingServers) return;
    _fetchingServers = true;
    _serversError = null;
    notifyListeners();

    try {
      final list = await _vpnGateService.fetchServers();
      _vpnGateServers = list;
      _lastServersFetch = DateTime.now();
      _serversError = null;
      _appendLocalLog(
        VpnLogLevel.info,
        'Loaded ${list.length} servers from vpngate.net',
      );

      // Auto-select the fastest server on first run if user has no saved server yet.
      if (list.isNotEmpty && _selectedVpnGate == null && _profiles.isEmpty) {
        _selectedVpnGate = list.first;
        _settings = _settings.copyWith(useVpnGateActive: true);
        await _storage.saveSelectedVpnGateServer(_selectedVpnGate);
        await _storage.saveSettings(_settings);
      }
    } catch (e) {
      _serversError = e.toString();
      _appendLocalLog(VpnLogLevel.warning, 'VPN Gate fetch failed: $e');
    } finally {
      _fetchingServers = false;
      notifyListeners();
    }
  }

  Future<void> selectVpnGateServer(VpnGateServer server) async {
    _selectedVpnGate = server;
    _settings = _settings.copyWith(useVpnGateActive: true);
    await _storage.saveSelectedVpnGateServer(server);
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<VpnProfileMeta> saveVpnGateAsProfile(VpnGateServer server) async {
    final config = server.decodeOvpnConfig();
    final parsed = OvpnParser.parse(config);
    return saveProfile(
      name: '${server.flagEmoji} ${server.countryLong} (${server.ip})',
      config: config,
      parsed: parsed,
      credentials: const VpnCredentials(username: 'vpn', password: 'vpn'),
    );
  }

  Future<void> _initEngine() async {
    _disposeEngineListeners();
    _engine = OpenVPN(
      onVpnStageChanged: (stage, _) => _onStageChanged(stage),
      onVpnStatusChanged: (status) {
        if (status != null) {
          _status = status;
          notifyListeners();
        }
      },
    );

    try {
      await _engine!.initialize(
        showTrafficInNotification: _settings.showTrafficInNotification,
        disconnectOnTaskRemoved: _settings.disconnectOnTaskRemoved,
        lastStage: (stage) {
          _stage = stage;
          notifyListeners();
        },
        lastStatus: (status) {
          _status = status;
          notifyListeners();
        },
      );
      _engineReady = true;

      _stageSub = _engine!.stageStream.listen(_onStageChanged);
      _statusSub = _engine!.statusStream.listen((s) {
        _status = s;
        notifyListeners();
      });
      _logSub = _engine!.logStream.listen(_onEngineLog);

      final existingLogs = await _engine!.getLogs();
      for (final entry in existingLogs.reversed.take(_maxLogs).toList().reversed) {
        _logs.add(_sanitizeLog(entry));
      }
    } catch (e) {
      _engineReady = false;
      _appendLocalLog(VpnLogLevel.error, 'OpenVPN engine init failed: $e');
    }
  }

  void _onStageChanged(VPNStage nextStage) {
    _stage = nextStage;
    if (nextStage.isConnected) {
      _lastError = null;
      _startCountdownIfNeeded();
    } else if (nextStage.isDisconnected) {
      _stopCountdown();
      _status = VpnStatus.empty();
      if (nextStage == VPNStage.error || nextStage == VPNStage.auth_failed) {
        _fetchLastError();
      }
    }
    notifyListeners();
  }

  Future<void> _fetchLastError() async {
    try {
      final err = await _engine?.lastError();
      if (err != null && err.trim().isNotEmpty) {
        _lastError = err.trim();
        notifyListeners();
      }
    } catch (_) {}
  }

  void _onEngineLog(VpnLog entry) {
    _logs.add(_sanitizeLog(entry));
    if (_logs.length > _maxLogs) {
      _logs.removeRange(0, _logs.length - _maxLogs);
    }
    notifyListeners();
  }

  VpnLog _sanitizeLog(VpnLog entry) {
    final cleaned = entry.message.replaceAllMapped(_secretPattern, (m) {
      return '${m.group(1)}: [redacted]';
    });
    return VpnLog(time: entry.time, level: entry.level, message: cleaned);
  }

  void _appendLocalLog(VpnLogLevel level, String message) {
    _logs.add(VpnLog(time: DateTime.now(), level: level, message: message));
    if (_logs.length > _maxLogs) {
      _logs.removeRange(0, _logs.length - _maxLogs);
    }
  }

  void _startCountdownIfNeeded() {
    _countdownTimer?.cancel();
    if (_sessionExpiresAt == null) {
      _remainingSession = null;
      return;
    }
    void tick() {
      final diff = _sessionExpiresAt!.difference(DateTime.now());
      if (diff.isNegative) {
        _remainingSession = Duration.zero;
        _countdownTimer?.cancel();
      } else {
        _remainingSession = diff;
      }
      notifyListeners();
    }

    tick();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  void _stopCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _sessionExpiresAt = null;
    _remainingSession = null;
  }

  Future<String?> connect({
    VpnProfileMeta? profile,
    VpnGateServer? vpnGateServer,
  }) async {
    if (!_engineReady || _engine == null) {
      return 'engine_unavailable';
    }

    final useGate = vpnGateServer != null ||
        (profile == null && isUsingVpnGate);

    _busy = true;
    _lastError = null;
    notifyListeners();

    try {
      final notifStatus = await Permission.notification.status;
      if (notifStatus.isDenied) {
        await Permission.notification.request();
      }

      late final String configName;
      late final String rawConfig;
      String? username;
      String? password;
      String? privateKeyPassword;

      if (useGate) {
        final server = vpnGateServer ?? _selectedVpnGate;
        if (server == null) return 'no_profile';
        if (_selectedVpnGate?.ip != server.ip || !_settings.useVpnGateActive) {
          _selectedVpnGate = server;
          _settings = _settings.copyWith(useVpnGateActive: true);
          await _storage.saveSelectedVpnGateServer(server);
          await _storage.saveSettings(_settings);
        }
        configName = '${server.flagEmoji} ${server.countryLong}';
        rawConfig = server.decodeOvpnConfig();
        // Public VPN Gate servers accept vpn/vpn when auth-user-pass is requested.
        username = 'vpn';
        password = 'vpn';
      } else {
        final target = profile ?? activeProfile;
        if (target == null) return 'no_profile';
        if (_settings.activeProfileId != target.id || _settings.useVpnGateActive) {
          _settings = _settings.copyWith(
            activeProfileId: target.id,
            useVpnGateActive: false,
          );
          await _storage.saveSettings(_settings);
        }
        final storedConfig = await _storage.loadConfig(target.id);
        if (storedConfig == null || storedConfig.trim().isEmpty) {
          _lastError = 'Missing encrypted configuration for ${target.name}';
          return _lastError;
        }
        final creds = await _storage.loadCredentials(target.id);
        configName = target.name;
        rawConfig = VpnGateServer.ensureOpenVpn27Compat(storedConfig);
        username = creds.username.isEmpty ? null : creds.username;
        password = creds.password.isEmpty ? null : creds.password;
        privateKeyPassword =
            creds.privateKeyPassword.isEmpty ? null : creds.privateKeyPassword;
      }

      final expireAt = _settings.autoDisconnectMinutes > 0
          ? DateTime.now().add(Duration(minutes: _settings.autoDisconnectMinutes))
          : null;
      _sessionExpiresAt = expireAt;

      List<String>? allowedPackages;
      List<String>? bypassPackages;
      if (_settings.splitTunnelMode == SplitTunnelMode.allow &&
          _settings.selectedPackages.isNotEmpty) {
        allowedPackages = _settings.selectedPackages.toList();
      } else if (_settings.splitTunnelMode == SplitTunnelMode.bypass &&
          _settings.selectedPackages.isNotEmpty) {
        bypassPackages = _settings.selectedPackages.toList();
      }

      final started = await _engine!.connect(
        rawConfig,
        configName,
        username: username,
        password: password,
        privateKeyPassword: privateKeyPassword,
        allowedPackages: allowedPackages,
        bypassPackages: bypassPackages,
        expireAt: expireAt,
      );

      if (!started) {
        _stopCountdown();
        return 'denied';
      }
      _startCountdownIfNeeded();
      return null;
    } on PlatformException catch (e) {
      _stopCountdown();
      _lastError = e.message ?? e.code;
      _appendLocalLog(VpnLogLevel.error, 'Connect failed: $_lastError');
      return _lastError;
    } catch (e) {
      _stopCountdown();
      _lastError = e.toString();
      _appendLocalLog(VpnLogLevel.error, 'Connect failed: $_lastError');
      return _lastError;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    if (_engine == null) return;
    _busy = true;
    notifyListeners();
    try {
      await _engine!.disconnect();
      _stopCountdown();
      _status = VpnStatus.empty();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> openSystemVpnSettings() async {
    if (_engine == null) return false;
    return _engine!.openVpnSettings();
  }

  Future<void> clearLogs() async {
    _logs.clear();
    notifyListeners();
  }

  Future<VpnProfileMeta> saveProfile({
    String? existingId,
    required String name,
    required String config,
    required OvpnParsedInfo parsed,
    required VpnCredentials credentials,
  }) async {
    final id = existingId ?? _uuid.v4();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final meta = VpnProfileMeta(
      id: id,
      name: name.trim(),
      remoteHost: parsed.remoteHost,
      port: parsed.port,
      protocol: parsed.protocol,
      cipher: parsed.cipher,
      requiresAuth: parsed.requiresAuth,
      hasClientCert: parsed.hasClientCert,
      hasEncryptedKey: parsed.hasEncryptedKey,
      createdAtMs: existingId == null
          ? nowMs
          : (_profiles.firstWhere((p) => p.id == existingId).createdAtMs),
    );

    await _storage.saveConfig(id, config);
    await _storage.saveCredentials(id, credentials);

    final updated = List<VpnProfileMeta>.from(_profiles);
    final idx = updated.indexWhere((p) => p.id == id);
    if (idx >= 0) {
      updated[idx] = meta;
    } else {
      updated.insert(0, meta);
    }
    _profiles = updated;
    await _storage.saveProfilesMeta(_profiles);

    if (_settings.activeProfileId == null || existingId == null) {
      _settings = _settings.copyWith(
        activeProfileId: id,
        useVpnGateActive: false,
      );
      await _storage.saveSettings(_settings);
    }

    notifyListeners();
    return meta;
  }

  Future<String?> getProfileConfig(String id) => _storage.loadConfig(id);
  Future<VpnCredentials> getProfileCredentials(String id) =>
      _storage.loadCredentials(id);

  Future<void> selectActiveProfile(String id) async {
    _settings = _settings.copyWith(
      activeProfileId: id,
      useVpnGateActive: false,
    );
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<void> deleteProfile(String id) async {
    if (!_settings.useVpnGateActive &&
        _settings.activeProfileId == id &&
        (_stage.isConnected || _stage.isConnecting)) {
      await disconnect();
    }
    await _storage.deleteProfileSecrets(id);
    _profiles = _profiles.where((p) => p.id != id).toList();
    await _storage.saveProfilesMeta(_profiles);

    if (_settings.activeProfileId == id) {
      _settings = _profiles.isEmpty
          ? _settings.copyWith(
              clearActiveProfile: true,
              useVpnGateActive: _selectedVpnGate != null,
            )
          : _settings.copyWith(activeProfileId: _profiles.first.id);
      await _storage.saveSettings(_settings);
    }
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next, {bool reinitEngine = false}) async {
    _settings = next;
    await _storage.saveSettings(_settings);
    if (reinitEngine && _stage.isDisconnected) {
      await _initEngine();
    }
    notifyListeners();
  }

  void _disposeEngineListeners() {
    _stageSub?.cancel();
    _stageSub = null;
    _statusSub?.cancel();
    _statusSub = null;
    _logSub?.cancel();
    _logSub = null;
    _engine?.dispose();
    _engine = null;
  }

  @override
  void dispose() {
    _stopCountdown();
    _disposeEngineListeners();
    super.dispose();
  }
}
