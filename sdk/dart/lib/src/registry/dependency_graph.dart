import '../models/error_object.dart';
import '../models/plugin_manifest.dart';

class DependencyGraph {
  /// Validates dependencies and returns topological load order, or Failure on missing/cyclic dependencies.
  static SdkResult<List<PluginManifest>> resolveLoadOrder(
      List<PluginManifest> manifests) {
    final byId = {for (final m in manifests) m.id: m};
    final state = <String, int>{}; // 0=unvisited, 1=visiting, 2=visited
    final order = <PluginManifest>[];

    SdkError? visit(String id) {
      final current = state[id] ?? 0;
      if (current == 1) {
        return SdkError(
          code: SdkErrorCode.validationError,
          message: 'Dependency cycle detected involving plugin "$id".',
        );
      }
      if (current == 2) return null;

      final manifest = byId[id];
      if (manifest == null) {
        return SdkError(
          code: SdkErrorCode.validationError,
          message: 'Missing dependency plugin "$id".',
        );
      }

      state[id] = 1;
      for (final dep in manifest.dependencies) {
        final err = visit(dep.pluginId);
        if (err != null) return err;
      }
      state[id] = 2;
      order.add(manifest);
      return null;
    }

    for (final m in manifests) {
      final err = visit(m.id);
      if (err != null) return SdkFailure(err);
    }
    return SdkSuccess(order);
  }
}
