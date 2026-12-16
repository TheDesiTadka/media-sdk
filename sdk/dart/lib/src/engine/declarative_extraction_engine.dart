import 'dart:convert';

import '../models/media_item.dart';
import '../security/url_security_validator.dart';

class DeclarativeExtractionEngine {
  const DeclarativeExtractionEngine();

  /// Resolves a dot/bracket JSON path like `$.items`, `$.results`, or `$.thumbnail`.
  dynamic extractJsonPath(dynamic root, String path) {
    if (root == null || path.isEmpty) return null;
    var clean = path.trim();
    if (clean.startsWith(r'$.')) {
      clean = clean.substring(2);
    } else if (clean.startsWith(r'$')) {
      clean = clean.substring(1);
    }
    if (clean.isEmpty) return root;

    dynamic current = root;
    for (final segment in clean.split('.')) {
      if (current is Map<String, dynamic>) {
        current = current[segment];
      } else if (current is List && int.tryParse(segment) != null) {
        final idx = int.parse(segment);
        current = (idx >= 0 && idx < current.length) ? current[idx] : null;
      } else {
        return null;
      }
    }
    return current;
  }

  String normalizeUrl(String rawUrl, String baseUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('//')) {
      return 'https:$trimmed';
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed != null && parsed.hasScheme) {
      return trimmed;
    }
    final base = Uri.tryParse(baseUrl);
    if (base == null) return trimmed;
    return base.resolve(trimmed).toString();
  }

  int? parseDurationSeconds(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final asInt = int.tryParse(trimmed);
    if (asInt != null && asInt >= 0) return asInt;
    final parts =
        trimmed.split(':').map((e) => int.tryParse(e.trim())).toList();
    if (parts.any((e) => e == null)) return null;
    if (parts.length == 2) return parts[0]! * 60 + parts[1]!;
    if (parts.length == 3) return parts[0]! * 3600 + parts[1]! * 60 + parts[2]!;
    return null;
  }

  bool isValidThumbnailMime(String? contentType) {
    if (contentType == null) return false;
    final lower = contentType.toLowerCase();
    return lower.startsWith('image/') && !lower.contains('svg+xml');
  }

  List<MediaItem> extractItemsFromJson({
    required String body,
    required String providerId,
    required String baseUrl,
    String itemsPath = r'$.items',
    String idPath = r'$.id',
    String titlePath = r'$.title',
    String urlPath = r'$.detail_url',
    String thumbPath = r'$.thumbnail_url',
  }) {
    final decoded = jsonDecode(body);
    final rawList = extractJsonPath(decoded, itemsPath);
    if (rawList is! List) return const [];

    final out = <MediaItem>[];
    for (var i = 0; i < rawList.length; i++) {
      final row = rawList[i];
      if (row is! Map<String, dynamic>) continue;
      final title = (extractJsonPath(row, titlePath) ?? row['title'] ?? '')
          .toString()
          .trim();
      final rawUrl = (extractJsonPath(row, urlPath) ??
              row['detail_url'] ??
              row['url'] ??
              '')
          .toString();
      final detailUrl = normalizeUrl(rawUrl, baseUrl);
      if (title.isEmpty || !UrlSecurityValidator.isUrlSafe(detailUrl)) continue;
      final id =
          (extractJsonPath(row, idPath) ?? row['id'] ?? 'item-$i').toString();
      final rawThumb = (extractJsonPath(row, thumbPath) ??
              row['thumbnail_url'] ??
              row['thumbnail'] ??
              '')
          .toString();
      final thumbUrl =
          rawThumb.isNotEmpty ? normalizeUrl(rawThumb, baseUrl) : '';
      final dur = row['duration_seconds'] is int
          ? row['duration_seconds'] as int
          : null;
      out.add(MediaItem(
        id: id,
        providerId: providerId,
        contentType: (row['content_type'] as String?) ?? 'video',
        title: title,
        description: (row['description'] as String?) ?? '',
        thumbnailUrl: thumbUrl,
        durationSeconds: dur,
        detailUrl: detailUrl,
        playbackAvailability:
            (row['playback_availability'] as String?) ?? 'available',
        downloadAvailability:
            (row['download_availability'] as String?) ?? 'not_supported',
      ));
    }
    return out;
  }

  /// Safe declarative HTML link/card extractor (no JS evaluation).
  List<MediaItem> extractItemsFromHtml({
    required String html,
    required String providerId,
    required String baseUrl,
  }) {
    final out = <MediaItem>[];
    final anchorRe = RegExp(
      r'<a\b[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>(.*?)</a>',
      caseSensitive: false,
      dotAll: true,
    );
    final imgRe = RegExp(
      r'<img\b[^>]*src=["\x27]([^"\x27]+)["\x27]',
      caseSensitive: false,
    );
    final tagStrip = RegExp(r'<[^>]+>');

    var idx = 0;
    for (final m in anchorRe.allMatches(html)) {
      final href = normalizeUrl(m.group(1) ?? '', baseUrl);
      if (!UrlSecurityValidator.isUrlSafe(href)) continue;
      final inner = m.group(2) ?? '';
      final title = inner
          .replaceAll(tagStrip, ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (title.isEmpty) continue;
      final imgMatch = imgRe.firstMatch(inner);
      final thumb = imgMatch != null
          ? normalizeUrl(imgMatch.group(1) ?? '', baseUrl)
          : '';
      out.add(MediaItem(
        id: 'html-${idx++}',
        providerId: providerId,
        contentType: 'video',
        title: title,
        thumbnailUrl: thumb,
        detailUrl: href,
      ));
    }
    return out;
  }
}
