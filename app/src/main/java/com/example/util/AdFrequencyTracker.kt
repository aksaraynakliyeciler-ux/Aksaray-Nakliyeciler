package com.example.util

import java.time.LocalDate
import java.time.ZoneId

enum class AdCategory {
    CATEGORY_A, // İlan Detayı
    CATEGORY_B, // Arama / Filtre
    CATEGORY_C, // Hatlar & Mesafe
    CATEGORY_D  // Yol Yardımı
}

object AdFrequencyTracker {
    var isSubscribed: Boolean = false

    private var countAB: Int = 0
    private var countCD: Int = 0
    private var lastResetDate: String = ""

    val istanbulZone: ZoneId = ZoneId.of("Europe/Istanbul")

    fun getCountAB(): Int = countAB
    fun getCountCD(): Int = countCD

    fun resetForTesting() {
        countAB = 0
        countCD = 0
        isSubscribed = false
        lastResetDate = ""
    }

    /**
     * Checks if an ad should be triggered based on category rules:
     * - If isSubscribed == true -> always false (bypassed).
     * - Category A & B (or Searches / Post Ads):
     *   İlk 2 işlem tamamen ücretsiz (reklamsız).
     *   3. işlemden itibaren "1 reklam, 1 reklamsız" döngüsü:
     *   1 -> false (ücretsiz)
     *   2 -> false (ücretsiz)
     *   3 -> true (reklamlı)
     *   4 -> false (reklamsız)
     *   5 -> true (reklamlı)
     *   6 -> false (reklamsız)
     *   ... (tek sayılar >= 3: true, çift sayılar: false)
     * - Category C & D: First 1 free, next 2 with ad ((count % 3) == 2 || (count % 3) == 0).
     */
    fun shouldTriggerAd(category: AdCategory): Boolean {
        if (isSubscribed) return false

        checkDailyReset()

        return when (category) {
            AdCategory.CATEGORY_A, AdCategory.CATEGORY_B -> {
                countAB++
                if (countAB <= 2) {
                    false
                } else {
                    countAB % 2 != 0 // 3 -> true, 4 -> false, 5 -> true, 6 -> false
                }
            }
            AdCategory.CATEGORY_C, AdCategory.CATEGORY_D -> {
                // Hatlar ve Yardım Kısmı: İlk kullanım reklamsız (1), 2. kullanım reklamlı (2) (1 reklamsız, 1 reklamlı döngü)
                countCD++
                countCD % 2 == 0 // 1 -> false, 2 -> true, 3 -> false, 4 -> true
            }
        }
    }

    private fun checkDailyReset() {
        val today = LocalDate.now(istanbulZone).toString()
        if (lastResetDate != today) {
            countAB = 0
            countCD = 0
            lastResetDate = today
        }
    }
}
