/// Turns whatever a catalogue (or a title, or a key) says about an episode
/// number into the one integer the interface shows.
///
/// Sources are inconsistent: some publish `episode_number`, some only
/// `order_id`, some put the number inside «الحلقة 12» with Arabic-Indic
/// digits, and some publish nothing at all. Reading the number once here keeps
/// the details page, the player, the next/previous labels, the progress rows
/// and the notifications in agreement.
library;

final RegExp _arabicIndic = RegExp('[\u0660-\u0669]');
final RegExp _extendedIndic = RegExp('[\u06F0-\u06F9]');

/// Folds Arabic-Indic and Persian-Indic digits to ASCII, so '١٢' reads as 12.
String normalizeDigits(String value) {
  if (!_arabicIndic.hasMatch(value) && !_extendedIndic.hasMatch(value)) {
    return value;
  }
  final StringBuffer buffer = StringBuffer();
  for (final int rune in value.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + (rune - 0x0660));
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + (rune - 0x06F0));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// The number carried by a title, e.g. «الحلقة 12», «الحلقه ١٢», «EP 7» or
/// «12.5» (a decimal reads as its whole part).
int? episodeNumberFromTitle(String? title) {
  if (title == null || title.trim().isEmpty) return null;
  final String normalized = normalizeDigits(title);
  final RegExpMatch? labelled = RegExp(
    r'(?:الحلق[هة]|حلق[هة]|episode|ep|e)\s*[.:#-]?\s*(\d{1,4})(?:\.\d+)?',
    caseSensitive: false,
  ).firstMatch(normalized);
  if (labelled != null) {
    final int? value = int.tryParse(labelled.group(1)!);
    if (value != null && value > 0) return value;
  }
  // A title that is only a number, such as «7» or «١٢».
  final RegExpMatch? bare = RegExp(r'^\s*(\d{1,4})(?:\.\d+)?\s*$')
      .firstMatch(normalized);
  if (bare != null) {
    final int? value = int.tryParse(bare.group(1)!);
    if (value != null && value > 0) return value;
  }
  return null;
}

/// The best number available for an episode, in order of trust: what the
/// source declared, what its title says, what its key says, and only then its
/// position in the list.
int resolveEpisodeNumber({
  int? declared,
  String? title,
  String? key,
  int? fallbackIndex,
}) {
  if (declared != null && declared > 0) return declared;
  final int? fromTitle = episodeNumberFromTitle(title);
  if (fromTitle != null) return fromTitle;
  if (key != null && key.isNotEmpty) {
    final int? fromKey = int.tryParse(normalizeDigits(key));
    if (fromKey != null && fromKey > 0) return fromKey;
  }
  return fallbackIndex ?? 0;
}
