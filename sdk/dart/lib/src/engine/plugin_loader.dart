import 'dart:convert';
import 'dart:io';

import '../models/error_object.dart';
import '../models/plugin_manifest.dart';

class LoadedPluginBundle {
  final PluginManifest manifest;
  final Map<String, Map<String, dynamic>> configs;

  const LoadedPluginBundle({
    required this.manifest,
    required this.configs,
  });
}

class PluginLoader {
  SdkResult<LoadedPluginBundle> loadFromDirectory(String pluginDirPath) {
    try {
      final rootDir = Directory(pluginDirPath).absolute;
      if (!rootDir.existsSync()) {
        return SdkFailure(SdkError(
          code: SdkErrorCode.notFound,
          message: 'Plugin directory does not exist: $pluginDirPath',
        ));
      }
      final manifestFile =
          File('${rootDir.path}${Platform.pathSeparator}plugin.json');
      if (!manifestFile.existsSync()) {
        return SdkFailure(SdkError(
          code: SdkErrorCode.notFound,
          message: 'Missing plugin.json in $pluginDirPath',
        ));
      }

      final manifestJson =
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
      final manifest = PluginManifest.fromJson(manifestJson);

      final configs = <String, Map<String, dynamic>>{};
      final rootNormalized = rootDir.resolveSymbolicLinksSync();
      final cfgFiles =
          (manifestJson['configuration_files'] as Map<String, dynamic>?) ??
              const {};
      for (final entry in cfgFiles.entries) {
        final rel = entry.value.toString();
        if (rel.contains('..') || rel.startsWith('/') || rel.startsWith('\\')) {
          return SdkFailure(SdkError(
            code: SdkErrorCode.securityError,
            message:
                'Path traversal rejected in configuration_files["${entry.key}"]: $rel',
          ));
        }
        final cfgFile = File('${rootDir.path}${Platform.pathSeparator}$rel');
        if (!cfgFile.existsSync()) {
          return SdkFailure(SdkError(
            code: SdkErrorCode.configurationError,
            message: 'Missing referenced config file: $rel',
          ));
        }
        final resolvedCfg = cfgFile.resolveSymbolicLinksSync();
        if (!resolvedCfg.startsWith(rootNormalized)) {
          return SdkFailure(SdkError(
            code: SdkErrorCode.securityError,
            message: 'Config file escapes plugin root: $rel',
          ));
        }
        configs[entry.key] =
            jsonDecode(cfgFile.readAsStringSync()) as Map<String, dynamic>;
      }

      return SdkSuccess(
          LoadedPluginBundle(manifest: manifest, configs: configs));
    } catch (e) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.configurationError,
        message: 'Failed to load plugin bundle: $e',
      ));
    }
  }
}
