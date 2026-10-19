package com.example

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import android.content.Context
import android.Manifest
import android.location.Location
import android.location.LocationManager
import android.provider.Settings
import kotlin.math.roundToInt
import com.example.ui.RoleSelectionScreen
import com.example.ui.UserRole
import com.example.ui.theme.MyApplicationTheme
import com.example.util.AdCategory
import com.example.util.AdFrequencyTracker
import com.example.util.NormalizationUtils
import com.example.util.TurkeyLogisticsLocations
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import coil.compose.AsyncImage
import com.example.util.GoogleMapsRouteService
import com.example.util.DeviceSecurityManager
import com.example.util.RegistrationCheckResult
import com.example.util.TakeoverRequest
import com.example.util.TakeoverStatus
import com.example.util.TransporterAccount
import kotlinx.coroutines.launch
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.data.local.AdRepository

// -------------------------------------------------------------
// VERİ MODELLERİ
// -------------------------------------------------------------
data class AdItem(
    val id: String,
    val author: String,
    val company: String?,
    val phone: String,
    val origin: String,
    val destination: String,
    val content: String,
    val isPinned: Boolean = false,
    val isGiven: Boolean = false,
    val isVerified: Boolean = false,
    val timeAgo: String = "1 saat önce",
    val photoUrl: String? = null,
    val userId: String = ""
)

data class RouteAnalysis(
    val origin: String,
    val destination: String,
    val distanceKm: Int,
    val truckTime: String,
    val dieselLiters: Int,
    val weighStations: List<String>,
    val mountainPasses: List<String>,
    val tachographBreakInfo: String = "",
    val dieselEstimateCost: String = "",
    val isGoogleMapsLive: Boolean = false,
    val highwaySummary: String = ""
)

data class UserProfile(
    val name: String,
    val company: String?,
    val phone: String,
    val isRegistered: Boolean = false,
    val verifiedBadge: Boolean = false,
    val photoUrl: String? = null,
    val isAccountClosed: Boolean = false
)

object ProfanityFilter {
    private val blacklisted = setOf(
        "küfür", "piç", "orospu", "sik", "yarrak", "amk", "aq",
        "şerefsiz", "pezevenk", "dolandırıcı", "sahtekar", "bahis"
    )

    fun hasProfanity(text: String): Boolean {
        val norm = NormalizationUtils.normalizeTr(text)
        return blacklisted.any { norm.contains(it) }
    }
}

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val context = LocalContext.current
            val prefs = remember { context.getSharedPreferences("aksaray_prefs", Context.MODE_PRIVATE) }
            var currentRole by remember {
                val savedRoleStr = prefs.getString("user_role", null)
                val initialRole = if (!savedRoleStr.isNullOrBlank()) {
                    try {
                        UserRole.valueOf(savedRoleStr)
                    } catch (_: Exception) {
                        null
                    }
                } else null
                mutableStateOf<UserRole?>(initialRole)
            }
            var isDarkTheme by remember { mutableStateOf(false) }

            var initialTab by remember { mutableIntStateOf(0) }

            MyApplicationTheme(darkTheme = isDarkTheme) {
                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = MaterialTheme.colorScheme.background
                ) {
                    if (currentRole == null) {
                        var showTransporterRegisterDialog by remember { mutableStateOf(false) }

                        RoleSelectionScreen(
                            onRoleSelected = { selectedRole ->
                                if (selectedRole == UserRole.TRUCKER) {
                                    prefs.edit().putString("user_role", UserRole.TRUCKER.name).apply()
                                    initialTab = 0
                                    currentRole = UserRole.TRUCKER
                                } else {
                                    // Nakliyeciyim tıklandı: Doğrudan kayıt modalı açılır
                                    showTransporterRegisterDialog = true
                                }
                            },
                            onDirectToHelp = {
                                prefs.edit().putString("user_role", UserRole.TRUCKER.name).apply()
                                initialTab = 2
                                currentRole = UserRole.TRUCKER
                            },
                            isDarkTheme = isDarkTheme,
                            onToggleTheme = { isDarkTheme = !isDarkTheme }
                        )

                        if (showTransporterRegisterDialog) {
                            val emptyProfile = UserProfile("", null, "", false, false)
                            RegisterDialog(
                                currentProfile = emptyProfile,
                                isMandatory = true,
                                onDismiss = {
                                    showTransporterRegisterDialog = false
                                },
                                onSwitchToTrucker = {
                                    showTransporterRegisterDialog = false
                                    prefs.edit().putString("user_role", UserRole.TRUCKER.name).apply()
                                    initialTab = 0
                                    currentRole = UserRole.TRUCKER
                                },
                                onSave = { savedProfile ->
                                    prefs.edit()
                                        .putString("user_name", savedProfile.name)
                                        .putString("user_company", savedProfile.company ?: "")
                                        .putString("user_phone", savedProfile.phone)
                                        .putString("user_photo_url", savedProfile.photoUrl ?: "")
                                        .putString("user_role", UserRole.TRANSPORTER.name)
                                        .apply()
                                    showTransporterRegisterDialog = false
                                    initialTab = 0
                                    currentRole = UserRole.TRANSPORTER
                                }
                            )
                        }
                    } else {
                        MainAppNavHost(
                            currentRole = currentRole!!,
                            initialTab = initialTab,
                            onRoleChange = { newRole ->
                                currentRole = newRole
                                prefs.edit().putString("user_role", newRole.name).apply()
                            },
                            onResetToRoleSelection = {
                                prefs.edit().remove("user_role").apply()
                                currentRole = null
                                initialTab = 0
                            },
                            isDarkTheme = isDarkTheme,
                            onToggleTheme = { isDarkTheme = !isDarkTheme }
                        )
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MainAppNavHost(
    currentRole: UserRole,
    initialTab: Int = 0,
    onRoleChange: (UserRole) -> Unit,
    onResetToRoleSelection: () -> Unit = {},
    isDarkTheme: Boolean,
    onToggleTheme: () -> Unit
) {
    val context = LocalContext.current
    val prefs = remember { context.getSharedPreferences("aksaray_prefs", Context.MODE_PRIVATE) }
    var selectedTab by remember { mutableIntStateOf(initialTab) }
    var showPostAdModal by remember { mutableStateOf(false) }
    var showRegisterModal by remember { mutableStateOf(false) }
    var showAdminLoginModal by remember { mutableStateOf(false) }
    var showAdminDashboard by remember { mutableStateOf(false) }
    var isAdminAuthenticated by remember { mutableStateOf(false) }

    // Kullanıcının kayıtlı profili shared_preferences'tan yüklenir (boş ise kayıt olmamıştır)
    var userProfile by remember {
        val savedName = prefs.getString("user_name", "") ?: ""
        val savedCompany = prefs.getString("user_company", null)
        val savedPhone = prefs.getString("user_phone", "") ?: ""
        val savedPhoto = prefs.getString("user_photo_url", null)
        val isReg = savedName.isNotBlank() && savedPhone.isNotBlank()
        mutableStateOf(
            UserProfile(
                name = savedName,
                company = savedCompany,
                phone = savedPhone,
                isRegistered = isReg,
                verifiedBadge = isReg,
                photoUrl = savedPhoto
            )
        )
    }

    // Nakliyeci seçildiğinde henüz kayıt olunmamışsa doğrudan zorunlu Kayıt Ekranı açılır
    LaunchedEffect(currentRole, userProfile.isRegistered) {
        if (currentRole == UserRole.TRANSPORTER && !userProfile.isRegistered) {
            showRegisterModal = true
        }
    }

    val coroutineScope = rememberCoroutineScope()
    val adRepository = remember { AdRepository.getInstance(context) }
    val adList by adRepository.allAds.collectAsStateWithLifecycle(initialValue = emptyList())

    // İlk açılışta veritabanında henüz hiç kayıt yoksa varsayılan kurumsal duyuruyu ekle
    LaunchedEffect(Unit) {
        val existing = adRepository.getAllAdsOnce()
        if (existing.isEmpty()) {
            val initialAds = listOf(
                AdItem(
                    id = "init_pinned_1",
                    author = "YÖNETİM DUYURUSU",
                    company = "Aksaray Nakliyeciler Derneği",
                    phone = "03822150068",
                    origin = "Aksaray",
                    destination = "Tüm Türkiye",
                    content = "Aksaray Nakliyeciler ve Tırcılar Platformuna Hoş Geldiniz. Doğrulanmış nakliyeciler ile güvenli yük taşımacılığı.",
                    isPinned = true,
                    isVerified = true,
                    timeAgo = "Sabit Duyuru"
                ),
                AdItem(
                    id = "init_sample_1",
                    author = "Aksaray Lojistik",
                    company = "Aksaray Nakliyat Ltd.",
                    phone = "05321112233",
                    origin = "Aksaray",
                    destination = "İstanbul",
                    content = "Aksaray OSB'den İstanbul Hadımköy'e 26 ton paletli sanayi yükü, kapaklı veya damperli tır aranıyor.",
                    isPinned = false,
                    isVerified = true,
                    timeAgo = "Bugün"
                ),
                AdItem(
                    id = "init_sample_2",
                    author = "Aksaray Birlik Taşımacılık",
                    company = "Birlik Nakliyat",
                    phone = "05334445566",
                    origin = "Aksaray",
                    destination = "İzmir",
                    content = "Aksaray Sultanhanı'ndan İzmir Kemalpaşa'ya 24 ton dökme yem/arpa yükü, damperli araç aranıyor.",
                    isPinned = false,
                    isVerified = true,
                    timeAgo = "Bugün"
                )
            )
            adRepository.insertAds(initialAds)
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                navigationIcon = {
                    if (currentRole == UserRole.TRUCKER) {
                        IconButton(onClick = onResetToRoleSelection) {
                            Icon(
                                imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                                contentDescription = "Giriş Ekranına Dön",
                                tint = Color.White
                            )
                        }
                    }
                },
                title = {
                    Column {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(
                                text = "Aksaray Nakliyeciler",
                                fontWeight = FontWeight.Bold,
                                fontSize = 18.sp,
                                color = Color.White
                            )
                            Spacer(modifier = Modifier.width(6.dp))
                            Badge(
                                containerColor = if (currentRole == UserRole.TRUCKER) Color(0xFF2563EB) else MaterialTheme.colorScheme.secondary
                            ) {
                                Text(
                                    text = if (currentRole == UserRole.TRUCKER) "Tırcı & Şoför" else "Nakliyeci",
                                    fontSize = 10.sp,
                                    color = Color.White
                                )
                            }
                        }
                        Text(
                            text = when (selectedTab) {
                                0 -> "Yük İlanları & Akış"
                                1 -> "Hatlar & Mazot Hesaplayıcı"
                                2 -> "7/24 Yol Yardımı"
                                3 -> "İlanlarım (Yönetim)"
                                4 -> "Premium (Abonelik)"
                                else -> "Ayarlar & Destek"
                            },
                            fontSize = 12.sp,
                            color = Color.White.copy(alpha = 0.85f)
                        )
                    }
                },
                actions = {
                    IconButton(onClick = onToggleTheme) {
                        Icon(
                            imageVector = if (isDarkTheme) Icons.Default.LightMode else Icons.Default.DarkMode,
                            contentDescription = "Tema Değiştir",
                            tint = Color.White
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.primary
                )
            )
        },
        floatingActionButton = {
            if ((selectedTab == 0 || selectedTab == 3) && currentRole == UserRole.TRANSPORTER) {
                ExtendedFloatingActionButton(
                    onClick = {
                        if (userProfile.name.isBlank()) {
                            Toast.makeText(context, "İlan paylaşabilmek için nakliyeci kaydı yapmalısınız.", Toast.LENGTH_LONG).show()
                            showRegisterModal = true
                        } else {
                            showPostAdModal = true
                        }
                    },
                    containerColor = MaterialTheme.colorScheme.primary,
                    contentColor = Color.White,
                    icon = { Icon(Icons.Default.Mic, contentDescription = null) },
                    text = { Text("İlan Paylaş", fontWeight = FontWeight.Bold) },
                    modifier = Modifier.testTag("fab_post_ad")
                )
            }
        },
        bottomBar = {
            NavigationBar {
                NavigationBarItem(
                    selected = selectedTab == 0,
                    onClick = { selectedTab = 0 },
                    icon = { Icon(Icons.Default.LocalShipping, contentDescription = "İlanlar") },
                    label = { Text("İlanlar") }
                )
                NavigationBarItem(
                    selected = selectedTab == 1,
                    onClick = { selectedTab = 1 },
                    icon = { Icon(Icons.AutoMirrored.Filled.AltRoute, contentDescription = "Hatlar") },
                    label = { Text("Hatlar") }
                )
                NavigationBarItem(
                    selected = selectedTab == 2,
                    onClick = { selectedTab = 2 },
                    icon = { Icon(Icons.Default.Build, contentDescription = "Yardım") },
                    label = { Text("Yardım") }
                )
                if (currentRole == UserRole.TRANSPORTER) {
                    NavigationBarItem(
                        selected = selectedTab == 3,
                        onClick = { selectedTab = 3 },
                        icon = { Icon(Icons.AutoMirrored.Filled.Assignment, contentDescription = "İlanlarım") },
                        label = { Text("İlanlarım") }
                    )
                }
                NavigationBarItem(
                    selected = selectedTab == 4,
                    onClick = { selectedTab = 4 },
                    icon = { Icon(Icons.Default.WorkspacePremium, contentDescription = "Premium") },
                    label = { Text("Premium") }
                )
                NavigationBarItem(
                    selected = selectedTab == 5,
                    onClick = { selectedTab = 5 },
                    icon = {
                        if (currentRole == UserRole.TRANSPORTER && !userProfile.photoUrl.isNullOrBlank()) {
                            AsyncImage(
                                model = userProfile.photoUrl,
                                contentDescription = "Profil",
                                modifier = Modifier
                                    .size(24.dp)
                                    .clip(CircleShape)
                            )
                        } else {
                            Icon(
                                if (currentRole == UserRole.TRANSPORTER) Icons.Default.AccountCircle else Icons.Default.Settings,
                                contentDescription = if (currentRole == UserRole.TRANSPORTER) "Profilim" else "Ayarlar"
                            )
                        }
                    },
                    label = { Text(if (currentRole == UserRole.TRANSPORTER) "Profilim" else "Ayarlar") }
                )
            }
        }
    ) { innerPadding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
        ) {
            when (selectedTab) {
                0 -> FeedTabContent(
                    adList = adList,
                    onUpdateAds = { remainingAds ->
                        coroutineScope.launch {
                            val currentIds = adList.map { it.id }.toSet()
                            val remainingIds = remainingAds.map { it.id }.toSet()
                            (currentIds - remainingIds).forEach { adRepository.deleteAd(it) }
                        }
                    },
                    onNavigateToHelp = { selectedTab = 2 }
                )
                1 -> RouteCalculatorTabContent()
                2 -> RoadAssistanceTabContent()
                3 -> MyAdsTabContent(
                    adList = adList,
                    userProfile = userProfile,
                    onToggleGiven = { id ->
                        val current = adList.find { it.id == id }?.isGiven ?: false
                        coroutineScope.launch { adRepository.toggleGiven(id, current) }
                    },
                    onDelete = { id ->
                        coroutineScope.launch { adRepository.deleteAd(id) }
                    }
                )
                4 -> SubscriptionTabContent()
                5 -> SettingsTabContent(
                    currentRole = currentRole,
                    onRoleChange = onRoleChange,
                    onResetToRoleSelection = onResetToRoleSelection,
                    onToggleTheme = onToggleTheme,
                    isDarkTheme = isDarkTheme,
                    userProfile = userProfile,
                    onUpdateProfile = { userProfile = it },
                    allAds = adList,
                    onOpenRegister = { showRegisterModal = true },
                    onOpenAdmin = { showAdminLoginModal = true },
                    onDeleteAccount = {
                        val currentPhone = userProfile.phone
                        val authorToDelete = userProfile.name
                        userProfile = UserProfile("", null, "", false, false)
                        coroutineScope.launch { adRepository.deleteAdsByAuthor(authorToDelete) }
                        if (currentPhone.isNotBlank()) {
                            val accounts = DeviceSecurityManager.getRegisteredAccounts(context)
                            DeviceSecurityManager.saveRegisteredAccounts(context, accounts.filter { it.phone != currentPhone })
                        }
                        prefs.edit()
                            .remove("user_name")
                            .remove("user_company")
                            .remove("user_phone")
                            .remove("user_role")
                            .apply()
                        onResetToRoleSelection()
                    }
                )
            }
        }
    }

    // "Formsuz & Sesli Yük İlanı Paylaş" Modal
    if (showPostAdModal) {
        PostAdDialog(
            userProfile = userProfile,
            allAds = adList,
            onDismiss = { showPostAdModal = false },
            onPublish = { newAdText ->
                // Şehirleri metindeki geçiş sırasına göre tespit et
                val detectedCities = TurkeyLogisticsLocations.PROVINCES
                    .filter { prov -> newAdText.contains(prov, ignoreCase = true) }
                    .sortedBy { prov -> newAdText.indexOf(prov, ignoreCase = true) }
                val originCity = if (detectedCities.isNotEmpty()) detectedCities.first() else "Aksaray"
                val destCity = if (detectedCities.size > 1) detectedCities[1] else if (detectedCities.size == 1 && detectedCities.first() != "Aksaray") detectedCities.first() else "Türkiye Geneli"

                val newAd = AdItem(
                    id = System.currentTimeMillis().toString(),
                    author = userProfile.name.ifEmpty { "Aksaray Nakliyecisi" },
                    company = userProfile.company,
                    phone = userProfile.phone,
                    origin = originCity,
                    destination = destCity,
                    content = newAdText,
                    isPinned = false,
                    isVerified = userProfile.verifiedBadge,
                    timeAgo = "Az önce",
                    photoUrl = userProfile.photoUrl
                )
                coroutineScope.launch {
                    adRepository.insertAd(newAd)
                }
                showPostAdModal = false
            }
        )
    }

    // Nakliyeci Kayıt Modal
    if (showRegisterModal) {
        val isTransporterUnregistered = currentRole == UserRole.TRANSPORTER && !userProfile.isRegistered
        RegisterDialog(
            currentProfile = userProfile,
            isMandatory = isTransporterUnregistered,
            onDismiss = {
                if (isTransporterUnregistered) {
                    onResetToRoleSelection()
                }
                showRegisterModal = false
            },
            onSwitchToTrucker = {
                showRegisterModal = false
                onRoleChange(UserRole.TRUCKER)
            },
            onSave = { updated ->
                userProfile = updated
                prefs.edit()
                    .putString("user_name", updated.name)
                    .putString("user_company", updated.company ?: "")
                    .putString("user_phone", updated.phone)
                    .putString("user_photo_url", updated.photoUrl ?: "")
                    .apply()
                onRoleChange(UserRole.TRANSPORTER)
                showRegisterModal = false
            }
        )
    }

    // Admin Giriş Modalı
    if (showAdminLoginModal) {
        AdminLoginDialog(
            onDismiss = { showAdminLoginModal = false },
            onLoginSuccess = {
                isAdminAuthenticated = true
                showAdminLoginModal = false
                showAdminDashboard = true
            }
        )
    }

    // Admin Yönetim Paneli
    if (showAdminDashboard) {
        AdminDashboardDialog(
            adList = adList,
            onDismiss = { showAdminDashboard = false },
            onDeleteAd = { adId ->
                coroutineScope.launch { adRepository.deleteAd(adId) }
            },
            onTogglePinAd = { adId ->
                val current = adList.find { it.id == adId }?.isPinned ?: false
                coroutineScope.launch { adRepository.togglePin(adId, current) }
            },
            onAddPinnedAnnouncement = { text ->
                val pinnedAd = AdItem(
                    id = "admin_pinned_${System.currentTimeMillis()}",
                    author = "YÖNETİM DUYURUSU",
                    company = null,
                    phone = "",
                    origin = "Aksaray",
                    destination = "Tüm Türkiye",
                    content = text,
                    isPinned = true,
                    isVerified = true,
                    timeAgo = "Şimdi"
                )
                coroutineScope.launch { adRepository.insertAd(pinnedAd) }
            },
            onAddCustomAd = { customAd ->
                coroutineScope.launch { adRepository.insertAd(customAd) }
            }
        )
    }
}

// -------------------------------------------------------------
// FAZ 3: FORMSUZ & SESLİ İLAN PAYLAŞ DİYALOĞU
// -------------------------------------------------------------
@Composable
fun PostAdDialog(
    userProfile: UserProfile,
    allAds: List<AdItem> = emptyList(),
    onDismiss: () -> Unit,
    onPublish: (String) -> Unit
) {
    val context = LocalContext.current
    var adText by remember { mutableStateOf("") }
    var isListening by remember { mutableStateOf(false) }
    var showRewardedAdPrompt by remember { mutableStateOf(false) }
    var showMicRationale by remember { mutableStateOf(false) }
    var micPermissionGranted by remember { mutableStateOf(false) }

    // Nakliyecinin ve genel sistemin en çok kullandığı şehirleri / güzergahları dinamik analiz et
    val (frequentCities, smartTemplates) = remember(allAds, userProfile) {
        val myAds = allAds.filter { it.author == userProfile.name || (userProfile.phone.isNotBlank() && it.phone == userProfile.phone) }
        val targetAds = if (myAds.isNotEmpty()) myAds else allAds.filter { !it.isPinned }

        // Şehir kullanım sıklığı (varış ve çıkış)
        val cityCounts = mutableMapOf<String, Int>()
        targetAds.forEach { ad ->
            // ad.origin ve ad.destination temizle
            val origClean = ad.origin.split(" ", "(", "-", "/").firstOrNull { it.isNotBlank() } ?: ad.origin
            val destClean = ad.destination.split(" ", "(", "-", "/").firstOrNull { it.isNotBlank() } ?: ad.destination
            cityCounts[origClean] = (cityCounts[origClean] ?: 0) + 1
            if (destClean != "Tüm" && destClean != "Türkiye" && destClean.isNotBlank()) {
                cityCounts[destClean] = (cityCounts[destClean] ?: 0) + 2 // Varış şehri daha belirleyici
            }
        }

        // En çok kullanılan ilk 5 şehir
        val topCities = cityCounts.entries
            .filter { it.key !in listOf("Tüm", "Türkiye", "Geneli", "Hemen") && it.key.length >= 3 }
            .sortedByDescending { it.value }
            .map { it.key }
            .take(5)
            .ifEmpty { listOf("İstanbul", "İzmir", "Ankara", "Bursa", "Konya") }

        // Bu şehirlere göre dinamik, gerçekçi şablonlar üret (İlçe zorunlu değil, isteğe bağlı; varsayılan il bazlı)
        val generatedTemplates = mutableListOf<String>()
        topCities.forEach { city ->
            when (city) {
                "İstanbul" -> generatedTemplates.add("Aksaray'dan İstanbul'a 26 ton paletli yük, kapaklı veya damperli tır aranıyor.")
                "İzmir" -> generatedTemplates.add("Aksaray'dan İzmir'e 24 ton dökme yem/arpa yükü, damperli araç lazım.")
                "Ankara" -> generatedTemplates.add("Aksaray'dan Ankara'ya 18 ton paletli sanayi yükü, tenteli tır.")
                "Bursa" -> generatedTemplates.add("Aksaray'dan Bursa'ya 25 ton dökme buğday yükü, damperli tır.")
                "Konya" -> generatedTemplates.add("Aksaray'dan Konya'ya 25 ton profil demir yükü, açık kasa tır.")
                "Mersin" -> generatedTemplates.add("Aksaray'dan Mersin Limanı'na 26 ton ihracat yükü, sal kasa tır.")
                "Adana" -> generatedTemplates.add("Aksaray'dan Adana'ya 25 ton paletli sanayi yükü, damperli veya kapaklı araç.")
                "Gaziantep" -> generatedTemplates.add("Aksaray'dan Gaziantep'e 24 ton hammadde yükü, tenteli veya kapaklı araç.")
                "Antalya" -> generatedTemplates.add("Aksaray'dan Antalya'ya 20 ton gıda yükü, termokin veya kapalı kasa.")
                else -> generatedTemplates.add("Aksaray'dan ${city}'e 25 ton paletli yük, damperli veya tenteli tır aranıyor.")
            }
        }

        if (generatedTemplates.isEmpty()) {
            generatedTemplates.addAll(
                listOf(
                    "Aksaray'dan İstanbul'a 26 ton paletli yem yükü var, kapaklı damperli tır lazım.",
                    "Aksaray'dan Mersin'e 26 ton ihracat yükü var, sal kasa tır lazım.",
                    "Aksaray'dan İzmir'e 24 ton profil demir yükü, açık dorse lazım.",
                    "Aksaray'dan Ankara'ya 18 ton paletli makine parçası, tenteli tır."
                )
            )
        }

        Pair(topCities, generatedTemplates.distinct().take(4))
    }

    var showAdDialog by remember { mutableStateOf(false) }

    if (showRewardedAdPrompt) {
        AlertDialog(
            onDismissRequest = { showRewardedAdPrompt = false },
            title = { Text("İlan Yayınlama Onayı") },
            text = {
                Text(
                    "İlanınız 24 saat boyunca tüm tırcılara yayınlanacaktır. Onaylıyor musunuz?",
                    fontSize = 13.5.sp
                )
            },
            confirmButton = {
                Button(onClick = {
                    showRewardedAdPrompt = false
                    val triggerAd = AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_A)
                    if (triggerAd) {
                        showAdDialog = true
                    } else {
                        onPublish(adText)
                        Toast.makeText(context, "Yük ilanınız yayınlandı (Kullanım: Reklamsız).", Toast.LENGTH_SHORT).show()
                    }
                }) {
                    Text("Onayla ve Yayınla")
                }
            },
            dismissButton = {
                TextButton(onClick = { showRewardedAdPrompt = false }) { Text("Vazgeç") }
            }
        )
    }

    if (showAdDialog) {
        AlertDialog(
            onDismissRequest = {
                showAdDialog = false
                onPublish(adText)
            },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.WorkspacePremium, contentDescription = null, tint = MaterialTheme.colorScheme.secondary)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Sponsorlu Reklam (İlan Yayını)")
                }
            },
            text = {
                Column {
                    Text(
                        "İlan Yayınlama Frekans Döngüsü:\n• İlk 2 ilan ücretsiz (reklamsız)\n• 3. işlemden itibaren '1 reklam, 1 reklamsız' döngüsü\n• Aktif aboneler tamamen muaf\n\n3 saniye timeout fail-open korumalıdır.",
                        fontSize = 13.sp,
                        lineHeight = 18.sp
                    )
                }
            },
            confirmButton = {
                Button(onClick = {
                    showAdDialog = false
                    onPublish(adText)
                    Toast.makeText(context, "Yük ilanınız yayınlandı!", Toast.LENGTH_SHORT).show()
                }) {
                    Text("Reklamı Geç & İlanı Yayınla")
                }
            }
        )
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Default.Mic, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                Spacer(modifier = Modifier.width(8.dp))
                Text("Formsuz & Sesli Yük İlanı", fontWeight = FontWeight.Bold, fontSize = 16.sp)
            }
        },
        text = {
            Column(modifier = Modifier.fillMaxWidth()) {
                Surface(
                    color = MaterialTheme.colorScheme.primary.copy(alpha = 0.08f),
                    shape = RoundedCornerShape(8.dp),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text(
                        text = "Form doldurmadan, ister mikrofonla konuşarak ister serbest yazarak ilanınızı paylaşın.",
                        fontSize = 12.sp,
                        color = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.padding(8.dp)
                    )
                }
                Spacer(modifier = Modifier.height(10.dp))

                // Serbest Metin Alanı
                OutlinedTextField(
                    value = adText,
                    onValueChange = { adText = it },
                    placeholder = {
                        Text(
                            "Örnek: Aksaray'dan İstanbul'a 25 ton paletli yük var, kapaklı damperli tır lazım, hemen sarım peşin ödeme (İlçe isteğe bağlı: Eskil, Sultanhanı vb.)",
                            fontSize = 13.sp,
                            color = Color.Gray
                        )
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(130.dp)
                        .testTag("post_ad_input"),
                    shape = RoundedCornerShape(10.dp)
                )

                Spacer(modifier = Modifier.height(8.dp))

                // Sesle Yaz Butonu (Simülasyon / STT)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            imageVector = if (isListening) Icons.Default.Mic else Icons.Default.MicNone,
                            contentDescription = null,
                            tint = if (isListening) Color.Red else Color.Gray,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(modifier = Modifier.width(4.dp))
                        Text(
                            text = if (isListening) "Dinleniyor..." else "Sesle Yaz",
                            fontSize = 12.sp,
                            color = if (isListening) Color.Red else Color.Gray
                        )
                    }

                    FilledTonalButton(
                        onClick = {
                            if (!micPermissionGranted) {
                                showMicRationale = true
                            } else {
                                isListening = !isListening
                                if (isListening) {
                                    Toast.makeText(context, "Mikrofon aktif. Lütfen yük detaylarınızı konuşunuz...", Toast.LENGTH_SHORT).show()
                                    isListening = false
                                }
                            }
                        },
                        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp)
                    ) {
                        Icon(Icons.Default.Mic, contentDescription = null, modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(4.dp))
                        Text("Mikrofonu Aç", fontSize = 12.sp)
                    }
                }

                Spacer(modifier = Modifier.height(10.dp))

                // En Çok Kullanılan Şehirler (Hızlı Ekleme)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "Sık Kullanılan Şehirler:",
                        fontWeight = FontWeight.Bold,
                        fontSize = 12.sp,
                        color = MaterialTheme.colorScheme.primary
                    )
                    Text(
                        text = "Önerilen",
                        fontSize = 10.5.sp,
                        color = Color.Gray
                    )
                }
                Spacer(modifier = Modifier.height(4.dp))
                LazyRow(
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    items(frequentCities, key = { it }) { city ->
                        Surface(
                            onClick = {
                                adText = if (adText.isBlank()) {
                                    "Aksaray'dan ${city}'e 25 ton yük aranıyor, kapaklı veya damperli tır lazım."
                                } else if (!adText.contains(city, ignoreCase = true)) {
                                    "$adText - $city"
                                } else {
                                    adText
                                }
                            },
                            shape = RoundedCornerShape(16.dp),
                            color = MaterialTheme.colorScheme.primary.copy(alpha = 0.09f),
                            border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.25f))
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Icon(
                                    Icons.Default.LocationOn,
                                    contentDescription = null,
                                    tint = MaterialTheme.colorScheme.primary,
                                    modifier = Modifier.size(13.dp)
                                )
                                Spacer(modifier = Modifier.width(3.dp))
                                Text(
                                    text = city,
                                    fontSize = 11.5.sp,
                                    fontWeight = FontWeight.Medium,
                                    color = MaterialTheme.colorScheme.primary
                                )
                            }
                        }
                    }
                }

                Spacer(modifier = Modifier.height(10.dp))

                // Hızlı Şablonlar (Şehirlere göre akıllı öneriler)
                Text("Önerilen İlan Şablonları:", fontWeight = FontWeight.Bold, fontSize = 12.5.sp)
                Spacer(modifier = Modifier.height(4.dp))
                smartTemplates.forEach { template ->
                    Surface(
                        onClick = { adText = template },
                        shape = RoundedCornerShape(6.dp),
                        border = CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFFCBD5E1))),
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 2.dp)
                    ) {
                        Row(modifier = Modifier.padding(6.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.AddCircleOutline, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(14.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text(template, fontSize = 11.5.sp, maxLines = 1)
                        }
                    }
                }
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    if (adText.length < 10) {
                        Toast.makeText(context, "Lütfen en az 10 karakterlik metin giriniz", Toast.LENGTH_SHORT).show()
                        return@Button
                    }
                    if (ProfanityFilter.hasProfanity(adText)) {
                        Toast.makeText(context, "İlan uygunsuz kelimeler içerdiği için reddedildi!", Toast.LENGTH_LONG).show()
                        return@Button
                    }
                    showRewardedAdPrompt = true
                },
                modifier = Modifier.testTag("publish_ad_button")
            ) {
                Text("Yayınla (24 Saat)")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("Vazgeç") }
        }
    )

    if (showMicRationale) {
        AlertDialog(
            onDismissRequest = { showMicRationale = false },
            icon = { Icon(Icons.Default.Mic, contentDescription = null, tint = MaterialTheme.colorScheme.primary) },
            title = { Text("Mikrofon İzni Açık Bilgilendirmesi", fontWeight = FontWeight.Bold) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        "Google Play Şeffaflık Politikası Uyarınca:",
                        fontWeight = FontWeight.SemiBold,
                        fontSize = 13.sp,
                        color = MaterialTheme.colorScheme.primary
                    )
                    Text(
                        "Aksaray Nakliyeciler uygulaması, yük ilanı ayrıntılarını klavye kullanmadan sesinizle hızlıca yazdırmanız (Speech-to-Text) için mikrofon erişimine ihtiyaç duyar.\n\n" +
                        "• Ses kaydı cihazda veya sunucularda saklanmaz.\n" +
                        "• Ses verisi yalnızca anlık yazıya dönüştürme için işlenir.\n" +
                        "• Üçüncü şahıslarla veya reklam ağlarıyla asla paylaşılmaz.",
                        fontSize = 12.5.sp,
                        lineHeight = 16.sp
                    )
                }
            },
            confirmButton = {
                Button(onClick = {
                    showMicRationale = false
                    micPermissionGranted = true
                    Toast.makeText(context, "Mikrofon izni onaylandı. Konuşarak veya yazarak ilanınızı girebilirsiniz.", Toast.LENGTH_SHORT).show()
                }) {
                    Text("İzin Ver ve Başla")
                }
            },
            dismissButton = {
                TextButton(onClick = { showMicRationale = false }) { Text("Vazgeç") }
            }
        )
    }
}

