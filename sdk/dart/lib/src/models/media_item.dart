class TaxonomyRef {
  final String id;
  final String namespace;
  final String? label;

  const TaxonomyRef(
      {required this.id, this.namespace = 'ums.core', this.label});

  factory TaxonomyRef.fromJson(Map<String, dynamic> json) => TaxonomyRef(
        id: json['id'] as String,
        namespace: (json['namespace'] as String?) ?? 'ums.core',
        label: json['label'] as String?,
      );
}

class Category {
  final String id;
  final String name;
  final Map<String, String> localizedNames;
  final String description;
  final String? parentId;
  final String url;
  final String? iconUrl;
  final int sortOrder;
  final bool enabled;
  final List<String> providerIds;

  const Category({
    required this.id,
    required this.name,
    this.localizedNames = const {},
    this.description = '',
    this.parentId,
    this.url = '',
    this.iconUrl,
    this.sortOrder = 0,
    this.enabled = true,
    this.providerIds = const [],
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'] as String,
        name: json['name'] as String,
        localizedNames: (json['localized_names'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
            const {},
        description: (json['description'] as String?) ?? '',
        parentId: json['parent_id'] as String?,
        url: (json['url'] as String?) ?? '',
        iconUrl: json['icon_url'] as String?,
        sortOrder: (json['sort_order'] as int?) ?? 0,
        enabled: (json['enabled'] as bool?) ?? true,
        providerIds: (json['provider_ids'] as List<dynamic>?)?.cast<String>() ??
            const [],
      );
}

class MediaItem {
  final String id;
  final String providerId;
  final String contentType;
  final String title;
  final Map<String, String> localizedTitles;
  final String description;
  final String thumbnailUrl;
  final String? posterUrl;
  final int? durationSeconds;
  final DateTime? publishedAt;
  final List<TaxonomyRef> categories;
  final List<String> tags;
  final List<String> languages;
  final List<String> regions;
  final List<String> qualities;
  final List<String> formats;
  final String detailUrl;
  final String playbackAvailability;
  final String downloadAvailability;
  final bool isCategory;
  final Map<String, dynamic> extensions;

  const MediaItem({
    required this.id,
    required this.providerId,
    this.contentType = 'video',
    required this.title,
    this.localizedTitles = const {},
    this.description = '',
    this.thumbnailUrl = '',
    this.posterUrl,
    this.durationSeconds,
    this.publishedAt,
    this.categories = const [],
    this.tags = const [],
    this.languages = const [],
    this.regions = const [],
    this.qualities = const [],
    this.formats = const [],
    required this.detailUrl,
    this.playbackAvailability = 'available',
    this.downloadAvailability = 'not_supported',
    this.isCategory = false,
    this.extensions = const {},
  });

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: json['id'] as String,
        providerId: json['provider_id'] as String,
        contentType: (json['content_type'] as String?) ?? 'video',
        title: json['title'] as String,
        localizedTitles: (json['localized_titles'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
            const {},
        description: (json['description'] as String?) ?? '',
        thumbnailUrl: (json['thumbnail_url'] as String?) ?? '',
        posterUrl: json['poster_url'] as String?,
        durationSeconds: json['duration_seconds'] as int?,
        publishedAt: json['published_at'] != null
            ? DateTime.parse(json['published_at'] as String)
            : null,
        categories: (json['categories'] as List<dynamic>?)
                ?.map((e) => TaxonomyRef.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
        languages:
            (json['languages'] as List<dynamic>?)?.cast<String>() ?? const [],
        regions:
            (json['regions'] as List<dynamic>?)?.cast<String>() ?? const [],
        qualities:
            (json['qualities'] as List<dynamic>?)?.cast<String>() ?? const [],
        formats:
            (json['formats'] as List<dynamic>?)?.cast<String>() ?? const [],
        detailUrl: json['detail_url'] as String,
        playbackAvailability:
            (json['playback_availability'] as String?) ?? 'available',
        downloadAvailability:
            (json['download_availability'] as String?) ?? 'not_supported',
        isCategory: (json['is_category'] as bool?) ?? false,
        extensions: (json['extensions'] as Map<String, dynamic>?) ?? const {},
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'provider_id': providerId,
        'content_type': contentType,
        'title': title,
        if (localizedTitles.isNotEmpty) 'localized_titles': localizedTitles,
        if (description.isNotEmpty) 'description': description,
        if (thumbnailUrl.isNotEmpty) 'thumbnail_url': thumbnailUrl,
        if (posterUrl != null) 'poster_url': posterUrl,
        if (durationSeconds != null) 'duration_seconds': durationSeconds,
        if (publishedAt != null)
          'published_at': publishedAt!.toUtc().toIso8601String(),
        if (tags.isNotEmpty) 'tags': tags,
        if (languages.isNotEmpty) 'languages': languages,
        if (regions.isNotEmpty) 'regions': regions,
        if (qualities.isNotEmpty) 'qualities': qualities,
        if (formats.isNotEmpty) 'formats': formats,
        'detail_url': detailUrl,
        'playback_availability': playbackAvailability,
        'download_availability': downloadAvailability,
        'is_category': isCategory,
        if (extensions.isNotEmpty) 'extensions': extensions,
      };
}

class PaginationInfo {
  final int page;
  final int? pageSize;
  final bool hasNextPage;
  final int? totalPages;
  final int? totalItems;
  final String? nextCursor;

  const PaginationInfo({
    required this.page,
    this.pageSize,
    required this.hasNextPage,
    this.totalPages,
    this.totalItems,
    this.nextCursor,
  });

  factory PaginationInfo.fromJson(Map<String, dynamic> json) => PaginationInfo(
        page: json['page'] as int,
        pageSize: json['page_size'] as int?,
        hasNextPage: json['has_next_page'] as bool,
        totalPages: json['total_pages'] as int?,
        totalItems: json['total_items'] as int?,
        nextCursor: json['next_cursor'] as String?,
      );
}

class CatalogPage {
  final String? providerId;
  final String? categoryId;
  final List<MediaItem> items;
  final PaginationInfo pagination;
  final DateTime? generatedAt;

  const CatalogPage({
    this.providerId,
    this.categoryId,
    required this.items,
    required this.pagination,
    this.generatedAt,
  });
}
