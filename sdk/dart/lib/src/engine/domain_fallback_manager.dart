import '../security/permission_guard.dart';
import '../security/url_security_validator.dart';

class DomainFallbackManager {
  final Map<String, DateTime> _cooldownUntil = {};
  final Duration defaultCooldown;

  DomainFallbackManager({this.defaultCooldown = const Duration(minutes: 5)});

  void markUnhealthy(String domain, {Duration? cooldown, DateTime? now}) {
    final clean = domain.trim().toLowerCase();
    final ref = now ?? DateTime.now().toUtc();
    _cooldownUntil[clean] = ref.add(cooldown ?? defaultCooldown);
  }

  bool isInCooldown(String domain, {DateTime? now}) {
    final clean = domain.trim().toLowerCase();
    final until = _cooldownUntil[clean];
    if (until == null) {
      return false;
    }
    final ref = now ?? DateTime.now().toUtc();
    if (!ref.isBefore(until)) {
      _cooldownUntil.remove(clean);
      return false;
    }
    return true;
  }

  String? selectHealthyBaseUrl(
    List<String> candidateBaseUrls, {
    required List<String> approvedDomains,
    DateTime? now,
  }) {
    for (final url in candidateBaseUrls) {
      if (!UrlSecurityValidator.isUrlSafe(url)) {
        continue;
      }
      if (!PluginPermissionGuard.isDomainAllowed(url, approvedDomains)) {
        continue;
      }
      final host = Uri.tryParse(url)?.host.toLowerCase();
      if (host == null || host.isEmpty || isInCooldown(host, now: now)) {
        continue;
      }
      return url;
    }
    return null;
  }
}