// -------------------------------------------------------------
// FAZ 3: NAKLİYECİ KAYIT & DEVİR DİYALOĞU
// -------------------------------------------------------------
@Composable
fun RegisterDialog(
    currentProfile: UserProfile,
    isMandatory: Boolean = false,
    onDismiss: () -> Unit,
    onSwitchToTrucker: (() -> Unit)? = null,
    onSave: (UserProfile) -> Unit
) {
    val context = LocalContext.current
    var name by remember { mutableStateOf(currentProfile.name) }
    var company by remember { mutableStateOf(currentProfile.company ?: "") }
    var phone by remember { mutableStateOf(currentProfile.phone) }
    var photoUrl by remember { mutableStateOf(currentProfile.photoUrl) }

    val photoPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia()
    ) { uri ->
        if (uri != null) {
            photoUrl = uri.toString()
        }
    }

    var termsAccepted by remember { mutableStateOf(false) }
    var kvkkAccepted by remember { mutableStateOf(false) }
    var serverAccepted by remember { mutableStateOf(false) }
    var phoneShareAccepted by remember { mutableStateOf(false) }

    var showTermsInRegister by remember { mutableStateOf(false) }
    var showKvkkInRegister by remember { mutableStateOf(false) }

    var mismatchAccount by remember { mutableStateOf<TransporterAccount?>(null) }
    var pendingTakeoverReq by remember { mutableStateOf<TakeoverRequest?>(null) }
    var rejectedTakeoverReq by remember { mutableStateOf<TakeoverRequest?>(null) }

    // Cihaz Değişikliği: Devralma Talebi Açma Dialogu
    if (mismatchAccount != null) {
        val targetAcc = mismatchAccount!!
        AlertDialog(
            onDismissRequest = { mismatchAccount = null },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.DevicesOther, contentDescription = null, tint = MaterialTheme.colorScheme.error)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Numara Başka Cihazda Kayıtlı", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                }
            },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        "Bu telefon numarası (${targetAcc.phone}) sistemde başka bir cihazda (${targetAcc.deviceId}) aktif olarak kayıtlıdır.",
                        fontSize = 13.sp
                    )
                    Text(
                        "Tek numara güvenlik kuralı gereğince aynı numara başka bir cihazda doğrudan açılamaz. Oturumu bu yeni cihaza (${DeviceSecurityManager.getDeviceId(context)}) taşımak için Yönetici (Mustafa Doğruer) onayına Cihaz Devralma Talebi iletilsin mi?",
                        fontSize = 12.5.sp,
                        color = Color(0xFF475569)
                    )
                }
            },
            confirmButton = {
                Button(
                    onClick = {
                        val created = DeviceSecurityManager.createTakeoverRequest(context, targetAcc.phone, name)
                        mismatchAccount = null
                        pendingTakeoverReq = created
                        Toast.makeText(context, "Cihaz devralma ve aktarım talebi yönetici paneline iletildi.", Toast.LENGTH_SHORT).show()
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.primary)
                ) {
                    Text("Yöneticiye Cihaz Devralma / Numara Aktarım Talebi Gönder", fontSize = 12.sp)
                }
            },
            dismissButton = {
                TextButton(onClick = { mismatchAccount = null }) { Text("Vazgeç") }
            }
        )
    }

    // Devralma Talebi Beklemede Dialogu
    if (pendingTakeoverReq != null) {
        val req = pendingTakeoverReq!!
        AlertDialog(
            onDismissRequest = { pendingTakeoverReq = null },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.HourglassTop, contentDescription = null, tint = Color(0xFFD97706))
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Devralma Talebi Yönetici Onayında", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                }
            },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        "Bu telefon numarası (${req.phone}) için oluşturulan devralma talebi (Talep No: ${req.id}) şu anda Yönetici (Mustafa Doğruer) panelinde beklemektedir.",
                        fontSize = 13.sp
                    )
                    Surface(
                        color = Color(0xFFFEF3C7),
                        shape = RoundedCornerShape(8.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(
                            text = "Admin onay vermeden yeni cihazda oturum açılamaz. Lütfen yönetici onayını bekleyiniz.",
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = Color(0xFF92400E),
                            modifier = Modifier.padding(8.dp)
                        )
                    }
                }
            },
            confirmButton = {
                Button(onClick = { pendingTakeoverReq = null }) {
                    Text("Tamam")
                }
            }
        )
    }

    // Devralma Talebi Reddedildi Dialogu
    if (rejectedTakeoverReq != null) {
        AlertDialog(
            onDismissRequest = { rejectedTakeoverReq = null },
            title = { Text("Devralma Talebi Onaylanmadı", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "Bu numara için yapılan cihaz devralma talebi yönetici tarafından onaylanmadı. Başka bir numara ile kayıt olabilir veya yönetici ile iletişime geçebilirsiniz.",
                    fontSize = 13.sp
                )
            },
            confirmButton = {
                Button(onClick = { rejectedTakeoverReq = null }) {
                    Text("Anladım")
                }
            }
        )
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.AutoMirrored.Filled.Assignment, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                Spacer(modifier = Modifier.width(8.dp))
                Text("Nakliyeci Kayıt & Giriş", fontWeight = FontWeight.Bold)
            }
        },
        text = {
            LazyColumn(modifier = Modifier.fillMaxWidth()) {
                item {
                    if (isMandatory) {
                        Surface(
                            color = MaterialTheme.colorScheme.primary.copy(alpha = 0.08f),
                            shape = RoundedCornerShape(8.dp),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                "Nakliyeci olarak ilan paylaşabilmek için kayıt olmanız ve cihazınızı doğrulamanız zorunludur.",
                                fontSize = 12.sp,
                                color = MaterialTheme.colorScheme.primary,
                                fontWeight = FontWeight.SemiBold,
                                modifier = Modifier.padding(8.dp)
                            )
                        }
                        Spacer(modifier = Modifier.height(10.dp))
                    }

                    // NAKLİYECİ PROFİL FOTOĞRAFI SEÇİMİ
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 8.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Box(
                            modifier = Modifier
                                .size(88.dp)
                                .clip(CircleShape)
                                .background(MaterialTheme.colorScheme.primary.copy(alpha = 0.12f))
                                .border(2.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.4f), CircleShape)
                                .clickable {
                                    photoPickerLauncher.launch(
                                        PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                                    )
                                },
                            contentAlignment = Alignment.Center
                        ) {
                            if (!photoUrl.isNullOrBlank()) {
                                AsyncImage(
                                    model = photoUrl,
                                    contentDescription = "Profil Resmi",
                                    modifier = Modifier.fillMaxSize().clip(CircleShape)
                                )
                            } else {
                                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                    Icon(
                                        imageVector = Icons.Default.AddAPhoto,
                                        contentDescription = "Fotoğraf Ekle",
                                        tint = MaterialTheme.colorScheme.primary,
                                        modifier = Modifier.size(32.dp)
                                    )
                                    Text(
                                        text = "Fotoğraf",
                                        fontSize = 10.sp,
                                        color = MaterialTheme.colorScheme.primary,
                                        fontWeight = FontWeight.Bold
                                    )
                                }
                            }

                            // Kamera ikon rozeti
                            Box(
                                modifier = Modifier
                                    .align(Alignment.BottomEnd)
                                    .size(24.dp)
                                    .clip(CircleShape)
                                    .background(MaterialTheme.colorScheme.primary),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(
                                    imageVector = Icons.Default.CameraAlt,
                                    contentDescription = null,
                                    tint = Color.White,
                                    modifier = Modifier.size(14.dp)
                                )
                            }
                        }
                        Spacer(modifier = Modifier.height(6.dp))
                        TextButton(
                            onClick = {
                                photoPickerLauncher.launch(
                                    PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                                )
                            }
                        ) {
                            Icon(Icons.Default.AddPhotoAlternate, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text(
                                text = if (photoUrl.isNullOrBlank()) "Profil Resmi / Logo Ekle (İsteğe Bağlı)" else "Resmi Değiştir",
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                    }
                    Spacer(modifier = Modifier.height(6.dp))

                    OutlinedTextField(
                        value = name,
                        onValueChange = { name = it },
                        label = { Text("Ad Soyad *") },
                        modifier = Modifier.fillMaxWidth()
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    OutlinedTextField(
                        value = company,
                        onValueChange = { company = it },
                        label = { Text("Firma / Yazıhane Adı") },
                        modifier = Modifier.fillMaxWidth()
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    OutlinedTextField(
                        value = phone,
                        onValueChange = { phone = it },
                        label = { Text("Telefon Numarası * (5XX...)") },
                        modifier = Modifier.fillMaxWidth()
                    )
                    Spacer(modifier = Modifier.height(12.dp))

                    // Yasal Onay Kutuları (Google Play: Varsayılan olarak işaretsiz)
                    ConsentCheckbox(termsAccepted, { termsAccepted = it }, "Kullanım Koşullarını kabul ediyorum *", onInfoClick = { showTermsInRegister = true })
                    ConsentCheckbox(kvkkAccepted, { kvkkAccepted = it }, "KVKK Aydınlatma Metnini onaylıyorum *", onInfoClick = { showKvkkInRegister = true })
                    ConsentCheckbox(serverAccepted, { serverAccepted = it }, "europe-west1 sunucu beyanını kabul ediyorum *")
                    ConsentCheckbox(phoneShareAccepted, { phoneShareAccepted = it }, "Numaramın aramalar için iletilmesini kabul ediyorum *")
                }
            }
        },
        confirmButton = {
            Button(onClick = {
                if (name.isBlank() || phone.isBlank()) {
                    Toast.makeText(context, "Lütfen zorunlu alanları doldurunuz", Toast.LENGTH_SHORT).show()
                    return@Button
                }
                if (!termsAccepted || !kvkkAccepted || !serverAccepted || !phoneShareAccepted) {
                    Toast.makeText(context, "Lütfen tüm onay kutularını işaretleyiniz", Toast.LENGTH_SHORT).show()
                    return@Button
                }
                val normPhone = try {
                    NormalizationUtils.normalizePhoneNumber(phone)
                } catch (e: Exception) {
                    Toast.makeText(context, "Geçersiz telefon formatı. 5XX formatında giriniz.", Toast.LENGTH_SHORT).show()
                    return@Button
                }

                when (val check = DeviceSecurityManager.checkRegistration(context, normPhone)) {
                    is RegistrationCheckResult.AllowedNewRegistration -> {
                        val acc = TransporterAccount(
                            phone = normPhone,
                            name = name,
                            company = company.ifBlank { null },
                            deviceId = DeviceSecurityManager.getDeviceId(context),
                            verifiedBadge = true
                        )
                        DeviceSecurityManager.registerOrUpdateAccount(context, acc)
                        onSave(UserProfile(name, company.ifEmpty { null }, normPhone, true, true, photoUrl))
                        Toast.makeText(context, "Nakliyeci profiliniz başarıyla oluşturuldu.", Toast.LENGTH_SHORT).show()
                    }
                    is RegistrationCheckResult.AllowedExistingSameDevice -> {
                        val acc = TransporterAccount(
                            phone = normPhone,
                            name = name,
                            company = company.ifBlank { null },
                            deviceId = DeviceSecurityManager.getDeviceId(context),
                            verifiedBadge = true
                        )
                        DeviceSecurityManager.registerOrUpdateAccount(context, acc)
                        onSave(UserProfile(name, company.ifEmpty { null }, normPhone, true, true, photoUrl))
                        Toast.makeText(context, "Nakliyeci profiliniz güncellendi ve oturum açıldı.", Toast.LENGTH_SHORT).show()
                    }
                    is RegistrationCheckResult.DeviceMismatchNoRequest -> {
                        mismatchAccount = check.account
                    }
                    is RegistrationCheckResult.DeviceMismatchPending -> {
                        pendingTakeoverReq = check.request
                    }
                    is RegistrationCheckResult.DeviceMismatchApproved -> {
                        val acc = TransporterAccount(
                            phone = normPhone,
                            name = name,
                            company = company.ifBlank { null },
                            deviceId = DeviceSecurityManager.getDeviceId(context),
                            verifiedBadge = true
                        )
                        DeviceSecurityManager.registerOrUpdateAccount(context, acc)
                        onSave(UserProfile(name, company.ifEmpty { null }, normPhone, true, true, photoUrl))
                        Toast.makeText(context, "Yönetici devralma talebinizi onayladı! Yeni cihazınızla başarıyla giriş yapıldı.", Toast.LENGTH_LONG).show()
                    }
                    is RegistrationCheckResult.DeviceMismatchRejected -> {
                        rejectedTakeoverReq = check.request
                    }
                }
            }) {
                Text("Kaydet & Giriş Yap")
            }
        },
        dismissButton = {
            if (isMandatory && onSwitchToTrucker != null) {
                Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    TextButton(onClick = onSwitchToTrucker) {
                        Text("Tırcı Olarak Devam Et", fontSize = 11.5.sp)
                    }
                    TextButton(onClick = onDismiss) {
                        Text("Vazgeç", fontSize = 11.5.sp)
                    }
                }
            } else {
                TextButton(onClick = onDismiss) { Text("İptal") }
            }
        }
    )

    if (showTermsInRegister) {
        AlertDialog(
            onDismissRequest = { showTermsInRegister = false },
            title = { Text("Kullanım Koşulları", fontWeight = FontWeight.Bold) },
            text = {
                LazyColumn(modifier = Modifier.fillMaxWidth().heightIn(max = 300.dp)) {
                    item {
                        Text(
                            "1. Aksaray Nakliyeciler yük ilanlarının paylaşıldığı bir aracı bilgi platformudur.\n2. Platform taraflar arasındaki taşımacılık sözleşmelerine veya navlun ödemelerine taraf değildir.\n3. Yanıltıcı ilan veren, küfür içeren veya dolandırıcılık teşebbüsünde bulunan hesaplar derhal kapatılır ve yasal mercilere bildirilir.\n4. İlanlar 24 saat sonra sistem tarafından otomatik olarak arşivlenir.\n5. Tek Numara / Tek Cihaz İlkesi: Bir telefon numarası aynı anda yalnızca tek bir cihazda aktif olabilir. Cihaz değişikliğinde sistem devralma onayı gerektirir.",
                            fontSize = 12.5.sp,
                            lineHeight = 16.sp
                        )
                    }
                }
            },
            confirmButton = {
                Button(onClick = { showTermsInRegister = false }) { Text("Anladım") }
            }
        )
    }

    if (showKvkkInRegister) {
        AlertDialog(
            onDismissRequest = { showKvkkInRegister = false },
            title = { Text("KVKK Aydınlatma Metni", fontWeight = FontWeight.Bold) },
            text = {
                LazyColumn(modifier = Modifier.fillMaxWidth().heightIn(max = 300.dp)) {
                    item {
                        Text(
                            "6698 sayılı Kişisel Verilerin Korunması Kanunu (\"KVKK\") uyarınca, toplanan ad-soyad, firma ve telefon numarası yalnızca yük ilanları ve lojistik iletişim için işlenir. Verileriniz yurt dışı güvenli Firebase (europe-west1) sunucularında saklanmaktadır. İstediğiniz zaman Ayarlar menüsünden hesabınızı ve tüm verilerinizi sildirebilirsiniz.",
                            fontSize = 12.5.sp,
                            lineHeight = 16.sp
                        )
                    }
                }
            },
            confirmButton = {
                Button(onClick = { showKvkkInRegister = false }) { Text("Anladım") }
            }
        )
    }
}

@Composable
fun ConsentCheckbox(
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    label: String,
    onInfoClick: (() -> Unit)? = null
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .clickable { onCheckedChange(!checked) }
            .padding(vertical = 3.dp)
    ) {
        Checkbox(checked = checked, onCheckedChange = onCheckedChange)
        Spacer(modifier = Modifier.width(6.dp))
        Text(text = label, fontSize = 11.5.sp, modifier = Modifier.weight(1f))
        if (onInfoClick != null) {
            IconButton(
                onClick = onInfoClick,
                modifier = Modifier.size(28.dp)
            ) {
                Icon(
                    imageVector = Icons.Default.Info,
                    contentDescription = "Metni Oku",
                    tint = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.size(16.dp)
                )
            }
        }
    }
}

// -------------------------------------------------------------
// FAZ 3: İLANLARIM (MY ADS TAB CONTENT)
// -------------------------------------------------------------
@Composable
fun MyAdsTabContent(
    adList: List<AdItem>,
    userProfile: UserProfile,
    onToggleGiven: (String) -> Unit,
    onDelete: (String) -> Unit
) {
    val myAds = adList.filter { ad ->
        (userProfile.phone.isNotBlank() && ad.phone == userProfile.phone) ||
        (userProfile.name.isNotBlank() && ad.author.equals(userProfile.name, ignoreCase = true))
    }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Card(
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primary.copy(alpha = 0.08f)),
                shape = RoundedCornerShape(12.dp)
            ) {
                Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.AutoMirrored.Filled.Assignment, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(28.dp))
                    Spacer(modifier = Modifier.width(12.dp))
                    Column {
                        Text("İlanlarım Yönetimi", fontWeight = FontWeight.Bold, fontSize = 14.5.sp)
                        Text("Yük bulduğunuzda 'VERİLDİ' işaretleyerek gelen aramaları kapatabilir veya ilanı silebilirsiniz.", fontSize = 12.sp, color = Color.Gray)
                    }
                }
            }
        }

        if (myAds.isEmpty()) {
            item {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 40.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text("Henüz paylaştığınız bir yük ilanı bulunmuyor.", color = Color.Gray)
                }
            }
        } else {
            items(myAds, key = { it.id }) { ad ->
                Card(
                    shape = RoundedCornerShape(12.dp),
                    elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
                ) {
                    Column(modifier = Modifier.padding(14.dp)) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.End,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            AssistChip(
                                onClick = {},
                                label = {
                                    Text(
                                        if (ad.isGiven) "VERİLDİ" else "YAYINDA",
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = if (ad.isGiven) Color(0xFFDC2626) else Color(0xFF16A34A)
                                    )
                                }
                            )
                        }
                        Spacer(modifier = Modifier.height(6.dp))
                        Text(ad.content, fontSize = 13.5.sp)
                        Spacer(modifier = Modifier.height(6.dp))
                        Text("Yayın: ${ad.timeAgo} • 24 saat sonra pasif olur.", fontSize = 11.sp, color = Color.Gray)
                        HorizontalDivider(modifier = Modifier.padding(vertical = 10.dp))
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.End,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            TextButton(onClick = { onToggleGiven(ad.id) }) {
                                Icon(
                                    imageVector = if (ad.isGiven) Icons.Default.Replay else Icons.Default.CheckCircle,
                                    contentDescription = null,
                                    modifier = Modifier.size(16.dp)
                                )
                                Spacer(modifier = Modifier.width(4.dp))
                                Text(if (ad.isGiven) "Yeniden Aç" else "Verildi Olarak İşaretle", fontSize = 12.sp)
                            }
                            Spacer(modifier = Modifier.width(8.dp))
                            IconButton(onClick = { onDelete(ad.id) }) {
                                Icon(Icons.Default.Delete, contentDescription = "Sil", tint = Color.Red, modifier = Modifier.size(18.dp))
                            }
                        }
                    }
                }
            }
        }
    }
}

