import 'dart:convert';

import 'package:flutter/foundation.dart';

/// An opaque handle to a title inside one source.
///
/// It carries the owning source and that source's own identifier so any request
/// can be routed back without the interface knowing which source it is. The
/// value is never displayed.
@immutable
class AnimeRef {
  const AnimeRef({required this.sourceId, required this.key, this.path});

  /// Internal source identifier.
  final String sourceId;

  /// The source's own identifier for the title.
  final String key;

  /// The source's content path, when it addresses its documents by path.
  final String? path;

  /// Text form used when a handle has to be stored or passed around.
  String get opaque => base64Url.encode(
    utf8.encode(
      jsonEncode(<String, Object?>{
        's': sourceId,
        'k': key,
        if (path != null) 'p': path,
      }),
    ),
  );

  static AnimeRef? parse(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      final decoded = jsonDecode(utf8.decode(base64Url.decode(value)));
      if (decoded is! Map) return null;
      final sourceId = decoded['s']?.toString() ?? '';
      final key = decoded['k']?.toString() ?? '';
      if (sourceId.isEmpty || key.isEmpty) return null;
      final path = decoded['p']?.toString();
      return AnimeRef(sourceId: sourceId, key: key, path: path);
    } on Object {
      return null;
    }
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'sourceId': sourceId,
    'key': key,
    'path': path,
  };

  static AnimeRef fromJson(Map<String, Object?> json) => AnimeRef(
    sourceId: json['sourceId'] as String? ?? '',
    key: json['key'] as String? ?? '',
    path: json['path'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is AnimeRef &&
      other.sourceId == sourceId &&
      other.key == key &&
      other.path == path;

  @override
  int get hashCode => Object.hash(sourceId, key, path);

  @override
  String toString() => 'AnimeRef(${sourceId.hashCode}, ${key.hashCode})';
}

/// An opaque handle to one episode of [anime].
@immutable
class EpisodeRef {
  const EpisodeRef({
    required this.sourceId,
    required this.animeKey,
    required this.key,
    this.animePath,
  });

  final String sourceId;
  final String animeKey;
  final String key;
  final String? animePath;

  AnimeRef get anime =>
      AnimeRef(sourceId: sourceId, key: animeKey, path: animePath);

  String get opaque => base64Url.encode(
    utf8.encode(
      jsonEncode(<String, Object?>{
        's': sourceId,
        'a': animeKey,
        'k': key,
        if (animePath != null) 'p': animePath,
      }),
    ),
  );

  static EpisodeRef? parse(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      final decoded = jsonDecode(utf8.decode(base64Url.decode(value)));
      if (decoded is! Map) return null;
      final sourceId = decoded['s']?.toString() ?? '';
      final animeKey = decoded['a']?.toString() ?? '';
      final key = decoded['k']?.toString() ?? '';
      if (sourceId.isEmpty || animeKey.isEmpty) return null;
      return EpisodeRef(
        sourceId: sourceId,
        animeKey: animeKey,
        key: key,
        animePath: decoded['p']?.toString(),
      );
    } on Object {
      return null;
    }
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'sourceId': sourceId,
    'animeKey': animeKey,
    'key': key,
    'animePath': animePath,
  };

  static EpisodeRef fromJson(Map<String, Object?> json) => EpisodeRef(
    sourceId: json['sourceId'] as String? ?? '',
    animeKey: json['animeKey'] as String? ?? '',
    key: json['key'] as String? ?? '',
    animePath: json['animePath'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is EpisodeRef &&
      other.sourceId == sourceId &&
      other.animeKey == animeKey &&
      other.key == key &&
      other.animePath == animePath;

  @override
  int get hashCode => Object.hash(sourceId, animeKey, key, animePath);

  @override
  String toString() =>
      'EpisodeRef(${sourceId.hashCode}, ${animeKey.hashCode}, ${key.hashCode})';
}
