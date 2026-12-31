import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ameen_vpn/core/app_strings.dart';
import 'package:ameen_vpn/models/app_settings.dart';
import 'package:ameen_vpn/models/vpn_profile.dart';
import 'package:ameen_vpn/models/vpngate_server.dart';
import 'package:ameen_vpn/services/vpngate_service.dart';

void main() {
  group('OvpnParser', () {
    test('rejects empty config', () {
      final info = OvpnParser.parse('   ');
      expect(info.isValid, isFalse);
      expect(info.errorKey, 'empty');
    });

    test('rejects config without remote directive', () {
      final info = OvpnParser.parse('client\ndev tun\nauth-user-pass\n');
      expect(info.isValid, isFalse);
      expect(info.errorKey, 'no_remote');
    });

    test('rejects config with neither client cert nor auth-user-pass', () {
      final info = OvpnParser.parse('client\nremote vpn.example.com 1194 udp\n');
      expect(info.isValid, isFalse);
      expect(info.errorKey, 'no_auth_or_cert');
    });

    test('parses valid config with auth-user-pass and data-ciphers', () {
      const cfg = '''
client
dev tun
proto tcp
remote de.example.com 443
data-ciphers AES-256-GCM:AES-128-GCM
auth-user-pass
''';
      final info = OvpnParser.parse(cfg);
      expect(info.isValid, isTrue);
      expect(info.remoteHost, 'de.example.com');
      expect(info.port, 443);
      expect(info.protocol, 'TCP');
      expect(info.cipher, 'AES-256-GCM');
      expect(info.requiresAuth, isTrue);
      expect(info.hasClientCert, isFalse);
    });

    test('detects embedded cert and encrypted private key', () {
      const cfg = '''
client
remote nl.example.com 1194 udp
<cert>
-----BEGIN CERTIFICATE-----
ABC
-----END CERTIFICATE-----
</cert>
<key>
-----BEGIN ENCRYPTED PRIVATE KEY-----
XYZ
-----END ENCRYPTED PRIVATE KEY-----
</key>
''';
      final info = OvpnParser.parse(cfg);
      expect(info.isValid, isTrue);
      expect(info.hasClientCert, isTrue);
      expect(info.hasEncryptedKey, isTrue);
    });

    test('suggests clean name from filename', () {
      const info = OvpnParsedInfo(remoteHost: 'de.example.com', protocol: 'UDP');
      expect(OvpnParser.suggestName('germany_fast-udp.ovpn', info), 'germany fast udp');
      expect(OvpnParser.suggestName(null, info), 'de.example.com (UDP)');
    });
  });

  group('VpnGateService & VpnGateServer', () {
    test('parses VPN Gate CSV sorted by fastest speed and deduplicates IPs', () {
      const sampleCsv = '''
*vpn_servers
#HostName,IP,Score,Ping,Speed,CountryLong,CountryShort,NumVpnSessions,Uptime,TotalUsers,TotalTraffic,LogType,Operator,Message,OpenVPN_ConfigData_Base64
slow-jp,1.1.1.1,100,40,12500000,Japan,JP,10,5000,100,500,2weeks,Univ,,YWJj
fast-us,2.2.2.2,200,20,250000000,United States,US,50,9000,300,800,2weeks,Op,,ZGVm
dup-us,2.2.2.2,150,25,100000000,United States,US,5,1000,10,50,2weeks,Op,,Z2hp
*
''';
      final list = VpnGateService.parseCsv(sampleCsv);
      expect(list.length, 2);
      expect(list.first.countryShort, 'US');
      expect(list.first.ip, '2.2.2.2');
      expect(list.first.speedLabel, '250 Mbps');
      expect(list.first.flagEmoji, '🇺🇸');
      expect(list[1].countryShort, 'JP');
      expect(list[1].speedLabel, '12.5 Mbps');
      expect(list[1].flagEmoji, '🇯🇵');
    });

    test('patches legacy cipher configs for OpenVPN 2.7', () {
      const oldCfg = 'client\nremote 1.2.3.4 443\ncipher BF-CBC\n';
      final patched = VpnGateServer.ensureOpenVpn27Compat(oldCfg);
      expect(patched, contains('data-ciphers-fallback BF-CBC'));
      expect(patched, contains('providers legacy default'));
    });

    test('keeps modern data-ciphers configs unchanged', () {
      const modernCfg = 'client\nremote 1.2.3.4 443\ndata-ciphers AES-128-CBC\n';
      expect(VpnGateServer.ensureOpenVpn27Compat(modernCfg), modernCfg.trim());
    });
  });

  group('AppSettings auto language', () {
    test('resolves system language automatically', () {
      const s = AppSettings(); // defaults to 'system'
      expect(s.resolveIsArabic(const Locale('ar', 'YE')), isTrue);
      expect(s.resolveIsArabic(const Locale('en', 'US')), isFalse);
      expect(s.copyWith(languageCode: 'ar').resolveIsArabic(const Locale('en')), isTrue);
      expect(s.copyWith(languageCode: 'en').resolveIsArabic(const Locale('ar')), isFalse);
    });
  });

  group('AppStrings formatters', () {
    test('formats bytes and speeds cleanly', () {
      const ar = AppStrings(true);
      expect(ar.formatBytes(512), '512 B');
      expect(ar.formatBytes(2048), '2.0 KB');
      expect(ar.formatBytes(2 * 1024 * 1024), '2.00 MB');
      expect(ar.formatSpeed(1024), '1.0 KB/s');
    });

    test('formats auto-disconnect timer in Arabic and English', () {
      const ar = AppStrings(true);
      const en = AppStrings(false);
      expect(ar.formatTimerMinutes(0), 'معطّل');
      expect(ar.formatTimerMinutes(30), '30د');
      expect(ar.formatTimerMinutes(120), '2س');
      expect(en.formatTimerMinutes(0), 'Off');
      expect(en.formatTimerMinutes(60), '1h');
    });
  });
}