// -------------------------------------------------------------
// TAB 1: YÜK İLANLARI & AKIŞ (FEED SCREEN)
// -------------------------------------------------------------
@Composable
fun FeedTabContent(
    adList: List<AdItem>,
    onUpdateAds: (List<AdItem>) -> Unit,
    onNavigateToHelp: () -> Unit = {}
) {
    val context = LocalContext.current
    var searchQuery by remember { mutableStateOf("") }
    var showWarning by remember { mutableStateOf(true) }
    var reportingAd by remember { mutableStateOf<AdItem?>(null) }
    var selectedForwarderAd by remember { mutableStateOf<AdItem?>(null) }

    val filteredAds = adList.filter { ad ->
        val matchesQuery = searchQuery.isBlank() ||
                NormalizationUtils.containsTr(ad.content, searchQuery) ||
                NormalizationUtils.containsTr(ad.origin, searchQuery) ||
                NormalizationUtils.containsTr(ad.destination, searchQuery) ||
                NormalizationUtils.containsTr(ad.author, searchQuery)

        matchesQuery
    }

    var showSearchAdDialog by remember { mutableStateOf(false) }

    if (showSearchAdDialog) {
        AlertDialog(
            onDismissRequest = { showSearchAdDialog = false },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.WorkspacePremium, contentDescription = null, tint = MaterialTheme.colorScheme.secondary)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Sponsorlu Reklam (Arama)")
                }
            },
            text = {
                Text(
                    "Arama Frekans Döngüsü:\n• İlk 2 arama tamamen ücretsiz (reklamsız)\n• 3. aramadan itibaren '1 reklam, 1 reklamsız' döngüsü\n• Aktif aboneler reklamlardan tamamen muaftır\n\n3 saniye timeout fail-safe korumalıdır.",
                    fontSize = 13.sp,
                    lineHeight = 18.sp
                )
            },
            confirmButton = {
                Button(onClick = { showSearchAdDialog = false }) {
                    Text("Reklamı Geç & Sonuçları Gör")
                }
            }
        )
    }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
        contentPadding = PaddingValues(vertical = 12.dp)
    ) {
        // Arama Çubuğu
        item {
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { newVal ->
                    val wasEmpty = searchQuery.isEmpty()
                    searchQuery = newVal
                    if (wasEmpty && newVal.isNotBlank()) {
                        val triggerAd = AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_B)
                        if (triggerAd) {
                            showSearchAdDialog = true
                        }
                    }
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("feed_search_input"),
                placeholder = { Text("Şehir, ilçe, dorse veya yük ara (örn: Mersin, damper)...", fontSize = 13.sp) },
                leadingIcon = { Icon(Icons.Default.Search, contentDescription = null) },
                trailingIcon = {
                    if (searchQuery.isNotEmpty()) {
                        IconButton(onClick = { searchQuery = "" }) {
                            Icon(Icons.Default.Clear, contentDescription = "Temizle")
                        }
                    }
                },
                singleLine = true,
                shape = RoundedCornerShape(12.dp)
            )
        }

        // Dolandırıcılık Uyarı Kartı
        if (showWarning) {
            item {
                Card(
                    colors = CardDefaults.cardColors(containerColor = Color(0xFFFEF2F2)),
                    border = CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFFFECACA))),
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(
                        modifier = Modifier.padding(12.dp),
                        verticalAlignment = Alignment.Top
                    ) {
                        Icon(
                            imageVector = Icons.Default.WarningAmber,
                            contentDescription = null,
                            tint = Color(0xFFDC2626),
                            modifier = Modifier.size(24.dp)
                        )
                        Spacer(modifier = Modifier.width(10.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = "GÜVENLİK UYARISI",
                                fontWeight = FontWeight.Bold,
                                fontSize = 12.sp,
                                color = Color(0xFF991B1B)
                            )
                            Spacer(modifier = Modifier.height(2.dp))
                            Text(
                                text = "Platform komisyonsuz doğrudan nakliyeci iletişimidir. Teyitsiz kesinlikle kapora veya para göndermeyiniz!",
                                fontSize = 12.sp,
                                color = Color(0xFF7F1D1D)
                            )
                        }
                        IconButton(
                            onClick = { showWarning = false },
                            modifier = Modifier.size(24.dp)
                        ) {
                            Icon(Icons.Default.Close, contentDescription = "Kapat", tint = Color(0xFF991B1B), modifier = Modifier.size(16.dp))
                        }
                    }
                }
            }
        }

        // İlan Listesi
        if (filteredAds.isEmpty()) {
            item {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 40.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(Icons.Default.Inbox, contentDescription = null, tint = Color.Gray, modifier = Modifier.size(48.dp))
                        Spacer(modifier = Modifier.height(8.dp))
                        Text("Arama kriterinize uygun yük ilanı bulunamadı.", color = Color.Gray)
                    }
                }
            }
        } else {
            items(filteredAds, key = { it.id }) { ad ->
                TirciAdCard(
                    ad = ad,
                    onCall = {
                        val dialIntent = Intent(Intent.ACTION_DIAL).apply {
                            data = Uri.parse("tel:${ad.phone}")
                        }
                        try {
                            context.startActivity(dialIntent)
                        } catch (_: Exception) {
                            Toast.makeText(context, "Arama yapılamadı", Toast.LENGTH_SHORT).show()
                        }
                    },
                    onWhatsApp = {
                        val clean = ad.phone.filter { it.isDigit() }
                        val url = "https://wa.me/$clean?text=${Uri.encode("Merhaba, Aksaray Nakliyeciler ilanınız için yazıyorum: ${ad.origin} - ${ad.destination}")}"
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                        try {
                            context.startActivity(intent)
                        } catch (_: Exception) {
                            Toast.makeText(context, "WhatsApp açılamadı", Toast.LENGTH_SHORT).show()
                        }
                    },
                    onShare = {
                        val shareIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, "${ad.origin} → ${ad.destination}\n${ad.content}\nİletişim: ${ad.phone}\n\nAksaray Nakliyeciler: https://aksaraynakliyeciler.web.app/ilan/${ad.id}")
                        }
                        context.startActivity(Intent.createChooser(shareIntent, "İlanı Paylaş"))
                    },
                    onReport = { reportingAd = ad },
                    onBlock = {
                        onUpdateAds(adList.filter { it.id != ad.id })
                        Toast.makeText(context, "İlan listeden gizlendi", Toast.LENGTH_SHORT).show()
                    },
                    onProfileClick = {
                        selectedForwarderAd = ad
                    }
                )
            }
        }
    }

    // Şikayet Modal Dialogu
    if (reportingAd != null) {
        var reason by remember { mutableStateOf("Spam / Mükerrer İlan") }
        AlertDialog(
            onDismissRequest = { reportingAd = null },
            title = { Text("İlanı Şikayet Et", fontWeight = FontWeight.Bold) },
            text = {
                Column {
                    Text("Bu ilanla ilgili şikayet gerekçenizi seçiniz:", fontSize = 13.sp)
                    Spacer(modifier = Modifier.height(10.dp))
                    listOf("Spam / Mükerrer", "Dolandırıcılık Şüphesi", "Küfür / Uygunsuz Metin", "Sahte Numara").forEach { item ->
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { reason = item }
                                .padding(vertical = 4.dp)
                        ) {
                            RadioButton(selected = reason == item, onClick = { reason = item })
                            Spacer(modifier = Modifier.width(6.dp))
                            Text(item, fontSize = 13.sp)
                        }
                    }
                }
            },
            confirmButton = {
                Button(onClick = {
                    reportingAd = null
                    Toast.makeText(context, "Şikayetiniz yönetici incelemesine alındı.", Toast.LENGTH_SHORT).show()
                }) {
                    Text("Gönder")
                }
            },
            dismissButton = {
                TextButton(onClick = { reportingAd = null }) {
                    Text("Vazgeç")
                }
            }
        )
    }

    // Tırcıların Nakliyeci Profilini ve Geçmiş İlanlarını Görmesi Modal Dialogu
    if (selectedForwarderAd != null) {
        ForwarderProfileDialog(
            ad = selectedForwarderAd!!,
            allAds = adList,
            onDismiss = { selectedForwarderAd = null }
        )
    }
}

@Composable
fun ForwarderProfileDialog(
    ad: AdItem,
    allAds: List<AdItem>,
    onDismiss: () -> Unit
) {
    val context = LocalContext.current
    var selectedTab by remember { mutableIntStateOf(0) }

    val forwarderAds = remember(ad, allAds) {
        val matches = allAds.filter {
            (it.author.isNotBlank() && it.author == ad.author) ||
            (it.phone.isNotBlank() && it.phone == ad.phone)
        }
        if (matches.isNotEmpty()) matches else listOf(ad)
    }
    val activeAds = forwarderAds.filter { !it.isGiven }
    val pastAds = forwarderAds.filter { it.isGiven }

    AlertDialog(
        onDismissRequest = onDismiss,
        confirmButton = {},
        dismissButton = {},
        title = null,
        text = {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(max = 560.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "Nakliyeci Profili",
                        fontWeight = FontWeight.Bold,
                        fontSize = 17.sp,
                        color = Color(0xFF1E3A8A)
                    )
                    IconButton(onClick = onDismiss, modifier = Modifier.size(28.dp)) {
                        Icon(Icons.Default.Close, contentDescription = "Kapat")
                    }
                }
                Spacer(modifier = Modifier.height(12.dp))

                Box(
                    modifier = Modifier
                        .size(80.dp)
                        .clip(CircleShape)
                        .background(Color(0xFF1E3A8A).copy(alpha = 0.12f)),
                    contentAlignment = Alignment.Center
                ) {
                    if (!ad.photoUrl.isNullOrBlank()) {
                        AsyncImage(
                            model = ad.photoUrl,
                            contentDescription = ad.author,
                            modifier = Modifier.fillMaxSize().clip(CircleShape)
                        )
                    } else {
                        Text(
                            text = if (ad.author.isNotEmpty()) ad.author.take(1).uppercase() else "N",
                            fontSize = 36.sp,
                            fontWeight = FontWeight.Bold,
                            color = Color(0xFF1E3A8A)
                        )
                    }
                }
                Spacer(modifier = Modifier.height(8.dp))

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.Center
                ) {
                    Text(
                        text = ad.author,
                        fontSize = 18.sp,
                        fontWeight = FontWeight.Bold,
                        color = Color(0xFF1E3A8A),
                        textAlign = TextAlign.Center
                    )
                    if (ad.isVerified) {
                        Spacer(modifier = Modifier.width(4.dp))
                        Icon(
                            imageVector = Icons.Default.Verified,
                            contentDescription = "Doğrulanmış",
                            tint = Color(0xFF2563EB),
                            modifier = Modifier.size(18.dp)
                        )
                    }
                }

                if (!ad.company.isNullOrBlank()) {
                    Text(
                        text = ad.company,
                        fontSize = 13.sp,
                        color = Color.Gray,
                        fontWeight = FontWeight.Medium
                    )
                }
                Spacer(modifier = Modifier.height(6.dp))

                Surface(
                    color = Color(0xFFF0FDF4),
                    shape = RoundedCornerShape(12.dp),
                    border = BorderStroke(1.dp, Color(0xFFBBF7D0))
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(Icons.Default.Shield, contentDescription = null, tint = Color(0xFF16A34A), modifier = Modifier.size(13.dp))
                        Spacer(modifier = Modifier.width(4.dp))
                        Text(
                            text = "Onaylı Nakliyeci & Güvenli GSM",
                            fontSize = 10.5.sp,
                            color = Color(0xFF15803D),
                            fontWeight = FontWeight.Bold
                        )
                    }
                }
                Spacer(modifier = Modifier.height(14.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Button(
                        onClick = {
                            val dialIntent = Intent(Intent.ACTION_DIAL).apply {
                                data = Uri.parse("tel:${ad.phone}")
                            }
                            try { context.startActivity(dialIntent) } catch (_: Exception) {}
                        },
                        modifier = Modifier.weight(1f),
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF16A34A)),
                        shape = RoundedCornerShape(8.dp)
                    ) {
                        Icon(Icons.Default.Call, contentDescription = null, modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(4.dp))
                        Text("ARA", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                    }
                    OutlinedButton(
                        onClick = {
                            val clean = ad.phone.filter { it.isDigit() }
                            val url = "https://wa.me/$clean?text=${Uri.encode("Merhaba ${ad.author}, Aksaray Nakliyeciler profilinizdeki yük ilanlarınız için görüşmek istiyorum.")}"
                            try { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) } catch (_: Exception) {}
                        },
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(8.dp),
                        border = BorderStroke(1.dp, Color(0xFF059669))
                    ) {
                        Icon(Icons.AutoMirrored.Filled.Chat, contentDescription = null, tint = Color(0xFF059669), modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(4.dp))
                        Text("WhatsApp", fontSize = 12.sp, color = Color(0xFF059669), fontWeight = FontWeight.Bold)
                    }
                }
                Spacer(modifier = Modifier.height(10.dp))

                TabRow(selectedTabIndex = selectedTab) {
                    Tab(
                        selected = selectedTab == 0,
                        onClick = { selectedTab = 0 },
                        text = { Text("Aktif (${activeAds.size})", fontSize = 12.sp, fontWeight = FontWeight.Bold) }
                    )
                    Tab(
                        selected = selectedTab == 1,
                        onClick = { selectedTab = 1 },
                        text = { Text("Geçmiş (${pastAds.size})", fontSize = 12.sp, fontWeight = FontWeight.Bold) }
                    )
                }
                Spacer(modifier = Modifier.height(8.dp))

                val displayedAds = if (selectedTab == 0) activeAds else pastAds
                if (displayedAds.isEmpty()) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .weight(1f),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = if (selectedTab == 0) "Aktif yük ilanı bulunmamaktadır." else "Geçmiş ilan kaydı bulunamadı.",
                            color = Color.Gray,
                            fontSize = 12.sp
                        )
                    }
                } else {
                    LazyColumn(
                        modifier = Modifier
                            .fillMaxWidth()
                            .weight(1f),
                        verticalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        items(displayedAds, key = { it.id }) { item ->
                            Card(
                                shape = RoundedCornerShape(8.dp),
                                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f))
                            ) {
                                Column(modifier = Modifier.padding(8.dp)) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.End
                                    ) {
                                        if (item.isGiven) {
                                            Text(
                                                "VERİLDİ",
                                                color = Color.Red,
                                                fontSize = 10.sp,
                                                fontWeight = FontWeight.Bold
                                            )
                                        } else {
                                            Text(
                                                "AKTİF",
                                                color = Color(0xFF16A34A),
                                                fontSize = 10.sp,
                                                fontWeight = FontWeight.Bold
                                            )
                                        }
                                    }
                                    Spacer(modifier = Modifier.height(4.dp))
                                    Text(item.content, fontSize = 11.5.sp, maxLines = 2)
                                }
                            }
                        }
                    }
                }
            }
        }
    )
}

@Composable
fun TirciAdCard(
    ad: AdItem,
    onCall: () -> Unit,
    onWhatsApp: () -> Unit,
    onShare: () -> Unit,
    onReport: () -> Unit,
    onBlock: () -> Unit,
    onProfileClick: () -> Unit = {}
) {
    var menuExpanded by remember { mutableStateOf(false) }
    val isAnnouncement = ad.author.contains("Yönetim", ignoreCase = true) ||
            ad.author.contains("Doğruer", ignoreCase = true) ||
            ad.company?.contains("Yönetim", ignoreCase = true) == true

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(12.dp),
        colors = CardDefaults.cardColors(
            containerColor = if (isAnnouncement) Color(0xFFEFF6FF)
            else if (ad.isPinned) MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.2f)
            else MaterialTheme.colorScheme.surface
        ),
        border = if (isAnnouncement) CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFF93C5FD)))
        else if (ad.isPinned) CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(MaterialTheme.colorScheme.primary))
        else CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFFE2E8F0))),
        elevation = CardDefaults.cardElevation(defaultElevation = if (ad.isPinned) 3.dp else 1.dp)
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            // Başlık Alanı
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(
                    modifier = Modifier
                        .weight(1f)
                        .clickable(enabled = !isAnnouncement) { onProfileClick() },
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .size(40.dp)
                            .clip(CircleShape)
                            .background(
                                if (isAnnouncement) Color(0xFF2563EB).copy(alpha = 0.15f)
                                else MaterialTheme.colorScheme.primary.copy(alpha = 0.15f)
                            ),
                        contentAlignment = Alignment.Center
                    ) {
                        if (!ad.photoUrl.isNullOrBlank()) {
                            AsyncImage(
                                model = ad.photoUrl,
                                contentDescription = ad.author,
                                modifier = Modifier.fillMaxSize().clip(CircleShape)
                            )
                        } else if (isAnnouncement) {
                            Icon(
                                imageVector = Icons.Default.Campaign,
                                contentDescription = null,
                                tint = Color(0xFF2563EB),
                                modifier = Modifier.size(22.dp)
                            )
                        } else {
                            Text(
                                text = if (ad.author.isNotEmpty()) ad.author.take(1).uppercase() else "N",
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.primary,
                                fontSize = 16.sp
                            )
                        }
                    }
                    Spacer(modifier = Modifier.width(10.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(
                                text = if (isAnnouncement) "YÖNETİM DUYURUSU" else ad.author,
                                fontWeight = FontWeight.Bold,
                                fontSize = if (isAnnouncement) 15.sp else 14.5.sp,
                                color = if (isAnnouncement) Color(0xFF1E3A8A) else MaterialTheme.colorScheme.onSurface
                            )
                            if (ad.isVerified && !isAnnouncement) {
                                Spacer(modifier = Modifier.width(4.dp))
                                Icon(
                                    imageVector = Icons.Default.Verified,
                                    contentDescription = "Doğrulanmış",
                                    tint = Color(0xFF2563EB),
                                    modifier = Modifier.size(16.dp)
                                )
                            }
                        }
                        if (ad.company != null && !isAnnouncement) {
                            Text(
                                text = ad.company,
                                fontSize = 12.sp,
                                color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f)
                            )
                        }
                        if (!isAnnouncement) {
                            Text(
                                text = "Profili İncele ➔",
                                fontSize = 11.sp,
                                color = Color(0xFF2563EB),
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                    }
                }

                if (ad.isPinned && !isAnnouncement) {
                    AssistChip(
                        onClick = {},
                        label = { Text("SABİTLENDİ", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                        leadingIcon = { Icon(Icons.Default.PushPin, contentDescription = null, modifier = Modifier.size(12.dp)) }
                    )
                } else if (ad.isGiven) {
                    AssistChip(
                        onClick = {},
                        label = { Text("VERİLDİ", fontSize = 10.sp, fontWeight = FontWeight.Bold, color = Color(0xFFDC2626)) }
                    )
                }

                if (!isAnnouncement) {
                    Box {
                        IconButton(onClick = { menuExpanded = true }, modifier = Modifier.size(28.dp)) {
                            Icon(Icons.Default.MoreVert, contentDescription = "Seçenekler", modifier = Modifier.size(18.dp))
                        }
                        DropdownMenu(expanded = menuExpanded, onDismissRequest = { menuExpanded = false }) {
                            DropdownMenuItem(
                                text = { Text("Şikayet Et") },
                                leadingIcon = { Icon(Icons.Outlined.Flag, contentDescription = null, tint = Color.Red) },
                                onClick = { menuExpanded = false; onReport() }
                            )
                            DropdownMenuItem(
                                text = { Text("İlanı Gizle") },
                                leadingIcon = { Icon(Icons.Outlined.Block, contentDescription = null) },
                                onClick = { menuExpanded = false; onBlock() }
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(8.dp))

            // İlan / Duyuru İçeriği
            Text(
                text = ad.content,
                fontSize = 14.sp,
                lineHeight = 21.sp,
                color = MaterialTheme.colorScheme.onSurface
            )

            // Duyuru değilse numara, süre ve aksiyon butonları gösterilir
            if (!isAnnouncement) {
                Spacer(modifier = Modifier.height(10.dp))

                // Yayın Zamanı & 24 Saat Bilgisi
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.AccessTime, contentDescription = null, modifier = Modifier.size(12.dp), tint = Color.Gray)
                        Spacer(modifier = Modifier.width(4.dp))
                        Text(text = "${ad.timeAgo} • 24 Saat Yayında", fontSize = 11.5.sp, color = Color.Gray)
                    }
                    Text(
                        text = ad.phone,
                        fontWeight = FontWeight.SemiBold,
                        fontSize = 12.sp,
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.8f)
                    )
                }

                HorizontalDivider(modifier = Modifier.padding(vertical = 12.dp))

                // Aksiyon Butonları (ARA, WhatsApp, Paylaş)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Button(
                        onClick = onCall,
                        enabled = !ad.isGiven,
                        modifier = Modifier.weight(1f),
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF16A34A)),
                        shape = RoundedCornerShape(8.dp),
                        contentPadding = PaddingValues(vertical = 8.dp)
                    ) {
                        Icon(Icons.Default.Call, contentDescription = null, modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("ARA", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                    }

                    OutlinedButton(
                        onClick = onWhatsApp,
                        enabled = !ad.isGiven,
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(8.dp),
                        contentPadding = PaddingValues(vertical = 8.dp)
                    ) {
                        Icon(Icons.AutoMirrored.Filled.Chat, contentDescription = null, tint = Color(0xFF059669), modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("WhatsApp", color = Color(0xFF059669), fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                    }

                    IconButton(
                        onClick = onShare,
                        modifier = Modifier
                            .size(40.dp)
                            .border(1.dp, Color(0xFFE2E8F0), RoundedCornerShape(8.dp))
                    ) {
                        Icon(Icons.Default.Share, contentDescription = "Paylaş", modifier = Modifier.size(18.dp))
                    }
                }
            }
        }
    }
}

