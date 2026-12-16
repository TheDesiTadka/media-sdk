class UrlSecurityValidator {
  static const _blockedHosts = {
    'localhost',
    '127.0.0.1',
    '0.0.0.0',
    '::1',
    '169.254.169.254',
    'metadata.google.internal',
    'instance-data',
  };

  static bool isUrlSafe(String rawUrl) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    if (uri.scheme.toLowerCase() != 'https') return false;

    final host = uri.host.toLowerCase();
    if (host.isEmpty) return false;
    if (_blockedHosts.contains(host)) return false;
    if (host.endsWith('.local') ||
        host.endsWith('.internal') ||
        host.endsWith('.lan') ||
        host.endsWith('.home')) {
      return false;
    }

    if (_isPrivateIpv4Literal(host) || _isPrivateIpv6Literal(host)) {
      return false;
    }
    return true;
  }

  static bool _isPrivateIpv4Literal(String host) {
    final parts = host.split('.');
    if (parts.length != 4) return false;
    final octets = <int>[];
    for (final p in parts) {
      final v = int.tryParse(p);
      if (v == null || v < 0 || v > 255) return false;
      octets.add(v);
    }
    final b0 = octets[0];
    final b1 = octets[1];
    if (b0 == 10 || b0 == 127 || b0 == 0) return true;
    if (b0 == 172 && b1 >= 16 && b1 <= 31) return true;
    if (b0 == 192 && b1 == 168) return true;
    if (b0 == 169 && b1 == 254) return true;
    if (b0 == 100 && b1 >= 64 && b1 <= 127) return true;
    if (b0 >= 224) return true;
    return false;
  }

  static bool _isPrivateIpv6Literal(String host) {
    final clean = host.replaceAll('[', '').replaceAll(']', '').toLowerCase();
    if (!clean.contains(':')) return false;
    if (clean == '::1' || clean == '::') return true;
    if (clean.startsWith('fc') || clean.startsWith('fd')) {
      return true; // ULA fc00::/7
    }
    if (clean.startsWith('fe80')) return true; // Link-local
    if (clean.contains('::ffff:')) {
      final ipv4Part = clean.split('::ffff:').last;
      if (_isPrivateIpv4Literal(ipv4Part)) return true;
    }
    return false;
  }
}
