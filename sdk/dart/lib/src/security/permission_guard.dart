import '../models/error_object.dart';
import '../models/plugin_manifest.dart';
import '../registry/plugin_registry.dart';

class PluginPermissionGuard {
  static SdkResult<void> validatePermissions(PluginManifest manifest) {
    for (final p in manifest.permissions) {
      if (!PluginRegistry.allowedPermissions.contains(p)) {
        return SdkFailure(SdkError(
          code: SdkErrorCode.securityError,
          message:
              'Unauthorized or unknown permission "$p" in plugin ${manifest.id}',
        ));
      }
    }
    return const SdkSuccess(null);
  }

  static SdkResult<void> requirePermission(
      PluginManifest manifest, String permission) {
    if (!manifest.permissions.contains(permission)) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.securityError,
        message:
            'Plugin "${manifest.id}" lacks required permission "$permission"',
      ));
    }
    return const SdkSuccess(null);
  }

  static bool isDomainAllowed(String url, List<String> allowedDomains) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    return allowedDomains.any((d) {
      final clean = d.toLowerCase();
      return host == clean || host.endsWith('.$clean');
    });
  }
}
