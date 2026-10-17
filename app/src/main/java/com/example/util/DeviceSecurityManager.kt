package com.example.util

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.*

enum class TakeoverStatus {
    PENDING,
    APPROVED,
    REJECTED
}

data class TransporterAccount(
    val phone: String, // Normalized e.g. "+905321111111"
    val name: String,
    val company: String?,
    val deviceId: String,
    val verifiedBadge: Boolean = true,
    val isBlocked: Boolean = false,
    val registeredAt: Long = System.currentTimeMillis()
)

data class TakeoverRequest(
    val id: String,
    val phone: String,
    val userName: String,
    val oldDeviceId: String,
    val newDeviceId: String,
    val requestDate: String,
    val timestamp: Long = System.currentTimeMillis(),
    val status: TakeoverStatus = TakeoverStatus.PENDING
)

sealed class RegistrationCheckResult {
    object AllowedNewRegistration : RegistrationCheckResult()
    object AllowedExistingSameDevice : RegistrationCheckResult()
    data class DeviceMismatchNoRequest(val account: TransporterAccount) : RegistrationCheckResult()
    data class DeviceMismatchPending(val request: TakeoverRequest) : RegistrationCheckResult()
    data class DeviceMismatchApproved(val request: TakeoverRequest) : RegistrationCheckResult()
    data class DeviceMismatchRejected(val request: TakeoverRequest) : RegistrationCheckResult()
}

object DeviceSecurityManager {
    private const val PREFS_NAME = "aksaray_device_security"
    private const val KEY_DEVICE_ID = "device_hardware_uuid"
    private const val KEY_ACCOUNTS = "registered_transporters_json"
    private const val KEY_TAKEOVER_REQUESTS = "takeover_requests_json"

    fun getDeviceId(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        var deviceId = prefs.getString(KEY_DEVICE_ID, null)
        if (deviceId == null) {
            deviceId = "DEV-" + UUID.randomUUID().toString().take(12).uppercase()
            prefs.edit().putString(KEY_DEVICE_ID, deviceId).apply()
        }
        return deviceId
    }

    fun getRegisteredAccounts(context: Context): List<TransporterAccount> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val jsonStr = prefs.getString(KEY_ACCOUNTS, null)
        if (jsonStr.isNullOrBlank()) {
            return emptyList()
        }

