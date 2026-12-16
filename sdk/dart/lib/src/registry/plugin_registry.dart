import '../models/error_object.dart';
import '../models/plugin_manifest.dart';

enum PluginLifecycleState {
  unregistered,
  registered,
  active,
  suspended,
  disposed
}

class RegisteredPlugin {
  final PluginManifest manifest;
  PluginLifecycleState state;

  RegisteredPlugin(
      {required this.manifest, this.state = PluginLifecycleState.registered});
}

class PluginRegistry {
  static const allowedPermissions = {
    'network:approved_domains',
    'storage:plugin_cache',
    'catalog:read',
    'metadata:read',
    'playback:request',
    'download:request',
  };

  final Map<String, RegisteredPlugin> _plugins = {};

  SdkResult<void> register(PluginManifest manifest) {
    if (_plugins.containsKey(manifest.id)) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.validationError,
        message: 'Duplicate plugin id: ${manifest.id}',
      ));
    }
    for (final perm in manifest.permissions) {
      if (!allowedPermissions.contains(perm)) {
        return SdkFailure(SdkError(
          code: SdkErrorCode.securityError,
          message: 'Unsupported permission "$perm" in plugin ${manifest.id}',
        ));
      }
    }
    if (manifest.sha256.length != 64) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.securityError,
        message: 'Invalid SHA-256 integrity digest in plugin ${manifest.id}',
      ));
    }
    _plugins[manifest.id] = RegisteredPlugin(manifest: manifest);
    return const SdkSuccess(null);
  }

  RegisteredPlugin? getPlugin(String id) => _plugins[id];
  List<RegisteredPlugin> get all => List.unmodifiable(_plugins.values);

  void unregister(String id) {
    final p = _plugins.remove(id);
    if (p != null) p.state = PluginLifecycleState.disposed;
  }
}
