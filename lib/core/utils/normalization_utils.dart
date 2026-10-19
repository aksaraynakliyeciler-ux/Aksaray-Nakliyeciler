/// String normalization and helper utilities for Aksaray Nakliyeciler platform.
library normalization_utils;

/// Normalizes Turkish strings by properly handling Turkish dotted/dotless I/İ
/// before case conversion, preventing Turkish locale collation and search bugs.
/// Rules:
/// - 'İ' -> 'i'
/// - 'I' -> 'ı'
/// Followed by lowercase conversion.
String normalizeTr(String input) {
  if (input.isEmpty) return '';
  return input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .replaceAll('Ğ', 'ğ')
      .replaceAll('Ü', 'ü')
      .replaceAll('Ş', 'ş')
      .replaceAll('Ö', 'ö')
      .replaceAll('Ç', 'ç')
      .toLowerCase()
      .replaceAll('\u0307', '') // Unicode combining dot above cleanup
      .trim();
}

/// Converts string to uppercase following strict Turkish rules:
/// 'i' -> 'İ', 'ı' -> 'I', 'ğ' -> 'Ğ', 'ü' -> 'Ü', 'ş' -> 'Ş', 'ö' -> 'Ö', 'ç' -> 'Ç'
String toTurkishUpper(String input) {
  if (input.isEmpty) return '';
  return input
      .replaceAll('i', 'İ')
      .replaceAll('ı', 'I')
      .replaceAll('ğ', 'Ğ')
      .replaceAll('ü', 'Ü')
      .replaceAll('ş', 'Ş')
      .replaceAll('ö', 'Ö')
      .replaceAll('ç', 'Ç')
      .toUpperCase();
}

/// Converts string to lowercase following strict Turkish rules:
/// 'İ' -> 'i', 'I' -> 'ı', 'Ğ' -> 'ğ', 'Ü' -> 'ü', 'Ş' -> 'ş', 'Ö' -> 'ö', 'Ç' -> 'ç'
String toTurkishLower(String input) {
  if (input.isEmpty) return '';
  return input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .replaceAll('Ğ', 'ğ')
      .replaceAll('Ü', 'ü')
      .replaceAll('Ş', 'ş')
      .replaceAll('Ö', 'ö')
      .replaceAll('Ç', 'ç')
      .toLowerCase();
}

/// Checks if [source] contains [query] in a Turkish-aware manner.
/// Supports both exact Turkish character matching and flexible ASCII transliteration
/// so drivers can search using either Turkish characters (ç, ğ, ı, ö, ş, ü) or Latin equivalents.
bool containsTr(String source, String query) {
  final normSource = normalizeTr(source);
  final normQuery = normalizeTr(query);
  if (normQuery.isEmpty) return true;
  if (normSource.contains(normQuery)) return true;

  // Check interchangeable i / ı representation (e.g. 'isparta' matches 'ısparta')
  final trIQuery = normQuery.replaceAll('ı', 'i');
  final trISource = normSource.replaceAll('ı', 'i');
  if (trISource.contains(trIQuery)) return true;

  // Fallback: check transliterated text (e.g. 'isik' matches 'ışık', 'corlu' matches 'çorlu')
  final asciiSource = slugifyTopic(source).replaceAll('-', '');
  final asciiQuery = slugifyTopic(query).replaceAll('-', '');
  return asciiQuery.isNotEmpty && asciiSource.contains(asciiQuery);
}

/// Normalizes Turkish phone numbers to strict international E.164 standard:
/// Format: +905XXXXXXXXX (13 characters)
/// Throws [ArgumentError] if the phone number is invalid or cannot be normalized.
String normalizePhoneNumber(String rawInput) {
  // Strip all non-digit characters except leading '+'
  final digitsOnly = rawInput.replaceAll(RegExp(r'\D'), '');

  if (digitsOnly.isEmpty) {
    throw ArgumentError('Telefon numarası boş olamaz');
  }

  String nationalDigits = '';

  if (digitsOnly.length == 10 && digitsOnly.startsWith('5')) {
    // e.g. 5321234567
    nationalDigits = digitsOnly;
  } else if (digitsOnly.length == 11 && digitsOnly.startsWith('05')) {
    // e.g. 05321234567
    nationalDigits = digitsOnly.substring(1);
  } else if (digitsOnly.length == 12 && digitsOnly.startsWith('905')) {
    // e.g. 905321234567
    nationalDigits = digitsOnly.substring(2);
  } else if (digitsOnly.length == 14 && digitsOnly.startsWith('00905')) {
    // e.g. 00905321234567
    nationalDigits = digitsOnly.substring(4);
  } else {
    throw ArgumentError(
      'Geçersiz telefon formatı. Numara 5 ile başlayan 10 haneli geçerli bir Türk GSM numarası olmalıdır.',
    );
  }

  if (nationalDigits.length != 10 || !nationalDigits.startsWith('5')) {
    throw ArgumentError('Geçersiz GSM operatör kodu. Numara 5 ile başlamalıdır.');
  }

  return '+90$nationalDigits';
}

/// Sanitizes strings into valid Firebase Cloud Messaging (FCM) topic names.
/// Topics must match the regex: [a-zA-Z0-9-_.~%]{1,900}
String slugifyTopic(String input) {
  if (input.trim().isEmpty) return 'general';

  // Turkish character transliteration map
  final Map<String, String> trMap = {
    'ç': 'c', 'Ç': 'c',
    'ğ': 'g', 'Ğ': 'g',
    'ı': 'i', 'I': 'i', 'İ': 'i', 'i': 'i',
    'ö': 'o', 'Ö': 'o',
    'ş': 's', 'Ş': 's',
    'ü': 'u', 'Ü': 'u',
  };

  String output = input;
  trMap.forEach((key, val) {
    output = output.replaceAll(key, val);
  });

  output = output.toLowerCase().trim();
  // Replace spaces and punctuation with hyphens
  output = output.replaceAll(RegExp(r'[^a-z0-9]'), '-');
  // Consolidate consecutive hyphens
  output = output.replaceAll(RegExp(r'-+'), '-');
  // Strip leading and trailing hyphens
  output = output.replaceAll(RegExp(r'^-+|-+$'), '');

  return output.isEmpty ? 'general' : output;
}
