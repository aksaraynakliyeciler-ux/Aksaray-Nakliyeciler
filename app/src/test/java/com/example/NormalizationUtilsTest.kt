package com.example

import com.example.util.NormalizationUtils
import org.junit.Assert.assertEquals
import org.junit.Assert.fail
import org.junit.Test

class NormalizationUtilsTest {

    @Test
    fun testNormalizeTr_dottedAndDotlessI() {
        assertEquals("istanbul", NormalizationUtils.normalizeTr("İSTANBUL"))
        assertEquals("ısparta", NormalizationUtils.normalizeTr("ISPARTA"))
        assertEquals("ığdır", NormalizationUtils.normalizeTr("IĞDIR"))
        assertEquals("izmir", NormalizationUtils.normalizeTr("İZMİR"))
        assertEquals("şanlıurfa", NormalizationUtils.normalizeTr("ŞANLIURFA"))
        assertEquals("çankırı", NormalizationUtils.normalizeTr("ÇANKIRI"))
        assertEquals("ödemiş", NormalizationUtils.normalizeTr("ÖDEMİŞ"))
        assertEquals("", NormalizationUtils.normalizeTr(""))
    }

    @Test
    fun testNormalizePhoneNumber_validFormats() {
        assertEquals("+905321234567", NormalizationUtils.normalizePhoneNumber("5321234567"))
        assertEquals("+905321234567", NormalizationUtils.normalizePhoneNumber("0532 123 45 67"))
        assertEquals("+905321234567", NormalizationUtils.normalizePhoneNumber("0 (532) 123-4567"))
        assertEquals("+905321234567", NormalizationUtils.normalizePhoneNumber("+905321234567"))
        assertEquals("+905321234567", NormalizationUtils.normalizePhoneNumber("905321234567"))
        assertEquals("+905321234567", NormalizationUtils.normalizePhoneNumber("00905321234567"))
    }

    @Test
    fun testNormalizePhoneNumber_invalidFormats() {
        try {
            NormalizationUtils.normalizePhoneNumber("02123456789") // Landline
            fail("Should fail on landline")
        } catch (_: IllegalArgumentException) {}

        try {
            NormalizationUtils.normalizePhoneNumber("12345") // Too short
            fail("Should fail on short numbers")
        } catch (_: IllegalArgumentException) {}
    }

    @Test
    fun testSlugifyTopic_turkishFCM() {
        assertEquals("aksaray-istanbul", NormalizationUtils.slugifyTopic("Aksaray - İstanbul"))
        assertEquals("ic-anadolu-eskil", NormalizationUtils.slugifyTopic("İç Anadolu / Eskil"))
        assertEquals("agir-vasita-damper", NormalizationUtils.slugifyTopic("Ağır Vasıta & Damper"))
        assertEquals("general", NormalizationUtils.slugifyTopic("   "))
    }

    @Test
    fun testSha256_cryptographicHash() {
        val hash = NormalizationUtils.sha256("17159900440")
        assertEquals("fa75c24a51bf3625b7978f72b3bc64534ed8043ab50e3c8eb3e077c0ff460cc2", hash)
    }
}