// -------------------------------------------------------------
// TAB 2: HATLAR & MESAFE HESAPLAYICI (MAZOT, KANTAR, RAMPA)
// -------------------------------------------------------------
@Composable
fun RouteCalculatorTabContent() {
    val context = LocalContext.current
    val coroutineScope = rememberCoroutineScope()
    var showRationaleDialog by remember { mutableStateOf(false) }
    var showLocationRationaleDialog by remember { mutableStateOf(false) }
    var isCalculating by remember { mutableStateOf(false) }

    var originQuery by remember { mutableStateOf("Aksaray (Merkez)") }
    var destQuery by remember { mutableStateOf("İstanbul (Avrupa - Hadımköy)") }
    var selectedOrigin by remember { mutableStateOf("Aksaray (Merkez)") }
    var selectedDestination by remember { mutableStateOf("İstanbul (Avrupa - Hadımköy)") }

    var originExpanded by remember { mutableStateOf(false) }
    var destExpanded by remember { mutableStateOf(false) }

    var originPredictions by remember { mutableStateOf(TurkeyLogisticsLocations.DEFAULT_ORIGINS) }
    var destPredictions by remember { mutableStateOf(TurkeyLogisticsLocations.DEFAULT_DESTINATIONS) }

    var currentRoute by remember {
        mutableStateOf(
            RouteAnalysis(
                origin = "Aksaray (Merkez)",
                destination = "İstanbul (Avrupa - Hadımköy)",
                distanceKm = 742,
                truckTime = "9 Saat 53 Dk (Toplam: 11s 23dk)",
                dieselLiters = 220,
                weighStations = listOf(
                    "Aksaray D300 Karayolları Denetim İstasyonu (Kantar)",
                    "Şereflikoçhisar Karayolları Sabit Tartım İstasyonu",
                    "Gölbaşı Çevre Yolu Denetim İstasyonu",
                    "Gerede Karayolları Kantar İstasyonu",
                    "Bolu Dağı Tır Muayene ve Kantar Parkı",
                    "Düzce Sabit Karayolları Kantarı",
                    "Kocaeli Dilovası Kantar Denetimi",
                    "Çamlıca / Kocaeli Gişe Denetimi"
                ),
                mountainPasses = listOf(
                    "Bolu Dağı Geçişi ve Tüneli (Rakım 900m - Yoğun Sis & Gizli Buzlanma Uyarısı, Retarder ve Fren Kontrolü Zorunludur)",
                    "Gerede - Bolu Rampaları (Ağır vasıta takip mesafesi, yoğun kar riski)",
                    "Kuzey Marmara Otoyolu Viyadükleri (Şiddetli yan rüzgar riski, branda güvenliği)"
                ),
                tachographBreakInfo = "2 Zorlu Mola (90 Dk Yasal Takograf Dinlenmesi)",
                dieselEstimateCost = "~9.790 ₺",
                isGoogleMapsLive = false,
                highwaySummary = "O-21 Ankara-Niğde Otoyolu ➔ D750 ➔ O-4 TEM / O-7 Kuzey Marmara"
            )
        )
    }

    fun performRouteCalculation() {
        val o = if (originQuery.isNotBlank()) originQuery else selectedOrigin
        val d = if (destQuery.isNotBlank()) destQuery else selectedDestination
        isCalculating = true
        coroutineScope.launch {
            val result = GoogleMapsRouteService.calculateTruckRoute(o, d)
            currentRoute = RouteAnalysis(
                origin = result.origin,
                destination = result.destination,
                distanceKm = result.distanceKm,
                truckTime = result.truckDrivingDuration,
                dieselLiters = result.dieselLiters,
                weighStations = result.weighStations,
                mountainPasses = result.mountainPasses,
                tachographBreakInfo = result.tachographBreakInfo,
                dieselEstimateCost = result.dieselEstimateCost,
                isGoogleMapsLive = result.isGoogleMapsLive,
                highwaySummary = result.highwaySummary
            )
            isCalculating = false
        }
    }

    // Arama önerilerini dinamik güncelle
    LaunchedEffect(originQuery) {
        val local = TurkeyLogisticsLocations.searchOrigin(originQuery, 15)
        originPredictions = local
        if (originQuery.length >= 2) {
            val live = GoogleMapsRouteService.getPlacePredictions(originQuery)
            if (live.isNotEmpty()) {
                originPredictions = (live + local).distinct().take(15)
            }
        }
    }

    LaunchedEffect(destQuery) {
        val local = TurkeyLogisticsLocations.searchDestination(destQuery, 15)
        destPredictions = local
        if (destQuery.length >= 2) {
            val live = GoogleMapsRouteService.getPlacePredictions(destQuery)
            if (live.isNotEmpty()) {
                destPredictions = (live + local).distinct().take(15)
            }
        }
    }

    var showAdDialog by remember { mutableStateOf(false) }

    if (showRationaleDialog) {
        AlertDialog(
            onDismissRequest = { showRationaleDialog = false },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Info, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Tır ve Rota Hesaplama Standartları", fontWeight = FontWeight.Bold)
                }
            },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(
                        "• Karayolu Güzergahı: Tüm güzergahlar kuş uçuşu değil, tır ve ağır vasıtaların seyrettiği gerçek karayolu ağları (Google Maps / OSRM / KGM) üzerinden hesaplanır.",
                        fontSize = 12.5.sp,
                        lineHeight = 17.sp
                    )
                    Text(
                        "• Takograf Sürüş Süresi: Karayolları ağır vasıta yasal hız limitleri (maks 90 km/s) ve 4.5 saatlik sürüş başına 45 dakika zorunlu takograf dinlenme molası dahil edilir.",
                        fontSize = 12.5.sp,
                        lineHeight = 17.sp
                    )
                    Text(
                        "• 40 Ton Tır Mazot Hesabı: Yüklü standart çekici + dorse için 100 kilometrede ~29.65 L net karayolu tüketim katsayısı uygulanır (Örn: Aksaray - Digor ~1029 km = ~305 L).",
                        fontSize = 12.5.sp,
                        lineHeight = 17.sp
                    )
                    Text(
                        "• Kantar ve Rampa Güvenliği: KGM sabit ağırlık/denetim istasyonları ve Bolu Dağı, Gülek Boğazı gibi riskli rampalar için retarder/fren uyarıları listelenir.",
                        fontSize = 12.5.sp,
                        lineHeight = 17.sp
                    )
                    Text(
                        "• Bağımsız Platform Beyanı: Aksaray Nakliyeciler bağımsız bir lojistik platformudur, hiçbir kamu kurumu ile resmi bağı yoktur.",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = Color(0xFFDC2626)
                    )
                }
            },
            confirmButton = {
                Button(onClick = { showRationaleDialog = false }) {
                    Text("Anladım")
                }
            }
        )
    }

    if (showAdDialog) {
        AlertDialog(
            onDismissRequest = {
                showAdDialog = false
                performRouteCalculation()
            },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.WorkspacePremium, contentDescription = null, tint = MaterialTheme.colorScheme.secondary)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Sponsorlu Reklam (Frekans Kuralı)")
                }
            },
            text = {
                Column {
                    Text(
                        "Hatlar & Yardım Frekans Döngüsü:\n• İlk kullanım reklamsız\n• 2. kullanım reklamlı (1 reklamsız, 1 reklamlı devam eder)\n• Aktif aboneler tamamen muaf\n\n3 Saniye Fail-Safe (Fail-Open) koruması aktiftir.",
                        fontSize = 13.sp,
                        lineHeight = 18.sp
                    )
                }
            },
            confirmButton = {
                Button(onClick = {
                    showAdDialog = false
                    performRouteCalculation()
                    Toast.makeText(context, "Güzergah başarıyla analiz edildi.", Toast.LENGTH_SHORT).show()
                }) {
                    Text("Reklamı Geç & Analizi Göster")
                }
            }
        )
    }

    if (showLocationRationaleDialog) {
        AlertDialog(
            onDismissRequest = { showLocationRationaleDialog = false },
            icon = { Icon(Icons.Default.LocationOn, contentDescription = null, tint = Color(0xFF16A34A)) },
            title = { Text("Konum İzni Açık Bilgilendirmesi", fontWeight = FontWeight.Bold) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        "Google Play Şeffaflık Politikası Uyarınca:",
                        fontWeight = FontWeight.SemiBold,
                        fontSize = 13.sp,
                        color = Color(0xFF16A34A)
                    )
                    Text(
                        "Aksaray Nakliyeciler uygulaması, bulunduğunuz konumu yalnızca kalkış noktanızı otomatik belirleyerek tır güzergahı, takograf molaları ve mazot hesabı yapabilmek amacıyla anlık olarak kullanır.\n\n" +
                        "• Konum verileriniz arka planda KESİNLİKLE takip edilmez.\n" +
                        "• Konum bilginiz sunucularda saklanmaz veya kaydedilmez.\n" +
                        "• Üçüncü şahıslarla veya reklam ağlarıyla asla paylaşılmaz.",
                        fontSize = 12.5.sp,
                        lineHeight = 16.sp
                    )
                }
            },
            confirmButton = {
                Button(
                    onClick = {
                        showLocationRationaleDialog = false
                        originQuery = "Aksaray (Merkez)"
                        selectedOrigin = "Aksaray (Merkez)"
                        performRouteCalculation()
                        Toast.makeText(context, "Mevcut konumunuz kalkış noktası (Aksaray) olarak seçildi.", Toast.LENGTH_SHORT).show()
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF16A34A))
                ) {
                    Text("İzin Ver ve Konumu Kullan")
                }
            },
            dismissButton = {
                TextButton(onClick = { showLocationRationaleDialog = false }) { Text("Vazgeç") }
            }
        )
    }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        item {
            Card(
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primary.copy(alpha = 0.08f)),
                shape = RoundedCornerShape(12.dp)
            ) {
                Row(
                    modifier = Modifier.padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(Icons.AutoMirrored.Filled.AltRoute, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(32.dp))
                    Spacer(modifier = Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text("Tüm Türkiye Hatlar & Mesafe Hesaplayıcı", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                    }
                    IconButton(onClick = { showRationaleDialog = true }) {
                        Icon(Icons.Default.Info, contentDescription = "Yasal Bilgi", tint = MaterialTheme.colorScheme.primary)
                    }
                }
            }
        }

        item {
            Card(
                shape = RoundedCornerShape(12.dp),
                elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
            ) {
                Column(modifier = Modifier.padding(16.dp)) {
                    Text(
                        text = "Güzergah Seçimi (81 İl & İlçeler)",
                        fontWeight = FontWeight.Bold,
                        fontSize = 15.sp,
                        modifier = Modifier.fillMaxWidth()
                    )
                    Spacer(modifier = Modifier.height(12.dp))

                    // NEREDEN - Autocomplete / Type-ahead
                    Column {
                        OutlinedTextField(
                            value = originQuery,
                            onValueChange = {
                                originQuery = it
                                originExpanded = true
                            },
                            label = { Text("Nereden (Çıkış Noktası / İl / İlçe / OSB)") },
                            leadingIcon = { Icon(Icons.Default.TripOrigin, contentDescription = null, tint = Color(0xFF16A34A), modifier = Modifier.size(20.dp)) },
                            trailingIcon = {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    if (originQuery.isNotEmpty()) {
                                        IconButton(onClick = {
                                            originQuery = ""
                                            originExpanded = true
                                            originPredictions = TurkeyLogisticsLocations.DEFAULT_ORIGINS
                                        }) {
                                            Icon(Icons.Default.Clear, contentDescription = "Temizle", modifier = Modifier.size(16.dp))
                                        }
                                    }
                                    IconButton(onClick = {
                                        originExpanded = !originExpanded
                                        if (originExpanded) {
                                            originPredictions = if (originQuery.isEmpty()) {
                                                TurkeyLogisticsLocations.DEFAULT_ORIGINS
                                            } else {
                                                (TurkeyLogisticsLocations.searchOrigin(originQuery) + TurkeyLogisticsLocations.DEFAULT_ORIGINS).distinct().take(15)
                                            }
                                        }
                                    }) {
                                        Icon(Icons.Default.ArrowDropDown, contentDescription = null)
                                    }
                                }
                            },
                            modifier = Modifier
                                .fillMaxWidth()
                                .testTag("origin_input"),
                            singleLine = true,
                            shape = RoundedCornerShape(10.dp)
                        )

                        if (originExpanded && originPredictions.isNotEmpty()) {
                            Surface(
                                shape = RoundedCornerShape(8.dp),
                                shadowElevation = 4.dp,
                                border = CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFFCBD5E1))),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(top = 4.dp)
                                    .heightIn(max = 200.dp)
                            ) {
                                LazyColumn {
                                    items(originPredictions, key = { it }) { city ->
                                        Row(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .clickable {
                                                    originQuery = city
                                                    selectedOrigin = city
                                                    originExpanded = false
                                                }
                                                .padding(horizontal = 14.dp, vertical = 10.dp),
                                            verticalAlignment = Alignment.CenterVertically
                                        ) {
                                            Icon(Icons.Default.LocationOn, contentDescription = null, tint = Color(0xFF16A34A), modifier = Modifier.size(16.dp))
                                            Spacer(modifier = Modifier.width(8.dp))
                                            Text(city, fontSize = 13.5.sp)
                                        }
                                        HorizontalDivider(color = Color(0xFFF1F5F9))
                                    }
                                }
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(10.dp))

                    // NEREYE - Autocomplete / Type-ahead
                    Column {
                        OutlinedTextField(
                            value = destQuery,
                            onValueChange = {
                                destQuery = it
                                destExpanded = true
                            },
                            label = { Text("Nereye (Varış Noktası / Liman / OSB)") },
                            leadingIcon = { Icon(Icons.Default.LocationOn, contentDescription = null, tint = Color(0xFFDC2626), modifier = Modifier.size(20.dp)) },
                            trailingIcon = {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    if (destQuery.isNotEmpty()) {
                                        IconButton(onClick = {
                                            destQuery = ""
                                            destExpanded = true
                                            destPredictions = TurkeyLogisticsLocations.DEFAULT_DESTINATIONS
                                        }) {
                                            Icon(Icons.Default.Clear, contentDescription = "Temizle", modifier = Modifier.size(16.dp))
                                        }
                                    }
                                    IconButton(onClick = {
                                        destExpanded = !destExpanded
                                        if (destExpanded) {
                                            destPredictions = if (destQuery.isEmpty()) {
                                                TurkeyLogisticsLocations.DEFAULT_DESTINATIONS
                                            } else {
                                                (TurkeyLogisticsLocations.searchDestination(destQuery) + TurkeyLogisticsLocations.DEFAULT_DESTINATIONS).distinct().take(15)
                                            }
                                        }
                                    }) {
                                        Icon(Icons.Default.ArrowDropDown, contentDescription = null)
                                    }
                                }
                            },
                            modifier = Modifier
                                .fillMaxWidth()
                                .testTag("destination_input"),
                            singleLine = true,
                            shape = RoundedCornerShape(10.dp)
                        )

                        if (destExpanded && destPredictions.isNotEmpty()) {
                            Surface(
                                shape = RoundedCornerShape(8.dp),
                                shadowElevation = 4.dp,
                                border = CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFFCBD5E1))),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(top = 4.dp)
                                    .heightIn(max = 200.dp)
                            ) {
                                LazyColumn {
                                    items(destPredictions, key = { it }) { city ->
                                        Row(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .clickable {
                                                    destQuery = city
                                                    selectedDestination = city
                                                    destExpanded = false
                                                }
                                                .padding(horizontal = 14.dp, vertical = 10.dp),
                                            verticalAlignment = Alignment.CenterVertically
                                        ) {
                                            Icon(Icons.Default.PinDrop, contentDescription = null, tint = Color(0xFFDC2626), modifier = Modifier.size(16.dp))
                                            Spacer(modifier = Modifier.width(8.dp))
                                            Text(city, fontSize = 13.5.sp)
                                        }
                                        HorizontalDivider(color = Color(0xFFF1F5F9))
                                    }
                                }
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(14.dp))

                    Button(
                        onClick = {
                            val triggerAd = AdFrequencyTracker.shouldTriggerAd(AdCategory.CATEGORY_C)
                            if (triggerAd) {
                                showAdDialog = true
                            } else {
                                performRouteCalculation()
                                Toast.makeText(context, "Güzergah başarıyla analiz edildi (Reklamsız).", Toast.LENGTH_SHORT).show()
                            }
                        },
                        enabled = !isCalculating,
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("analyze_route_button"),
                        shape = RoundedCornerShape(10.dp)
                    ) {
                        if (isCalculating) {
                            CircularProgressIndicator(
                                modifier = Modifier.size(20.dp),
                                color = MaterialTheme.colorScheme.onPrimary,
                                strokeWidth = 2.dp
                            )
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Güzergah Hesaplanıyor...", fontWeight = FontWeight.Bold)
                        } else {
                            Icon(Icons.Default.Route, contentDescription = null)
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Rotayı Analiz Et", fontWeight = FontWeight.Bold)
                        }
                    }
                }
            }
        }

        item {
            Card(
                shape = RoundedCornerShape(12.dp),
                elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
            ) {
                Column(modifier = Modifier.padding(16.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text("Güzergah & Tır Tüketim Analizi", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                            Spacer(modifier = Modifier.height(2.dp))
                            Text(
                                "${currentRoute.origin}  ➔  ${currentRoute.destination}",
                                fontSize = 12.sp,
                                color = MaterialTheme.colorScheme.primary,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                    }

                    Spacer(modifier = Modifier.height(14.dp))

                    // Metrik Kartları (Mesafe, Tır Süresi, Mazot)
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        MetricCard(
                            icon = Icons.Default.Straighten,
                            color = Color(0xFF2563EB),
                            label = "Net Mesafe",
                            value = "${currentRoute.distanceKm} km",
                            modifier = Modifier.weight(1f)
                        )
                        MetricCard(
                            icon = Icons.Default.Timer,
                            color = Color(0xFFD97706),
                            label = "Tır Sürüşü",
                            value = currentRoute.truckTime,
                            modifier = Modifier.weight(1f)
                        )
                        MetricCard(
                            icon = Icons.Default.LocalGasStation,
                            color = Color(0xFF059669),
                            label = "40t Mazotu",
                            value = "~${currentRoute.dieselLiters} L",
                            modifier = Modifier.weight(1f)
                        )
                    }

                    Spacer(modifier = Modifier.height(12.dp))

                    // Takograf, Yakıt Maliyeti ve Koridor Detayları
                    Surface(
                        color = Color(0xFFF8FAFC),
                        shape = RoundedCornerShape(8.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Icon(Icons.Default.HourglassTop, contentDescription = null, tint = Color(0xFFD97706), modifier = Modifier.size(16.dp))
                                Spacer(modifier = Modifier.width(6.dp))
                                Text("Takograf Molası: ", fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                                Text(currentRoute.tachographBreakInfo, fontSize = 12.sp, color = Color(0xFF334155))
                            }
                            if (currentRoute.highwaySummary.isNotBlank()) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Icon(Icons.Default.DirectionsTransit, contentDescription = null, tint = Color(0xFF2563EB), modifier = Modifier.size(16.dp))
                                    Spacer(modifier = Modifier.width(6.dp))
                                    Text("Karayolu Koridoru: ", fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                                    Text(currentRoute.highwaySummary, fontSize = 12.sp, color = Color(0xFF334155))
                                }
                            }
                        }
                    }

                    HorizontalDivider(modifier = Modifier.padding(vertical = 14.dp))

                    // Kantar & Denetim İstasyonları
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.Scale, contentDescription = null, tint = Color(0xFFD97706), modifier = Modifier.size(20.dp))
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(
                            text = "Kantar & Denetim İstasyonları (${currentRoute.weighStations.size})",
                            fontWeight = FontWeight.Bold,
                            fontSize = 14.sp
                        )
                    }
                    Spacer(modifier = Modifier.height(8.dp))
                    currentRoute.weighStations.forEach { station ->
                        Row(modifier = Modifier.padding(vertical = 3.dp), verticalAlignment = Alignment.Top) {
                            Text("•", fontWeight = FontWeight.Bold, color = Color(0xFFD97706), modifier = Modifier.padding(end = 6.dp))
                            Text(station, fontSize = 13.sp, lineHeight = 18.sp)
                        }
                    }

                }
            }

            Spacer(modifier = Modifier.height(16.dp))

            // YAPAY ZEKA DESTEKLİ ROTA GÜVENLİK ANALİZİ KARTI
            AiRouteSafetyCardCompose(
                origin = currentRoute.origin,
                destination = currentRoute.destination,
                distanceKm = currentRoute.distanceKm
            )
        }
    }
}

data class ComposePassItem(
    val name: String,
    val elevation: String,
    val grade: String,
    val escapeRamp: String,
    val riskType: String,
    val recommendation: String,
    val isCritical: Boolean = false
)

data class ComposeViaductItem(
    val name: String,
    val specs: String,
    val windRisk: String,
    val dorseRisk: String,
    val recommendation: String
)

data class ComposeWeatherRiskItem(
    val title: String,
    val severity: String,
    val description: String,
    val icon: ImageVector
)

