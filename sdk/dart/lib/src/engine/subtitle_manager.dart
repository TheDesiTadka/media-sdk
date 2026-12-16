import '../models/media_source.dart';
import '../security/url_security_validator.dart';

class SubtitleManager {
  SubtitleDescriptor? selectPreferred(List<SubtitleDescriptor> tracks,
      {String? preferredLanguage}) {
    final safeTracks =
        tracks.where((t) => UrlSecurityValidator.isUrlSafe(t.url)).toList();
    if (safeTracks.isEmpty) return null;
    if (preferredLanguage != null) {
      for (final t in safeTracks) {
        if (t.language.toLowerCase() == preferredLanguage.toLowerCase()) {
          return t;
        }
      }
    }
    for (final t in safeTracks) {
      if (t.isDefault) return t;
    }
    return safeTracks.first;
  }
}
