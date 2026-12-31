import 'dart:convert';

class VpnGateServer {
  final String hostName;
  final String ip;
  final int score;
  final int pingMs;
  final int speedBps;
  final String countryLong;
  final String countryShort;
  final int numSessions;
  final int uptimeMs;
  final String operatorName;
  final String configBase64;

  const VpnGateServer({
    required this.hostName,
    required this.ip,
    required this.score,
    required this.pingMs,
    required this.speedBps,
    required this.countryLong,
    required this.countryShort,
    required this.numSessions,
    required this.uptimeMs,
    required this.operatorName,
    required this.configBase64,
  });

  String get id => 'vpngate_$ip';

  double get speedMbps => speedBps / 1000000.0;

  String get speedLabel {
    if (speedMbps >= 100) return '${speedMbps.toStringAsFixed(0)} Mbps';
    if (speedMbps >= 10) return '${speedMbps.toStringAsFixed(1)} Mbps';
    return '${speedMbps.toStringAsFixed(2)} Mbps';
  }

  String get flagEmoji => countryCodeToFlag(countryShort);

  String get displayName =>
      countryLong.isNotEmpty ? '$flagEmoji $countryLong ($ip)' : ip;

  String decodeOvpnConfig() {
    final normalized = configBase64.replaceAll(RegExp(r'\s+'), '');
    final decoded = utf8.decode(base64.decode(normalized), allowMalformed: true);
    return ensureOpenVpn27Compat(decoded);
  }

  static String countryCodeToFlag(String code) {
    final upper = code.trim().toUpperCase();
    if (upper.length != 2) return '🌐';
    final a = upper.codeUnitAt(0);
    final b = upper.codeUnitAt(1);
    if (a < 0x41 || a > 0x5A || b < 0x41 || b > 0x5A) return '🌐';
    return String.fromCharCodes([0x1F1E6 + (a - 0x41), 0x1F1E6 + (b - 0x41)]);
  }

  /// Ensures older VPN Gate configs (e.g. legacy CBC/BF-CBC) connect reliably
  /// on OpenVPN 2.7 + OpenSSL 3.5 without altering modern configs.
  static String ensureOpenVpn27Compat(String raw) {
    final lower = raw.toLowerCase();
    final hasDataCiphers = RegExp(r'^\s*data-ciphers\s+', multiLine: true).hasMatch(lower);
    final hasCipher = RegExp(r'^\s*cipher\s+', multiLine: true).hasMatch(lower);

    final additions = <String>[];
    if (!hasDataCiphers && !hasCipher) {
      additions.add('data-ciphers AES-256-GCM:AES-128-GCM:AES-128-CBC:BF-CBC');
      additions.add('data-ciphers-fallback BF-CBC');
      additions.add('providers legacy default');
    } else if (!hasDataCiphers && hasCipher) {
      final match = RegExp(r'^\s*cipher\s+(\S+)', multiLine: true, caseSensitive: false)
          .firstMatch(raw);
      final cipher = match?.group(1);
      if (cipher != null) {
        additions.add('data-ciphers AES-256-GCM:AES-128-GCM:$cipher');
        additions.add('data-ciphers-fallback $cipher');
        if (cipher.toUpperCase().contains('BF-CBC')) {
          additions.add('providers legacy default');
        }
      }
    }

    if (additions.isEmpty) return raw.trim();
    return '${raw.trim()}\n${additions.join('\n')}\n';
  }

  Map<String, dynamic> toJson() => {
        'hostName': hostName,
        'ip': ip,
        'score': score,
        'pingMs': pingMs,
        'speedBps': speedBps,
        'countryLong': countryLong,
        'countryShort': countryShort,
        'numSessions': numSessions,
        'uptimeMs': uptimeMs,
        'operatorName': operatorName,
        'configBase64': configBase64,
      };

  factory VpnGateServer.fromJson(Map<String, dynamic> json) {
    return VpnGateServer(
      hostName: json['hostName'] as String? ?? '',
      ip: json['ip'] as String? ?? '',
      score: (json['score'] as num?)?.toInt() ?? 0,
      pingMs: (json['pingMs'] as num?)?.toInt() ?? 0,
      speedBps: (json['speedBps'] as num?)?.toInt() ?? 0,
      countryLong: json['countryLong'] as String? ?? '',
      countryShort: json['countryShort'] as String? ?? '',
      numSessions: (json['numSessions'] as num?)?.toInt() ?? 0,
      uptimeMs: (json['uptimeMs'] as num?)?.toInt() ?? 0,
      operatorName: json['operatorName'] as String? ?? '',
      configBase64: json['configBase64'] as String? ?? '',
    );
  }
}
