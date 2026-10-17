package com.example

import com.example.util.AdCategory
import com.example.util.AdFrequencyTracker
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

class AdFrequencyTrackerTest {

    @Before
    fun setUp() {
        AdFrequencyTracker.resetForTesting()
    }

    @Test
    fun testCategoryAB_frequency() {
        // İlk 2 işlem tamamen ücretsiz (reklamsız)
        assertFalse(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_A)) // 1. işlem -> ücretsiz
        assertFalse(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_B)) // 2. işlem -> ücretsiz
        // 3. işlemden itibaren 1 reklam, 1 reklamsız döngüsü
        assertTrue(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_A))  // 3. işlem -> reklamlı
        assertFalse(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_B)) // 4. işlem -> reklamsız
        assertTrue(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_A))  // 5. işlem -> reklamlı
        assertFalse(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_B)) // 6. işlem -> reklamsız
    }

    @Test
    fun testCategoryCD_frequency() {
        // First 1 free
        assertFalse(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_C))
        // Next 2 have ads
        assertTrue(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_C))
        assertTrue(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_D))

        // Next 1 free
        assertFalse(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_D))
        // Next 2 have ads
        assertTrue(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_C))
        assertTrue(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_D))
    }

    @Test
    fun testSubscriberExemption() {
        AdFrequencyTracker.isSubscribed = true

        // None should trigger ad
        for (i in 1..10) {
            assertFalse(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_A))
            assertFalse(AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_C))
        }
    }
}
