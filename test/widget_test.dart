import 'package:flutter_test/flutter_test.dart';

import 'package:ameen_vpn/core/app_strings.dart';
import 'package:ameen_vpn/models/vpn_profile.dart';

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
