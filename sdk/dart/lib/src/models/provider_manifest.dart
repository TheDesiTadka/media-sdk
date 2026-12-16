import 'media_item.dart';

class ProviderManifest {
  final String id;
  final String name;
  final bool enabled;
  final String baseUrl;
  final String adapter;
  final List<String> operations;

  const ProviderManifest({
    required this.id,
    required this.name,
    this.enabled = true,
    required this.baseUrl,
    required this.adapter,
    required this.operations,
  });

  factory ProviderManifest.fromJson(Map<String, dynamic> json) {
    final caps = (json['capabilities'] as Map<String, dynamic>?) ?? const {};
    return ProviderManifest(
      id: json['id'] as String,
      name: json['name'] as String,
      enabled: (json['enabled'] as bool?) ?? true,
      baseUrl: json['base_url'] as String,
      adapter: json['adapter'] as String,
      operations:
          (caps['operations'] as List<dynamic>?)?.cast<String>() ?? const [],
    );
  }
}

class ConfigurationManifest {
  final String schemaVersion;
  final int configVersion;
  final DateTime generatedAt;
  final DateTime? expiresAt;
  final List<Category> categories;
  final List<ProviderManifest> providers;

  const ConfigurationManifest({
    required this.schemaVersion,
    required this.configVersion,
    required this.generatedAt,
    this.expiresAt,
    this.categories = const [],
    required this.providers,
  });

  bool isExpired([DateTime? now]) {
    if (expiresAt == null) return false;
    return !expiresAt!.isAfter(now ?? DateTime.now().toUtc());
  }

  factory ConfigurationManifest.fromJson(Map<String, dynamic> json) =>
      ConfigurationManifest(
        schemaVersion: json['schema_version'] as String,
        configVersion: json['config_version'] as int,
        generatedAt: DateTime.parse(json['generated_at'] as String),
        expiresAt: json['expires_at'] != null
            ? DateTime.parse(json['expires_at'] as String)
            : null,
        categories: (json['categories'] as List<dynamic>?)
                ?.map((e) => Category.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        providers: (json['providers'] as List<dynamic>)
            .map((e) => ProviderManifest.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