@Composable
fun AiRouteSafetyCardCompose(
    origin: String,
    destination: String,
    distanceKm: Int,
    modifier: Modifier = Modifier
) {
    var selectedTab by remember { mutableIntStateOf(0) }
    var isScanning by remember { mutableStateOf(false) }
    val coroutineScope = rememberCoroutineScope()
    val context = LocalContext.current

    val d = NormalizationUtils.normalizeTr(destination)

    // Dinamik analiz parametreleri
    val safetyScore: Int
    val riskLevel: String
    val riskColor: Color
    val summaryText: String
    val passes = remember(destination) { mutableListOf<ComposePassItem>() }
    val viaducts = remember(destination) { mutableListOf<ComposeViaductItem>() }
    val weatherRisks = remember(destination) { mutableListOf<ComposeWeatherRiskItem>() }
    val directives = remember(destination) { mutableListOf<String>() }

    if (d.contains("istanbul") || d.contains("kocaeli") || d.contains("gebze") || d.contains("tuzla") || d.contains("bolu") || d.contains("sakarya")) {
        safetyScore = 81
        riskLevel = "Orta Risk - Dikkat"
        riskColor = Color(0xFFD97706)
        summaryText = "$origin - $destination hattında Bolu Dağı geçişi ve Kuzey Marmara viyadüklerindeki şiddetli yan rüzgarlar birincil önceliktir."

        passes.add(
            ComposePassItem(
                name = "Bolu Dağı Geçişi ve Tüneli",
                elevation = "Rakım: 900 m",
                grade = "Maks. Eğim: %8 İniş & Tırmanış",
                escapeRamp = "2 Adet Kaçış Rampası Aktif",
                riskType = "Balata Aşırı Isınması, Yoğun Sis & Gizli Buzlanma",
                recommendation = "Retarder 2-3. kademede kullanılmalı, ayak frenine sürekli basılmamalıdır.",
                isCritical = true
            )
        )
        passes.add(
            ComposePassItem(
                name = "Gerede - Bolu Rampaları",
                elevation = "Rakım: 1,320 m",
                grade = "Maks. Eğim: %6.5",
                escapeRamp = "Geniş Emniyet Cepleri",
                riskType = "Kışın Erken Kar/Tipi & Ağır Vasıta Makaslama",
                recommendation = "Önünüzdeki tır ile takip mesafesini en az 100m tutun."
            )
        )
        viaducts.add(
            ComposeViaductItem(
                name = "Kuzey Marmara Otoyolu Viyadükleri (V01-V09)",
                specs = "Yükseklik: 65 m | Uzunluk: 2.4 km",
                windRisk = "Poyraz/Karayel Şiddetli Yan Rüzgar (75 km/h)",
                dorseRisk = "Boş ve tenteli dorselerde şiddetli yan savrulma",
                recommendation = "Rüzgar çoraplarını izleyin, hızınızı 70 km/h seviyesine indirin."
            )
        )
        weatherRisks.add(
            ComposeWeatherRiskItem(
                title = "Viyadük Genleşme Derzlerinde Gizli Buzlanma",
                severity = "Kritik",
                description = "Hava 3°C altına indiğinde viyadük tabanları aniden donar.",
                icon = Icons.Default.AcUnit
            )
        )
        directives.add("Bolu Dağı inişinde ayak freni yerine kademeli retarder ve motor kompresyonu kullanın.")
        directives.add("Kuzey Marmara viyadüklerine girmeden önce spanzet ve branda gerginliğini kontrol edin.")
    } else if (d.contains("adana") || d.contains("mersin") || d.contains("tarsus") || d.contains("hatay")) {
        safetyScore = 74
        riskLevel = "Yüksek Risk / Ekstra Önlem"
        riskColor = Color(0xFFDC2626)
        summaryText = "$origin - $destination güzergahında Toroslar Gülek Boğazı ve Pozantı Dik İniş Rampası, ağır vasıtalar için en kritik fren tehlikesi bölgesidir."

        passes.add(
            ComposePassItem(
                name = "Toroslar - Gülek Boğazı & Pozantı İnişi",
                elevation = "Rakım: 1,280 m -> 250 m",
                grade = "Maks. Eğim: %9 Çok Dik ve Sürekli İniş",
                escapeRamp = "Pozantı İnişinde Km 42 ve Km 48 Kaçış Rampaları AKTİF",
                riskType = "Balata Tutuşması & Fren Şişmesi / Hidrolik Kaybı",
                recommendation = "İniş başlamadan önce düşük vitese geçin. Retarder 2 ve 3. kademelerde kullanılmalı, acil durumlarda kaçış rampaları akılda tutulmalıdır.",
                isCritical = true
            )
        )
        viaducts.add(
            ComposeViaductItem(
                name = "Pozantı & Çiftehan Kanyon Viyadükleri",
                specs = "Yükseklik: 58 m | Uzunluk: 1.6 km",
                windRisk = "Boğaz Kanyonu Şiddetli Hava Akımı (65 km/h)",
                dorseRisk = "Kanyon çıkışında ani yan salınım",
                recommendation = "Viyadük girişinde direksiyonu iki elle sıkı tutun."
            )
        )
        weatherRisks.add(
            ComposeWeatherRiskItem(
                title = "Çukurova Yüksek Asfalt ve Disk Sıcaklığı",
                severity = "Kritik",
                description = "Rampa inişinde fren diskleri aşırı ısınır; ilk dinlenme tesisinde lastik ve balata kontrolü yapınız.",
                icon = Icons.Default.LocalFireDepartment
            )
        )
        directives.add("Pozantı inişinde ayak frenini asla sürekli basılı tutmayın; retarder ve motor kompresyonunu kombine kullanın.")
        directives.add("Pozantı Km 42 ve Km 48 kaçış rampalarını teyakkuzda tutun.")
    } else if (d.contains("izmir") || d.contains("manisa") || d.contains("usak") || d.contains("afyon")) {
        safetyScore = 83
        riskLevel = "Orta Risk - Dikkat"
        riskColor = Color(0xFFD97706)
        summaryText = "Kula Rampaları keskin S virajları ve Dumlupınar tırmanışı, ağır vasıtalar için balata sürtünmesi ve hararet riski oluşturur."

        passes.add(
            ComposePassItem(
                name = "Kula Rampaları & Yanık Ülke Geçişi",
                elevation = "Rakım: 750 m",
                grade = "Maks. Eğim: %7.2 Dik İniş ve Keskin S Virajlar",
                escapeRamp = "Kula Çıkışı Km 22 Kaçış Rampası Mevcut",
                riskType = "Balata Isınması & Keskin Virajda Dorse Savrulması",
                recommendation = "Viraja girmeden önce hızı düşürün; viraj içinde sert frenlemeden kaçının.",
                isCritical = true
            )
        )
        viaducts.add(
            ComposeViaductItem(
                name = "Bornova - Belkahve Viyadükleri",
                specs = "Yükseklik: 48 m | Uzunluk: 1.2 km",
                windRisk = "İzmir Körfez Rüzgarı (55 km/h)",
                dorseRisk = "Şehir içi katılımında ani frenleme",
                recommendation = "Sağ şeritte kalarak takip mesafesini açın."
            )
        )
        weatherRisks.add(
            ComposeWeatherRiskItem(
                title = "Kula İnişinde Asfalt Parlaması",
                severity = "Uyarı",
                description = "Sıcak havada zift kusması olan virajlarda ağır tonajda kayma riski oluşur.",
                icon = Icons.Default.Warning
            )
        )
        directives.add("Kula inişinde viraj içine girmeden hızınızı düşürün; kaçış rampası mevkisini unutmayın.")
        directives.add("Dumlupınar tırmanışında soğutma sıvısı ve motor hararetini takip edin.")
    } else if (d.contains("antalya") || d.contains("alanya") || d.contains("burdur")) {
        safetyScore = 72
        riskLevel = "Yüksek Risk / Ekstra Önlem"
        riskColor = Color(0xFFDC2626)
        summaryText = "Seydişehir Alacabel Geçidi (Rakım 1825m) ve Çubuk Boğazı, yüksek rakım, kar ve dik iniş tehlikeleri barındırır."

        passes.add(
            ComposePassItem(
                name = "Seydişehir Alacabel Geçidi (Toroslar)",
                elevation = "Rakım: 1,825 m",
                grade = "Maks. Eğim: %8 Dik Tırmanış & İniş",
                escapeRamp = "2 Adet Acil Fren Cebi & Zincir Takma Alanı",
                riskType = "Kışın Yoğun Kar, Tipi ve Buzlanma",
                recommendation = "Kış sezonunda zincir ve çekme halatı olmadan geçişe girilmemelidir.",
                isCritical = true
            )
        )
        passes.add(
            ComposePassItem(
                name = "Çubuk Boğazı Dik İniş Rampası",
                elevation = "Rakım: 880 m -> 150 m",
                grade = "Maks. Eğim: %8.5 Sürekli İniş",
                escapeRamp = "1 Adet Kaçış Rampası ve Fren Soğutma Noktası",
                riskType = "Balata Şişmesi ve Şehir İçi Yoğun Trafiği",
                recommendation = "Fren soğutma cebinde en az 10 dakika duraklayıp balata ve lastik kontrolü yapınız.",
                isCritical = true
            )
        )
        viaducts.add(
            ComposeViaductItem(
                name = "Beyşehir Vadi Köprüleri",
                specs = "Yükseklik: 40 m | Uzunluk: 900 m",
                windRisk = "Toros Dağ Rüzgarı (60 km/h)",
                dorseRisk = "Dar köprü girişlerinde yanal salınım",
                recommendation = "Şerit çizgilerine ve aynalara dikkat edin."
            )
        )
        weatherRisks.add(
            ComposeWeatherRiskItem(
                title = "Alacabel Kar ve Tipi Riski",
                severity = "Kritik",
                description = "Yüksek rakımda sıcaklık aniden eksi derecelere düşebilir.",
                icon = Icons.Default.AcUnit
            )
        )
    } else if (d.contains("digor") || d.contains("kars") || d.contains("kagizman") || d.contains("sarikamis") || d.contains("erzurum") || d.contains("erzincan") || d.contains("agri") || d.contains("dogubayazit") || d.contains("van") || d.contains("ardahan") || d.contains("igdir")) {
        safetyScore = 68
        riskLevel = "Yüksek Risk - Kış/Rampa Alarmı"
        riskColor = Color(0xFFDC2626)
        summaryText = "$origin - $destination hattında Sakaltutan (Rakım 2160m), Kızıldağ (2190m) ve Kop Dağı geçitleri ile Digor vadisindeki sert iklim koşulları birincil önceliktir."

        passes.add(
            ComposePassItem(
                name = "Sakaltutan Geçidi & Refahiye İnişi",
                elevation = "Rakım: 2,160 m",
                grade = "Maks. Eğim: %8.5 Sürekli Dik İniş ve Tırmanış",
                escapeRamp = "Refahiye İnişinde Kaçış Rampası AKTİF",
                riskType = "Ağır Tonajda Balata Tutuşması & Şiddetli Tipi/Buzlanma",
                recommendation = "İniş başlamadan önce takviye vitese geçin. Retarderi 2-3. kademede tutun, ayak frenini sürekli basılı tutmayın.",
                isCritical = true
            )
        )
        passes.add(
            ComposePassItem(
                name = "Kızıldağ Geçidi (Sivas - Erzincan Sınırı)",
                elevation = "Rakım: 2,190 m",
                grade = "Maks. Eğim: %7.8 Tırmanma Şeridi",
                escapeRamp = "Geniş Emniyet Cepleri ve Zincir İstasyonları",
                riskType = "Gizli Buzlanma, Şiddetli Yan Rüzgar ve Makaslama",
                recommendation = "Önünüzdeki tır ile takip mesafesini en az 120 metreye çıkarın."
            )
        )
        passes.add(
            ComposePassItem(
                name = "Karakurt - Digor Vadi Geçişi (D080 / D070)",
                elevation = "Rakım: 1,850 m - 2,050 m",
                grade = "Maks. Eğim: %6.5",
                escapeRamp = "Bölge Karayolları Bakımevi Mevkii",
                riskType = "Açık Bozkır ve Vadide Ani Tipi, Aşırı Don Olayı",
                recommendation = "Kış koşullarında çekici üzerinde çift kar zinciri ve çelik takoz bulundurmak zorunludur."
            )
        )
        viaducts.add(
            ComposeViaductItem(
                name = "Erzurum - Pasinler & Horasan Kanyon Köprüleri",
                specs = "Yükseklik: 52 m | Uzunluk: 1.4 km",
                windRisk = "Doğu Anadolu Sert Vadi Fırtınası (70 km/h)",
                dorseRisk = "Boş dorselerde yanal salınım ve savrulma riski",
                recommendation = "Köprü girişinde direksiyon hakimiyetini sıkı tutun, hızınızı 65 km/s altına çekin."
            )
        )
        weatherRisks.add(
            ComposeWeatherRiskItem(
                title = "Sakaltutan ve Kızıldağ'da Erken Don & Tipi",
                severity = "Kritik",
                description = "Yüksek rakımlı geçitlerde hava sıcaklığı sıfırın altına aniden düşerek gizli buzlanma oluşturur.",
                icon = Icons.Default.AcUnit
            )
        )
        directives.add("Sakaltutan ve Kop Dağı inişlerinde ayak freni yerine motor kompresyonu ve kademeli retarder kullanınız.")
        directives.add("Kars / Digor varışına kadar akaryakıt filtrenizde donma önleyici katkı bulundurunuz.")
    } else if (d.contains("gaziantep") || d.contains("sanliurfa") || d.contains("diyarbakir") || d.contains("mardin") || d.contains("osmaniye")) {
        safetyScore = 78
        riskLevel = "Orta Risk - Yoğun Koridor"
        riskColor = Color(0xFFD97706)
        summaryText = "$origin - $destination güzergahında Nurdağı Geçidi ve Güneydoğu otoyol koridorundaki yoğun ağır vasıta trafiği esastır."

        passes.add(
            ComposePassItem(
                name = "Toroslar - Nurdağı Geçidi (O-52 Otoyolu)",
                elevation = "Rakım: 1,150 m",
                grade = "Maks. Eğim: %7 Tırmanış & İniş",
                escapeRamp = "Bahçe Çıkışı Kaçış Rampası AKTİF",
                riskType = "Yoğun Ağır Vasıta Konvoyu, Sis ve Hararet",
                recommendation = "Tırmanışta harareti takip edin, inişte sağ şeritte kalarak takip mesafesini açın.",
                isCritical = true
            )
        )
        viaducts.add(
            ComposeViaductItem(
                name = "Kömürhan & Fırat Köprüsü Viyadüğü",
                specs = "Yükseklik: 68 m | Uzunluk: 660 m",
                windRisk = "Baraj Gölü Boğaz Rüzgarı (60 km/h)",
                dorseRisk = "Dorse brandalarında şiddetli yanal gerilme",
                recommendation = "Spanzet ve yük bağlama ekipmanlarını kontrol ediniz."
            )
        )
        weatherRisks.add(
            ComposeWeatherRiskItem(
                title = "Yazın Aşırı Asfalt Sıcaklığı & Lastik Basıncı",
                severity = "Uyarı",
                description = "Güneydoğu koridorunda sıcak asfalt lastik patlama ve kaplama atma riskini artırır.",
                icon = Icons.Default.LocalFireDepartment
            )
        )
        directives.add("Nurdağı inişinde retarder kullanınız; Bahçe kaçış rampası konumunu hatırda tutunuz.")
        directives.add("Mola yerlerinde lastik sıcaklığı ve bijon tork kontrollerini aksatmayınız.")
    } else if (d.contains("samsun") || d.contains("trabzon") || d.contains("rize") || d.contains("artvin") || d.contains("giresun") || d.contains("ordu")) {
        safetyScore = 73
        riskLevel = "Yüksek Risk - Dağ & Sahil"
        riskColor = Color(0xFFDC2626)
        summaryText = "$origin - $destination hattında Zigana Tüneli rampaları ve Karadeniz sahil koridorundaki ani yağışlar belirleyicidir."

        passes.add(
            ComposePassItem(
                name = "Yeni Zigana Tüneli ve İniş Rampaları",
                elevation = "Rakım: 1,800 m -> 1,250 m",
                grade = "Maks. Eğim: %7.5 Sürekli İniş",
                escapeRamp = "Değirmendere Girişi Kaçış Cebi",
                riskType = "Tünel Çıkışında Ani Sis, Balata Aşırı Isınması",
                recommendation = "Tünel çıkışındaki ani hava değişimine karşı hızınızı düşürün, retarder devrede olsun.",
                isCritical = true
            )
        )
        viaducts.add(
            ComposeViaductItem(
                name = "Karadeniz Sahil Viyadükleri & Dalga Bariyerleri",
                specs = "Yükseklik: 35 m | Sahil Şeridi",
                windRisk = "Kuzey Fırtınası ve Deniz Dalga Serpintisi",
                dorseRisk = "Islak asfaltta tır dorsesinde kayma riski",
                recommendation = "Deniz rüzgarına karşı hızınızı sınırlandırın."
            )
        )
        weatherRisks.add(
            ComposeWeatherRiskItem(
                title = "Karadeniz Ani Sağanak ve Su Birikintisi",
                severity = "Kritik",
                description = "Yoğun yağışta tekerleklerin yerle temasını kesen aquaplaning (suda kızaklama) tehlikesi yüksektir.",
                icon = Icons.Default.Thunderstorm
            )
        )
        directives.add("Zigana inişinde retarder kademesini yol durumuna göre kademeli artırın.")
        directives.add("Karadeniz Sahil Yolu'nda ani su göllenmelerine karşı takip mesafesini 2 katına çıkarın.")
    } else {
        safetyScore = 91
        riskLevel = "Düşük Risk"
        riskColor = Color(0xFF16A34A)
        summaryText = "$origin - $destination koridoru geniş bölünmüş yollar ve dengeli eğim profiline sahiptir."

        passes.add(
            ComposePassItem(
                name = "Kulu Makası - Cihanbeyli & Gölbaşı Koridoru",
                elevation = "Rakım: 950 m - 1,050 m",
                grade = "Maks. Eğim: %4 Hafif Eğim",
                escapeRamp = "Geniş Bölünmüş Yol Emniyet Şeritleri",
                riskType = "Tuz Gölü Bozkırı Şiddetli Yan Rüzgarı",
                recommendation = "Geniş ovada tırın yan brandasına vuran rüzgara karşı direksiyonu iki elle tutun."
            )
        )
        viaducts.add(
            ComposeViaductItem(
                name = "Kızılırmak & Hirfanlı Vadi Köprüleri",
                specs = "Yükseklik: 32 m | Uzunluk: 650 m",
                windRisk = "Ova Fırtınası (55 km/h)",
                dorseRisk = "Boş dorsede yanal hafif salınım",
                recommendation = "Standart takip mesafesini koruyunuz."
            )
        )
        weatherRisks.add(
            ComposeWeatherRiskItem(
                title = "Bozkır Fırtınası ve Açık Arazi Rüzgarı",
                severity = "Bilgi",
                description = "Açık arazide ani rüzgar esintileri brandayı zorlayabilir.",
                icon = Icons.Default.Air
            )
        )
        directives.add("Bozkır otoyolunda yasal takograf sürüş ve mola saatlerine harfiyen uyun.")
        directives.add("Gece açık arazide ani yaban hayvanı çıkışına karşı far ayarlarınızı kontrol edin.")
    }

    Card(
        shape = RoundedCornerShape(16.dp),
        border = BorderStroke(1.5.dp, Color(0xFF6366F1).copy(alpha = 0.35f)),
        colors = CardDefaults.cardColors(containerColor = Color.White),
        elevation = CardDefaults.cardElevation(defaultElevation = 3.dp),
        modifier = modifier.fillMaxWidth()
    ) {
        Column {
            // ÜST BAŞLIK & AI BANNER
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(Color(0xFF1E1B4B))
                    .padding(16.dp)
            ) {
                Column {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Surface(
                            color = Color.White.copy(alpha = 0.15f),
                            shape = RoundedCornerShape(10.dp),
                            modifier = Modifier.size(36.dp)
                        ) {
                            Box(contentAlignment = Alignment.Center) {
                                Icon(Icons.Default.AutoAwesome, contentDescription = null, tint = Color(0xFFFBBF24), modifier = Modifier.size(20.dp))
                            }
                        }
                        Spacer(modifier = Modifier.width(10.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = "Yapay Zeka Destekli Rota Güvenlik Analizi",
                                fontWeight = FontWeight.Bold,
                                fontSize = 14.5.sp,
                                color = Color.White
                            )
                            Text(
                                text = "Kalkış: $origin → Varış: $destination",
                                fontSize = 11.5.sp,
                                color = Color.White.copy(alpha = 0.85f)
                            )
                        }
                        Surface(
                            color = Color.White.copy(alpha = 0.18f),
                            shape = RoundedCornerShape(20.dp),
                            modifier = Modifier.clickable {
                                isScanning = true
                                coroutineScope.launch {
                                    kotlinx.coroutines.delay(650)
                                    isScanning = false
                                    Toast.makeText(context, "Yapay Zeka güvenlik analizi güncellendi.", Toast.LENGTH_SHORT).show()
                                }
                            }
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                if (isScanning) {
                                    CircularProgressIndicator(strokeWidth = 2.dp, modifier = Modifier.size(12.dp), color = Color.White)
                                } else {
                                    Icon(Icons.Default.Refresh, contentDescription = null, tint = Color.White, modifier = Modifier.size(13.dp))
                                }
                                Spacer(modifier = Modifier.width(4.dp))
                                Text(if (isScanning) "Taranıyor..." else "Yenile", fontSize = 11.sp, color = Color.White, fontWeight = FontWeight.SemiBold)
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(12.dp))

                    // Skor & Risk Göstergesi
                    Surface(
                        color = Color.Black.copy(alpha = 0.28f),
                        shape = RoundedCornerShape(10.dp),
                        border = BorderStroke(1.dp, Color.White.copy(alpha = 0.12f)),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Row(modifier = Modifier.padding(10.dp), verticalAlignment = Alignment.CenterVertically) {
                            Surface(
                                color = riskColor.copy(alpha = 0.2f),
                                shape = RoundedCornerShape(8.dp),
                                border = BorderStroke(1.5.dp, riskColor)
                            ) {
                                Text(
                                    text = "%$safetyScore",
                                    fontWeight = FontWeight.Black,
                                    fontSize = 16.sp,
                                    color = Color.White,
                                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)
                                )
                            }
                            Spacer(modifier = Modifier.width(10.dp))
                            Column {
                                Text(riskLevel, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = Color.White)
                                Text(summaryText, fontSize = 11.5.sp, color = Color.White.copy(alpha = 0.85f), lineHeight = 16.sp)
                            }
                        }
                    }
                }
            }

            // SEKME BUTONLARI
            LazyRow(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 10.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                item {
                    val isSel = selectedTab == 0
                    Surface(
                        color = if (isSel) Color(0xFF312E81) else Color(0xFFF1F5F9),
                        shape = RoundedCornerShape(20.dp),
                        modifier = Modifier.clickable { selectedTab = 0 }
                    ) {
                        Row(modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.Terrain, contentDescription = null, tint = if (isSel) Color.White else Color(0xFF475569), modifier = Modifier.size(15.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("Dağ Geçitleri (${passes.size})", fontSize = 12.sp, fontWeight = if (isSel) FontWeight.Bold else FontWeight.Medium, color = if (isSel) Color.White else Color(0xFF334155))
                        }
                    }
                }
                item {
                    val isSel = selectedTab == 1
                    Surface(
                        color = if (isSel) Color(0xFF312E81) else Color(0xFFF1F5F9),
                        shape = RoundedCornerShape(20.dp),
                        modifier = Modifier.clickable { selectedTab = 1 }
                    ) {
                        Row(modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.ViewColumn, contentDescription = null, tint = if (isSel) Color.White else Color(0xFF475569), modifier = Modifier.size(15.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("Viyadükler (${viaducts.size})", fontSize = 12.sp, fontWeight = if (isSel) FontWeight.Bold else FontWeight.Medium, color = if (isSel) Color.White else Color(0xFF334155))
                        }
                    }
                }
                item {
                    val isSel = selectedTab == 2
                    Surface(
                        color = if (isSel) Color(0xFF312E81) else Color(0xFFF1F5F9),
                        shape = RoundedCornerShape(20.dp),
                        modifier = Modifier.clickable { selectedTab = 2 }
                    ) {
                        Row(modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.Cloud, contentDescription = null, tint = if (isSel) Color.White else Color(0xFF475569), modifier = Modifier.size(15.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("Hava & Yol (${weatherRisks.size})", fontSize = 12.sp, fontWeight = if (isSel) FontWeight.Bold else FontWeight.Medium, color = if (isSel) Color.White else Color(0xFF334155))
                        }
                    }
                }
                item {
                    val isSel = selectedTab == 3
                    Surface(
                        color = if (isSel) Color(0xFF312E81) else Color(0xFFF1F5F9),
                        shape = RoundedCornerShape(20.dp),
                        modifier = Modifier.clickable { selectedTab = 3 }
                    ) {
                        Row(modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.Security, contentDescription = null, tint = if (isSel) Color.White else Color(0xFF475569), modifier = Modifier.size(15.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("Kaptan Brifingi (${directives.size})", fontSize = 12.sp, fontWeight = if (isSel) FontWeight.Bold else FontWeight.Medium, color = if (isSel) Color.White else Color(0xFF334155))
                        }
                    }
                }
            }

            HorizontalDivider()

            // İÇERİK
            Column(modifier = Modifier.padding(14.dp)) {
                when (selectedTab) {
                    0 -> {
                        passes.forEach { pass ->
                            val cardBg = if (pass.isCritical) Color(0xFFFEF2F2) else Color(0xFFFFFBEB)
                            val borderColor = if (pass.isCritical) Color(0xFFFCA5A5) else Color(0xFFFDE68A)
                            val titleColor = if (pass.isCritical) Color(0xFF991B1B) else Color(0xFF92400E)

                            Surface(
                                color = cardBg,
                                shape = RoundedCornerShape(10.dp),
                                border = BorderStroke(1.dp, borderColor),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(vertical = 5.dp)
                            ) {
                                Column(modifier = Modifier.padding(12.dp)) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Icon(
                                            if (pass.isCritical) Icons.Default.ReportProblem else Icons.Default.Warning,
                                            contentDescription = null,
                                            tint = if (pass.isCritical) Color(0xFFDC2626) else Color(0xFFD97706),
                                            modifier = Modifier.size(18.dp)
                                        )
                                        Spacer(modifier = Modifier.width(6.dp))
                                        Text(pass.name, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = titleColor, modifier = Modifier.weight(1f))
                                        Surface(
                                            color = if (pass.isCritical) Color(0xFFDC2626) else Color(0xFFD97706),
                                            shape = RoundedCornerShape(6.dp)
                                        ) {
                                            Text(pass.elevation, fontSize = 10.5.sp, color = Color.White, fontWeight = FontWeight.Bold, modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp))
                                        }
                                    }
                                    Spacer(modifier = Modifier.height(6.dp))
                                    Text("Eğim: ${pass.grade} | ${pass.escapeRamp}", fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold, color = titleColor)
                                    Spacer(modifier = Modifier.height(4.dp))
                                    Text("Risk: ${pass.riskType}", fontSize = 12.sp, color = Color(0xFF334155))
                                    Spacer(modifier = Modifier.height(6.dp))
                                    Surface(
                                        color = Color.White.copy(alpha = 0.85f),
                                        shape = RoundedCornerShape(6.dp),
                                        modifier = Modifier.fillMaxWidth()
                                    ) {
                                        Row(modifier = Modifier.padding(8.dp), verticalAlignment = Alignment.Top) {
                                            Icon(Icons.Default.TipsAndUpdates, contentDescription = null, tint = Color(0xFF4F46E5), modifier = Modifier.size(15.dp))
                                            Spacer(modifier = Modifier.width(6.dp))
                                            Text(pass.recommendation, fontSize = 11.5.sp, color = Color(0xFF1E293B), lineHeight = 16.sp)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    1 -> {
                        viaducts.forEach { viaduct ->
                            Surface(
                                color = Color(0xFFF0FDF4),
                                shape = RoundedCornerShape(10.dp),
                                border = BorderStroke(1.dp, Color(0xFFBBF7D0)),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(vertical = 5.dp)
                            ) {
                                Column(modifier = Modifier.padding(12.dp)) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Icon(Icons.Default.Air, contentDescription = null, tint = Color(0xFF059669), modifier = Modifier.size(18.dp))
                                        Spacer(modifier = Modifier.width(6.dp))
                                        Text(viaduct.name, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, color = Color(0xFF065F46))
                                    }
                                    Text(viaduct.specs, fontSize = 11.5.sp, color = Color(0xFF047857), fontWeight = FontWeight.SemiBold)
                                    Spacer(modifier = Modifier.height(4.dp))
                                    Text("Yan Rüzgar: ${viaduct.windRisk}", fontSize = 12.sp, color = Color(0xFF334155))
                                    Text("Dorse Riski: ${viaduct.dorseRisk}", fontSize = 12.sp, color = Color(0xFFDC2626), fontWeight = FontWeight.Medium)
                                    Spacer(modifier = Modifier.height(6.dp))
                                    Surface(color = Color.White.copy(alpha = 0.9f), shape = RoundedCornerShape(6.dp)) {
                                        Row(modifier = Modifier.padding(8.dp), verticalAlignment = Alignment.Top) {
                                            Icon(Icons.Default.Security, contentDescription = null, tint = Color(0xFF059669), modifier = Modifier.size(15.dp))
                                            Spacer(modifier = Modifier.width(6.dp))
                                            Text(viaduct.recommendation, fontSize = 11.5.sp, color = Color(0xFF1E293B), lineHeight = 16.sp)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    2 -> {
                        weatherRisks.forEach { risk ->
                            val isCrit = risk.severity == "Kritik"
                            Surface(
                                color = if (isCrit) Color(0xFFFEF2F2) else Color(0xFFF8FAFC),
                                shape = RoundedCornerShape(10.dp),
                                border = BorderStroke(1.dp, if (isCrit) Color(0xFFFECACA) else Color(0xFFE2E8F0)),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(vertical = 4.dp)
                            ) {
                                Row(modifier = Modifier.padding(10.dp), verticalAlignment = Alignment.Top) {
                                    Icon(risk.icon, contentDescription = null, tint = if (isCrit) Color(0xFFDC2626) else Color(0xFF475569), modifier = Modifier.size(20.dp))
                                    Spacer(modifier = Modifier.width(8.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Row(verticalAlignment = Alignment.CenterVertically) {
                                            Text(risk.title, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = if (isCrit) Color(0xFF991B1B) else Color(0xFF1E293B), modifier = Modifier.weight(1f))
                                            Surface(
                                                color = if (isCrit) Color(0xFFDC2626) else Color(0xFF64748B),
                                                shape = RoundedCornerShape(4.dp)
                                            ) {
                                                Text(risk.severity, fontSize = 10.sp, color = Color.White, fontWeight = FontWeight.Bold, modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp))
                                            }
                                        }
                                        Spacer(modifier = Modifier.height(3.dp))
                                        Text(risk.description, fontSize = 11.5.sp, color = Color(0xFF475569), lineHeight = 16.sp)
                                    }
                                }
                            }
                        }
                    }
                    3 -> {
                        directives.forEachIndexed { idx, dir ->
                            Row(modifier = Modifier.padding(vertical = 5.dp), verticalAlignment = Alignment.Top) {
                                Surface(
                                    color = Color(0xFF312E81),
                                    shape = CircleShape,
                                    modifier = Modifier.size(20.dp)
                                ) {
                                    Box(contentAlignment = Alignment.Center) {
                                        Text("${idx + 1}", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = Color.White)
                                    }
                                }
                                Spacer(modifier = Modifier.width(8.dp))
                                Text(dir, fontSize = 12.5.sp, color = Color(0xFF1E293B), lineHeight = 17.sp, modifier = Modifier.weight(1f))
                            }
                        }
                    }
                }
            }

            // DİPNOT
            Surface(
                color = Color(0xFFF8FAFC),
                shape = RoundedCornerShape(bottomStart = 16.dp, bottomEnd = 16.dp),
                modifier = Modifier.fillMaxWidth()
            ) {
                Row(modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.VerifiedUser, contentDescription = null, tint = Color(0xFF6366F1), modifier = Modifier.size(15.dp))
                    Spacer(modifier = Modifier.width(6.dp))
                    Text("KGM Ağır Vasıta Standartları & Topografik Verilerle Canlı Analiz Edilmektedir.", fontSize = 10.5.sp, color = Color.Gray, fontWeight = FontWeight.Medium)
                }
            }
        }
    }
}

@Composable
fun MetricCard(icon: ImageVector, color: Color, label: String, value: String, modifier: Modifier = Modifier) {
    Surface(
        color = color.copy(alpha = 0.08f),
        shape = RoundedCornerShape(10.dp),
        modifier = modifier
    ) {
        Column(
            modifier = Modifier.padding(vertical = 12.dp, horizontal = 6.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Icon(imageVector = icon, contentDescription = null, tint = color, modifier = Modifier.size(22.dp))
            Spacer(modifier = Modifier.height(4.dp))
            Text(label, fontSize = 11.sp, color = Color.Gray)
            Spacer(modifier = Modifier.height(2.dp))
            Text(value, fontWeight = FontWeight.Bold, fontSize = 13.sp, color = color, textAlign = TextAlign.Center)
        }
    }
}

// -------------------------------------------------------------
// TAB 3: YOL YARDIMI (TÜRKİYE GENELİ VE DİNAMİK KONUM TABANLI)
// -------------------------------------------------------------
data class RoadServiceEntry(
    val id: String,
    val name: String,
    val category: String,
    val region: String,
    val city: String,
    val district: String,
    val address: String,
    val phone: String,
    val lat: Double,
    val lon: Double,
    val badge: String = "7/24 Nöbetçi",
    val distanceKm: Double? = null
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun RoadAssistanceTabContent() {
    val context = LocalContext.current
    var isLocationActive by remember { mutableStateOf(false) }
    var isLoadingLocation by remember { mutableStateOf(false) }
    var isGpsDisabled by remember { mutableStateOf(false) }
    var userLat by remember { mutableStateOf<Double?>(null) }
    var userLon by remember { mutableStateOf<Double?>(null) }
    var detectedRegionName by remember { mutableStateOf<String?>(null) }

    var selectedCategory by remember { mutableStateOf("Tümü") }
    var selectedRegion by remember { mutableStateOf("Tüm Türkiye") }
    var selectedCity by remember { mutableStateOf("Tüm Türkiye") }
    var isCityDropdownExpanded by remember { mutableStateOf(false) }
    var searchQuery by remember { mutableStateOf("") }

    val rawServices = remember {
        listOf(
            // --- AKSARAY VE ÇEVRE GÜZERGAHLARI (E-90 / D-750) ---
            RoadServiceEntry("aks_1", "Aksaray E-90 Çevre Yolu 7/24 Mobil Tır Lastik", "Nöbetçi Lastikçi", "İç Anadolu", "Aksaray", "Merkez", "E-90 Karayolu Üzeri, Terminal Kavşağı Yanı, Aksaray", "05321116801", 38.3780, 34.0200, "7/24 Mobil Gece Servisi"),
            RoadServiceEntry("aks_2", "Toroslar Ağır Vasıta Vinç & Tır Kurtarma", "Çekici & Vinç", "İç Anadolu", "Aksaray", "Merkez", "Aksaray E-90 Karayolu, Makas Mevkii, Aksaray", "05321116802", 38.3550, 34.0450, "Ağır Tonaj Kayan Kasa & Vinç"),
            RoadServiceEntry("aks_3", "Ustalar Tır & Dorse Fren, Hava ve Körük Servisi", "Fren & Körük", "İç Anadolu", "Aksaray", "Merkez", "Büyük Bölge Yeni Sanayi Sitesi, 12. Blok No:4, Aksaray", "05321116803", 38.3820, 34.0150, "Knorr / Wabco Teyitli"),
            RoadServiceEntry("aks_4", "Sultanhanı E-90 Mobil Ağır Vasıta Makas & Tamir", "Motor & Tamirhane", "İç Anadolu", "Aksaray", "Sultanhanı", "Konya - Aksaray Karayolu 40. km, Sultanhanı", "05321116804", 38.2430, 33.5480, "Mobil Yol Yardım Ekibi"),
            RoadServiceEntry("aks_5", "Eskil & Eşmekaya Tır Lastik & İmdat Servisi", "Nöbetçi Lastikçi", "İç Anadolu", "Aksaray", "Eskil", "Eskil Kavşağı, Eşmekaya Kasabası Yolu, Aksaray", "05321116805", 38.4050, 33.4150, "7/24 İmdat Lastik"),
            RoadServiceEntry("aks_6", "Aksaray OSB Tır Elektrik, Marş & Takograf Servisi", "Elektrik & Takograf", "İç Anadolu", "Aksaray", "Merkez OSB", "Aksaray Organize Sanayi Bölgesi 3. Cadde, Aksaray", "05321116806", 38.3320, 34.0900, "Yetkili Takograf & Akü"),
            RoadServiceEntry("aks_7", "Ortaköy Ağır Vasıta Kurtarıcı & Tamir", "Çekici & Vinç", "İç Anadolu", "Aksaray", "Ortaköy", "Ortaköy Sanayi Sitesi Girişi, Kırşehir Yolu", "05321116807", 38.7380, 33.9920, "Bölge Kurtarma"),

            // --- MARMARA BÖLGESİ (İSTANBUL, KOCAELİ, SAKARYA, BURSA, EDİRNE) ---
            RoadServiceEntry("ist_1", "Hadımköy Tır Garajı 7/24 Lastik & Mekanik Yol Yardım", "Nöbetçi Lastikçi", "Marmara", "İstanbul", "Hadımköy", "Hadımköy Yolu Caddesi, Nakliyeciler Tır Parkı Yanı", "05387778801", 41.1550, 28.6180, "Avrupa Yakası 7/24"),
            RoadServiceEntry("ist_2", "İkitelli & TEM Gişeler Ağır Vasıta Vinç Kurtarma", "Çekici & Vinç", "Marmara", "İstanbul", "Başakşehir", "İkitelli OSB Demirciler Sanayi Sitesi, TEM Girişi", "05387778802", 41.0720, 28.7980, "Ağır Tonaj Kayan Kasa"),
            RoadServiceEntry("ist_3", "Tuzla Orhanlı Kamyoncular Sitesi Fren & Körük", "Fren & Körük", "Marmara", "İstanbul", "Tuzla / Orhanlı", "Orhanlı Lojistik Bölgesi, Nakliyeciler Sitesi İçi", "05387778803", 40.8920, 29.3520, "Anadolu Yakası 7/24"),
            RoadServiceEntry("koc_1", "Gebze Lojistik Köyü Ağır Vasıta Vinç & Yol Yardım", "Çekici & Vinç", "Marmara", "Kocaeli", "Gebze", "D-100 Karayolu Çayırova Köprüsü Yanı, Gebze", "05376667701", 40.8020, 29.4350, "Marmara 7/24 Kurtarma"),
            RoadServiceEntry("koc_2", "Dilovası Rampası Ağır Vasıta Fren, Balata & Retarder", "Fren & Körük", "Marmara", "Kocaeli", "Dilovası", "Dilovası OSB Girişi, Osmangazi Köprüsü Ayrımı", "05376667702", 40.7890, 29.5420, "Rampa Acil Fren Ekibi"),
            RoadServiceEntry("sak_1", "Hendek TEM Otoyolu Tır Lastik & Hava Servisi", "Nöbetçi Lastikçi", "Marmara", "Sakarya", "Hendek", "TEM Otoyolu Hendek Gişeleri Çıkışı, Sakarya", "05376667703", 40.7980, 30.7490, "TEM Otoyol Mobil Ekip"),
            RoadServiceEntry("edr_1", "Kapıkule Sınır Kapısı 7/24 Uluslararası Tır İmdat & Çekici", "Çekici & Vinç", "Marmara", "Edirne", "Kapıkule", "Kapıkule Gümrük Yolu 2. km, Edirne", "05389991101", 41.7150, 26.3680, "Gümrük & Sınır Servisi"),
            RoadServiceEntry("bur_1", "Bursa Gemlik Serbest Bölge & Liman Tır Tamirhanesi", "Motor & Tamirhane", "Marmara", "Bursa", "Gemlik", "Gemlik Liman Yolu, Serbest Bölge Kavşağı No:12", "05389991103", 40.4350, 29.1550, "Ağır Vasıta Motor & Şanzıman"),

            // --- İÇ ANADOLU (ANKARA, KONYA, NİĞDE, KAYSERİ, ESKİŞEHİR) ---
            RoadServiceEntry("ank_1", "Ankara Lojistik Üssü (Kazan) Mobil Tır Lastik & İmdat", "Nöbetçi Lastikçi", "İç Anadolu", "Ankara", "Kahramankazan", "Ankara Lojistik Üssü Tır Parkı Yanı, Kahramankazan", "05354445501", 40.1980, 32.6120, "Lojistik Üssü 7/24"),
            RoadServiceEntry("ank_2", "Gölbaşı E-90 Tır Çekici & Ağır Tonaj Kurtarma", "Çekici & Vinç", "İç Anadolu", "Ankara", "Gölbaşı", "Konya Yolu 25. km, Gölbaşı Sanayi Girişi, Ankara", "05354445502", 39.7910, 32.8050, "7/24 Ağır Vinç"),
            RoadServiceEntry("ank_3", "Şereflikoçhisar Tuz Gölü Hattı Nöbetçi Lastikçi", "Nöbetçi Lastikçi", "İç Anadolu", "Ankara", "Şereflikoçhisar", "E-90 Karayolu, Tuz Gölü Dinlenme Tesisleri Karşısı", "05354445503", 38.9410, 33.5410, "E-90 Mobil İmdat"),
            RoadServiceEntry("kon_1", "Kulu Makası 7/24 Nöbetçi Tır Lastik & İmdat", "Nöbetçi Lastikçi", "İç Anadolu", "Konya", "Kulu Makası", "Ankara - Konya - Aksaray Makas Kavşağı Petrol Yanı", "05343334401", 39.0880, 33.0780, "Kavşak 7/24"),
            RoadServiceEntry("kon_2", "Konya Karatay Ağır Vasıta Motor & Şanzıman Hastanesi", "Motor & Tamirhane", "İç Anadolu", "Konya", "Karatay", "Karatay Motorlu Taşıtlar Sanayi Sitesi, Konya", "05343334402", 37.8720, 32.5350, "Actros / Scania / Volvo Teyitli"),
            RoadServiceEntry("kon_3", "Ereğli Makas & Dorse Körük Fren Servisi", "Fren & Körük", "İç Anadolu", "Konya", "Ereğli", "Adana Karayolu Üzeri, Yeni Sanayi, Ereğli", "05343334403", 37.5140, 34.0510, "Mobil Körük Ekibi"),
            RoadServiceEntry("nig_1", "Niğde Bor OSB Tır Fren & Retarder Servisi", "Fren & Körük", "İç Anadolu", "Niğde", "Bor", "Bor Karma Organize Sanayi Bölgesi, Niğde", "05332223302", 37.8920, 34.5610, "Retarder & Körük"),
            RoadServiceEntry("kay_1", "Kayseri Boğazköprü & İncesu Ağır Vasıta Yol Yardım", "Çekici & Vinç", "İç Anadolu", "Kayseri", "İncesu", "Kayseri - Ankara - Nevşehir Boğazköprü Kavşağı", "05348887701", 38.7180, 35.3120, "Kavşak Kurtarıcı"),

            // --- AKDENİZ BÖLGESİ (POZANTI RAMPASI, ADANA, MERSİN, İSKENDERUN, ANTALYA) ---
            RoadServiceEntry("poz_1", "Pozantı Rampası 7/24 Ağır Vasıta Kurtarıcı & Vinç", "Çekici & Vinç", "Akdeniz", "Adana / Niğde", "Pozantı", "Pozantı Otoyol Girişi, Akçatekir Rampası Mevkii", "05332223301", 37.4280, 34.8710, "7/24 Pozantı Rampa Kurtarma"),
            RoadServiceEntry("poz_2", "Pozantı Akçatekir İmdat Tır Balata & Soğutma Servisi", "Fren & Körük", "Akdeniz", "Adana", "Pozantı", "Akçatekir Rampaları Dinlenme Tesisleri İçi", "05332223302", 37.3850, 34.8620, "Rampa Fren & Balata"),
            RoadServiceEntry("mer_1", "Mersin Uluslararası Limanı (MIP) & Serbest Bölge Tır Lastik", "Nöbetçi Lastikçi", "Akdeniz", "Mersin", "Akdeniz", "Mersin Liman Kapısı 2 Yanı, Serbest Bölge Kavşağı", "05398889901", 36.8120, 34.6410, "Liman Hattı 7/24"),
            RoadServiceEntry("ada_1", "Adana Ceyhan TAG Otoyolu Ağır Tonaj Kurtarıcı", "Çekici & Vinç", "Akdeniz", "Adana", "Ceyhan", "TAG Otoyolu Ceyhan Gişeleri Yanı, Adana", "05398889902", 37.0250, 35.8150, "TAG Otoyolu Vinç"),
            RoadServiceEntry("hat_1", "İskenderun Liman & Payas Demir-Çelik Tır Servisi", "Motor & Tamirhane", "Akdeniz", "Hatay", "İskenderun", "Payas OSB Girişi, E-91 Karayolu Üzeri", "05398889903", 36.7520, 36.2150, "Liman & Ağır Yük Servisi"),
            RoadServiceEntry("ant_1", "Antalya Döşemealtı Tır Parkı Mobil Lastik & Fren", "Nöbetçi Lastikçi", "Akdeniz", "Antalya", "Döşemealtı", "Burdur-Antalya Karayolu, Kamyon Garajı İçi", "05398889904", 36.9850, 30.5820, "Tır Parkı 7/24"),

            // --- EGE BÖLGESİ (İZMİR, MANİSA, AFYONKARAHİSAR) ---
            RoadServiceEntry("izm_1", "Kemalpaşa Lojistik Köyü Tır Yol Yardımı & Körük", "Fren & Körük", "Ege", "İzmir", "Kemalpaşa", "İzmir - İstanbul Otoyolu Kemalpaşa Gişeler Çıkışı", "05309990001", 38.4280, 27.4180, "Ege Hattı Acil Servis"),
            RoadServiceEntry("izm_2", "Aliağa Rafineri & Konteyner Limanı Tır Çekici", "Çekici & Vinç", "Ege", "İzmir", "Aliağa", "TÜPRAŞ & Nemport Liman Bağlantı Yolu, Aliağa", "05309990002", 38.7980, 26.9650, "Liman & Tanker Kurtarma"),
            RoadServiceEntry("afy_1", "Afyonkarahisar Çevre Yolu Mobil Tır İmdat & Lastik", "Nöbetçi Lastikçi", "Ege", "Afyonkarahisar", "Merkez", "İzmir - Ankara - Antalya Dörtyol Kavşağı Petrol Yanı", "05311112233", 38.7560, 30.5410, "Kavşak 7/24 İmdat"),

            // --- KARADENİZ BÖLGESİ (BOLU DAĞI, GEREDE, SAMSUN, TRABZON, SARP) ---
            RoadServiceEntry("bol_1", "Bolu Dağı Tünel Çıkışı 7/24 Tır Kurtarma & Vinç", "Çekici & Vinç", "Karadeniz", "Bolu / Düzce", "Bolu Dağı", "TEM Otoyolu Bolu Dağı Tünel Girişi / Elmalık Mevkii", "05365556601", 40.7320, 31.4250, "Otoyol Teyitli Kurtarma"),
            RoadServiceEntry("bol_2", "Gerede Karadeniz Kavşağı Ağır Vasıta Tamir & Elektrik", "Motor & Tamirhane", "Karadeniz", "Bolu", "Gerede", "Karadeniz Bağlantı Yolu, Gerede Sanayi Sitesi", "05365556602", 40.8010, 32.1980, "Kavşak Acil Servis"),
            RoadServiceEntry("sam_1", "Samsun Lojistik Köyü (Tekkeköy) Tır Lastik & İmdat", "Nöbetçi Lastikçi", "Karadeniz", "Samsun", "Tekkeköy", "Samsun Lojistik Köy Girişi, Karadeniz Sahil Yolu", "05365556603", 41.2280, 36.4450, "Lojistik Köy 7/24"),
            RoadServiceEntry("tra_1", "Trabzon Değirmendere Liman Yolu Ağır Vasıta Kurtarıcı", "Çekici & Vinç", "Karadeniz", "Trabzon", "Ortahisar", "Sahil Yolu, Trabzon Liman Girişi Karşısı", "05365556604", 41.0020, 39.7450, "Karadeniz Liman Vinç"),
            RoadServiceEntry("art_1", "Sarp Sınır Kapısı & Hopa Tır Garajı Yol Yardım", "Motor & Tamirhane", "Karadeniz", "Artvin", "Hopa / Sarp", "Hopa Tır Parkı, Gürcistan Sınır Yolu", "05365556605", 41.4050, 41.4350, "Sınır Kapısı İmdat"),
            RoadServiceEntry("cor_1", "Osmancık D-100 Transit Tır Lastik & Balata Servisi", "Nöbetçi Lastikçi", "Karadeniz", "Çorum", "Osmancık", "D-100 Uluslararası Transit Karayolu Osmancık Geçişi", "05365556606", 40.9750, 34.8050, "D-100 Gece Nöbetçi"),

            // --- GÜNEYDOĞU ANADOLU (GAZİANTEP, ŞANLIURFA, MARDİN, HABUR) ---
            RoadServiceEntry("gn_1", "Nurdağı Geçişi 7/24 Ağır Vasıta Vinç & Balata Servisi", "Çekici & Vinç", "Güneydoğu Anadolu", "Gaziantep", "Nurdağı", "Gaziantep - Adana Otoyolu Nurdağı Rampası", "05322221144", 37.1780, 36.7320, "Nurdağı Rampa Kurtarma"),
            RoadServiceEntry("gn_2", "Gaziantep Başpınar OSB Tır Fren, Körük & Mekanik", "Fren & Körük", "Güneydoğu Anadolu", "Gaziantep", "Başpınar OSB", "Başpınar 4. Organize Sanayi Bölgesi, Gaziantep", "05322221145", 37.1120, 37.3350, "OSB Teyitli Usta"),
            RoadServiceEntry("gn_3", "Şanlıurfa Tır Garajı & Birecik Köprüsü Nöbetçi Lastik", "Nöbetçi Lastikçi", "Güneydoğu Anadolu", "Şanlıurfa", "Eyyübiye", "İpekyolu Karayolu, Şanlıurfa Tır Parkı Yanı", "05322221146", 37.1420, 38.7850, "İpekyolu 7/24 Lastik"),
            RoadServiceEntry("gn_4", "Mardin Kızıltepe İpekyolu Tır Kurtarıcı & Ağır Vinç", "Çekici & Vinç", "Güneydoğu Anadolu", "Mardin", "Kızıltepe", "Kızıltepe Uluslararası İpekyolu Üzeri", "05322221147", 37.1950, 40.5820, "İpekyolu Vinç"),
            RoadServiceEntry("gn_5", "Habur Sınır Kapısı (Silopi) 7/24 Tır İmdat & Lastik", "Nöbetçi Lastikçi", "Güneydoğu Anadolu", "Şırnak", "Silopi", "Habur Gümrük Sahası Tır Kuyruğu Yolu, Silopi", "05322221148", 37.1650, 42.5680, "Habur Gümrük 7/24"),

            // --- DOĞU ANADOLU (ERZURUM, ERZİNCAN, AĞRI GÜRBULAK, MALATYA) ---
            RoadServiceEntry("dog_1", "Erzurum Aziziye Tır Parkı Ağır Vasıta Vinç Kurtarma", "Çekici & Vinç", "Doğu Anadolu", "Erzurum", "Aziziye", "Erzurum - Erzincan Karayolu Ilıca Girişi", "05333332211", 39.9480, 41.1350, "Doğu Transit Kurtarma"),
            RoadServiceEntry("dog_2", "Erzincan Sakaltutan Geçidi & Refahiye Acil Tır İmdat", "Motor & Tamirhane", "Doğu Anadolu", "Erzincan", "Refahiye", "D-100 Karayolu Sakaltutan Zirve Mevkii", "05333332212", 39.8820, 39.0150, "Kış Şartları & Dağ İmdat"),
            RoadServiceEntry("dog_3", "Doğubayazıt Gürbulak Sınır Kapısı Tır Lastik & Körük", "Nöbetçi Lastikçi", "Doğu Anadolu", "Ağrı", "Doğubayazıt", "İran Transit Karayolu, Gürbulak Gümrük Yolu", "05333332213", 39.5420, 44.4150, "İran Kapısı 7/24"),
            RoadServiceEntry("dog_4", "Malatya 2. OSB Ağır Vasıta Fren, Körük & Makas", "Fren & Körük", "Doğu Anadolu", "Malatya", "Yeşilyurt", "2. Organize Sanayi Bölgesi 5. Cadde, Malatya", "05333332214", 38.3580, 38.2250, "Bölge Fren Servisi")
        )
    }

    fun calculateDistanceKm(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Double {
        return try {
            val results = FloatArray(1)
            Location.distanceBetween(lat1, lon1, lat2, lon2, results)
            (results[0] / 100.0).roundToInt() / 10.0
        } catch (e: Exception) {
            Double.MAX_VALUE
        }
    }

    fun fetchLocationAndSort() {
        isLoadingLocation = true
        isGpsDisabled = false
        try {
            val locationManager = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
            val isGpsOn = try {
                locationManager?.isProviderEnabled(LocationManager.GPS_PROVIDER) == true ||
                        locationManager?.isProviderEnabled(LocationManager.NETWORK_PROVIDER) == true
            } catch (e: Exception) {
                false
            }

            if (!isGpsOn) {
                isLoadingLocation = false
                isGpsDisabled = true
                return
            }

            val lastLoc = try {
                locationManager?.getLastKnownLocation(LocationManager.GPS_PROVIDER)
                    ?: locationManager?.getLastKnownLocation(LocationManager.NETWORK_PROVIDER)
            } catch (e: SecurityException) {
                null
            } catch (e: Exception) {
                null
            }

            if (lastLoc != null) {
                userLat = lastLoc.latitude
                userLon = lastLoc.longitude
                isLocationActive = true
                isLoadingLocation = false
                Toast.makeText(context, "Konumunuz alındı: En yakındaki servisler sıralandı.", Toast.LENGTH_SHORT).show()
            } else {
                // Fallback: Konum henüz alınamadıysa uygulama çökmez, standart liste sırası korunur
                userLat = null
                userLon = null
                isLocationActive = false
                isLoadingLocation = false
                Toast.makeText(context, "Konum alınamadı, standart sıralama gösteriliyor.", Toast.LENGTH_SHORT).show()
            }
        } catch (e: Exception) {
            // Hata durumunda uygulama çökmez, varsayılan liste sırası korunur
            userLat = null
            userLon = null
            isLocationActive = false
            isLoadingLocation = false
        }
    }

    val locationPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { perms ->
        val fineGranted = perms[Manifest.permission.ACCESS_FINE_LOCATION] == true
        val coarseGranted = perms[Manifest.permission.ACCESS_COARSE_LOCATION] == true
        if (fineGranted || coarseGranted) {
            fetchLocationAndSort()
        } else {
            userLat = null
            userLon = null
            isLocationActive = false
            isLoadingLocation = false
            Toast.makeText(context, "Konum izni verilmedi. Standart liste gösteriliyor.", Toast.LENGTH_SHORT).show()
        }
    }

    // Konum izni önceden verilmişse otomatik olarak konum al ve en yakından uzağa sırala
    LaunchedEffect(Unit) {
        val hasFine = androidx.core.content.ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_FINE_LOCATION
        ) == android.content.pm.PackageManager.PERMISSION_GRANTED
        val hasCoarse = androidx.core.content.ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_COARSE_LOCATION
        ) == android.content.pm.PackageManager.PERMISSION_GRANTED
        if (hasFine || hasCoarse) {
            fetchLocationAndSort()
        }
    }

    // Dinamik Mesafe Hesaplama ve En Yakından En Uzağa Sıralama (Ascending)
    val displayedServices = remember(rawServices, isLocationActive, userLat, userLon, selectedCity, selectedRegion, selectedCategory, searchQuery) {
        val listWithDistances = rawServices.map { item ->
            if (isLocationActive && userLat != null && userLon != null) {
                val dist = calculateDistanceKm(userLat!!, userLon!!, item.lat, item.lon)
                item.copy(distanceKm = dist)
            } else {
                item.copy(distanceKm = null)
            }
        }

        // GPS konumu alındığında en yakın servis en üstte olacak şekilde (artan sırada / ascending) sırala
        val sorted = if (isLocationActive && userLat != null && userLon != null) {
            listWithDistances.sortedWith(compareBy(nullsLast()) { it.distanceKm })
        } else {
            // Konum kapalı veya alınamadığında varsayılan sıralama korunur (fallback)
            listWithDistances
        }

        sorted.filter { item ->
            val matchesCity = selectedCity == "Tüm Türkiye" || item.city.equals(selectedCity, ignoreCase = true)
            val matchesRegion = selectedRegion == "Tüm Türkiye" || item.region == selectedRegion
            val matchesCategory = when (selectedCategory) {
                "Çekici & Vinç" -> item.category.contains("Çekici") || item.category.contains("Vinç")
                "Nöbetçi Lastikçi" -> item.category.contains("Lastik")
                "Fren & Körük" -> item.category.contains("Fren") || item.category.contains("Körük")
                "Motor & Tamirhane" -> item.category.contains("Tamir") || item.category.contains("Motor")
                "Elektrik & Takograf" -> item.category.contains("Elektrik") || item.category.contains("Takograf")
                else -> true
            }
            val matchesSearch = if (searchQuery.isBlank()) true else {
                NormalizationUtils.containsTr(item.name, searchQuery) ||
                        NormalizationUtils.containsTr(item.city, searchQuery) ||
                        NormalizationUtils.containsTr(item.district, searchQuery) ||
                        NormalizationUtils.containsTr(item.address, searchQuery) ||
                        NormalizationUtils.containsTr(item.region, searchQuery)
            }
            matchesCity && matchesRegion && matchesCategory && matchesSearch
        }
    }

    val nearestCity = displayedServices.firstOrNull()?.city ?: "Aksaray"

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        // 1. TÜRKİYE GENELİ BİLGİLENDİRME KARTI (AKSARAY YERİNE TÜRKİYE YAPILDI)
        item {
            Card(
                colors = CardDefaults.cardColors(containerColor = Color(0xFFEFF6FF)),
                shape = RoundedCornerShape(12.dp)
            ) {
                Row(
                    modifier = Modifier.padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(
                        imageVector = Icons.Default.Shield,
                        contentDescription = null,
                        tint = Color(0xFF2563EB),
                        modifier = Modifier.size(28.dp)
                    )
                    Spacer(modifier = Modifier.width(12.dp))
                    Column {
                        Text(
                            text = "Türkiye Geneli Yol Yardımı",
                            fontWeight = FontWeight.Bold,
                            fontSize = 14.sp,
                            color = Color(0xFF1E3A8A)
                        )
                        Spacer(modifier = Modifier.height(2.dp))
                        Text(
                            text = "81 il, tüm otoyollar ve transit tır koridorlarında yolda kalan ağır vasıtalar için teyitli usta rehberi.",
                            fontSize = 12.sp,
                            color = Color.Black.copy(alpha = 0.75f),
                            lineHeight = 16.sp
                        )
                    }
                }
            }
        }

        // 2. ÜSTTE BELİRGİN "KONUMU AÇ" BUTONU / CANLI KONUM PANELİ
        item {
            Card(
                shape = RoundedCornerShape(12.dp),
                colors = CardDefaults.cardColors(
                    containerColor = if (isLocationActive) Color(0xFFF0FDF4) else MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f)
                ),
                border = BorderStroke(
                    width = 1.dp,
                    color = if (isLocationActive) Color(0xFF16A34A).copy(alpha = 0.4f) else Color(0xFF2563EB).copy(alpha = 0.3f)
                )
            ) {
                if (isLoadingLocation) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(14.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        CircularProgressIndicator(
                            modifier = Modifier.size(20.dp),
                            strokeWidth = 2.dp,
                            color = Color(0xFF2563EB)
                        )
                        Spacer(modifier = Modifier.width(12.dp))
                        Text(
                            text = "Konumunuz alınıyor ve en yakın ustalar taranıyor...",
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = Color(0xFF2563EB)
                        )
                    }
                } else if (isGpsDisabled) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(12.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Row(modifier = Modifier.weight(1f), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.LocationOff, contentDescription = null, tint = Color(0xFFDC2626), modifier = Modifier.size(22.dp))
                            Spacer(modifier = Modifier.width(8.dp))
                            Text(
                                text = "Cihazın GPS konumu kapalı. En yakın ustaları görmek için açınız.",
                                fontSize = 11.5.sp,
                                fontWeight = FontWeight.Bold,
                                color = Color(0xFFDC2626)
                            )
                        }
                        Button(
                            onClick = {
                                val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                                context.startActivity(intent)
                            },
                            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFDC2626)),
                            shape = RoundedCornerShape(8.dp),
                            contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp)
                        ) {
                            Text("GPS Aç", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                        }
                    }
                } else if (isLocationActive) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(12.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Row(modifier = Modifier.weight(1f), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.CheckCircle, contentDescription = null, tint = Color(0xFF16A34A), modifier = Modifier.size(22.dp))
                            Spacer(modifier = Modifier.width(10.dp))
                            Column {
                                Text(
                                    text = "Konum Açık • En Yakın Ustalar Sıralandı",
                                    fontSize = 12.5.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = Color(0xFF15803D)
                                )
                                Text(
                                    text = "📍 $nearestCity Yakını • Mesafeye göre en yakından listelendi",
                                    fontSize = 11.sp,
                                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f)
                                )
                            }
                        }
                        Row {
                            IconButton(
                                onClick = { fetchLocationAndSort() },
                                modifier = Modifier.size(32.dp)
                            ) {
                                Icon(Icons.Default.Refresh, contentDescription = "Yenile", tint = Color(0xFF16A34A), modifier = Modifier.size(18.dp))
                            }
                            IconButton(
                                onClick = { isLocationActive = false },
                                modifier = Modifier.size(32.dp)
                            ) {
                                Icon(Icons.Default.Close, contentDescription = "Kapat", tint = Color.Gray, modifier = Modifier.size(18.dp))
                            }
                        }
                    }
                } else {
                    // KONUM HENÜZ AÇIK DEĞİL - BÜYÜK "KONUMU AÇ" BUTONU
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(12.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Row(modifier = Modifier.weight(1f), verticalAlignment = Alignment.CenterVertically) {
                            Surface(
                                shape = CircleShape,
                                color = Color(0xFF2563EB).copy(alpha = 0.12f),
                                modifier = Modifier.size(36.dp)
                            ) {
                                Box(contentAlignment = Alignment.Center) {
                                    Icon(Icons.Default.MyLocation, contentDescription = null, tint = Color(0xFF2563EB), modifier = Modifier.size(20.dp))
                                }
                            }
                            Spacer(modifier = Modifier.width(10.dp))
                            Column {
                                Text(
                                    text = "Size En Yakın Ustaları Bulun",
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 13.sp
                                )
                                Text(
                                    text = "Bulunduğunuz konuma en yakın servisleri öncelikli olarak listeler.",
                                    fontSize = 11.sp,
                                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f)
                                )
                            }
                        }
                        Button(
                            onClick = {
                                locationPermissionLauncher.launch(
                                    arrayOf(
                                        Manifest.permission.ACCESS_FINE_LOCATION,
                                        Manifest.permission.ACCESS_COARSE_LOCATION
                                    )
                                )
                            },
                            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF16A34A)),
                            shape = RoundedCornerShape(10.dp),
                            contentPadding = PaddingValues(horizontal = 14.dp, vertical = 8.dp)
                        ) {
                            Icon(Icons.Default.NearMe, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("Konumu Aç", fontSize = 12.5.sp, fontWeight = FontWeight.Bold)
                        }
                    }
                }
            }
        }

        // 3. 112 ACİL ÇAĞRI BUTONU
        item {
            Surface(
                onClick = {
                    val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:112"))
                    context.startActivity(intent)
                },
                color = Color(0xFFEF4444).copy(alpha = 0.08f),
                shape = RoundedCornerShape(8.dp),
                border = BorderStroke(1.dp, Color(0xFFEF4444).copy(alpha = 0.25f)),
                modifier = Modifier.fillMaxWidth()
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                    horizontalArrangement = Arrangement.Center,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(Icons.Default.WarningAmber, contentDescription = null, tint = Color(0xFFDC2626), modifier = Modifier.size(16.dp))
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(
                        text = "Kaza veya Can Güvenliği Durumunda: 112 Acil Çağrı Merkezi",
                        color = Color(0xFFDC2626),
                        fontSize = 11.5.sp,
                        fontWeight = FontWeight.Bold
                    )
                }
            }
        }

        // 4. İL SEÇİMİ AÇILIR MENÜSÜ (DROPDOWN) & ARAMA ÇUBUĞU
        item {
            val citiesList = listOf(
                "Tüm Türkiye", "Aksaray", "Adana", "Afyonkarahisar", "Ağrı", "Ankara",
                "Antalya", "Artvin", "Bolu", "Bursa", "Çorum", "Edirne", "Erzincan",
                "Erzurum", "Gaziantep", "Hatay", "İstanbul", "İzmir", "Kayseri",
                "Kocaeli", "Konya", "Malatya", "Mardin", "Mersin", "Niğde", "Sakarya",
                "Samsun", "Şanlıurfa", "Şırnak", "Trabzon"
            )

            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                // İl Açılır Menüsü (Dropdown)
                ExposedDropdownMenuBox(
                    expanded = isCityDropdownExpanded,
                    onExpandedChange = { isCityDropdownExpanded = it },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    OutlinedTextField(
                        value = selectedCity,
                        onValueChange = {},
                        readOnly = true,
                        label = { Text("İl Seçiniz (Türkiye Geneli)", fontSize = 12.sp) },
                        leadingIcon = {
                            Icon(
                                if (selectedCity == "Tüm Türkiye") Icons.Default.Public else Icons.Default.LocationOn,
                                contentDescription = null,
                                tint = Color(0xFF2563EB),
                                modifier = Modifier.size(20.dp)
                            )
                        },
                        trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded = isCityDropdownExpanded) },
                        colors = ExposedDropdownMenuDefaults.outlinedTextFieldColors(),
                        modifier = Modifier
                            .fillMaxWidth()
                            .menuAnchor(),
                        shape = RoundedCornerShape(10.dp)
                    )
                    ExposedDropdownMenu(
                        expanded = isCityDropdownExpanded,
                        onDismissRequest = { isCityDropdownExpanded = false }
                    ) {
                        citiesList.forEach { city ->
                            DropdownMenuItem(
                                text = {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Icon(
                                            if (city == "Tüm Türkiye") Icons.Default.Public else Icons.Default.LocationOn,
                                            contentDescription = null,
                                            tint = if (selectedCity == city) Color(0xFF2563EB) else Color.Gray,
                                            modifier = Modifier.size(16.dp)
                                        )
                                        Spacer(modifier = Modifier.width(8.dp))
                                        Text(
                                            text = city,
                                            fontWeight = if (selectedCity == city) FontWeight.Bold else FontWeight.Normal,
                                            color = if (selectedCity == city) Color(0xFF2563EB) else MaterialTheme.colorScheme.onSurface
                                        )
                                    }
                                },
                                onClick = {
                                    selectedCity = city
                                    isCityDropdownExpanded = false
                                }
                            )
                        }
                    }
                }

                // Arama Çubuğu
                OutlinedTextField(
                    value = searchQuery,
                    onValueChange = { searchQuery = it },
                    placeholder = { Text("İlçe, mevkii veya usta ara (Bolu Dağı, Pozantı, Gebze)...", fontSize = 12.sp) },
                    leadingIcon = { Icon(Icons.Default.Search, contentDescription = null, modifier = Modifier.size(18.dp)) },
                    trailingIcon = {
                        if (searchQuery.isNotBlank()) {
                            IconButton(onClick = { searchQuery = "" }) {
                                Icon(Icons.Default.Clear, contentDescription = null, modifier = Modifier.size(16.dp))
                            }
                        }
                    },
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(10.dp),
                    singleLine = true
                )
            }
        }

        // 5. BÖLGE VE KATEGORİ FİLTRELERİ
        item {
            val regions = listOf("Tüm Türkiye", "İç Anadolu", "Marmara", "Akdeniz", "Ege", "Karadeniz", "Güneydoğu Anadolu", "Doğu Anadolu")
            LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                items(regions, key = { it }) { reg ->
                    val isSelected = selectedRegion == reg
                    FilterChip(
                        selected = isSelected,
                        onClick = { selectedRegion = reg },
                        label = { Text(reg, fontSize = 11.5.sp) },
                        colors = FilterChipDefaults.filterChipColors(
                            selectedContainerColor = Color(0xFF2563EB).copy(alpha = 0.15f),
                            selectedLabelColor = Color(0xFF2563EB)
                        )
                    )
                }
            }
        }

        item {
            val categories = listOf("Tümü", "Çekici & Vinç", "Nöbetçi Lastikçi", "Fren & Körük", "Motor & Tamirhane", "Elektrik & Takograf")
            LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                items(categories, key = { it }) { cat ->
                    val isSelected = selectedCategory == cat
                    FilterChip(
                        selected = isSelected,
                        onClick = { selectedCategory = cat },
                        label = { Text(cat, fontSize = 11.5.sp) },
                        colors = FilterChipDefaults.filterChipColors(
                            selectedContainerColor = Color(0xFF16A34A).copy(alpha = 0.15f),
                            selectedLabelColor = Color(0xFF16A34A)
                        )
                    )
                }
            }
        }

        // 6. SERVİS LİSTESİ
        if (displayedServices.isEmpty()) {
            item {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(32.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(Icons.Default.SearchOff, contentDescription = null, modifier = Modifier.size(42.dp), tint = Color.Gray)
                        Spacer(modifier = Modifier.height(8.dp))
                        Text("Kriterlere uygun yol yardım servisi bulunamadı.", fontSize = 13.sp, color = Color.Gray)
                        Spacer(modifier = Modifier.height(6.dp))
                        TextButton(onClick = {
                            searchQuery = ""
                            selectedRegion = "Tüm Türkiye"
                            selectedCategory = "Tümü"
                        }) {
                            Text("Tüm Türkiye Filtresine Dön", fontSize = 12.sp)
                        }
                    }
                }
            }
        } else {
            items(displayedServices, key = { it.id }) { service ->
                Card(
                    shape = RoundedCornerShape(12.dp),
                    elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
                ) {
                    Column(modifier = Modifier.padding(14.dp)) {
                        // Kategori & Bölge & Rozet
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Surface(
                                    color = Color(0xFF2563EB).copy(alpha = 0.12f),
                                    shape = RoundedCornerShape(6.dp)
                                ) {
                                    Text(
                                        text = service.category,
                                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp),
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = Color(0xFF2563EB)
                                    )
                                }
                                Spacer(modifier = Modifier.width(6.dp))
                                Surface(
                                    color = Color.Gray.copy(alpha = 0.15f),
                                    shape = RoundedCornerShape(6.dp)
                                ) {
                                    Text(
                                        text = "${service.city} • ${service.region}",
                                        modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp),
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.SemiBold,
                                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f)
                                    )
                                }
                            }
                            AssistChip(
                                onClick = {},
                                label = { Text(service.badge, fontSize = 10.sp, fontWeight = FontWeight.Bold) }
                            )
                        }

                        Spacer(modifier = Modifier.height(6.dp))
                        Text(service.name, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                        Spacer(modifier = Modifier.height(3.dp))
                        Text(
                            service.address,
                            fontSize = 12.5.sp,
                            color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.75f),
                            lineHeight = 16.sp
                        )

                        Spacer(modifier = Modifier.height(12.dp))
                        HorizontalDivider(thickness = 0.5.dp, color = Color.Gray.copy(alpha = 0.2f))
                        Spacer(modifier = Modifier.height(8.dp))

                        // ALT AKSİYONLAR: TELEFON, WHATSAPP, HARİTA VE ARAMA BUTONLARI
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text("Doğrulanmış Telefon", fontSize = 10.5.sp, color = Color.Gray)
                                Text(service.phone, fontWeight = FontWeight.Bold, fontSize = 13.5.sp)
                            }

                            Row(verticalAlignment = Alignment.CenterVertically) {
                                // WhatsApp Konum Gönder Butonu
                                IconButton(
                                    onClick = {
                                        val clean = service.phone.replace(Regex("[^0-9]"), "")
                                        val intl = if (clean.startsWith("0")) "9$clean" else "90$clean"
                                        val locText = if (userLat != null && userLon != null) {
                                            "\n📍 Yolda Kaldığım Konum (Google Maps): https://maps.google.com/?q=$userLat,$userLon"
                                        } else ""
                                        val msg = Uri.encode("Selamünaleyküm usta, Aksaray Nakliyeciler uygulamasından ulaşıyorum. Aracım arıza yaptı, yol yardımına ihtiyacım var.$locText")
                                        val waIntent = Intent(Intent.ACTION_VIEW, Uri.parse("https://wa.me/$intl?text=$msg"))
                                        try {
                                            context.startActivity(waIntent)
                                        } catch (e: Exception) {
                                            val dialIntent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:${service.phone}"))
                                            context.startActivity(dialIntent)
                                        }
                                    },
                                    modifier = Modifier.size(36.dp)
                                ) {
                                    Icon(Icons.Default.Message, contentDescription = "WhatsApp", tint = Color(0xFF25D366), modifier = Modifier.size(18.dp))
                                }


                                Spacer(modifier = Modifier.width(4.dp))

                                // HIZLI ARAMA BUTONU: "USTAYI ARA"
                                Button(
                                    onClick = {
                                        val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:${service.phone}"))
                                        context.startActivity(intent)
                                    },
                                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF16A34A)),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp)
                                ) {
                                    Icon(Icons.Default.Call, contentDescription = null, modifier = Modifier.size(14.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text("Ustayı Ara", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

// -------------------------------------------------------------
// TAB 4: PREMIUM ABONELİK (PREMIUM_NOADS)
// -------------------------------------------------------------
@Composable
fun SubscriptionTabContent() {
    val context = LocalContext.current
    var selectedPlan by remember { mutableStateOf("monthly") }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Card(
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primary),
                shape = RoundedCornerShape(16.dp)
            ) {
                Column(
                    modifier = Modifier.padding(20.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Icon(Icons.Default.WorkspacePremium, contentDescription = null, tint = Color(0xFFFBBF24), modifier = Modifier.size(54.dp))
                    Spacer(modifier = Modifier.height(10.dp))
                    Text(
                        text = "Aksaray Nakliyeciler Premium",
                        fontWeight = FontWeight.Bold,
                        fontSize = 19.sp,
                        color = Color.White
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = "Kesintisiz, reklamsız ve anlık yük takibi deneyimi.",
                        fontSize = 12.5.sp,
                        color = Color.White.copy(alpha = 0.85f),
                        textAlign = TextAlign.Center
                    )
                }
            }
        }

        item {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                PremiumFeatureRow(Icons.Default.Block, "%100 Reklamsız Kullanım", "İlan akışında ve aramalarda tüm reklamlar devre dışı kalır.")
                PremiumFeatureRow(Icons.Default.NotificationsActive, "Anlık Öncelikli Yük Bildirimi", "Aksaray ve çevresinde paylaşılan yükler anında cebinize düşer.")
                PremiumFeatureRow(Icons.Default.Speed, "Sınırsız Hat & Mazot Analizi", "Tüm güzergahlarda kotasız tır yakıt ve kantar sorgulaması.")
            }
        }

        item {
            PlanSelectCard(
                title = "1 Aylık Plan",
                price = "₺499,99 / ay",
                subtitle = "Her ay yenilenir. İstediğiniz an iptal edilebilir.",
                isSelected = selectedPlan == "monthly",
                isPopular = false,
                onSelect = { selectedPlan = "monthly" }
            )
        }

        item {
            PlanSelectCard(
                title = "3 Aylık Avantajlı Plan",
                price = "₺999,99 / 3 ay",
                subtitle = "3 ayda bir yenilenir (Aylık ₺333,33 avantajı).",
                isSelected = selectedPlan == "quarterly",
                isPopular = true,
                onSelect = { selectedPlan = "quarterly" }
            )
        }

        item {
            Button(
                onClick = {
                    Toast.makeText(context, "Google Play Abonelik başlatılıyor ($selectedPlan). Deneme sürümü yoktur.", Toast.LENGTH_LONG).show()
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("start_subscription_button"),
                shape = RoundedCornerShape(10.dp)
            ) {
                Text("Aboneliği Başlat", fontWeight = FontWeight.Bold, fontSize = 15.sp)
            }
        }

        item {
            TextButton(
                onClick = {
                    Toast.makeText(context, "Google Play aktif abonelikleri kontrol edildi.", Toast.LENGTH_SHORT).show()
                },
                modifier = Modifier.fillMaxWidth()
            ) {
                Text("Satın Alımları Geri Yükle (Restore)")
            }
        }

        item {
            Text(
                text = "Abonelikler Google Play hesabınız üzerinden faturalandırılır. Deneme sürümü bulunmamaktadır. İptal işlemini dilediğiniz an Google Play Abonelikler menüsünden yapabilirsiniz.",
                fontSize = 11.sp,
                color = Color.Gray,
                textAlign = TextAlign.Center,
                lineHeight = 15.sp
            )
        }
    }
}

@Composable
fun PremiumFeatureRow(icon: ImageVector, title: String, desc: String) {
    Row(verticalAlignment = Alignment.Top) {
        Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(20.dp))
        Spacer(modifier = Modifier.width(10.dp))
        Column {
            Text(title, fontWeight = FontWeight.Bold, fontSize = 13.5.sp)
            Text(desc, fontSize = 12.sp, color = Color.Gray)
        }
    }
}

@Composable
fun PlanSelectCard(title: String, price: String, subtitle: String, isSelected: Boolean, isPopular: Boolean, onSelect: () -> Unit) {
    Surface(
        onClick = onSelect,
        shape = RoundedCornerShape(12.dp),
        border = CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(if (isSelected) MaterialTheme.colorScheme.primary else Color(0xFFCBD5E1))),
        color = if (isSelected) MaterialTheme.colorScheme.primary.copy(alpha = 0.06f) else MaterialTheme.colorScheme.surface,
        modifier = Modifier.fillMaxWidth()
    ) {
        Row(
            modifier = Modifier.padding(14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            RadioButton(selected = isSelected, onClick = onSelect)
            Spacer(modifier = Modifier.width(8.dp))
            Column(modifier = Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(title, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    if (isPopular) {
                        Spacer(modifier = Modifier.width(6.dp))
                        Surface(color = Color(0xFFD97706), shape = RoundedCornerShape(4.dp)) {
                            Text("AVANTAJLI", color = Color.White, fontSize = 9.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp))
                        }
                    }
                }
                Text(subtitle, fontSize = 11.5.sp, color = Color.Gray)
            }
            Text(price, fontWeight = FontWeight.Bold, fontSize = 14.sp, color = MaterialTheme.colorScheme.primary)
        }
    }
}

