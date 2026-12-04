import 'package:flutter/foundation.dart';

import 'package:anilord/core/sources/models/anime_ref.dart';
import 'package:anilord/core/sources/models/anime_summary.dart';
import 'package:anilord/features/library/domain/library_section.dart';

Map<String, Object?> _asMap(Object? value) => value is Map
    ? value.map<String, Object?>(
        (Object? key, Object? value) => MapEntry<String, Object?>(key.toString(), value),
      )
    : const <String, Object?>{};

/// One title saved in the library: a full snapshot, so the shelf keeps
/// working without a network request.
@immutable
class LibraryEntry {
  const LibraryEntry({
    required this.animeRef,
    required this.snapshot,
    required this.section,
    required this.addedAt,
    required this.updatedAt,
  });

  final AnimeRef animeRef;
  final AnimeSummary snapshot;
  final LibrarySection section;
  final DateTime addedAt;
  final DateTime updatedAt;

  LibraryEntry copyWith({
    AnimeSummary? snapshot,
    LibrarySection? section,
    DateTime? updatedAt,
  }) {
    return LibraryEntry(
      animeRef: animeRef,
      snapshot: snapshot ?? this.snapshot,
      section: section ?? this.section,
      addedAt: addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'animeRef': animeRef.toJson(),
    'snapshot': snapshot.toJson(),
    'section': section.name,
    'addedAt': addedAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  static LibraryEntry fromJson(Map<String, Object?> json) => LibraryEntry(
    animeRef: AnimeRef.fromJson(_asMap(json['animeRef'])),
    snapshot: AnimeSummary.fromJson(_asMap(json['snapshot'])),
    section: LibrarySection.values.firstWhere(
      (LibrarySection section) => section.name == json['section'],
      orElse: () => LibrarySection.later,
    ),
    addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
        DateTime.now(),
    updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
        DateTime.now(),
  );

  @override
  bool operator ==(Object other) =>
      other is LibraryEntry &&
      other.animeRef == animeRef &&
      other.snapshot == snapshot &&
      other.section == section &&
      other.addedAt == addedAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(animeRef, snapshot, section, addedAt, updatedAt);
}
