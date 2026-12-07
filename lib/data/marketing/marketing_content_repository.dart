// Where the guest home's content comes from, and how it stays fresh without
// ever blocking a screen on the network.
//
// The starting content is the newer of two copies, judged by the feed's
// `generatedAt`: the last good feed this device fetched (kept in
// `shared_preferences`, a cache and not a credential) and the snapshot shipped
// in the app. Normally that is the cache; after an app update whose snapshot
// is newer than the cache, it is the snapshot. A tie goes to the cache. That
// makes `current` available synchronously the moment the repository is open,
// and a first launch with no signal still shows real prices. `refresh()` then
// fetches the website's feed in the background; a good answer replaces the
// cache and is emitted on `watch()`, anything else (offline, timeout, a
// captive-portal page, a feed from a newer schema) leaves what is showing
// untouched.
//
// This is a read-only, best-effort cache of public marketing copy, so unlike
// the data repositories it deliberately does not surface fetch errors: there
// is nothing a visitor could do about one, and the screen already has content.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';

/// The website's feed.
const String kMarketingFeedUrl = 'https://lordofgyms.com/app/content.json';

/// `shared_preferences` key holding the raw JSON of the last good feed. The
/// `_v1` is the cache layout, not the feed's `schemaVersion`.
const String kMarketingCacheKey = 'marketing_feed_v1';

/// How long one fetch (connect, headers and body together) may take.
const Duration kMarketingFetchTimeout = Duration(seconds: 10);

/// Fetches [url] and returns the response body. Throws on any failure.
typedef MarketingFeedFetcher = Future<String> Function(Uri url);

/// The default [MarketingFeedFetcher]: a plain `dart:io` GET with a hard
/// overall [timeout]. A non-200 answer throws [HttpException]; a stalled one
/// throws [TimeoutException]. The client is always closed.
Future<String> fetchMarketingFeed(
  Uri url, {
  Duration timeout = kMarketingFetchTimeout,
}) async {
  final HttpClient client = HttpClient()..connectionTimeout = timeout;
  try {
    return await _get(client, url).timeout(timeout);
  } finally {
    // Also aborts a request still in flight after a timeout.
    client.close(force: true);
  }
}

Future<String> _get(HttpClient client, Uri url) async {
  final HttpClientRequest request = await client.getUrl(url);
  request.headers.set(HttpHeaders.acceptHeader, 'application/json');
  final HttpClientResponse response = await request.close();
  if (response.statusCode != HttpStatus.ok) {
    // Drain so the connection is released before it is closed.
    await response.drain<void>();
    throw HttpException('Feed answered ${response.statusCode}', uri: url);
  }
  return response.transform(utf8.decoder).join();
}

/// What the guest home reads.
abstract interface class MarketingContentRepository {
  /// What to show right now: the newer of the last good fetched feed and the
  /// bundled snapshot. Never blocks, never null.
  MarketingContent get current;

  /// Emits each time [refresh] brings in a feed different from [current]. Does
  /// not replay [current] to new listeners.
  Stream<MarketingContent> watch();

  /// Fetches the website's feed once. Completes normally whether or not it
  /// worked: a failure keeps [current].
  Future<void> refresh();
}

/// [MarketingContentRepository] over a cache in `shared_preferences`, the
/// bundled snapshot, and an injectable fetcher.
class CachedMarketingContentRepository implements MarketingContentRepository {
  CachedMarketingContentRepository._(
    this._current,
    this._currentRaw,
    this._fetch,
    this._feedUrl,
  );

  /// Loads the starting content (the newer of cache and bundle, see the file
  /// header) and returns the repository. Does not touch the network; call
  /// [refresh] for that.
  ///
  /// Throws [StateError] only if neither a usable cache nor a usable bundled
  /// snapshot exists: the bundled snapshot is parsed by the tests, so that is a
  /// broken build, not a runtime condition to paper over.
  static Future<CachedMarketingContentRepository> open({
    required Future<String> Function() loadBundled,
    MarketingFeedFetcher fetch = fetchMarketingFeed,
    Uri? feedUrl,
  }) async {
    final String? cachedRaw = await _readCache();
    final MarketingContent? cached = cachedRaw == null
        ? null
        : _decode(cachedRaw);

    String? bundledRaw;
    MarketingContent? bundled;
    try {
      bundledRaw = await loadBundled();
      bundled = _decode(bundledRaw);
    } catch (_) {
      // Handled below: a good cache can stand in for an unreadable bundle.
    }

    final bool useBundled =
        bundled != null && (cached == null || _isNewer(bundled, cached));
    final MarketingContent? chosen = useBundled ? bundled : cached;
    final String? chosenRaw = useBundled ? bundledRaw : cachedRaw;
    if (chosen == null || chosenRaw == null) {
      throw StateError(
        'No usable marketing content: no valid cached feed, and the bundled '
        'snapshot ($kMarketingBundledAsset) is missing or not a '
        'schema-$kMarketingSchemaVersion feed.',
      );
    }
    return CachedMarketingContentRepository._(
      chosen,
      chosenRaw,
      fetch,
      feedUrl ?? Uri.parse(kMarketingFeedUrl),
    );
  }

