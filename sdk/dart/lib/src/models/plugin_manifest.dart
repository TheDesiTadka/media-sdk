class PluginDependency {
  final String pluginId;
  final String versionRange;
  const PluginDependency({required this.pluginId, required this.versionRange});

  factory PluginDependency.fromJson(Map<String, dynamic> json) =>
      PluginDependency(
        pluginId: json['plugin_id'] as String,
        versionRange: json['version_range'] as String,
      );
}

class PluginManifest {
  final String schemaVersion;
  final String id;
  final String name;
  final String version;
  final String type;
  final String status;
  final String specCompatibility;
  final String sdkCompatibility;
  final List<PluginDependency> dependencies;
  final List<String> permissions;
  final String sha256;

  const PluginManifest({
    required this.schemaVersion,
    required this.id,
    required this.name,
    required this.version,
    required this.type,
    required this.status,
    required this.specCompatibility,
    this.sdkCompatibility = '^0.1.0',
    this.dependencies = const [],
    required this.permissions,
    required this.sha256,
  });

  factory PluginManifest.fromJson(Map<String, dynamic> json) {
    final integrity = (json['integrity'] as Map<String, dynamic>?) ?? const {};
    return PluginManifest(
      schemaVersion: json['schema_version'] as String,
      id: json['id'] as String,
      name: json['name'] as String,
      version: json['version'] as String,
      type: json['type'] as String,
      status: json['status'] as String,
      specCompatibility: json['spec_compatibility'] as String,
      sdkCompatibility: (json['sdk_compatibility'] as String?) ?? '^0.1.0',
      dependencies: (json['dependencies'] as List<dynamic>?)
              ?.map((e) => PluginDependency.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      permissions:
          (json['permissions'] as List<dynamic>?)?.cast<String>() ?? const [],
      sha256: (integrity['sha256'] as String?) ?? '',
    );
  }
}
