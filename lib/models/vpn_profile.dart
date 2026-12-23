class VpnProfileMeta {
  final String id;
  final String name;
  final String remoteHost;
  final int port;
  final String protocol;
  final String? cipher;
  final bool requiresAuth;
  final bool hasClientCert;
  final bool hasEncryptedKey;
  final int createdAtMs;

  const VpnProfileMeta({
    required this.id,
    required this.name,
    required this.remoteHost,
    required this.port,
    required this.protocol,
    this.cipher,
    required this.requiresAuth,
    required this.hasClientCert,
    required this.hasEncryptedKey,
    required this.createdAtMs,
  });

  VpnProfileMeta copyWith({
    String? name,
    String? remoteHost,
    int? port,
    String? protocol,
    String? cipher,
    bool? requiresAuth,
    bool? hasClientCert,
    bool? hasEncryptedKey,
  }) {
    return VpnProfileMeta(
      id: id,
      name: name ?? this.name,
      remoteHost: remoteHost ?? this.remoteHost,
      port: port ?? this.port,
      protocol: protocol ?? this.protocol,
      cipher: cipher ?? this.cipher,
      requiresAuth: requiresAuth ?? this.requiresAuth,
      hasClientCert: hasClientCert ?? this.hasClientCert,
      hasEncryptedKey: hasEncryptedKey ?? this.hasEncryptedKey,
      createdAtMs: createdAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'remoteHost': remoteHost,
        'port': port,
        'protocol': protocol,
        'cipher': cipher,
        'requiresAuth': requiresAuth,
        'hasClientCert': hasClientCert,
        'hasEncryptedKey': hasEncryptedKey,
        'createdAtMs': createdAtMs,
      };

  factory VpnProfileMeta.fromJson(Map<String, dynamic> json) {
    return VpnProfileMeta(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'OpenVPN Server',
      remoteHost: json['remoteHost'] as String? ?? 'unknown',
      port: (json['port'] as num?)?.toInt() ?? 1194,
      protocol: (json['protocol'] as String? ?? 'UDP').toUpperCase(),
      cipher: json['cipher'] as String?,
      requiresAuth: json['requiresAuth'] as bool? ?? false,
      hasClientCert: json['hasClientCert'] as bool? ?? false,
      hasEncryptedKey: json['hasEncryptedKey'] as bool? ?? false,
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class VpnCredentials {
  final String username;
  final String password;
  final String privateKeyPassword;

  const VpnCredentials({
    this.username = '',
    this.password = '',
    this.privateKeyPassword = '',
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        'password': password,
        'privateKeyPassword': privateKeyPassword,
      };

  factory VpnCredentials.fromJson(Map<String, dynamic> json) {
    return VpnCredentials(
      username: json['username'] as String? ?? '',
      password: json['password'] as String? ?? '',
      privateKeyPassword: json['privateKeyPassword'] as String? ?? '',
    );
  }
}

class OvpnParsedInfo {
  final String remoteHost;
  final int port;
  final String protocol;
  final String? cipher;
  final bool requiresAuth;
  final bool hasClientCert;
  final bool hasEncryptedKey;
  final String? errorKey; // 'empty', 'no_remote', 'no_auth_or_cert'

  const OvpnParsedInfo({
    this.remoteHost = '',
    this.port = 1194,
    this.protocol = 'UDP',
    this.cipher,
    this.requiresAuth = false,
    this.hasClientCert = false,
    this.hasEncryptedKey = false,
    this.errorKey,
  });

  bool get isValid => errorKey == null;
}

class OvpnParser {
  static OvpnParsedInfo parse(String rawConfig) {
    final content = rawConfig.trim();
    if (content.isEmpty) {
      return const OvpnParsedInfo(errorKey: 'empty');
    }

    String? remoteHost;
    int port = 1194;
    String protocol = 'UDP';
    String? cipher;
    bool requiresAuth = false;
    bool hasCertBlock = false;
    bool hasKeyBlock = false;
    bool hasPkcs12 = false;
    bool hasEncryptedKey = false;

    final lower = content.toLowerCase();
    hasCertBlock = lower.contains('<cert>') && lower.contains('</cert>');
    hasKeyBlock = lower.contains('<key>') && lower.contains('</key>');
    hasPkcs12 = lower.contains('<pkcs12>') && lower.contains('</pkcs12>');

    if (hasKeyBlock || hasPkcs12) {
      hasEncryptedKey = content.contains('ENCRYPTED') ||
          content.contains('Proc-Type: 4,ENCRYPTED');
    }

    for (final rawLine in content.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith(';')) continue;
      if (line.startsWith('<')) continue;

      final parts = line.split(RegExp(r'\s+'));
      final directive = parts.first.toLowerCase();

      if (directive == 'remote' && parts.length >= 2 && remoteHost == null) {
        remoteHost = parts[1];
        if (parts.length >= 3) {
          port = int.tryParse(parts[2]) ?? port;
        }
        if (parts.length >= 4) {
          protocol = parts[3].toUpperCase().startsWith('TCP') ? 'TCP' : 'UDP';
        }
      } else if (directive == 'proto' && parts.length >= 2) {
        protocol = parts[1].toUpperCase().startsWith('TCP') ? 'TCP' : 'UDP';
      } else if (directive == 'port' && parts.length >= 2) {
        port = int.tryParse(parts[1]) ?? port;
      } else if (directive == 'data-ciphers' && parts.length >= 2 && cipher == null) {
        cipher = parts[1].split(':').first;
      } else if (directive == 'cipher' && parts.length >= 2 && cipher == null) {
        cipher = parts[1];
      } else if (directive == 'auth-user-pass') {
        requiresAuth = true;
      } else if (directive == 'cert' && parts.length >= 2) {
        hasCertBlock = true;
      } else if (directive == 'key' && parts.length >= 2) {
        hasKeyBlock = true;
      } else if (directive == 'pkcs12' && parts.length >= 2) {
        hasPkcs12 = true;
      }
    }

    if (remoteHost == null || remoteHost.isEmpty) {
      return const OvpnParsedInfo(errorKey: 'no_remote');
    }

    final hasClientCert = (hasCertBlock && hasKeyBlock) || hasPkcs12;
    if (!hasClientCert && !requiresAuth) {
      return OvpnParsedInfo(
        remoteHost: remoteHost,
        port: port,
        protocol: protocol,
        cipher: cipher,
        requiresAuth: requiresAuth,
        hasClientCert: hasClientCert,
        hasEncryptedKey: hasEncryptedKey,
        errorKey: 'no_auth_or_cert',
      );
    }

    return OvpnParsedInfo(
      remoteHost: remoteHost,
      port: port,
      protocol: protocol,
      cipher: cipher,
      requiresAuth: requiresAuth,
      hasClientCert: hasClientCert,
      hasEncryptedKey: hasEncryptedKey,
    );
  }

  static String suggestName(String? fileName, OvpnParsedInfo info) {
    if (fileName != null && fileName.trim().isNotEmpty) {
      var clean = fileName.trim();
      clean = clean.replaceAll(RegExp(r'\.(ovpn|conf|txt)$', caseSensitive: false), '');
      clean = clean.replaceAll(RegExp(r'[_-]+'), ' ').trim();
      if (clean.isNotEmpty) return clean;
    }
    if (info.remoteHost.isNotEmpty) {
      return '${info.remoteHost} (${info.protocol})';
    }
    return 'OpenVPN Server';
  }
}
