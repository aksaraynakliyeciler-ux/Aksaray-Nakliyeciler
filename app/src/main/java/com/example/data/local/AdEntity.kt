package com.example.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey
import com.example.AdItem

@Entity(tableName = "ads")
data class AdEntity(
    @PrimaryKey val id: String,
    val author: String,
    val company: String?,
    val phone: String,
    val origin: String,
    val destination: String,
    val content: String,
    val isPinned: Boolean,
    val isVerified: Boolean,
    val isGiven: Boolean = false,
    val timeAgo: String,
    val photoUrl: String? = null,
    val createdAt: Long = System.currentTimeMillis()
) {
    fun toAdItem(): AdItem = AdItem(
        id = id,
        author = author,
        company = company,
        phone = phone,
        origin = origin,
        destination = destination,
        content = content,
        isPinned = isPinned,
        isVerified = isVerified,
        isGiven = isGiven,
        timeAgo = timeAgo,
        photoUrl = photoUrl
    )

    companion object {
        fun fromAdItem(item: AdItem, createdAt: Long = System.currentTimeMillis()): AdEntity = AdEntity(
            id = item.id,
            author = item.author,
            company = item.company,
            phone = item.phone,
            origin = item.origin,
            destination = item.destination,
            content = item.content,
            isPinned = item.isPinned,
            isVerified = item.isVerified,
            isGiven = item.isGiven,
            timeAgo = item.timeAgo,
            photoUrl = item.photoUrl,
            createdAt = createdAt
        )
    }
}
