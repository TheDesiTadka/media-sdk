import '../models/error_object.dart';
import '../models/media_item.dart';

abstract interface class MediaProvider {
  String get providerId;
  List<String> get capabilities;

  Future<SdkResult<void>> initialize();
  Future<SdkResult<String>> checkHealth();
  Future<SdkResult<List<Category>>> getCategories();
  Future<SdkResult<CatalogPage>> getHomeFeed({int page = 1});
  Future<SdkResult<CatalogPage>> getCategoryFeed(String categoryId,
      {int page = 1});
  Future<SdkResult<CatalogPage>> search(String query, {int page = 1});
  Future<SdkResult<MediaItem>> getDetails(String itemId, String detailUrl);
  Future<void> dispose();
}
