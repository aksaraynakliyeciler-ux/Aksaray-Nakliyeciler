package com.example.data.local

import android.content.Context
import com.example.AdItem
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

class AdRepository(private val adDao: AdDao) {
    val allAds: Flow<List<AdItem>> = adDao.getAllAds().map { entities ->
        entities.map { it.toAdItem() }
    }

    suspend fun getAllAdsOnce(): List<AdItem> {
        return adDao.getAllAdsList().map { it.toAdItem() }
    }

    suspend fun insertAd(item: AdItem) {
        adDao.insertAd(AdEntity.fromAdItem(item))
    }

    suspend fun insertAds(items: List<AdItem>) {
        adDao.insertAds(items.map { AdEntity.fromAdItem(it) })
    }

    suspend fun toggleGiven(id: String, currentStatus: Boolean) {
        adDao.setAdGivenStatus(id, !currentStatus)
    }

    suspend fun togglePin(id: String, currentStatus: Boolean) {
        adDao.setAdPinnedStatus(id, !currentStatus)
    }

    suspend fun deleteAd(id: String) {
        adDao.deleteAdById(id)
    }

    suspend fun deleteAdsByAuthor(author: String) {
        adDao.deleteAdsByAuthor(author)
    }

    companion object {
        @Volatile
        private var INSTANCE: AdRepository? = null

        fun getInstance(context: Context): AdRepository {
            return INSTANCE ?: synchronized(this) {
                val db = AppDatabase.getDatabase(context)
                val repo = AdRepository(db.adDao())
                INSTANCE = repo
                repo
            }
        }
    }
}
