import 'package:flutter/foundation.dart';

import 'package:anilord/core/sources/models/anime_ref.dart';

Map<String, Object?> _asMap(Object? value) => value is Map
    ? value.map<String, Object?>(
        (Object? key, Object? value) => MapEntry<String, Object?>(key.toString(), value),
      )
    : const <String, Object?>{};

/// The watch progress of one episode.
@immutable
class WatchProgress {
  const WatchProgress({
    required this.animeRef,
    required this.episodeRef,
    required this.episodeNumber,
    required this.positionMs,
    required this.durationMs,
    required this.isWatched,
    required this.updatedAt,
  });

  final AnimeRef animeRef;
  final EpisodeRef episodeRef;
  final int episodeNumber;
  final int positionMs;
  final int durationMs;
  final bool isWatched;
  final DateTime updatedAt;

  /// The watched share of the episode, `0` when the duration is unknown.
  double get fraction {
    if (durationMs <= 0) return 0;
    return (positionMs / durationMs).clamp(0.0, 1.0);
  }

  WatchProgress copyWith({
    int? positionMs,
    int? durationMs,
    bool? isWatched,
    DateTime? updatedAt,
  }) {
    return WatchProgress(
      animeRef: animeRef,
      episodeRef: episodeRef,
      episodeNumber: episodeNumber,
      positionMs: positionMs ?? this.positionMs,
      durationMs: durationMs ?? this.durationMs,
      isWatched: isWatched ?? this.isWatched,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'animeRef': animeRef.toJson(),
    'episodeRef': episodeRef.toJson(),
    'episodeNumber': episodeNumber,
    'positionMs': positionMs,
    'durationMs': durationMs,
    'isWatched': isWatched,
    'updatedAt': updatedAt.toIso8601String(),
  };

  static WatchProgress fromJson(Map<String, Object?> json) => WatchProgress(
    animeRef: AnimeRef.fromJson(_asMap(json['animeRef'])),
    episodeRef: EpisodeRef.fromJson(_asMap(json['episodeRef'])),
    episodeNumber: (json['episodeNumber'] as num?)?.toInt() ?? 0,
    positionMs: (json['positionMs'] as num?)?.toInt() ?? 0,
    durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
    isWatched: json['isWatched'] == true,
    updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
        DateTime.now(),
  );

  @override
  bool operator ==(Object other) =>
      other is WatchProgress &&
      other.episodeRef == episodeRef &&
      other.episodeNumber == episodeNumber &&
      other.positionMs == positionMs &&
      other.durationMs == durationMs &&
      other.isWatched == isWatched &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    episodeRef,
    episodeNumber,
    positionMs,
    durationMs,
    isWatched,
    updatedAt,
  );
}
