import 'dart:convert';
import 'dart:io';

import '../models/vpngate_server.dart';

class VpnGateService {
  static const apiUrl = 'https://www.vpngate.net/api/iphone/';

  Future<List<VpnGateServer>> fetchServers({
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(Uri.parse(apiUrl)).timeout(timeout);
      request.headers.set(HttpHeaders.userAgentHeader, 'AmeenVPN/1.1 (Android)');
      request.headers.set(HttpHeaders.acceptHeader, 'text/csv,text/plain,*/*');
      final response = await request.close().timeout(timeout);
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final body = await response.transform(utf8.decoder).join().timeout(timeout);
      return parseCsv(body);
    } finally {
      client.close(force: true);
    }
  }

  static List<VpnGateServer> parseCsv(String csv) {
    final servers = <VpnGateServer>[];
    final seenIps = <String>{};

    for (final rawLine in csv.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('*') || line.startsWith('#')) continue;

      final parts = line.split(',');
      if (parts.length < 15) continue;

      final ip = parts[1].trim();
      final b64 = parts[14].trim();
      if (ip.isEmpty || b64.isEmpty || !seenIps.add(ip)) continue;

      final speed = int.tryParse(parts[4].trim()) ?? 0;
      final ping = int.tryParse(parts[3].trim()) ?? 0;
      final score = int.tryParse(parts[2].trim()) ?? 0;
      final sessions = int.tryParse(parts[7].trim()) ?? 0;
      final uptime = int.tryParse(parts[8].trim()) ?? 0;

      servers.add(
        VpnGateServer(
          hostName: parts[0].trim(),
          ip: ip,
          score: score,
          pingMs: ping,
          speedBps: speed,
          countryLong: parts[5].trim(),
          countryShort: parts[6].trim().toUpperCase(),
          numSessions: sessions,
          uptimeMs: uptime,
          operatorName: parts[12].trim(),
          configBase64: b64,
        ),
      );
    }

    // Default sort: fastest speed first
    servers.sort((a, b) => b.speedBps.compareTo(a.speedBps));
    return servers;
  }
}
