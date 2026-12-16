# Runtime Contracts (`media-sdk`)

## 1. Provider Contract
- `initialize(config, securityContext)`
- `checkHealth() -> Result<ProviderHealth>`
- `getCategories() -> Result<List<Category>>`
- `getHomeFeed(page) -> Result<CatalogPage>`
- `getCategoryFeed(categoryId, page) -> Result<CatalogPage>`
- `search(SearchRequest) -> Stream<SearchResponse>` (supports cancellation & per-provider timeout)
- `getDetails(itemId, detailUrl) -> Result<MediaItem>`
- `dispose()`

## 2. Source Resolver Contract
- Input: `(mediaItemId, providerId, metadata, clientCapabilities, authorizedRequestContext)`
- Output: `Result<List<MediaSource>>` (format, `mime_type`, `headers_required`, `expires_at`, `can_play`, `can_download`, `subtitles`, `drm`)

## 3. Error & Result Model
All runtime operations return a typed `SdkResult<T>` (`Success(value)` or `Failure(SdkError)`), where `SdkError.code` maps 1:1 to `media-spec` v1.0.0 `error-object.schema.json`.