        val list = mutableListOf<TransporterAccount>()
        try {
            val arr = JSONArray(jsonStr)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                list.add(
                    TransporterAccount(
                        phone = obj.getString("phone"),
                        name = obj.getString("name"),
                        company = obj.optString("company").takeIf { it.isNotEmpty() },
                        deviceId = obj.getString("deviceId"),
                        verifiedBadge = obj.optBoolean("verifiedBadge", true),
                        isBlocked = obj.optBoolean("isBlocked", false),
                        registeredAt = obj.optLong("registeredAt", System.currentTimeMillis())
                    )
                )
            }
        } catch (_: Exception) {}
        return list
    }

    fun saveRegisteredAccounts(context: Context, accounts: List<TransporterAccount>) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val arr = JSONArray()
        for (acc in accounts) {
            val obj = JSONObject()
            obj.put("phone", acc.phone)
            obj.put("name", acc.name)
            obj.put("company", acc.company ?: "")
            obj.put("deviceId", acc.deviceId)
            obj.put("verifiedBadge", acc.verifiedBadge)
            obj.put("isBlocked", acc.isBlocked)
            obj.put("registeredAt", acc.registeredAt)
            arr.put(obj)
        }
        prefs.edit().putString(KEY_ACCOUNTS, arr.toString()).apply()
    }

    fun getTakeoverRequests(context: Context): List<TakeoverRequest> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val jsonStr = prefs.getString(KEY_TAKEOVER_REQUESTS, null)
        if (jsonStr.isNullOrBlank()) {
            return emptyList()
        }

        val list = mutableListOf<TakeoverRequest>()
        try {
            val arr = JSONArray(jsonStr)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                list.add(
                    TakeoverRequest(
                        id = obj.getString("id"),
                        phone = obj.getString("phone"),
                        userName = obj.getString("userName"),
                        oldDeviceId = obj.getString("oldDeviceId"),
                        newDeviceId = obj.getString("newDeviceId"),
                        requestDate = obj.getString("requestDate"),
                        timestamp = obj.optLong("timestamp", System.currentTimeMillis()),
                        status = try {
                            TakeoverStatus.valueOf(obj.getString("status"))
                        } catch (_: Exception) {
                            TakeoverStatus.PENDING
                        }
                    )
                )
            }
        } catch (_: Exception) {}
        return list
    }

    fun saveTakeoverRequests(context: Context, requests: List<TakeoverRequest>) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val arr = JSONArray()
        for (req in requests) {
            val obj = JSONObject()
            obj.put("id", req.id)
            obj.put("phone", req.phone)
            obj.put("userName", req.userName)
            obj.put("oldDeviceId", req.oldDeviceId)
            obj.put("newDeviceId", req.newDeviceId)
            obj.put("requestDate", req.requestDate)
            obj.put("timestamp", req.timestamp)
            obj.put("status", req.status.name)
            arr.put(obj)
        }
        prefs.edit().putString(KEY_TAKEOVER_REQUESTS, arr.toString()).apply()
    }

    /**
     * Tek Kayıt ve Cihaz Eşleşme Kontrolü:
     * - Numara kayıtlı değilse -> Serbest kayıt (AllowedNewRegistration)
     * - Numara aynı cihazda kayıtlıysa -> Serbest giriş (AllowedExistingSameDevice)
     * - Numara farklı cihazdaysa -> Admin devralma kontrolü (Mismatch)
     */
    fun checkRegistration(context: Context, phone: String): RegistrationCheckResult {
        val accounts = getRegisteredAccounts(context)
        val currentDeviceId = getDeviceId(context)
        val existing = accounts.find { it.phone == phone } ?: return RegistrationCheckResult.AllowedNewRegistration

        if (existing.deviceId == currentDeviceId) {
            return RegistrationCheckResult.AllowedExistingSameDevice
        }

        val requests = getTakeoverRequests(context)
        val latestRequest = requests.filter { it.phone == phone }.maxByOrNull { it.timestamp }

        if (latestRequest != null) {
            return when (latestRequest.status) {
                TakeoverStatus.PENDING -> RegistrationCheckResult.DeviceMismatchPending(latestRequest)
                TakeoverStatus.APPROVED -> RegistrationCheckResult.DeviceMismatchApproved(latestRequest)
                TakeoverStatus.REJECTED -> RegistrationCheckResult.DeviceMismatchRejected(latestRequest)
            }
        }

        return RegistrationCheckResult.DeviceMismatchNoRequest(existing)
    }

    /**
     * Cihaz devralma talebi oluşturur (Admin onayına düşer)
     */
    fun createTakeoverRequest(
        context: Context,
        phone: String,
        userName: String
    ): TakeoverRequest {
        val accounts = getRegisteredAccounts(context)
        val existing = accounts.find { it.phone == phone }
        val oldDevId = existing?.deviceId ?: "DEV-UNKNOWN"
        val newDevId = getDeviceId(context)

        val dateFormat = SimpleDateFormat("dd.MM.yyyy HH:mm", Locale("tr"))
        val newReq = TakeoverRequest(
            id = "REQ-" + (1000 + Random().nextInt(9000)),
            phone = phone,
            userName = userName.ifBlank { existing?.name ?: "Nakliyeci" },
            oldDeviceId = oldDevId,
            newDeviceId = newDevId,
            requestDate = dateFormat.format(Date()),
            status = TakeoverStatus.PENDING
        )

        val requests = getTakeoverRequests(context).filter { it.phone != phone } + newReq
        saveTakeoverRequests(context, requests)
        return newReq
    }

    /**
     * Yönetici (Admin) devralma talebini onaylar:
     * Kullanıcının kayıtlı deviceId'si yeni cihaza güncellenir.
     */
    fun approveTakeover(context: Context, requestId: String) {
        val requests = getTakeoverRequests(context)
        val target = requests.find { it.id == requestId } ?: return

        val updatedRequests = requests.map {
            if (it.id == requestId) it.copy(status = TakeoverStatus.APPROVED) else it
        }
        saveTakeoverRequests(context, updatedRequests)

        // Kullanıcının kayıtlı cihazını güncelle
        val accounts = getRegisteredAccounts(context)
        val updatedAccounts = accounts.map {
            if (it.phone == target.phone) it.copy(deviceId = target.newDeviceId) else it
        }
        saveRegisteredAccounts(context, updatedAccounts)
    }

    /**
     * Yönetici (Admin) devralma talebini reddeder.
     */
    fun rejectTakeover(context: Context, requestId: String) {
        val requests = getTakeoverRequests(context)
        val updatedRequests = requests.map {
            if (it.id == requestId) it.copy(status = TakeoverStatus.REJECTED) else it
        }
        saveTakeoverRequests(context, updatedRequests)
    }

    /**
     * Yeni nakliyeci hesabı kaydeder veya günceller
     */
    fun registerOrUpdateAccount(context: Context, account: TransporterAccount) {
        val accounts = getRegisteredAccounts(context).toMutableList()
        val index = accounts.indexOfFirst { it.phone == account.phone }
        if (index != -1) {
            accounts[index] = account
        } else {
            accounts.add(account)
        }
        saveRegisteredAccounts(context, accounts)
    }
}
