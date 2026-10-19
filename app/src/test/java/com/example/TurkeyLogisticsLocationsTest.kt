package com.example

import com.example.util.GoogleMapsRouteService
import com.example.util.TurkeyLogisticsLocations
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TurkeyLogisticsLocationsTest {

    @Test
    fun testAll81ProvincesCovered() {
        assertEquals("Türkiye'de 81 il bulunmalıdır", 81, TurkeyLogisticsLocations.PROVINCES.size)
        assertTrue(TurkeyLogisticsLocations.PROVINCES.contains("Aksaray"))
        assertTrue(TurkeyLogisticsLocations.PROVINCES.contains("İstanbul"))
        assertTrue(TurkeyLogisticsLocations.PROVINCES.contains("İzmir"))
        assertTrue(TurkeyLogisticsLocations.PROVINCES.contains("Ankara"))
        assertTrue(TurkeyLogisticsLocations.PROVINCES.contains("Düzce"))
    }

    @Test
    fun testAutocompleteSearch_TurkishNormalization() {
        val resultsIstan = TurkeyLogisticsLocations.search("istan")
        assertTrue("İstanbul araması sonuç döndürmelidir", resultsIstan.isNotEmpty())
        assertTrue(resultsIstan.any { it.contains("İstanbul") })

        val resultsEskil = TurkeyLogisticsLocations.search("eskil")
        assertTrue("Eskil ilçesi bulunmalıdır", resultsEskil.isNotEmpty())
        assertTrue(resultsEskil.any { it.contains("Eskil") })

        val resultsHadimkoy = TurkeyLogisticsLocations.search("hadımköy")
        assertTrue("Hadımköy lojistik bulunmalıdır", resultsHadimkoy.isNotEmpty())
    }

    @Test
    fun testOriginAndDestinationDefaults() {
        // Çıkış noktaları Aksaray ve ilçelerinden oluşmalıdır
        assertTrue(TurkeyLogisticsLocations.DEFAULT_ORIGINS.contains("Aksaray (Merkez)"))
        assertTrue(TurkeyLogisticsLocations.DEFAULT_ORIGINS.contains("Aksaray OSB"))
        assertTrue(TurkeyLogisticsLocations.DEFAULT_ORIGINS.contains("Aksaray - Eskil"))
        assertTrue(TurkeyLogisticsLocations.DEFAULT_ORIGINS.contains("Aksaray - Sultanhanı"))

        // Varış noktaları meşhur şehirleri (İstanbul, Ankara, İzmir, Bursa...) ve Aksaray'ı içermelidir
        val dests = TurkeyLogisticsLocations.searchDestination("")
        assertTrue(dests.any { it.contains("İstanbul") })
        assertTrue(dests.any { it.contains("Ankara") })
        assertTrue(dests.any { it.contains("İzmir") })
        assertTrue(dests.any { it.contains("Bursa") })
        assertTrue(dests.any { it.contains("Aksaray") })
    }

    @Test
    fun testTruckRouteCalculation_AccuracyAndStandards() = runBlocking {
        val route = GoogleMapsRouteService.calculateTruckRoute(
            origin = "Aksaray (Merkez)",
            destination = "İstanbul (Avrupa - Hadımköy Lojistik)"
        )

        // Aksaray - İstanbul Hadımköy otoyol mesafesi ~742 km
        assertTrue("Mesafe 700 ile 780 km arasında olmalıdır", route.distanceKm in 700..780)

        // Mazot hesabı: 33 L / 100 km (742 * 0.33 = ~245 L)
        assertEquals(kotlin.math.round(route.distanceKm * 0.33).toInt(), route.dieselLiters)
        assertTrue(route.dieselEstimateCost.isNotEmpty())

        // Takograf dinlenme molası olmalıdır
        assertTrue(route.tachographBreakInfo.contains("Mola"))

        // Kantar ve rampa uyarıları bulunmalıdır
        assertTrue(route.weighStations.isNotEmpty())
        assertTrue(route.weighStations.any { it.contains("Bolu") || it.contains("Kantar") })
        assertTrue(route.mountainPasses.isNotEmpty())
        assertTrue(route.mountainPasses.any { it.contains("Bolu Dağı") })
    }

    @Test
    fun testLongDistanceRoute_AksarayToKarsDigor() = runBlocking {
        val routeKars = GoogleMapsRouteService.calculateTruckRoute(
            origin = "Aksaray",
            destination = "Kars"
        )
        assertTrue("Aksaray - Kars mesafesi gerçek yol değerinde (>= 950 km) olmalıdır, hesaplanan: ${routeKars.distanceKm}", routeKars.distanceKm >= 950)

        val routeDigor = GoogleMapsRouteService.calculateTruckRoute(
            origin = "Aksaray",
            destination = "Kars / Digor"
        )
        assertTrue("Aksaray - Kars/Digor mesafesi gerçek yol değerinde (>= 1000 km) olmalıdır, hesaplanan: ${routeDigor.distanceKm}", routeDigor.distanceKm >= 1000)
    }
}