  /// Whether [a] was generated strictly after [b]. A feed with no
  /// `generatedAt` counts as oldest.
  static bool _isNewer(MarketingContent a, MarketingContent b) {
    final DateTime? aAt = a.generatedAt;
    final DateTime? bAt = b.generatedAt;
    if (aAt == null) {
      return false;
    }
    return bAt == null || aAt.isAfter(bAt);
  }

  final MarketingFeedFetcher _fetch;
  final Uri _feedUrl;
  final StreamController<MarketingContent> _changes =
      StreamController<MarketingContent>.broadcast();

  MarketingContent _current;

  /// The raw JSON [_current] was parsed from, to skip a refresh that brings
  /// nothing new.
  String _currentRaw;

  Future<void>? _inFlight;

  @override
  MarketingContent get current => _current;

  @override
  Stream<MarketingContent> watch() => _changes.stream;

  /// Overlapping calls share one request.
  @override
  Future<void> refresh() => _inFlight ??= _refresh().whenComplete(() {
    _inFlight = null;
  });

  /// Never throws: this runs unawaited at app start, so an error escaping here
  /// would be an unhandled one. Whatever goes wrong, [current] stays.
  Future<void> _refresh() async {
    try {
      final String raw = await _fetch(_feedUrl);
      final MarketingContent? fresh = _decode(raw);
      if (fresh == null || raw == _currentRaw || _changes.isClosed) {
        // Garbage, a newer schema, a repeat, or the repository is gone.
        return;
      }
      _current = fresh;
      _currentRaw = raw;
      _changes.add(fresh);
      await _writeCache(raw);
    } catch (_) {
      // Offline, timed out, a bad status, or anything unforeseen in the
      // answer: keep what is showing.
    }
  }

  /// Stops [watch]. Called when the owning provider is disposed.
  void dispose() {
    if (!_changes.isClosed) {
      unawaited(_changes.close());
    }
  }

  /// Null for anything that is not a usable feed. Total: a cache or a fetched
  /// body can be arbitrarily wrong, and none of it may break startup.
  static MarketingContent? _decode(String raw) {
    try {
      return parseMarketingContent(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  // A cache that cannot be read or written costs a refetch next launch, never
  // a failure to start.
  static Future<String?> _readCache() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getString(kMarketingCacheKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeCache(String raw) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(kMarketingCacheKey, raw);
    } catch (_) {
      // See above.
    }
  }
}

/// Fetches the feed. Tests override this with a fake.
final marketingFeedFetcherProvider = Provider<MarketingFeedFetcher>(
  (ref) => fetchMarketingFeed,
);

/// Reads the bundled snapshot. Tests override this to avoid the asset bundle.
final marketingBundledLoaderProvider = Provider<Future<String> Function()>(
  (ref) =>
      () => rootBundle.loadString(kMarketingBundledAsset),
);

/// The repository, once the starting content (cache, else bundle) is loaded.
final marketingContentRepositoryProvider =
    FutureProvider<CachedMarketingContentRepository>((ref) async {
      final CachedMarketingContentRepository repository =
          await CachedMarketingContentRepository.open(
            loadBundled: ref.watch(marketingBundledLoaderProvider),
            fetch: ref.watch(marketingFeedFetcherProvider),
          );
      ref.onDispose(repository.dispose);
      return repository;
    });

/// The marketing content for the guest home: the cached or bundled copy first
/// (a few milliseconds, no network), then each fresher feed as it arrives.
///
/// The provider lives for the whole app, so the background refresh runs once
/// per app start. The first value is an [AsyncData] after a local read; it
/// never waits on the network and never ends in an error for lack of signal.
final marketingContentProvider = StreamProvider<MarketingContent>((ref) async* {
  final CachedMarketingContentRepository repository = await ref.watch(
    marketingContentRepositoryProvider.future,
  );
  // Subscribe before refreshing so an update that lands immediately is
  // buffered, not missed.
  final StreamController<MarketingContent> updates =
      StreamController<MarketingContent>();
  final StreamSubscription<MarketingContent> subscription = repository
      .watch()
      .listen(updates.add);
  ref.onDispose(() {
    unawaited(subscription.cancel());
    unawaited(updates.close());
  });

  yield repository.current;
  unawaited(repository.refresh());
  yield* updates.stream;
});