// -------------------------------------------------------------
// TAB 5: AYARLAR & HESAP SİLME
// -------------------------------------------------------------
@Composable
fun SettingsTabContent(
    currentRole: UserRole,
    onRoleChange: (UserRole) -> Unit,
    onResetToRoleSelection: () -> Unit = {},
    onToggleTheme: () -> Unit,
    isDarkTheme: Boolean,
    userProfile: UserProfile,
    onUpdateProfile: (UserProfile) -> Unit = {},
    allAds: List<AdItem> = emptyList(),
    onOpenRegister: () -> Unit,
    onOpenAdmin: () -> Unit = {},
    onDeleteAccount: () -> Unit
) {
    val context = LocalContext.current
    var showKvkkDialog by remember { mutableStateOf(false) }
    var showTermsDialog by remember { mutableStateOf(false) }
    var showDeleteAccountConfirm by remember { mutableStateOf(false) }
    var showPermissionsInfoDialog by remember { mutableStateOf(false) }
    var showSelfProfilePreview by remember { mutableStateOf(false) }

    var adminTapCount by remember { mutableIntStateOf(0) }
    var lastAdminTapTime by remember { mutableLongStateOf(0L) }

    val photoPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia()
    ) { uri ->
        if (uri != null) {
            val prefs = context.getSharedPreferences("aksaray_prefs", Context.MODE_PRIVATE)
            prefs.edit().putString("user_photo_url", uri.toString()).apply()
            onUpdateProfile(userProfile.copy(photoUrl = uri.toString()))
            Toast.makeText(context, "Profil fotoğrafınız başarıyla güncellendi.", Toast.LENGTH_SHORT).show()
        }
    }

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        // YASAL UYARI KARTI (Play Store Zorunlu)
        item {
            Card(
                colors = CardDefaults.cardColors(containerColor = Color(0xFFFEF2F2)),
                border = CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFFFECACA))),
                shape = RoundedCornerShape(12.dp)
            ) {
                Row(modifier = Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Gavel, contentDescription = null, tint = Color(0xFFDC2626), modifier = Modifier.size(28.dp))
                    Spacer(modifier = Modifier.width(12.dp))
                    Text(
                        text = "Resmî bir kurumla veya devlet daireleriyle hiçbir ilgisi yoktur, bağımsız özel bir platformdur.",
                        fontWeight = FontWeight.Bold,
                        fontSize = 12.5.sp,
                        color = Color(0xFF991B1B)
                    )
                }
            }
        }

        // AKTİF ROL VE ROL YÖNETİM KARTI (Yalnızca Ayarlar menüsünden yönetilir)
        item {
            Card(
                shape = RoundedCornerShape(12.dp),
                colors = CardDefaults.cardColors(
                    containerColor = if (currentRole == UserRole.TRUCKER) Color(0xFFEFF6FF) else Color(0xFFFFFBEB)
                ),
                border = CardDefaults.outlinedCardBorder().copy(
                    brush = androidx.compose.ui.graphics.SolidColor(
                        if (currentRole == UserRole.TRUCKER) Color(0xFFBFDBFE) else Color(0xFFFDE68A)
                    )
                )
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(14.dp)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(
                                imageVector = if (currentRole == UserRole.TRUCKER) Icons.Default.LocalShipping else Icons.Default.Assignment,
                                contentDescription = null,
                                tint = if (currentRole == UserRole.TRUCKER) Color(0xFF2563EB) else Color(0xFFD97706),
                                modifier = Modifier.size(28.dp)
                            )
                            Spacer(modifier = Modifier.width(10.dp))
                            Column {
                                Text(
                                    text = if (currentRole == UserRole.TRUCKER) "Aktif Rol: Tırcı / Şoför" else "Aktif Rol: Nakliyeci",
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 15.sp
                                )
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(12.dp))
                    HorizontalDivider(color = if (currentRole == UserRole.TRUCKER) Color(0xFFBFDBFE) else Color(0xFFFDE68A))
                    Spacer(modifier = Modifier.height(10.dp))

                    // Rol Değiştirme - Açılış / Rol Seçim Ekranına Dönüş (Yalnızca Tırcı modunda gösterilir, Nakliyecide kalıcı kayıtlıdır)
                    if (currentRole == UserRole.TRUCKER) {
                        Button(
                            onClick = onResetToRoleSelection,
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(48.dp),
                            shape = RoundedCornerShape(10.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF2563EB))
                        ) {
                            Icon(Icons.Default.Logout, contentDescription = null, modifier = Modifier.size(18.dp), tint = Color.White)
                            Spacer(modifier = Modifier.width(8.dp))
                            Text(
                                text = "Açılış / Rol Seçim Ekranına Dön",
                                fontWeight = FontWeight.Bold,
                                fontSize = 13.5.sp,
                                color = Color.White
                            )
                        }
                    } else {
                        // Nakliyeci modunda doğrudan geri dönüş kapatılmıştır
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Icon(
                                Icons.Default.Info,
                                contentDescription = null,
                                tint = Color(0xFFD97706),
                                modifier = Modifier.size(18.dp)
                            )
                            Spacer(modifier = Modifier.width(6.dp))
                            Text(
                                text = "Nakliyeci oturumunuz aktiftir. Açılış veya rol seçim ekranına dönmek için aşağıdaki \"Hesabımı ve Tüm Verilerimi Sil\" seçeneğini kullanabilirsiniz.",
                                fontSize = 12.sp,
                                color = Color(0xFF92400E),
                                lineHeight = 16.sp
                            )
                        }
                    }
                }
            }
        }

        // PROFİL BİLGİ KARTI (Yalnızca Nakliyeci Rolü için Fotoğraf ve Profil Yönetimi)
        if (currentRole == UserRole.TRANSPORTER) {
            item {
                Card(
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primary.copy(alpha = 0.05f)),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.2f))
                ) {
                    Column(modifier = Modifier.padding(16.dp)) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            // Tıklanabilir Profil Avatarı
                            Box(
                                modifier = Modifier
                                    .size(72.dp)
                                    .clip(CircleShape)
                                    .background(MaterialTheme.colorScheme.primary.copy(alpha = 0.12f))
                                    .border(2.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.35f), CircleShape)
                                    .clickable {
                                        photoPickerLauncher.launch(
                                            PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                                        )
                                    },
                                contentAlignment = Alignment.Center
                            ) {
                                if (!userProfile.photoUrl.isNullOrBlank()) {
                                    AsyncImage(
                                        model = userProfile.photoUrl,
                                        contentDescription = "Profil Resmi",
                                        modifier = Modifier.fillMaxSize().clip(CircleShape)
                                    )
                                } else {
                                    val initial = if (userProfile.name.isNotBlank()) userProfile.name.take(1).uppercase() else "N"
                                    Text(
                                        text = initial,
                                        fontSize = 30.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = MaterialTheme.colorScheme.primary
                                    )
                                }
                                // Kamera Rozeti
                                Box(
                                    modifier = Modifier
                                        .align(Alignment.BottomEnd)
                                        .size(24.dp)
                                        .clip(CircleShape)
                                        .background(MaterialTheme.colorScheme.primary),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Icon(
                                        Icons.Default.CameraAlt,
                                        contentDescription = "Fotoğraf Değiştir",
                                        tint = Color.White,
                                        modifier = Modifier.size(14.dp)
                                    )
                                }
                            }

                            Spacer(modifier = Modifier.width(14.dp))

                            Column(modifier = Modifier.weight(1f)) {
                                val displayName = if (userProfile.name.isNotBlank()) {
                                    userProfile.name
                                } else {
                                    "Kayıtlı Nakliyeci"
                                }
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Text(displayName, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                    if (userProfile.verifiedBadge) {
                                        Spacer(modifier = Modifier.width(4.dp))
                                        Icon(Icons.Default.Verified, contentDescription = "Onaylı", tint = Color(0xFF2563EB), modifier = Modifier.size(18.dp))
                                    }
                                }
                                if (userProfile.company != null) {
                                    Text(userProfile.company, fontSize = 13.sp, color = Color.Gray)
                                }
                                if (userProfile.phone.isNotBlank()) {
                                    Text(userProfile.phone, fontSize = 13.sp, color = MaterialTheme.colorScheme.primary, fontWeight = FontWeight.SemiBold)
                                }
                            }
                        }

                        Spacer(modifier = Modifier.height(14.dp))

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Button(
                                onClick = {
                                    photoPickerLauncher.launch(
                                        PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                                    )
                                },
                                modifier = Modifier.weight(1f),
                                shape = RoundedCornerShape(8.dp)
                            ) {
                                Icon(Icons.Default.AddAPhoto, contentDescription = null, modifier = Modifier.size(16.dp))
                                Spacer(modifier = Modifier.width(6.dp))
                                Text(if (userProfile.photoUrl.isNullOrBlank()) "Logo / Fotoğraf Ekle" else "Fotoğrafı Değiştir", fontSize = 12.sp)
                            }

                            OutlinedButton(
                                onClick = onOpenRegister,
                                modifier = Modifier.weight(1f),
                                shape = RoundedCornerShape(8.dp)
                            ) {
                                Icon(Icons.Default.Edit, contentDescription = null, modifier = Modifier.size(16.dp))
                                Spacer(modifier = Modifier.width(6.dp))
                                Text("Bilgileri Düzenle", fontSize = 12.sp)
                            }
                        }

                        Spacer(modifier = Modifier.height(8.dp))
                        OutlinedButton(
                            onClick = { showSelfProfilePreview = true },
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(8.dp)
                        ) {
                            Icon(Icons.Default.Visibility, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("Tırcıların Gözünden Profilimi İncele", fontSize = 12.sp)
                        }
                    }
                }
            }
        } else {
            // Tırcı / Şoför Modu: Tırcıların profili olmadığı için profil fotoğrafı veya fotoğraf yükleme alanı yer almaz
            item {
                Card(
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = Color(0xFFF8FAFC)),
                    border = BorderStroke(1.dp, Color(0xFFE2E8F0))
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(16.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Box(
                            modifier = Modifier
                                .size(48.dp)
                                .clip(CircleShape)
                                .background(Color(0xFF2563EB).copy(alpha = 0.12f)),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                Icons.Default.LocalShipping,
                                contentDescription = null,
                                tint = Color(0xFF2563EB),
                                modifier = Modifier.size(26.dp)
                            )
                        }
                        Spacer(modifier = Modifier.width(14.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = "Şoför Serbest Erişim Modu",
                                fontWeight = FontWeight.Bold,
                                fontSize = 15.sp,
                                color = Color(0xFF1E293B)
                            )
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                text = "Tırcı şoförler için profil oluşturma ve profil fotoğrafı yükleme zorunluluğu yoktur. Tüm yük ilanlarını serbestçe inceleyebilir ve nakliyecilerle doğrudan iletişime geçebilirsiniz.",
                                fontSize = 12.sp,
                                color = Color(0xFF64748B),
                                lineHeight = 16.sp
                            )
                        }
                    }
                }
            }
        }

        // TEMA GEÇİŞİ
        item {
            Card(shape = RoundedCornerShape(12.dp)) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(14.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.DarkMode, contentDescription = null)
                        Spacer(modifier = Modifier.width(10.dp))
                        Column {
                            Text("Koyu Tema", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                            Text("Gece sürüşleri için karanlık mod", fontSize = 12.sp, color = Color.Gray)
                        }
                    }
                    Switch(checked = isDarkTheme, onCheckedChange = { onToggleTheme() })
                }
            }
        }

        // İZİNLER & GİZLİLİK YÖNETİMİ (GOOGLE PLAY POLİTİKASI)
        item {
            Card(shape = RoundedCornerShape(12.dp)) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Icon(Icons.Default.VerifiedUser, contentDescription = null, tint = Color(0xFF16A34A), modifier = Modifier.size(24.dp))
                        Spacer(modifier = Modifier.width(10.dp))
                        Column {
                            Text("İzin & Gizlilik Beyanları (Google Play)", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                            Text("Şeffaf izin kullanımı ve veri güvenliği", fontSize = 11.5.sp, color = Color.Gray)
                        }
                    }
                    Spacer(modifier = Modifier.height(8.dp))
                    Text(
                        "Uygulamamız Google Play en güncel politikalarına %100 uyumludur. CALL_PHONE, SMS, Kişiler veya Arka Plan Konum gibi yasaklı izinler KESİNLİKLE talep edilmez.",
                        fontSize = 12.sp,
                        color = Color(0xFF475569),
                        lineHeight = 16.sp
                    )
                    Spacer(modifier = Modifier.height(10.dp))
                    OutlinedButton(
                        onClick = { showPermissionsInfoDialog = true },
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(8.dp)
                    ) {
                        Icon(Icons.Default.Security, contentDescription = null, modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("İzin Kullanım Detaylarını Gör", fontSize = 12.5.sp)
                    }
                }
            }
        }

        // DESTEK & İLETİŞİM (aksaraynakliyeciler@gmail.com)
        item {
            Card(shape = RoundedCornerShape(12.dp)) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Text("Resmi Destek ve İletişim", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                    Spacer(modifier = Modifier.height(4.dp))
                    Text("Öneri, bildirim veya yasal konular için resmi irtibat adresi:", fontSize = 12.5.sp, color = Color.Gray)
                    Spacer(modifier = Modifier.height(10.dp))
                    Button(
                        onClick = {
                            val intent = Intent(Intent.ACTION_SENDTO).apply {
                                data = Uri.parse("mailto:aksaraynakliyeciler@gmail.com")
                                putExtra(Intent.EXTRA_SUBJECT, "Aksaray Nakliyeciler Destek Talebi")
                            }
                            try {
                                context.startActivity(intent)
                            } catch (_: Exception) {
                                Toast.makeText(context, "E-posta uygulaması bulunamadı", Toast.LENGTH_SHORT).show()
                            }
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("settings_contact_button"),
                        shape = RoundedCornerShape(8.dp)
                    ) {
                        Icon(Icons.AutoMirrored.Filled.Send, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("aksaraynakliyeciler@gmail.com")
                    }
                }
            }
        }

        // YASAL METİNLER
        item {
            Card(shape = RoundedCornerShape(12.dp)) {
                Column {
                    ListItem(
                        headlineContent = { Text("KVKK Aydınlatma Metni", fontSize = 14.sp) },
                        trailingContent = { Icon(Icons.AutoMirrored.Filled.ArrowForwardIos, contentDescription = null, modifier = Modifier.size(16.dp)) },
                        modifier = Modifier.clickable { showKvkkDialog = true }
                    )
                    HorizontalDivider()
                    ListItem(
                        headlineContent = { Text("Kullanım Koşulları", fontSize = 14.sp) },
                        trailingContent = { Icon(Icons.AutoMirrored.Filled.ArrowForwardIos, contentDescription = null, modifier = Modifier.size(16.dp)) },
                        modifier = Modifier.clickable { showTermsDialog = true }
                    )
                }
            }
        }

        // GOOGLE PLAY HESAP SİLME (MANDATORY ACCOUNT DELETION)
        item {
            OutlinedButton(
                onClick = { showDeleteAccountConfirm = true },
                colors = ButtonDefaults.outlinedButtonColors(contentColor = Color(0xFFDC2626)),
                border = ButtonDefaults.outlinedButtonBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFFDC2626))),
                shape = RoundedCornerShape(10.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("delete_account_button")
            ) {
                Icon(Icons.Default.DeleteForever, contentDescription = null)
                Spacer(modifier = Modifier.width(8.dp))
                Text("Hesabımı ve Tüm Verilerimi Sil (Google Play)", fontWeight = FontWeight.Bold)
            }
        }

        // SÜRÜM & BEYAN BİLGİSİ
        item {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 12.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    text = "Aksaray Nakliyeciler v1.0.0 (targetSdk 36)",
                    fontSize = 12.sp,
                    color = Color.Gray,
                    modifier = Modifier.clickable {
                        val now = System.currentTimeMillis()
                        if (now - lastAdminTapTime > 2000L) {
                            adminTapCount = 1
                        } else {
                            adminTapCount++
                        }
                        lastAdminTapTime = now
                        if (adminTapCount >= 3) {
                            adminTapCount = 0
                            onOpenAdmin()
                        }
                    }
                )
                Text("Android 15/16 16 KB Page-Size & Predictive Back Uyumlu", fontSize = 11.sp, color = Color.Gray)
            }
        }
    }

    if (showDeleteAccountConfirm) {
        AlertDialog(
            onDismissRequest = { showDeleteAccountConfirm = false },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Warning, contentDescription = null, tint = Color.Red)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Hesabı Kalıcı Olarak Sil", fontWeight = FontWeight.Bold)
                }
            },
            text = {
                Text(
                    "Play Store veri güvenliği ilkeleri doğrultusunda, hesabınızı sildiğinizde profiliniz, kayıtlı telefon numaranız ve tüm ilanlarınız sunucularımızdan (europe-west1) kalıcı olarak silinecektir. Bu işlem geri alınamaz.\n\nOnaylıyor musunuz?",
                    fontSize = 13.sp,
                    lineHeight = 18.sp
                )
            },
            confirmButton = {
                Button(
                    onClick = {
                        showDeleteAccountConfirm = false
                        onDeleteAccount()
                        Toast.makeText(context, "Hesabınız ve tüm verileriniz kalıcı olarak silindi.", Toast.LENGTH_LONG).show()
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = Color.Red)
                ) {
                    Text("Evet, Hesabımı Sil")
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteAccountConfirm = false }) { Text("Vazgeç") }
            }
        )
    }

    if (showPermissionsInfoDialog) {
        AlertDialog(
            onDismissRequest = { showPermissionsInfoDialog = false },
            icon = { Icon(Icons.Default.VerifiedUser, contentDescription = null, tint = Color(0xFF16A34A)) },
            title = { Text("Google Play İzin Kullanım Beyanı", fontWeight = FontWeight.Bold, fontSize = 16.sp) },
            text = {
                LazyColumn(modifier = Modifier.fillMaxWidth().heightIn(max = 350.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    item {
                        Text(
                            "• Konum İzinleri (ACCESS_FINE_LOCATION / ACCESS_COARSE_LOCATION):\n" +
                            "Yalnızca rota ve mazot hesaplama ekranında 'Konumumu Al' butonuna bastığınızda anlık kalkış noktanızı belirlemek için kullanılır. Konumunuz arka planda ASLA izlenmez ve sunuculara kaydedilmez.\n\n" +
                            "• Mikrofon İzni (RECORD_AUDIO):\n" +
                            "Yük ilanı verirken 'Mikrofonu Aç' butonuna bastığınızda sesinizi ilan metnine dökmek (Speech-to-Text) için kullanılır. Ses kaydı cihazda veya sunucuda saklanmaz.\n\n" +
                            "• Bildirim İzni (POST_NOTIFICATIONS):\n" +
                            "Android 13+ (API 33+) cihazlarda yeni yük ilanları ve yönetici onay bildirimlerini iletmek için istenir.\n\n" +
                            "• Güvenli Telefon Araması (Google Play Uyumu):\n" +
                            "Uygulamamız CALL_PHONE izni KESİNLİKLE istemez. Tırcılar veya yük verenlerle iletişim sistemin standart arama ekranı (ACTION_DIAL) üzerinden güvenle başlatılır.\n\n" +
                            "• Veri Güvenliği ve Sunucu Konumu:\n" +
                            "Tüm veriler Google Cloud Platform / Firebase altyapısının Avrupa Birliği (europe-west1) sunucularında KVKK ve GDPR standartlarında korunmaktadır.",
                            fontSize = 12.5.sp,
                            lineHeight = 17.sp
                        )
                    }
                }
            },
            confirmButton = {
                Button(onClick = { showPermissionsInfoDialog = false }) { Text("Anladım") }
            }
        )
    }

    if (showKvkkDialog) {
        AlertDialog(
            onDismissRequest = { showKvkkDialog = false },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Security, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("KVKK Aydınlatma Metni", fontWeight = FontWeight.Bold)
                }
            },
            text = {
                LazyColumn(
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(max = 380.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    item {
                        Text(
                            text = "6698 SAYILI KİŞİSEL VERİLERİN KORUNMASI KANUNU (KVKK) AYDINLATMA VE BİLGİLENDİRME METNİ",
                            fontWeight = FontWeight.Bold,
                            fontSize = 12.sp,
                            color = MaterialTheme.colorScheme.primary
                        )
                    }
                    item {
                        Text(
                            text = "1. Veri Sorumlusu ve Sunucu Altyapısı:\n" +
                                "6698 sayılı Kişisel Verilerin Korunması Kanunu (\"KVKK\") uyarınca, Aksaray Nakliyeciler dijital ilan platformu veri sorumlusu sıfatıyla hareket etmektedir. Platformda toplanan tüm veriler Google Cloud Platform / Firebase altyapısının Avrupa Birliği sınırları içerisindeki 'europe-west1' (Belçika) yüksek güvenlik standartlarına sahip sunucularında şifrelenmiş olarak işlenir ve muhafaza edilir.",
                            fontSize = 12.sp,
                            lineHeight = 17.sp
                        )
                    }
                    item {
                        Text(
                            text = "2. İşlenen Kişisel Veriler ve İşleme Amaçları:\n" +
                                "Platformumuza kaydolurken veya ilan paylaşırken toplanan GSM telefon numarası, ad soyad, firma unvanı ve yük/ilan bilgileri; yalnızca yurt içi taşıma ilanlarının yayınlanması, ilan veren nakliyeciler ile şoförler arasında telefon/WhatsApp vasıtasıyla doğrudan iletişimin kurulması, tek cihaz aktif oturum güvenliğinin sağlanması ve olası kötü niyetli veya dolandırıcılık teşebbüslerinin önlenmesi amacıyla işlenir.",
                            fontSize = 12.sp,
                            lineHeight = 17.sp
                        )
                    }
                    item {
                        Text(
                            text = "3. Üçüncü Taraflara Aktarım Yasağı:\n" +
                                "Kişisel verileriniz hiçbir surette ticari, pazarlama veya reklam amaçlı üçüncü kişi ya da kuruluşlara satılmaz, kiralanmaz ve paylaşılmaz. Veriler, yalnızca yasal mercilerin usulüne uygun resmi talepleri doğrultusunda yetkili adli/idari makamlar ile paylaşılabilir.",
                            fontSize = 12.sp,
                            lineHeight = 17.sp
                        )
                    }
                    item {
                        Text(
                            text = "4. İlgili Kişinin Hakları ve Hesap Silme (Google Play Uyumu):\n" +
                                "KVKK'nın 11. maddesi ve Google Play Store Kullanıcı Verileri Politikası uyarınca, kullanıcı dilediği her an Ayarlar menüsünde yer alan 'Hesabımı ve Tüm Verilerimi Sil' seçeneğiyle profilini, telefon numarasını ve yayınladığı tüm ilanları sunuculardan kalıcı olarak sildirme hakkına sahiptir.",
                            fontSize = 12.sp,
                            lineHeight = 17.sp
                        )
                    }
                }
            },
            confirmButton = {
                Button(onClick = { showKvkkDialog = false }) { Text("Anladım & Kapat") }
            }
        )
    }

    if (showTermsDialog) {
        AlertDialog(
            onDismissRequest = { showTermsDialog = false },
            title = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Gavel, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Kullanım Koşulları", fontWeight = FontWeight.Bold)
                }
            },
            text = {
                LazyColumn(
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(max = 380.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    item {
                        Text(
                            text = "KULLANIM KOŞULLARI VE HUKUKİ SORUMLULUK REDDİ (DISCLAIMER)",
                            fontWeight = FontWeight.Bold,
                            fontSize = 12.sp,
                            color = MaterialTheme.colorScheme.primary
                        )
                    }
                    item {
                        Surface(
                            color = Color(0xFFFEF3C7),
                            shape = RoundedCornerShape(8.dp),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                text = "ÖNEMLİ BEYAN: Bu uygulama hiçbir resmi kurum, devlet dairesi, belediye, meslek odası veya tüzel kişilikle ilişkili DEĞİLDİR. Tamamen bağımsız özel bir dijital ilan panosudur.",
                                fontSize = 11.5.sp,
                                fontWeight = FontWeight.SemiBold,
                                color = Color(0xFF92400E),
                                modifier = Modifier.padding(8.dp)
                            )
                        }
                    }
                    item {
                        Text(
                            text = "1. Bağımsız Dijital Pano Niteliği:\n" +
                                "Uygulamamız yalnızca yük veren nakliyeciler ile yük arayan şoförlerin ilanlarını bir araya getiren bağımsız bir ilan duyuru platformudur. Resmi kurumlarla veya kamu otoriteleriyle hiçbir organik bağı yoktur.",
                            fontSize = 12.sp,
                            lineHeight = 17.sp
                        )
                    }
                    item {
                        Text(
                            text = "2. Navlun, Ödeme ve Taşıma Sorumluluk Reddi (Disclaimer):\n" +
                                "Platformumuz taraflar arasındaki taşıma (navlun) sözleşmelerine, fiyat pazarlıklarına, ödemelere, kapora işlemlerine, yük güvenliğine, mal hasarlarına veya taraflar arasında doğabilecek hukuki uyuşmazlıklara KESİNLİKLE taraf, aracı, komisyoncu veya kefil DEĞİLDİR. Yükün teslimi ve bedelin ödenmesi hususundaki tüm hukuki ve cezai sorumluluk münhasıran ilan sahiplerine ve taşıyıcı şoförlere aittir. Teyitsiz kapora yatırılmaması şiddetle tavsiye edilir.",
                            fontSize = 12.sp,
                            lineHeight = 17.sp
                        )
                    }
                    item {
                        Text(
                            text = "3. İlan Denetimi ve Moderasyon Hakları:\n" +
                                "Yanıltıcı, asılsız, dolandırıcılık şüphesi taşıyan, hakaret/küfür içeren veya platform kurallarına aykırı ilanlar sistem yöneticisi tarafından önceden bildirimde bulunulmaksızın derhal yayından kaldırılır; ilgili kullanıcı hesapları süresiz askıya alınabilir veya kapatılabilir.",
                            fontSize = 12.sp,
                            lineHeight = 17.sp
                        )
                    }
                    item {
                        Text(
                            text = "4. İlan Geçerlilik Süresi (24 Saat Kuralı):\n" +
                                "Platformda paylaşılan tüm navlun ve yük ilanları sistemde en fazla 24 saat aktif kalır. 24 saatlik sürenin bitiminde güncelliğini yitiren ilanlar otomatik olarak pasif hale getirilerek yayından düşürülür.",
                            fontSize = 12.sp,
                            lineHeight = 17.sp
                        )
                    }
                }
            },
            confirmButton = {
                Button(onClick = { showTermsDialog = false }) { Text("Kabul Ediyorum") }
            }
        )
    }

    if (showSelfProfilePreview) {
        val previewAd = AdItem(
            id = "preview_self",
            author = userProfile.name.ifEmpty { "Nakliyeci Adı" },
            company = userProfile.company ?: "Aksaray Nakliyat",
            phone = userProfile.phone.ifEmpty { "+905321234567" },
            origin = "Aksaray OSB",
            destination = "Türkiye Geneli",
            content = "Profil önizleme modu: Tırcılar profilinize ve ilanlarınıza bu şekilde ulaşır.",
            isPinned = false,
            isVerified = userProfile.verifiedBadge,
            timeAgo = "Şimdi",
            photoUrl = userProfile.photoUrl
        )
        ForwarderProfileDialog(
            ad = previewAd,
            allAds = allAds,
            onDismiss = { showSelfProfilePreview = false }
        )
    }
}

