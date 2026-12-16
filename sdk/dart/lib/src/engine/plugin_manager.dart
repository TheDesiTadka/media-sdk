import '../core/semver.dart';
import '../lifecycle/lifecycle_manager.dart';
import '../models/error_object.dart';
import '../models/plugin_manifest.dart';
import '../registry/dependency_graph.dart';
import '../registry/plugin_registry.dart';
import '../security/permission_guard.dart';

class PluginManager {
  static const String currentSdkVersion = '0.1.0';
  static const String currentSpecVersion = '1.0.0';

  final PluginRegistry registry;
  final LifecycleManager lifecycleManager;
  final Map<String, Future<void> Function()> _disposers = {};

  PluginManager({
    PluginRegistry? registry,
    LifecycleManager? lifecycleManager,
  })  : registry = registry ?? PluginRegistry(),
        lifecycleManager = lifecycleManager ?? LifecycleManager();

  SdkResult<void> registerPlugin(PluginManifest manifest) {
    if (!SemVer.satisfies(currentSdkVersion, manifest.sdkCompatibility)) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.validationError,
        message:
            'Incompatible sdk_compatibility "${manifest.sdkCompatibility}" for SDK $currentSdkVersion',
      ));
    }
    if (!SemVer.satisfies(currentSpecVersion, manifest.specCompatibility)) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.validationError,
        message:
            'Incompatible spec_compatibility "${manifest.specCompatibility}" for spec $currentSpecVersion',
      ));
    }
    final permCheck = PluginPermissionGuard.validatePermissions(manifest);
    if (permCheck is SdkFailure<void>) return permCheck;

    final regRes = registry.register(manifest);
    if (regRes is SdkFailure<void>) return regRes;

    lifecycleManager.transition(manifest.id, LifecycleState.registered);
    return const SdkSuccess(null);
  }

  SdkResult<List<PluginManifest>> resolveAndInitializeAll({
    required SdkResult<void> Function(PluginManifest manifest) initializer,
  }) {
    final allManifests = registry.all.map((e) => e.manifest).toList();
    final orderRes = DependencyGraph.resolveLoadOrder(allManifests);
    if (orderRes is SdkFailure<List<PluginManifest>>) return orderRes;

    final ordered = (orderRes as SdkSuccess<List<PluginManifest>>).value;
    for (final m in ordered) {
      final initRes = initializer(m);
      if (initRes is SdkFailure<void>) {
        lifecycleManager.transition(m.id, LifecycleState.failed);
        return SdkFailure(initRes.error);
      }
      lifecycleManager.transition(m.id, LifecycleState.initialized);
      lifecycleManager.transition(m.id, LifecycleState.active);
    }
    return SdkSuccess(ordered);
  }

  void registerDisposer(String pluginId, Future<void> Function() disposer) {
    _disposers[pluginId] = disposer;
  }

  Future<SdkResult<void>> disposePlugin(String pluginId) async {
    final res = lifecycleManager.transition(pluginId, LifecycleState.disposed);
    if (res is SdkFailure<LifecycleState>) return SdkFailure(res.error);
    final disposer = _disposers.remove(pluginId);
    if (disposer != null) {
      await disposer();
    }
    registry.unregister(pluginId);
    return const SdkSuccess(null);
  }
}
