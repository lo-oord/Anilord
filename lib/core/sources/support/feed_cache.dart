import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Small JSON store for the first page of a feed.
///
/// It exists so a feed can paint the cards it showed last time before the
/// network answers. Everything here is best effort: a missing plugin, a
/// read-only directory or a corrupt file only means the feed starts empty.
class FeedCache {
  FeedCache();

  static const Duration maxAge = Duration(hours: 12);

  Future<File?> _file(String name) async {
    try {
      final Directory directory = await getApplicationSupportDirectory();
      return File('${directory.path}/feed_$name.json');
    } on Object {
      return null;
    }
  }

  /// Items saved for [name] when they are younger than [maxAge].
  Future<List<Map<String, Object?>>?> read(String name) async {
    try {
      final File? file = await _file(name);
      if (file == null || !await file.exists()) return null;
      final Object? decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return null;
      final DateTime? savedAt = DateTime.tryParse(
        decoded['savedAt']?.toString() ?? '',
      );
      if (savedAt == null || DateTime.now().difference(savedAt) > maxAge) {
        return null;
      }
      final Object? items = decoded['items'];
      if (items is! List) return null;
      return <Map<String, Object?>>[
        for (final Object? item in items)
          if (item is Map) item.cast<String, Object?>(),
      ];
    } on Object {
      return null;
    }
  }

  Future<void> write(String name, List<Map<String, Object?>> items) async {
    try {
      final File? file = await _file(name);
      if (file == null) return;
      await file.writeAsString(
        jsonEncode(<String, Object?>{
          'savedAt': DateTime.now().toIso8601String(),
          'items': items,
        }),
        flush: true,
      );
    } on Object {
      // A cache that cannot be written only costs one request next time.
    }
  }
}