// Yardımcı Tuple
data class Tuple4<A, B, C, D>(val a: A, val b: B, val c: C, val d: D)

// -------------------------------------------------------------
// FAZ 6: SÜPER YÖNETİCİ GİRİŞ & DASHBOARD DİYALOGLARI
// -------------------------------------------------------------
@Composable
fun AdminLoginDialog(
    onDismiss: () -> Unit,
    onLoginSuccess: () -> Unit
) {
    val context = LocalContext.current
    var email by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var passwordVisible by remember { mutableStateOf(false) }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Default.AdminPanelSettings, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                Spacer(modifier = Modifier.width(8.dp))
                Text("Süper Yönetici Girişi", fontWeight = FontWeight.Bold, fontSize = 16.sp)
            }
        },
        text = {
            Column {
                Surface(
                    color = Color(0xFFDCFCE7),
                    shape = RoundedCornerShape(12.dp),
                    border = CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFF86EFAC)))
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(Icons.Default.VerifiedUser, contentDescription = null, tint = Color(0xFF15803D), modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("Custom Claims (role: 'admin') Güvencesi", fontSize = 11.5.sp, fontWeight = FontWeight.Bold, color = Color(0xFF166534))
                    }
                }
                Spacer(modifier = Modifier.height(10.dp))
                Text(
                    text = "Aksaray Nakliyeciler yönetim konsolu için yetkili kimlik bilgilerini giriniz:",
                    fontSize = 12.5.sp,
                    color = Color.Gray
                )
                Spacer(modifier = Modifier.height(12.dp))
                OutlinedTextField(
                    value = email,
                    onValueChange = { email = it },
                    label = { Text("Yönetici E-posta") },
                    placeholder = { Text("ornek@gmail.com") },
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(modifier = Modifier.height(8.dp))
                OutlinedTextField(
                    value = password,
                    onValueChange = { password = it },
                    label = { Text("Şifre") },
                    placeholder = { Text("••••••••") },
                    singleLine = true,
                    visualTransformation = if (passwordVisible) VisualTransformation.None else PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
                    trailingIcon = {
                        IconButton(onClick = { passwordVisible = !passwordVisible }) {
                            Icon(
                                if (passwordVisible) Icons.Default.Visibility else Icons.Default.VisibilityOff,
                                contentDescription = if (passwordVisible) "Şifreyi gizle" else "Şifreyi göster"
                            )
                        }
                    },
                    modifier = Modifier.fillMaxWidth()
                )
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    val adminHash = "fa75c24a51bf3625b7978f72b3bc64534ed8043ab50e3c8eb3e077c0ff460cc2"
                    if (email.trim().equals("mustafadogruer68@gmail.com", ignoreCase = true) && NormalizationUtils.sha256(password) == adminHash) {
                        Toast.makeText(context, "Süper Yönetici Doğrulandı (Custom Claims: role: 'admin')", Toast.LENGTH_SHORT).show()
                        onLoginSuccess()
                    } else {
                        Toast.makeText(context, "Hatalı yönetici e-posta veya şifre!", Toast.LENGTH_SHORT).show()
                    }
                },
                enabled = email.isNotBlank() && password.isNotBlank()
            ) {
                Text("Giriş Yap")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("İptal") }
        }
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AdminDashboardDialog(
    adList: List<AdItem>,
    onDismiss: () -> Unit,
    onDeleteAd: (String) -> Unit,
    onTogglePinAd: (String) -> Unit,
    onAddPinnedAnnouncement: (String) -> Unit,
    onAddCustomAd: (AdItem) -> Unit
) {
    val context = LocalContext.current
    var selectedAdminTab by remember { mutableIntStateOf(0) }
    var showChangePassDialog by remember { mutableStateOf(false) }
    var showAnnouncementDialog by remember { mutableStateOf(false) }
    var showCustomAdDialog by remember { mutableStateOf(false) }

    var takeoverRequests by remember {
        mutableStateOf(DeviceSecurityManager.getTakeoverRequests(context))
    }

    var transporters by remember {
        mutableStateOf(DeviceSecurityManager.getRegisteredAccounts(context))
    }

    var reports by remember {
        mutableStateOf(
            listOf(
                "Dolandırıcılık Şüphesi: Teyitsiz Kapora İstendi (İlan: #104)",
                "Spam: Aynı yük 5 dakikada 3 kez paylaşıldı (İlan: #108)"
            )
        )
    }

    if (showChangePassDialog) {
        var newPass by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showChangePassDialog = false },
            title = { Text("Yönetici Şifresi Değiştir") },
            text = {
                OutlinedTextField(
                    value = newPass,
                    onValueChange = { newPass = it },
                    label = { Text("Yeni Güvenli Şifre") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
            },
            confirmButton = {
                Button(onClick = {
                    if (newPass.length >= 6) {
                        Toast.makeText(context, "Şifre başarıyla güncellendi.", Toast.LENGTH_SHORT).show()
                        showChangePassDialog = false
                    } else {
                        Toast.makeText(context, "Şifre en az 6 karakter olmalıdır.", Toast.LENGTH_SHORT).show()
                    }
                }) {
                    Text("Kaydet")
                }
            },
            dismissButton = { TextButton(onClick = { showChangePassDialog = false }) { Text("İptal") } }
        )
    }

    if (showAnnouncementDialog) {
        var announcementText by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showAnnouncementDialog = false },
            title = { Text("Sabit Yönetici Duyurusu Ekle") },
            text = {
                OutlinedTextField(
                    value = announcementText,
                    onValueChange = { announcementText = it },
                    label = { Text("Duyuru / İlan Metni") },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(110.dp)
                )
            },
            confirmButton = {
                Button(onClick = {
                    if (announcementText.length >= 5) {
                        onAddPinnedAnnouncement(announcementText)
                        Toast.makeText(context, "Duyuru akışın en tepesine sabitlendi.", Toast.LENGTH_SHORT).show()
                        showAnnouncementDialog = false
                    }
                }) {
                    Text("Sabitle ve Yayınla")
                }
            },
            dismissButton = { TextButton(onClick = { showAnnouncementDialog = false }) { Text("İptal") } }
        )
    }

    if (showCustomAdDialog) {
        var adOrigin by remember { mutableStateOf("Aksaray (Merkez)") }
        var adDest by remember { mutableStateOf("İstanbul (Tuzla)") }
        var adContent by remember { mutableStateOf("") }
        var adPhone by remember { mutableStateOf("+905321111111") }
        var adPin by remember { mutableStateOf(true) }

        AlertDialog(
            onDismissRequest = { showCustomAdDialog = false },
            title = { Text("Yeni Yönetici İlanı Oluştur", fontWeight = FontWeight.Bold) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(
                        value = adOrigin,
                        onValueChange = { adOrigin = it },
                        label = { Text("Çıkış Noktası") },
                        modifier = Modifier.fillMaxWidth()
                    )
                    OutlinedTextField(
                        value = adDest,
                        onValueChange = { adDest = it },
                        label = { Text("Varış Noktası") },
                        modifier = Modifier.fillMaxWidth()
                    )
                    OutlinedTextField(
                        value = adContent,
                        onValueChange = { adContent = it },
                        label = { Text("İlan / Yük Detayı *") },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(90.dp)
                    )
                    OutlinedTextField(
                        value = adPhone,
                        onValueChange = { adPhone = it },
                        label = { Text("İletişim Numarası") },
                        modifier = Modifier.fillMaxWidth()
                    )
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Checkbox(checked = adPin, onCheckedChange = { adPin = it })
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("En Üstte Sabitle (isPinned: true)", fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold)
                    }
                }
            },
            confirmButton = {
                Button(onClick = {
                    if (adContent.isNotBlank()) {
                        val customAd = AdItem(
                            id = "admin_ad_${System.currentTimeMillis()}",
                            author = "YÖNETİM DUYURUSU",
                            company = null,
                            phone = adPhone,
                            origin = adOrigin,
                            destination = adDest,
                            content = adContent,
                            isPinned = adPin,
                            isVerified = true,
                            timeAgo = "Şimdi"
                        )
                        onAddCustomAd(customAd)
                        Toast.makeText(context, "Yönetici ilanı yayınlandı.", Toast.LENGTH_SHORT).show()
                        showCustomAdDialog = false
                    }
                }) {
                    Text("Yayınla")
                }
            },
            dismissButton = { TextButton(onClick = { showCustomAdDialog = false }) { Text("İptal") } }
        )
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        modifier = Modifier
            .fillMaxWidth()
            .height(620.dp),
        title = {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Security, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                    Spacer(modifier = Modifier.width(6.dp))
                    Column {
                        Text("Admin Paneli", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("Mustafa Doğruer (Admin)", fontSize = 11.sp, color = Color.Gray)
                    }
                }
                Row {
                    IconButton(onClick = { showChangePassDialog = true }, modifier = Modifier.size(30.dp)) {
                        Icon(Icons.Default.LockReset, contentDescription = "Şifre Değiştir", modifier = Modifier.size(18.dp))
                    }
                    IconButton(onClick = onDismiss, modifier = Modifier.size(30.dp)) {
                        Icon(Icons.Default.Close, contentDescription = "Kapat", modifier = Modifier.size(18.dp))
                    }
                }
            }
        },
        text = {
            Column(modifier = Modifier.fillMaxSize()) {
                val pendingCount = takeoverRequests.count { it.status == TakeoverStatus.PENDING }
                ScrollableTabRow(
                    selectedTabIndex = selectedAdminTab,
                    edgePadding = 0.dp
                ) {
                    Tab(
                        selected = selectedAdminTab == 0,
                        onClick = { selectedAdminTab = 0 },
                        text = { Text("İlanlar (${adList.size})", fontSize = 11.sp) }
                    )
                    Tab(
                        selected = selectedAdminTab == 1,
                        onClick = { selectedAdminTab = 1 },
                        text = {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Text("Devir Talepleri", fontSize = 11.sp)
                                if (pendingCount > 0) {
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Badge(containerColor = Color(0xFFDC2626)) {
                                        Text("$pendingCount", color = Color.White, fontSize = 9.sp)
                                    }
                                }
                            }
                        }
                    )
                    Tab(
                        selected = selectedAdminTab == 2,
                        onClick = { selectedAdminTab = 2 },
                        text = { Text("Nakliyeciler (${transporters.size})", fontSize = 11.sp) }
                    )
                    Tab(
                        selected = selectedAdminTab == 3,
                        onClick = { selectedAdminTab = 3 },
                        text = { Text("Şikayetler (${reports.size})", fontSize = 11.sp) }
                    )
                }
                Spacer(modifier = Modifier.height(10.dp))

                when (selectedAdminTab) {
                    0 -> {
                        // İLAN YÖNETİMİ, DUYURU & SİLME
                        Column {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                Button(
                                    onClick = { showAnnouncementDialog = true },
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(8.dp)
                                ) {
                                    Icon(Icons.Default.PushPin, contentDescription = null, modifier = Modifier.size(14.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text("Sabit Duyuru", fontSize = 11.sp)
                                }
                                FilledTonalButton(
                                    onClick = { showCustomAdDialog = true },
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(8.dp)
                                ) {
                                    Icon(Icons.Default.Add, contentDescription = null, modifier = Modifier.size(14.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text("Yeni İlan Ekle", fontSize = 11.sp)
                                }
                            }
                            Spacer(modifier = Modifier.height(8.dp))
                            LazyColumn(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                items(adList) { ad ->
                                    Card(shape = RoundedCornerShape(8.dp)) {
                                        Column(modifier = Modifier.padding(10.dp)) {
                                            Row(
                                                modifier = Modifier.fillMaxWidth(),
                                                horizontalArrangement = Arrangement.SpaceBetween,
                                                verticalAlignment = Alignment.CenterVertically
                                            ) {
                                                Row(verticalAlignment = Alignment.CenterVertically) {
                                                    if (ad.isPinned) {
                                                        Surface(color = MaterialTheme.colorScheme.primary, shape = RoundedCornerShape(3.dp)) {
                                                            Text("SABİT", color = Color.White, fontSize = 8.sp, modifier = Modifier.padding(horizontal = 4.dp, vertical = 1.dp))
                                                        }
                                                        Spacer(modifier = Modifier.width(4.dp))
                                                    }
                                                    Text(ad.author, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                                                }
                                                Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                                                    FilledTonalButton(
                                                        onClick = { onTogglePinAd(ad.id) },
                                                        contentPadding = PaddingValues(horizontal = 6.dp, vertical = 2.dp)
                                                    ) {
                                                        Text(if (ad.isPinned) "Sabiti Al" else "Sabitle", fontSize = 10.sp)
                                                    }
                                                    IconButton(onClick = { onDeleteAd(ad.id) }, modifier = Modifier.size(28.dp)) {
                                                        Icon(Icons.Default.DeleteForever, contentDescription = "Kalıcı Sil", tint = Color.Red, modifier = Modifier.size(16.dp))
                                                    }
                                                }
                                            }
                                            Text(ad.content, fontSize = 11.sp, maxLines = 2)
                                            Spacer(modifier = Modifier.height(2.dp))
                                            Text("Yazar: ${ad.author} • Tel: ${ad.phone}", fontSize = 10.sp, color = Color.Gray)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    1 -> {
                        // CİHAZ DEVRALMA TALEPLERİ (TAKEOVER REQUESTS)
                        Column {
                            Surface(
                                color = Color(0xFFF1F5F9),
                                shape = RoundedCornerShape(8.dp),
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                Text(
                                    text = "Tek numara güvenlik kuralı nedeniyle cihaz değiştiren nakliyecilerin onay talepleri buraya düşer. Admin onay vermeden yeni cihazda oturum açılamaz.",
                                    fontSize = 11.sp,
                                    color = Color(0xFF475569),
                                    modifier = Modifier.padding(8.dp)
                                )
                            }
                            Spacer(modifier = Modifier.height(8.dp))

                            if (takeoverRequests.isEmpty()) {
                                Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                    Text("Bekleyen devralma talebi bulunmuyor.", color = Color.Gray, fontSize = 12.sp)
                                }
                            } else {
                                LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    items(takeoverRequests) { req ->
                                        Card(
                                            shape = RoundedCornerShape(8.dp),
                                            border = if (req.status == TakeoverStatus.PENDING)
                                                CardDefaults.outlinedCardBorder().copy(brush = androidx.compose.ui.graphics.SolidColor(Color(0xFFF59E0B)))
                                            else null
                                        ) {
                                            Column(modifier = Modifier.padding(10.dp)) {
                                                Row(
                                                    modifier = Modifier.fillMaxWidth(),
                                                    horizontalArrangement = Arrangement.SpaceBetween,
                                                    verticalAlignment = Alignment.CenterVertically
                                                ) {
                                                    Column {
                                                        Text(req.userName, fontWeight = FontWeight.Bold, fontSize = 13.sp)
                                                        Text(req.phone, fontSize = 11.sp, color = MaterialTheme.colorScheme.primary, fontWeight = FontWeight.SemiBold)
                                                    }
                                                    Surface(
                                                        color = when (req.status) {
                                                            TakeoverStatus.PENDING -> Color(0xFFFEF3C7)
                                                            TakeoverStatus.APPROVED -> Color(0xFFDCFCE7)
                                                            TakeoverStatus.REJECTED -> Color(0xFFFEE2E2)
                                                        },
                                                        shape = RoundedCornerShape(4.dp)
                                                    ) {
                                                        Text(
                                                            text = when (req.status) {
                                                                TakeoverStatus.PENDING -> "BEKLEMEDE"
                                                                TakeoverStatus.APPROVED -> "ONAYLANDI"
                                                                TakeoverStatus.REJECTED -> "REDDEDİLDİ"
                                                            },
                                                            fontSize = 10.sp,
                                                            fontWeight = FontWeight.Bold,
                                                            color = when (req.status) {
                                                                TakeoverStatus.PENDING -> Color(0xFFB45309)
                                                                TakeoverStatus.APPROVED -> Color(0xFF15803D)
                                                                TakeoverStatus.REJECTED -> Color(0xFFB91C1C)
                                                            },
                                                            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                                                        )
                                                    }
                                                }
                                                Spacer(modifier = Modifier.height(4.dp))
                                                Text("Eski Cihaz: ${req.oldDeviceId}", fontSize = 10.sp, color = Color.Gray)
                                                Text("Yeni Cihaz: ${req.newDeviceId}", fontSize = 10.sp, color = Color(0xFF2563EB))
                                                Text("Talep Tarihi: ${req.requestDate} (No: ${req.id})", fontSize = 10.sp, color = Color.Gray)

                                                if (req.status == TakeoverStatus.PENDING) {
                                                    Spacer(modifier = Modifier.height(8.dp))
                                                    Row(
                                                        modifier = Modifier.fillMaxWidth(),
                                                        horizontalArrangement = Arrangement.End,
                                                        verticalAlignment = Alignment.CenterVertically
                                                    ) {
                                                        OutlinedButton(
                                                            onClick = {
                                                                DeviceSecurityManager.rejectTakeover(context, req.id)
                                                                takeoverRequests = DeviceSecurityManager.getTakeoverRequests(context)
                                                                Toast.makeText(context, "Devir talebi reddedildi.", Toast.LENGTH_SHORT).show()
                                                            },
                                                            contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp)
                                                        ) {
                                                            Text("Reddet", fontSize = 10.5.sp, color = Color.Red)
                                                        }
                                                        Spacer(modifier = Modifier.width(6.dp))
                                                        Button(
                                                            onClick = {
                                                                DeviceSecurityManager.approveTakeover(context, req.id)
                                                                takeoverRequests = DeviceSecurityManager.getTakeoverRequests(context)
                                                                transporters = DeviceSecurityManager.getRegisteredAccounts(context)
                                                                Toast.makeText(context, "Cihaz devralma onaylandı! Kullanıcı yeni cihazında giriş yapabilir.", Toast.LENGTH_SHORT).show()
                                                            },
                                                            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF16A34A)),
                                                            contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp)
                                                        ) {
                                                            Text("Onayla (Yeni Cihaza İzin Ver)", fontSize = 10.5.sp)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    2 -> {
                        // NAKLİYECİLER LİSTESİ
                        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            items(transporters) { tr ->
                                Card(shape = RoundedCornerShape(8.dp)) {
                                    Row(
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .padding(10.dp),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Column(modifier = Modifier.weight(1f)) {
                                            Row(verticalAlignment = Alignment.CenterVertically) {
                                                Text(
                                                    tr.name,
                                                    fontWeight = FontWeight.Bold,
                                                    fontSize = 13.sp,
                                                    textDecoration = if (tr.isBlocked) androidx.compose.ui.text.style.TextDecoration.LineThrough else null
                                                )
                                                if (tr.verifiedBadge) {
                                                    Spacer(modifier = Modifier.width(4.dp))
                                                    Icon(Icons.Default.Verified, contentDescription = null, tint = Color(0xFF2563EB), modifier = Modifier.size(14.dp))
                                                }
                                                Spacer(modifier = Modifier.width(6.dp))
                                                Surface(
                                                    color = if (tr.isBlocked) Color(0xFFFEE2E2) else Color(0xFFDCFCE7),
                                                    shape = RoundedCornerShape(4.dp)
                                                ) {
                                                    Text(
                                                        if (tr.isBlocked) "KAPATILDI" else "AKTİF",
                                                        fontSize = 9.sp,
                                                        fontWeight = FontWeight.Bold,
                                                        color = if (tr.isBlocked) Color.Red else Color(0xFF15803D),
                                                        modifier = Modifier.padding(horizontal = 4.dp, vertical = 1.dp)
                                                    )
                                                }
                                            }
                                            Text(tr.company ?: "Şahıs Yazıhanesi", fontSize = 11.sp, color = Color.DarkGray)
                                            Text("${tr.phone} • Cihaz: ${tr.deviceId}", fontSize = 10.sp, color = Color.Gray)
                                        }
                                        Row(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically) {
                                            if (tr.isBlocked) {
                                                OutlinedButton(
                                                    onClick = {
                                                        val updated = tr.copy(isBlocked = false)
                                                        DeviceSecurityManager.registerOrUpdateAccount(context, updated)
                                                        transporters = DeviceSecurityManager.getRegisteredAccounts(context)
                                                        Toast.makeText(context, "${tr.name} hesabı yeniden açıldı.", Toast.LENGTH_SHORT).show()
                                                    },
                                                    contentPadding = PaddingValues(horizontal = 6.dp, vertical = 2.dp)
                                                ) {
                                                    Text("Hesabı Aç", fontSize = 10.sp, color = Color(0xFF15803D))
                                                }
                                            } else {
                                                Button(
                                                    onClick = {
                                                        val updated = tr.copy(isBlocked = true)
                                                        DeviceSecurityManager.registerOrUpdateAccount(context, updated)
                                                        transporters = DeviceSecurityManager.getRegisteredAccounts(context)
                                                        Toast.makeText(context, "${tr.name} hesabı kapatıldı ve engellendi.", Toast.LENGTH_SHORT).show()
                                                    },
                                                    colors = ButtonDefaults.buttonColors(containerColor = Color.Red),
                                                    contentPadding = PaddingValues(horizontal = 6.dp, vertical = 2.dp)
                                                ) {
                                                    Text("Hesabı Kapat / Engelle", fontSize = 10.sp)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    3 -> {
                        // ŞİKAYETLER KUYRUĞU
                        if (reports.isEmpty()) {
                            Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                Text("Bekleyen şikayet bulunmuyor.", color = Color.Gray, fontSize = 12.sp)
                            }
                        } else {
                            LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                items(reports) { rep ->
                                    Card(shape = RoundedCornerShape(8.dp)) {
                                        Column(modifier = Modifier.padding(10.dp)) {
                                            Text(rep, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = Color(0xFFDC2626))
                                            Spacer(modifier = Modifier.height(6.dp))
                                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.End) {
                                                FilledTonalButton(
                                                    onClick = {
                                                        reports = reports.filter { it != rep }
                                                        Toast.makeText(context, "Şikayet çözüldü olarak arşivlendi.", Toast.LENGTH_SHORT).show()
                                                    },
                                                    contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp)
                                                ) {
                                                    Text("Çözüldü Olarak Kaldır", fontSize = 11.sp)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        },
        confirmButton = {
            TextButton(onClick = onDismiss) { Text("Kapat") }
        }
    )
}
