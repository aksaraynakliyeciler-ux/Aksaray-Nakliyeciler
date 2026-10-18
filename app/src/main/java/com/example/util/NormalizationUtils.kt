package com.example.util

import java.util.Locale

object NormalizationUtils {

    /**
     * Normalizes Turkish strings by explicitly handling dotted 'İ' -> 'i' and dotless 'I' -> 'ı'
     * before lowercase conversion to prevent locale collation bugs.
     */
    fun normalizeTr(input: String): String {
        if (input.isEmpty()) return ""
        return input
            .replace("İ", "i")
            .replace("I", "ı")
            .replace("Ğ", "ğ")
            .replace("Ü", "ü")
            .replace("Ş", "ş")
            .replace("Ö", "ö")
            .replace("Ç", "ç")
            .lowercase(Locale.forLanguageTag("tr-TR"))
    }

    /**
     * Checks if [source] contains [query] in a Turkish-aware manner.
     * Supports both exact Turkish matching and transliterated search.
     */
    fun containsTr(source: String, query: String): Boolean {
        val normSource = normalizeTr(source)
        val normQuery = normalizeTr(query)
        if (normQuery.isEmpty()) return true
        if (normSource.contains(normQuery)) return true

        val asciiSource = slugifyTopic(source).replace("-", "")
        val asciiQuery = slugifyTopic(query).replace("-", "")
        return asciiQuery.isNotEmpty() && asciiSource.contains(asciiQuery)
    }

    /**
     * Standardizes Turkish GSM phone numbers strictly to +905XXXXXXXXX.
     * Throws IllegalArgumentException on invalid input.
     */
    fun normalizePhoneNumber(rawInput: String): String {
        val digitsOnly = rawInput.filter { it.isDigit() }
        if (digitsOnly.isEmpty()) {
            throw IllegalArgumentException("Telefon numarası boş olamaz")
        }

        val nationalDigits = when {
            digitsOnly.length == 10 && digitsOnly.startsWith("5") -> digitsOnly
            digitsOnly.length == 11 && digitsOnly.startsWith("05") -> digitsOnly.substring(1)
            digitsOnly.length == 12 && digitsOnly.startsWith("905") -> digitsOnly.substring(2)
            digitsOnly.length == 14 && digitsOnly.startsWith("00905") -> digitsOnly.substring(4)
            else -> throw IllegalArgumentException("Geçersiz telefon formatı. 5 ile başlayan 10 haneli GSM numarası olmalıdır.")
        }

        if (nationalDigits.length != 10 || !nationalDigits.startsWith("5")) {
            throw IllegalArgumentException("Geçersiz operatör kodu.")
        }

        return "+90$nationalDigits"
    }

    /**
     * Sanitizes strings into valid FCM topic names matching ^[a-zA-Z0-9-_.~%]{1,900}$
     */
    fun slugifyTopic(input: String): String {
        if (input.isBlank()) return "general"

        val trMap = mapOf(
            'ç' to 'c', 'Ç' to 'c',
            'ğ' to 'g', 'Ğ' to 'g',
            'ı' to 'i', 'I' to 'i', 'İ' to 'i', 'i' to 'i',
            'ö' to 'o', 'Ö' to 'o',
            'ş' to 's', 'Ş' to 's',
            'ü' to 'u', 'Ü' to 'u'
        )

        val replaced = buildString {
            for (char in input) {
                append(trMap[char] ?: char)
            }
        }.lowercase(Locale.ROOT).trim()

        val sanitized = replaced
            .replace(Regex("[^a-z0-9]"), "-")
            .replace(Regex("-+"), "-")
            .trim('-')

        if (sanitized.isEmpty()) return "general"
        return if (sanitized.length > 900) sanitized.substring(0, 900) else sanitized
    }

    /**
     * Computes standard SHA-256 hash for secure string comparisons.
     */
    fun sha256(input: String): String {
        val md = java.security.MessageDigest.getInstance("SHA-256")
        val digest = md.digest(input.toByteArray(Charsets.UTF_8))
        return digest.joinToString("") { "%02x".format(it) }
    }
}
