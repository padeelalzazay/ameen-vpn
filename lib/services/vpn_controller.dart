import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:openvpn_flutter/openvpn_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../models/app_settings.dart';
import '../models/vpn_profile.dart';
import 'secure_storage_service.dart';

class VpnController extends ChangeNotifier {
  static const _maxLogs = 500;
  static final _secretPattern = RegExp(
    r'(password|passphrase|auth-token|private-key-password)\s*[:=]\s*\S+',
    caseSensitive: false,
  );

  final SecureStorageService _storage = SecureStorageService();
  final _uuid = const Uuid();

  OpenVPN? _engine;
  StreamSubscription<VPNStage>? _stageSub;
  StreamSubscription<VpnStatus>? _statusSub;
  StreamSubscription<VpnLog>? _logSub;
  Timer? _countdownTimer;

  bool _loading = true;
  bool _engineReady = false;
  bool _busy = false;
  String? _lastError;
  DateTime? _sessionExpiresAt;
  Duration? _remainingSession;

  AppSettings _settings = const AppSettings();
  List<VpnProfileMeta> _profiles = [];
  VPNStage _stage = VPNStage.disconnected;
  VpnStatus _status = VpnStatus.empty();
  final List<VpnLog> _logs = [];

  bool get isLoading => _loading;
  bool get isBusy => _busy;
  AppSettings get settings => _settings;
  List<VpnProfileMeta> get profiles => List.unmodifiable(_profiles);
  VPNStage get stage => _stage;
  VpnStatus get status => _status;
  List<VpnLog> get logs => List.unmodifiable(_logs);
  String? get lastError => _lastError;
  Duration? get remainingSession => _remainingSession;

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

  Future<String?> connect({VpnProfileMeta? profile}) async {
    final target = profile ?? activeProfile;
    if (target == null) return 'no_profile';
    if (!_engineReady || _engine == null) {
      return 'engine_unavailable';
    }

    _busy = true;
    _lastError = null;
    notifyListeners();

    try {
      // Request notification permission politely on Android 13+
      final notifStatus = await Permission.notification.status;
      if (notifStatus.isDenied) {
        await Permission.notification.request();
      }

      if (_settings.activeProfileId != target.id) {
        _settings = _settings.copyWith(activeProfileId: target.id);
        await _storage.saveSettings(_settings);
      }

      final rawConfig = await _storage.loadConfig(target.id);
      if (rawConfig == null || rawConfig.trim().isEmpty) {
        _lastError = 'Missing encrypted configuration for ${target.name}';
        return _lastError;
      }

      final creds = await _storage.loadCredentials(target.id);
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
        target.name,
        username: creds.username.isEmpty ? null : creds.username,
        password: creds.password.isEmpty ? null : creds.password,
        privateKeyPassword: creds.privateKeyPassword.isEmpty ? null : creds.privateKeyPassword,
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
      _settings = _settings.copyWith(activeProfileId: id);
      await _storage.saveSettings(_settings);
    }

    notifyListeners();
    return meta;
  }

  Future<String?> getProfileConfig(String id) => _storage.loadConfig(id);
  Future<VpnCredentials> getProfileCredentials(String id) =>
      _storage.loadCredentials(id);

  Future<void> selectActiveProfile(String id) async {
    _settings = _settings.copyWith(activeProfileId: id);
    await _storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<void> deleteProfile(String id) async {
    if (_settings.activeProfileId == id &&
        (_stage.isConnected || _stage.isConnecting)) {
      await disconnect();
    }
    await _storage.deleteProfileSecrets(id);
    _profiles = _profiles.where((p) => p.id != id).toList();
    await _storage.saveProfilesMeta(_profiles);

    if (_settings.activeProfileId == id) {
      _settings = _profiles.isEmpty
          ? _settings.copyWith(clearActiveProfile: true)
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
