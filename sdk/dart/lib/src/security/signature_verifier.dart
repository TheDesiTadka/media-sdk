abstract interface class SignatureVerifier {
  bool verifyEd25519({
    required String canonicalPayload,
    required String signatureBase64,
    required String keyId,
  });
}

abstract interface class ConfigurationMigrator {
  Map<String, dynamic> migrate(
      Map<String, dynamic> rawManifest, String fromVersion, String toVersion);
}

class NoOpConfigurationMigrator implements ConfigurationMigrator {
  @override
  Map<String, dynamic> migrate(Map<String, dynamic> rawManifest,
          String fromVersion, String toVersion) =>
      rawManifest;
}
