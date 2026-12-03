@Tags(['source-smoke'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:anilord/core/sources/anime_source.dart';
import 'package:anilord/core/sources/extractors/video_extractors.dart';
import 'package:anilord/core/sources/models/anime_filters.dart';
import 'package:anilord/core/sources/models/anime_ref.dart';
import 'package:anilord/core/sources/sources/cartoon_source.dart';
import 'package:anilord/core/sources/sources/catalogue_source.dart';
import 'package:anilord/core/sources/support/search_index.dart';
import 'package:anilord/core/sources/support/source_http.dart';

/// Live smoke test for every ported catalogue.
///
/// It is tagged `source-smoke` and skipped by default. CI never runs it.
/// Run it locally with:
///
///     flutter test --run-skipped test/sources
void main() {
  final extraction = VideoExtraction(SourceHttp.mediaClient());
  final firestore = FirestoreClient(SourceHttp.jsonClient());
  final index = SearchIndexClient(SourceHttp.jsonClient(), firestore);
  final sources = <AnimeSource>[
    CatalogueSource(index, firestore, extraction),
    CartoonSource(
      SourceHttp.textClient(),
      catalogue: CartoonCatalogue.spaceToonGo,
    ),
    CartoonSource(
      SourceHttp.textClient(),
      catalogue: CartoonCatalogue.classic,
    ),
  ];

  test(
    'every catalogue answers every feature',
    () async {
      final rows = <String, List<String>>{};
      for (final source in sources) {
        // Header order: latest, featured, search, details, episodes, servers.
        final row = <String>[];
        rows[source.id] = row;

        row.add(await _step(() async {
          final latest = await source.getLatestEpisodes(0);
          if (latest.items.isEmpty) throw StateError('no latest items');
        }));

        AnimeRef? animeRef;
        row.add(await _step(() async {
          final featured = await source.getFeatured(0);
          animeRef = featured.items.firstOrNull?.ref;
          if (featured.items.isEmpty) throw StateError('no featured items');
        }));

        row.add(await _step(() async {
          final found = await source.search('ناروتو', const AnimeFilters(), 0);
          animeRef ??= found.items.firstOrNull?.ref;
        }));

        final ref = animeRef;
        if (ref == null) {
          row.addAll(const <String>['skip', 'skip', 'skip']);
          continue;
        }

        row.add(await _step(() => source.getDetails(ref)));

        EpisodeRef? firstEpisode;
        row.add(await _step(() async {
          final episodes = await source.getEpisodes(ref);
          firstEpisode = episodes.firstOrNull?.ref;
          if (firstEpisode == null) throw StateError('no episodes');
        }));

        final episode = firstEpisode;
        if (episode == null) {
          row.add('skip');
          continue;
        }
        row.add(await _step(() async {
          final servers = await source.getServers(episode);
          if (servers.isEmpty) throw StateError('no servers');
        }));
      }

      _print(rows);
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}

Future<String> _step(Future<void> Function() run) async {
  try {
    await run();
    return 'pass';
  } on Object catch (error) {
    return 'fail(${error.runtimeType})';
  }
}

void _print(Map<String, List<String>> rows) {
  const headers = <String>[
    'latest',
    'featured',
    'search',
    'details',
    'episodes',
    'servers',
  ];
  final lines = <String>[
    'catalogue'.padRight(24) + headers.map((h) => h.padRight(18)).join(),
  ];
  for (final entry in rows.entries) {
    final cells = <String>[];
    for (var i = 0; i < headers.length; i++) {
      cells.add((entry.value.elementAtOrNull(i) ?? 'skip').padRight(18));
    }
    lines.add(entry.key.padRight(24) + cells.join());
  }
  // ignore: avoid_print
  print('\n${lines.join('\n')}\n');
}
