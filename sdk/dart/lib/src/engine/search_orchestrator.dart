import 'dart:async';

import '../core/cancellation_token.dart';
import '../models/error_object.dart';
import '../models/media_item.dart';
import '../models/search_models.dart';
import 'provider_engine.dart';

class SearchOrchestrator {
  final ProviderEngine providerEngine;

  SearchOrchestrator(this.providerEngine);

  Stream<SearchResponse> search(
    SearchRequest request, {
    CancellationToken? cancelToken,
  }) async* {
    final targets = providerEngine.providers.where((p) {
      final hasSearch = p.capabilities.contains('search');
      final matchesFilter = request.providerIds == null ||
          request.providerIds!.contains(p.providerId);
      return hasSearch && matchesFilter;
    }).toList();

    final total = targets.length;
    if (total == 0) {
      yield SearchResponse(
        mode: request.mode,
        eventType: 'completed',
        progress: const SearchProgress(
            completedProviders: 0, totalProviders: 0, totalItemsFound: 0),
      );
      return;
    }

    final controller = StreamController<SearchResponse>();
    var completed = 0;
    var totalItems = 0;

    for (final provider in targets) {
      provider
          .search(request.query, page: request.page)
          .timeout(
            Duration(milliseconds: request.timeoutMs),
            onTimeout: () => SdkFailure(SdkError(
              code: SdkErrorCode.networkError,
              providerId: provider.providerId,
              message: 'Search timed out after ${request.timeoutMs}ms',
              retryable: true,
            )),
          )
          .then((res) {
        if (cancelToken?.isCancelled ?? false) return;
        if (res is SdkSuccess<CatalogPage>) {
          totalItems += res.value.items.length;
          controller.add(SearchResponse(
            mode: request.mode,
            eventType: 'provider_result',
            providerId: provider.providerId,
            items: res.value.items,
            pagination: res.value.pagination,
          ));
        } else if (res is SdkFailure<CatalogPage>) {
          controller.add(SearchResponse(
            mode: request.mode,
            eventType: 'provider_error',
            providerId: provider.providerId,
            error: res.error,
          ));
        }
      }).whenComplete(() {
        completed++;
        if (!controller.isClosed) {
          controller.add(SearchResponse(
            mode: request.mode,
            eventType: 'progress',
            progress: SearchProgress(
                completedProviders: completed,
                totalProviders: total,
                totalItemsFound: totalItems),
          ));
          if (completed >= total) {
            controller.add(SearchResponse(
              mode: request.mode,
              eventType: 'completed',
              progress: SearchProgress(
                  completedProviders: completed,
                  totalProviders: total,
                  totalItemsFound: totalItems),
            ));
            controller.close();
          }
        }
      });
    }

    cancelToken?.onCancel(() {
      if (!controller.isClosed) controller.close();
    });

    yield* controller.stream;
  }
}
