# Getting Started with `media-sdk`

## 1. Installation (Dart SDK)
Add `universal_media_sdk` from `sdk/dart/` to your `pubspec.yaml`:
```yaml
dependencies:
  universal_media_sdk:
    path: ../media-sdk/sdk/dart
```

## 2. Initialize & Load Configuration
```dart
import 'package:universal_media_sdk/universal_media_sdk.dart';

void main() async {
  final client = UniversalMediaClient();
  final res = client.loadConfigurationJson(manifestJsonString, currentConfigVersion: 0);
  if (res is SdkFailure<ConfigurationManifest>) {
    print('Config rejected: ${res.error.message}');
    return;
  }
  // Register providers & run parallel search:
  await for (final event in client.searchParallel('documentary')) {
    print('${event.providerId}: ${event.items.length} items');
  }
}
```
