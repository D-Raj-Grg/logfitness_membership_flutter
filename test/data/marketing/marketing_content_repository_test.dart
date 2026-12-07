import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

String bundledRaw() => File(kMarketingBundledAsset).readAsStringSync();

/// A valid feed that differs from the bundled snapshot in one visible way.
///
/// [generatedAt] defaults to a date after the bundled snapshot's; pass `null`
/// to leave the field out.
String feedRaw({
  String tagline = 'Train harder.',
  int schemaVersion = 1,
  String? generatedAt = '2027-01-01T00:00:00.000Z',
}) {
  final Map<String, dynamic> feed =
      jsonDecode(bundledRaw()) as Map<String, dynamic>;
  feed['schemaVersion'] = schemaVersion;
  if (generatedAt == null) {
    feed.remove('generatedAt');
  } else {
    feed['generatedAt'] = generatedAt;
  }
  ((feed['gym'] as Map<String, dynamic>)['tagline']
          as Map<String, dynamic>)['en'] =
      tagline;
  return jsonEncode(feed);
}

/// Records every URL asked for and answers from [reply].
class FakeFetcher {
  FakeFetcher(this.reply);

  Future<String> Function() reply;
  final List<Uri> calls = <Uri>[];

  Future<String> call(Uri url) {
    calls.add(url);
    return reply();
  }
}

Future<CachedMarketingContentRepository> open(FakeFetcher fetcher) =>
    CachedMarketingContentRepository.open(
      loadBundled: () async => bundledRaw(),
      fetch: fetcher.call,
    );

