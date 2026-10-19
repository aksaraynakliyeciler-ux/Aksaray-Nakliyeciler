package com.example.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import kotlinx.coroutines.flow.Flow

@Dao
interface AdDao {
    @Query("SELECT * FROM ads ORDER BY isPinned DESC, createdAt DESC")
    fun getAllAds(): Flow<List<AdEntity>>

    @Query("SELECT * FROM ads ORDER BY isPinned DESC, createdAt DESC")
    suspend fun getAllAdsList(): List<AdEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAd(ad: AdEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAds(ads: List<AdEntity>)

    @Update
    suspend fun updateAd(ad: AdEntity)

    @Query("UPDATE ads SET isGiven = :isGiven WHERE id = :adId")
    suspend fun setAdGivenStatus(adId: String, isGiven: Boolean)

    @Query("UPDATE ads SET isPinned = :isPinned WHERE id = :adId")
    suspend fun setAdPinnedStatus(adId: String, isPinned: Boolean)

    @Query("DELETE FROM ads WHERE id = :adId")
    suspend fun deleteAdById(adId: String)

    @Query("DELETE FROM ads WHERE author = :authorName")
    suspend fun deleteAdsByAuthor(authorName: String)

    @Query("DELETE FROM ads")
    suspend fun deleteAllAds()
}
