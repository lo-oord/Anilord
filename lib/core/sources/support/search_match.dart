/// Matching for the catalogue's own search.
///
/// Arabic is folded before anything is compared (أ/إ/آ → ا, ة → ه, ى → ي,
/// diacritics and tatweel removed, Arabic-Indic digits → ASCII), and a token
/// still counts when it is a prefix of a word, when the words are in another
/// order, or when it is one edit away from a word — the usual typo.
library;

import 'package:anilord/core/sources/support/arabic_text.dart';
import 'package:anilord/core/sources/support/episode_number.dart';

final RegExp _diacritics = RegExp('[\u064B-\u0652\u0670\u0640\u06D6-\u06ED]');
final RegExp _spaces = RegExp(r'\s+');
const String _punctuation = '.,،؛:!?()[]{}«»"\'`~*_-–—/\\|+%&';

/// A comparable form of any title or query.
String searchNormalize(String value) {
  final String folded = normalizeArabicText(normalizeDigits(value))
      .replaceAll(_diacritics, '');
  final StringBuffer buffer = StringBuffer();
  for (final int rune in folded.runes) {
    final String char = String.fromCharCode(rune);
    buffer.write(_punctuation.contains(char) ? ' ' : char);
  }
  return buffer.toString().replaceAll(_spaces, ' ').trim();
}

/// Whether [haystack] (a title, its alternative titles and its genres) answers
/// [query]. Every query word has to land somewhere.
bool matchesSearch(String haystack, String query) {
  final String needle = searchNormalize(query);
  if (needle.isEmpty) return true;
  final String text = searchNormalize(haystack);
  if (text.isEmpty) return false;
  final List<String> words = text.split(' ');
  for (final String token in needle.split(' ')) {
    if (token.isEmpty) continue;
    if (!_tokenMatches(token, text, words)) return false;
  }
  return true;
}

bool _tokenMatches(String token, String text, List<String> words) {
  if (text.contains(token)) return true;
  // Partial words: «نارو» finds «ناروتو».
  if (token.length >= 2) {
    for (final String word in words) {
      if (word.startsWith(token)) return true;
      if (word.length > token.length && word.contains(token)) return true;
    }
  }
  // One typo in a long enough word.
  if (token.length >= 4) {
    for (final String word in words) {
      if ((word.length - token.length).abs() > 1) continue;
      if (_withinOneEdit(token, word)) return true;
    }
  }
  return false;
}

/// Damerau-free Levenshtein distance of at most one.
bool _withinOneEdit(String a, String b) {
  if (a == b) return true;
  final int aLength = a.length;
  final int bLength = b.length;
  if ((aLength - bLength).abs() > 1) return false;
  int i = 0;
  int j = 0;
  int edits = 0;
  while (i < aLength && j < bLength) {
    if (a[i] == b[j]) {
      i++;
      j++;
      continue;
    }
    edits++;
    if (edits > 1) return false;
    if (aLength > bLength) {
      i++;
    } else if (bLength > aLength) {
      j++;
    } else {
      i++;
      j++;
    }
  }
  if (i < aLength || j < bLength) edits++;
  return edits <= 1;
}

/// Ranking so the closest title comes first: an exact start beats a prefix,
/// which beats a word that contains the query.
int searchRank(String haystack, String query) {
  final String needle = searchNormalize(query);
  if (needle.isEmpty) return 0;
  final String text = searchNormalize(haystack);
  if (text == needle) return 4;
  if (text.startsWith(needle)) return 3;
  if (text.contains(needle)) return 2;
  for (final String word in text.split(' ')) {
    if (word.startsWith(needle)) return 1;
  }
  return 0;
}