Future<String?> storedFeed() async =>
    (await SharedPreferences.getInstance()).getString(kMarketingCacheKey);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('the feed URL and cache key are the agreed ones', () {
    expect(kMarketingFeedUrl, 'https://lordofgyms.com/app/content.json');
    expect(kMarketingCacheKey, 'marketing_feed_v1');
  });

  group('first launch', () {
    test(
      'no cache and a failing fetch: current is the bundled snapshot',
      () async {
        final FakeFetcher fetcher = FakeFetcher(
          () async => throw const SocketException('offline'),
        );
        final CachedMarketingContentRepository repo = await open(fetcher);
        addTearDown(repo.dispose);

        expect(repo.current.gym.tagline.en, 'Train hard. Wear it louder.');
        expect(repo.current.pricing.tiers, hasLength(4));

        await repo.refresh(); // must not throw
        expect(repo.current.gym.tagline.en, 'Train hard. Wear it louder.');
        expect(await storedFeed(), isNull);
      },
    );

    test('opening never touches the network', () async {
      final FakeFetcher fetcher = FakeFetcher(() async => feedRaw());
      final CachedMarketingContentRepository repo = await open(fetcher);
      addTearDown(repo.dispose);
      expect(fetcher.calls, isEmpty);
    });
  });

  group('cache', () {
    test('a cached good feed beats the bundle', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        kMarketingCacheKey: feedRaw(tagline: 'From the cache'),
      });
      final CachedMarketingContentRepository repo = await open(
        FakeFetcher(() async => throw const SocketException('offline')),
      );
      addTearDown(repo.dispose);

      expect(repo.current.gym.tagline.en, 'From the cache');
    });

    test('an unreadable cache falls back to the bundle', () async {
      for (final String junk in <String>[
        'not json {',
        '{"schemaVersion": 2}',
        '[]',
      ]) {
        SharedPreferences.setMockInitialValues(<String, Object>{
          kMarketingCacheKey: junk,
        });
        final CachedMarketingContentRepository repo = await open(
          FakeFetcher(() async => throw const SocketException('offline')),
        );
        addTearDown(repo.dispose);
        expect(
          repo.current.gym.tagline.en,
          'Train hard. Wear it louder.',
          reason: 'cache "$junk"',
        );
      }
    });

    test('a cached good feed survives a fetch that returns garbage', () async {
      final String cached = feedRaw(tagline: 'From the cache');
      SharedPreferences.setMockInitialValues(<String, Object>{
        kMarketingCacheKey: cached,
      });

      for (final String garbage in <String>[
        '<html>captive portal</html>',
        '',
        '{"schemaVersion": 1}',
        feedRaw(schemaVersion: 2),
      ]) {
        final CachedMarketingContentRepository repo = await open(
          FakeFetcher(() async => garbage),
        );
        addTearDown(repo.dispose);
        final List<MarketingContent> emitted = <MarketingContent>[];
        final StreamSubscription<MarketingContent> sub = repo.watch().listen(
          emitted.add,
        );
        addTearDown(sub.cancel);

        await repo.refresh();
        await Future<void>.delayed(Duration.zero);

        expect(repo.current.gym.tagline.en, 'From the cache', reason: garbage);
        expect(emitted, isEmpty, reason: garbage);
        expect(await storedFeed(), cached, reason: garbage);
      }
    });
  });

  group('newer of cache and bundle', () {
    final String bundledAt =
        (jsonDecode(bundledRaw()) as Map<String, dynamic>)['generatedAt']
            as String;
    final FakeFetcher offline = FakeFetcher(
      () async => throw const SocketException('offline'),
    );

    Future<String> tagline({required String? cachedAt}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        kMarketingCacheKey: feedRaw(
          tagline: 'From the cache',
          generatedAt: cachedAt,
        ),
      });
      final CachedMarketingContentRepository repo = await open(offline);
      addTearDown(repo.dispose);
      return repo.current.gym.tagline.en;
    }

    test('a cache older than the bundle loses (app update)', () async {
      expect(
        await tagline(cachedAt: '2026-01-01T00:00:00.000Z'),
        'Train hard. Wear it louder.',
      );
    });

    test('a cache newer than the bundle wins', () async {
      expect(
        await tagline(cachedAt: '2027-06-01T00:00:00.000Z'),
        'From the cache',
      );
    });

    test('a cache generated at the same instant as the bundle wins', () async {
      expect(await tagline(cachedAt: bundledAt), 'From the cache');
    });

    test('a cache with no generatedAt loses to a dated bundle', () async {
      expect(await tagline(cachedAt: null), 'Train hard. Wear it louder.');
    });

    test(
      'after the bundle wins, a refresh still replaces it and is cached',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          kMarketingCacheKey: feedRaw(
            tagline: 'From the cache',
            generatedAt: '2026-01-01T00:00:00.000Z',
          ),
        });
        final String fresh = feedRaw(tagline: 'Fresh from the site');
        final CachedMarketingContentRepository repo = await open(
          FakeFetcher(() async => fresh),
        );
        addTearDown(repo.dispose);
        expect(repo.current.gym.tagline.en, 'Train hard. Wear it louder.');

        await repo.refresh();
        expect(repo.current.gym.tagline.en, 'Fresh from the site');
        expect(await storedFeed(), fresh);
      },
    );

    test('a good cache stands in for an unreadable bundle', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        kMarketingCacheKey: feedRaw(tagline: 'From the cache'),
      });
      for (final Future<String> Function() broken
          in <Future<String> Function()>[
            () async => throw StateError('asset missing'),
            () async => 'not json',
            () async => feedRaw(schemaVersion: 2),
          ]) {
        final CachedMarketingContentRepository repo =
            await CachedMarketingContentRepository.open(
              loadBundled: broken,
              fetch: offline.call,
            );
        addTearDown(repo.dispose);
        expect(repo.current.gym.tagline.en, 'From the cache');
      }
    });

    test('no cache and no usable bundle is a StateError', () async {
      await expectLater(
        CachedMarketingContentRepository.open(
          loadBundled: () async => 'not json',
          fetch: offline.call,
        ),
        throwsStateError,
      );
    });
  });

  group('refresh', () {
    test('a good feed is cached, becomes current and is emitted', () async {
      final String fresh = feedRaw(tagline: 'Fresh from the site');
      final FakeFetcher fetcher = FakeFetcher(() async => fresh);
      final CachedMarketingContentRepository repo = await open(fetcher);
      addTearDown(repo.dispose);

      final Future<MarketingContent> next = repo.watch().first;
      await repo.refresh();
      final MarketingContent emitted = await next;

      expect(emitted.gym.tagline.en, 'Fresh from the site');
      expect(repo.current.gym.tagline.en, 'Fresh from the site');
      expect(await storedFeed(), fresh);
      expect(fetcher.calls, <Uri>[Uri.parse(kMarketingFeedUrl)]);
    });

    test('the next launch reads what the last refresh cached', () async {
      final FakeFetcher online = FakeFetcher(
        () async => feedRaw(tagline: 'Fresh from the site'),
      );
      final CachedMarketingContentRepository first = await open(online);
      await first.refresh();
      first.dispose();

      final CachedMarketingContentRepository second = await open(
        FakeFetcher(() async => throw const SocketException('offline')),
      );
      addTearDown(second.dispose);
      expect(second.current.gym.tagline.en, 'Fresh from the site');
    });

    test('a feed identical to what is shown is not re-emitted', () async {
      final String fresh = feedRaw();
      final CachedMarketingContentRepository repo = await open(
        FakeFetcher(() async => fresh),
      );
      addTearDown(repo.dispose);
      final List<MarketingContent> emitted = <MarketingContent>[];
      final StreamSubscription<MarketingContent> sub = repo.watch().listen(
        emitted.add,
      );
      addTearDown(sub.cancel);

      await repo.refresh();
      await repo.refresh();
      await Future<void>.delayed(Duration.zero);

      expect(emitted, hasLength(1));
    });

    test(
      'a feed with an absurd price is ignored and refresh does not throw',
      () async {
        final Map<String, dynamic> feed =
            jsonDecode(feedRaw()) as Map<String, dynamic>;
        final List<dynamic> fees =
            (feed['pricing'] as Map<String, dynamic>)['fees'] as List<dynamic>;
        (fees.first as Map<String, dynamic>)['amount'] = 1e307;
        final CachedMarketingContentRepository repo = await open(
          FakeFetcher(() async => jsonEncode(feed)),
        );
        addTearDown(repo.dispose);
        final List<MarketingContent> emitted = <MarketingContent>[];
        final StreamSubscription<MarketingContent> sub = repo.watch().listen(
          emitted.add,
        );
        addTearDown(sub.cancel);

        await repo.refresh();
        await Future<void>.delayed(Duration.zero);

        expect(repo.current.gym.tagline.en, 'Train hard. Wear it louder.');
        expect(emitted, isEmpty);
        expect(await storedFeed(), isNull);
      },
    );

    test('refresh never throws, whatever the fetcher throws', () async {
      for (final Object error in <Object>[
        const SocketException('offline'),
        TimeoutException('slow'),
        StateError('boom'),
        UnsupportedError('boom'),
        ArgumentError('boom'),
      ]) {
        final CachedMarketingContentRepository repo = await open(
          FakeFetcher(() async => throw error),
        );
        addTearDown(repo.dispose);
        await repo.refresh();
        expect(repo.current.gym.tagline.en, 'Train hard. Wear it louder.');
      }
    });

    test('a fetcher that throws synchronously is contained too', () async {
      final CachedMarketingContentRepository repo =
          await CachedMarketingContentRepository.open(
            loadBundled: () async => bundledRaw(),
            fetch: (Uri url) => throw StateError('sync boom'),
          );
      addTearDown(repo.dispose);
      await repo.refresh();
    });

    test('overlapping refreshes make one request', () async {
      final Completer<String> gate = Completer<String>();
      final FakeFetcher fetcher = FakeFetcher(() => gate.future);
      final CachedMarketingContentRepository repo = await open(fetcher);
      addTearDown(repo.dispose);

      final Future<void> a = repo.refresh();
      final Future<void> b = repo.refresh();
      gate.complete(feedRaw());
      await Future.wait(<Future<void>>[a, b]);

      expect(fetcher.calls, hasLength(1));
    });

    test('a failed refresh can be retried', () async {
      int attempt = 0;
      final FakeFetcher fetcher = FakeFetcher(() async {
        attempt++;
        if (attempt == 1) {
          throw const SocketException('offline');
        }
        return feedRaw(tagline: 'Second try');
      });
      final CachedMarketingContentRepository repo = await open(fetcher);
      addTearDown(repo.dispose);

      await repo.refresh();
      expect(repo.current.gym.tagline.en, 'Train hard. Wear it louder.');
      await repo.refresh();
      expect(repo.current.gym.tagline.en, 'Second try');
    });

    test('refresh after dispose is a quiet no-op', () async {
      final CachedMarketingContentRepository repo = await open(
        FakeFetcher(() async => feedRaw()),
      );
      repo.dispose();
      await repo.refresh();
    });
  });

  group('marketingContentProvider', () {
    ProviderContainer containerWith(FakeFetcher fetcher) {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          marketingFeedFetcherProvider.overrideWithValue(fetcher.call),
          marketingBundledLoaderProvider.overrideWithValue(
            () async => bundledRaw(),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test(
      'shows the starting content at once, then the refreshed feed',
      () async {
        final FakeFetcher fetcher = FakeFetcher(
          () async => feedRaw(tagline: 'Fresh from the site'),
        );
        final ProviderContainer container = containerWith(fetcher);

        final List<String> taglines = <String>[];
        final Completer<void> sawFresh = Completer<void>();
        container.listen<AsyncValue<MarketingContent>>(
          marketingContentProvider,
          (AsyncValue<MarketingContent>? _, AsyncValue<MarketingContent> next) {
            final MarketingContent? c = next.value;
            if (c == null) {
              return;
            }
            taglines.add(c.gym.tagline.en);
            if (c.gym.tagline.en == 'Fresh from the site' &&
                !sawFresh.isCompleted) {
              sawFresh.complete();
            }
          },
          fireImmediately: true,
        );

        await sawFresh.future.timeout(const Duration(seconds: 5));
        expect(taglines, <String>[
          'Train hard. Wear it louder.',
          'Fresh from the site',
        ]);
        expect(fetcher.calls, hasLength(1), reason: 'once per app start');
      },
    );

    test('offline: the bundled snapshot is still served', () async {
      final ProviderContainer container = containerWith(
        FakeFetcher(() async => throw const SocketException('offline')),
      );
      // Riverpod 3 pauses a provider nobody listens to, so listen as a screen
      // would.
      final ProviderSubscription<AsyncValue<MarketingContent>> sub = container
          .listen(marketingContentProvider, (_, _) {});
      addTearDown(sub.close);
      final MarketingContent content = await container.read(
        marketingContentProvider.future,
      );
      expect(content.pricing.tiers, hasLength(4));
    });
  });

  group('fetchMarketingFeed (real HttpClient, loopback server)', () {
    late HttpServer server;
    late Uri url;
    Future<void> Function(HttpRequest) handler = (HttpRequest r) async {};

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      url = Uri.parse('http://127.0.0.1:${server.port}/app/content.json');
      server.listen((HttpRequest request) => handler(request));
    });
    tearDown(() => server.close(force: true));

    test('returns the body of a 200', () async {
      handler = (HttpRequest r) async {
        r.response
          ..headers.contentType = ContentType.json
          ..write('{"hello":"नमस्ते"}');
        await r.response.close();
      };
      expect(await fetchMarketingFeed(url), '{"hello":"नमस्ते"}');
    });

    test('a non-200 is an error, not a body', () async {
      handler = (HttpRequest r) async {
        r.response
          ..statusCode = 503
          ..write('maintenance');
        await r.response.close();
      };
      await expectLater(fetchMarketingFeed(url), throwsA(isA<HttpException>()));
    });

    test('a server that never answers times out', () async {
      handler = (HttpRequest r) async {
        // Hold the connection open and say nothing.
      };
      await expectLater(
        fetchMarketingFeed(url, timeout: const Duration(milliseconds: 200)),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('the default timeout is ten seconds', () {
      expect(kMarketingFetchTimeout, const Duration(seconds: 10));
    });
  });
}
