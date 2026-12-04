import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:anilord/core/utils/preferences.dart';

/// Every setting the player reads. The Settings screen will edit the same
/// controller in a later stage.
@immutable
class PlayerPreferences {
  const PlayerPreferences({
    this.quality,
    this.speed = 1,
    this.seekSeconds = 10,
    this.autoPlayNext = true,
    this.skipIntro = true,
    this.resume = true,
    this.autoPip = true,
    this.subtitleSize = 1,
    this.subtitleColor = 0xFFFFFFFF,
    this.subtitleBackground = true,
    this.gestures = true,
  });

  /// Preferred quality, `null` for the highest available.
  final String? quality;
  final double speed;
  final int seekSeconds;
  final bool autoPlayNext;
  final bool skipIntro;
  final bool resume;
  final bool autoPip;

  /// Subtitle size step: 0 small, 1 medium, 2 large.
  final int subtitleSize;
  final int subtitleColor;
  final bool subtitleBackground;
  final bool gestures;

  double get subtitleFontSize => switch (subtitleSize) {
    0 => 22,
    2 => 38,
    _ => 30,
  };

  PlayerPreferences copyWith({
    String? quality,
    double? speed,
    int? seekSeconds,
    bool? autoPlayNext,
    bool? skipIntro,
    bool? resume,
    bool? autoPip,
    int? subtitleSize,
    int? subtitleColor,
    bool? subtitleBackground,
    bool? gestures,
  }) {
    return PlayerPreferences(
      quality: quality ?? this.quality,
      speed: speed ?? this.speed,
      seekSeconds: seekSeconds ?? this.seekSeconds,
      autoPlayNext: autoPlayNext ?? this.autoPlayNext,
      skipIntro: skipIntro ?? this.skipIntro,
      resume: resume ?? this.resume,
      autoPip: autoPip ?? this.autoPip,
      subtitleSize: subtitleSize ?? this.subtitleSize,
      subtitleColor: subtitleColor ?? this.subtitleColor,
      subtitleBackground: subtitleBackground ?? this.subtitleBackground,
      gestures: gestures ?? this.gestures,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'quality': quality,
    'speed': speed,
    'seekSeconds': seekSeconds,
    'autoPlayNext': autoPlayNext,
    'skipIntro': skipIntro,
    'resume': resume,
    'autoPip': autoPip,
    'subtitleSize': subtitleSize,
    'subtitleColor': subtitleColor,
    'subtitleBackground': subtitleBackground,
    'gestures': gestures,
  };

  static PlayerPreferences fromJson(Map<String, Object?> json) {
    return PlayerPreferences(
      quality: json['quality'] as String?,
      speed: (json['speed'] as num?)?.toDouble() ?? 1,
      seekSeconds: (json['seekSeconds'] as num?)?.toInt() ?? 10,
      autoPlayNext: json['autoPlayNext'] as bool? ?? true,
      skipIntro: json['skipIntro'] as bool? ?? true,
      resume: json['resume'] as bool? ?? true,
      autoPip: json['autoPip'] as bool? ?? true,
      subtitleSize: (json['subtitleSize'] as num?)?.toInt() ?? 1,
      subtitleColor: (json['subtitleColor'] as num?)?.toInt() ?? 0xFFFFFFFF,
      subtitleBackground: json['subtitleBackground'] as bool? ?? true,
      gestures: json['gestures'] as bool? ?? true,
    );
  }
}

const String _preferencesKey = 'player.preferences';

class PlayerPreferencesController extends Notifier<PlayerPreferences> {
  @override
  PlayerPreferences build() {
    final String? raw =
        ref.read(sharedPreferencesProvider).getString(_preferencesKey);
    if (raw == null) return const PlayerPreferences();
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) {
        return PlayerPreferences.fromJson(<String, Object?>{
          for (final MapEntry<Object?, Object?> entry in decoded.entries)
            entry.key.toString(): entry.value,
        });
      }
    } on Object {
      // Fall back to the defaults.
    }
    return const PlayerPreferences();
  }

  Future<void> update(PlayerPreferences preferences) async {
    state = preferences;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_preferencesKey, jsonEncode(preferences.toJson()));
  }
}

final playerPreferencesProvider =
    NotifierProvider<PlayerPreferencesController, PlayerPreferences>(
  PlayerPreferencesController.new,
);
