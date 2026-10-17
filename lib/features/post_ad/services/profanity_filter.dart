import '../../../core/utils/normalization_utils.dart';

class ProfanityFilterService {
  // Banned and offensive words in Turkish
  static final Set<String> _blacklistedWords = {
    'küfür1', 'küfür2', 'piç', 'orospu', 'sik', 'sikerim', 'yarrak',
    'amk', 'aq', 'oç', 'göt', 'ibne', 'şerefsiz', 'pezevenk', 'kahpe',
    'dolandırıcı', 'sahtekar', 'hırsız', 'bahis', 'kumar'
  };

  /// Checks if the provided text contains any blacklisted offensive words.
  /// Uses normalizeTr to prevent obfuscation through Turkish case variations.
  static bool hasProfanity(String text) {
    if (text.isEmpty) return false;
    final normalized = normalizeTr(text);
    final words = normalized.split(RegExp(r'[\s,.;:!?\-/]+'));

    for (final word in words) {
      if (_blacklistedWords.contains(word)) {
        return true;
      }
    }

    // Substring match for critical obscenities
    for (final banned in _blacklistedWords) {
      if (banned.length >= 3 && normalized.contains(banned)) {
        return true;
      }
    }

    return false;
  }
}
