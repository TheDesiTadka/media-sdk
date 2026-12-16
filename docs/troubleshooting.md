# Troubleshooting

- **Plugin validation fails with path traversal**: Ensure `configuration_files` in `plugin.json` use relative paths without `..`, leading `/`, or `\`.
- **Config rejected as expired**: Verify `expires_at` is an ISO 8601 UTC timestamp in the future.
- **Dart tests not running locally**: Install Dart SDK >= 3.3.0 (`dart pub get && dart test` inside `sdk/dart/`).
