package com.lamhah.academy.lite

import android.annotation.SuppressLint
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.net.Uri
import android.os.Bundle
import android.os.Environment
import android.view.View
import android.view.ViewGroup
import android.webkit.*
import android.widget.FrameLayout
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.*
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

private const val ACADEMY_URL = "https://lamhaacademy.web.app/"
private const val SUPABASE_REST = "https://ebsnhvrdabbvtcmzenqo.supabase.co/rest/v1"
private const val SUPABASE_ANON =
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVic25odnJkYWJidnRjbXplbnFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MjU1NjIsImV4cCI6MjExMjQwMTU2Mn0.sRicYHJzTPWZcpNn-H1YbtQ6jKxBj-mNsovsfFz5yy8"

// Official Lamhah Medical Luxury Palette
private val ObsidianNavy = Color(0xFF040D1A)
private val DeepNavy = Color(0xFF0A1D38)
private val RoyalBlue = Color(0xFF133A70)
private val AccentBlue = Color(0xFF2475B9)
private val LuxuryGold = Color(0xFFE6B84C)
private val SoftGold = Color(0xFFF6DE9D)
private val ClinicalWhite = Color(0xFFF7F9FC)
private val CardWhite = Color(0xFFFFFFFF)

private val DarkScheme = darkColorScheme(
    primary = LuxuryGold,
    onPrimary = ObsidianNavy,
    secondary = AccentBlue,
    background = ObsidianNavy,
    surface = DeepNavy,
    surfaceVariant = Color(0xFF12284A),
    onBackground = Color.White,
    onSurface = Color.White,
    onSurfaceVariant = Color(0xFFCBD5E1),
    outline = Color(0x44E6B84C)
)

private val LightScheme = lightColorScheme(
    primary = RoyalBlue,
    onPrimary = Color.White,
    secondary = LuxuryGold,
    background = ClinicalWhite,
    surface = CardWhite,
    surfaceVariant = Color(0xFFEAF0F8),
    onBackground = ObsidianNavy,
    onSurface = ObsidianNavy,
    onSurfaceVariant = Color(0xFF475569),
    outline = Color(0x55133A70)
)

data class LiveUserProfile(
    val name: String = "زائر أكاديمية لمحة",
    val role: String = "guest",
    val staffRoleName: String? = null,
    val permissions: Set<String> = emptySet()
)

data class BentoItem(
    val title: String,
    val subtitle: String,
    val icon: ImageVector,
    val accent: Color,
    val sectionKey: String = "home",
    val matchKeyword: String = "",
    val openDrawer: Boolean = false
)

class MainActivity : ComponentActivity() {

    private var filePathCallback: ValueCallback<Array<Uri>>? = null
    private var fullscreenView: View? = null
    private var fullscreenCallback: WebChromeClient.CustomViewCallback? = null
    private lateinit var persistentWebView: WebView

    companion object {
        private const val FILE_CHOOSER_REQ = 2001
        private val ALLOWED_HOSTS = listOf(
            "lamhaacademy.web.app", "firebaseapp.com", "supabase.co",
            "youtube.com", "youtu.be", "youtube-nocookie.com",
            "gstatic.com", "googleapis.com"
        )
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        persistentWebView = WebView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setLayerType(View.LAYER_TYPE_HARDWARE, null)
            settings.apply {
                javaScriptEnabled = true
                domStorageEnabled = true
                databaseEnabled = true
                mediaPlaybackRequiresUserGesture = false
                allowFileAccess = true
                allowContentAccess = true
                useWideViewPort = true
                loadWithOverviewMode = true
                mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
            }
            CookieManager.getInstance().setAcceptCookie(true)
            CookieManager.getInstance().setAcceptThirdPartyCookies(this, true)
            setDownloadListener { url, userAgent, contentDisposition, mimetype, _ ->
                try {
                    val req = DownloadManager.Request(Uri.parse(url)).apply {
                        setMimeType(mimetype)
                        addRequestHeader("User-Agent", userAgent)
                        setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                        setDestinationInExternalPublicDir(
                            Environment.DIRECTORY_DOWNLOADS,
                            URLUtil.guessFileName(url, contentDisposition, mimetype)
                        )
                    }
                    (getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager).enqueue(req)
                    Toast.makeText(this@MainActivity, "بدأ تنزيل الملف…", Toast.LENGTH_SHORT).show()
                } catch (_: Exception) {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                }
            }
            webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(view: WebView, req: WebResourceRequest): Boolean {
                    val host = req.url.host?.lowercase() ?: return false
                    if (ALLOWED_HOSTS.any { host == it || host.endsWith(".$it") }) return false
                    return try {
                        startActivity(Intent(Intent.ACTION_VIEW, req.url))
                        true
                    } catch (_: Exception) { false }
                }
            }
            webChromeClient = object : WebChromeClient() {
                override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                    fullscreenView = view
                    fullscreenCallback = callback
                    requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                    (window.decorView as FrameLayout).addView(view)
                }

                override fun onHideCustomView() {
                    fullscreenView?.let { (window.decorView as FrameLayout).removeView(it) }
                    fullscreenView = null
                    fullscreenCallback?.onCustomViewHidden()
                    fullscreenCallback = null
                    requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
                }

                override fun onShowFileChooser(
                    webView: WebView,
                    callback: ValueCallback<Array<Uri>>,
                    params: FileChooserParams
                ): Boolean {
                    filePathCallback?.onReceiveValue(null)
                    filePathCallback = callback
                    return try {
                        startActivityForResult(params.createIntent(), FILE_CHOOSER_REQ)
                        true
                    } catch (_: Exception) {
                        filePathCallback = null
                        false
                    }
                }
            }
            loadUrl(ACADEMY_URL)
        }

        setContent {
            val prefs = remember { getSharedPreferences("lamhah_compose_prefs", Context.MODE_PRIVATE) }
            var isDark by remember { mutableStateOf(prefs.getBoolean("dark_mode", true)) }
            var showSplash by remember { mutableStateOf(true) }
            var showAcademyWeb by remember { mutableStateOf(false) }
            var showSettingsSheet by remember { mutableStateOf(false) }
            var userProfile by remember { mutableStateOf(LiveUserProfile()) }

            LaunchedEffect(Unit) {
                delay(2200L)
                showSplash = false
            }

            fun refreshUserFromSupabase() {
                val js = """
                    (function(){
                      try {
                        for (var i = 0; i < localStorage.length; i++) {
                          var k = localStorage.key(i);
                          if (k && k.indexOf('sb-') === 0 && k.indexOf('-auth-token') !== -1) {
                            var o = JSON.parse(localStorage.getItem(k) || '{}');
                            var tok = o.access_token || (o.currentSession && o.currentSession.access_token) || '';
                            var uid = (o.user && o.user.id) || (o.currentSession && o.currentSession.user && o.currentSession.user.id) || '';
                            if (tok && uid) return JSON.stringify({token: tok, uid: uid});
                          }
                        }
                      } catch(e) {}
                      return '';
                    })();
                """.trimIndent()
                persistentWebView.evaluateJavascript(js) { raw ->
                    val cleaned = raw?.trim()?.removeSurrounding("\"")?.replace("\\\"", "\"") ?: ""
                    if (cleaned.startsWith("{")) {
                        try {
                            val obj = JSONObject(cleaned)
                            val token = obj.optString("token")
                            val uid = obj.optString("uid")
                            if (token.isNotEmpty() && uid.isNotEmpty()) {
                                Thread {
                                    val fetched = fetchSupabaseProfile(uid, token)
                                    runOnUiThread { userProfile = fetched }
                                }.start()
                            }
                        } catch (_: Exception) {}
                    }
                }
            }

            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                MaterialTheme(colorScheme = if (isDark) DarkScheme else LightScheme) {
                    Box(Modifier.fillMaxSize()) {
                        LamhahMainScaffold(
                            isDark = isDark,
                            onToggleTheme = {
                                isDark = !isDark
                                prefs.edit().putBoolean("dark_mode", isDark).apply()
                            },
                            showAcademyWeb = showAcademyWeb,
                            onOpenAcademy = { showAcademyWeb = true },
                            onOpenHome = { showAcademyWeb = false },
                            onOpenSettings = { showSettingsSheet = true },
                            onDrawerOpening = { refreshUserFromSupabase() },
                            userProfile = userProfile,
                            webView = persistentWebView
                        )

                        if (showSettingsSheet) {
                            LamhahSettingsSheet(
                                isDark = isDark,
                                prefs = prefs,
                                webView = persistentWebView,
                                onToggleTheme = {
                                    isDark = it
                                    prefs.edit().putBoolean("dark_mode", it).apply()
                                },
                                onDismiss = { showSettingsSheet = false },
                                onLogoutDone = {
                                    userProfile = LiveUserProfile()
                                    showAcademyWeb = false
                                    showSettingsSheet = false
                                }
                            )
                        }

                        AnimatedVisibility(
                            visible = showSplash,
                            enter = fadeIn(),
                            exit = fadeOut(tween(550))
                        ) {
                            CinematicMedicalSplash()
                        }
                    }
                }
            }

            BackHandler(enabled = showAcademyWeb) {
                if (persistentWebView.canGoBack()) {
                    persistentWebView.goBack()
                } else {
                    showAcademyWeb = false
                }
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == FILE_CHOOSER_REQ) {
            val res = if (resultCode == RESULT_OK && data?.data != null) arrayOf(data.data!!) else null
            filePathCallback?.onReceiveValue(res)
            filePathCallback = null
        }
    }

    private fun fetchSupabaseProfile(uid: String, jwt: String): LiveUserProfile {
        var name = "مستخدم لمحة"
        var role = "student"
        var staffName: String? = null
        val perms = mutableSetOf<String>()

        fun get(path: String): String? = try {
            val conn = (URL("$SUPABASE_REST/$path").openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 5000
                readTimeout = 5000
                setRequestProperty("Authorization", "Bearer $jwt")
                setRequestProperty("apikey", SUPABASE_ANON)
            }
            if (conn.responseCode in 200..299) conn.inputStream.bufferedReader().readText() else null
        } catch (_: Exception) { null }

        try {
            get("profiles?id=eq.$uid&select=full_name,role")?.let { body ->
                val arr = JSONArray(body)
                if (arr.length() > 0) {
                    val o = arr.getJSONObject(0)
                    name = o.optString("full_name", name).ifBlank { name }
                    role = o.optString("role", "student").lowercase()
                }
            }
            get("staff_members?user_id=eq.$uid&is_active=eq.true&select=job_title,staff_roles(name,permissions)")?.let { body ->
                val arr = JSONArray(body)
                if (arr.length() > 0) {
                    val sm = arr.getJSONObject(0)
                    val sr = sm.optJSONObject("staff_roles")
                    if (sr != null) {
                        staffName = sr.optString("name", sm.optString("job_title", "موظف"))
                        val po = sr.optJSONObject("permissions")
                        if (po != null) {
                            val keys = po.keys()
                            while (keys.hasNext()) {
                                val k = keys.next()
                                if (po.optBoolean(k, false)) perms.add(k)
                            }
                        }
                        if (role != "admin") role = "staff"
                    }
                }
            }
        } catch (_: Exception) {}
        return LiveUserProfile(name, role, staffName, perms)
    }
}

private fun navigateToAcademySection(webView: WebView, sectionKey: String, keyword: String) {
    val safeKey = sectionKey.replace("'", "")
    val safeKw = keyword.replace("'", "")
    val js = """
        (function(){
          try {
            window.location.hash = '#/section/$safeKey';
            window.dispatchEvent(new CustomEvent('lamhah-navigate', { detail: { section: '$safeKey', keyword: '$safeKw' } }));
            if ('$safeKw'.length > 0) {
              var nodes = document.querySelectorAll('flt-semantics, [role="button"], button, a');
              for (var i = 0; i < nodes.length; i++) {
                var txt = (nodes[i].getAttribute('aria-label') || nodes[i].innerText || '').trim();
                if (txt.indexOf('$safeKw') !== -1) {
                  nodes[i].click();
                  break;
                }
              }
            }
          } catch(e) {}
        })();
    """.trimIndent()
    webView.evaluateJavascript(js, null)
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun LamhahMainScaffold(
    isDark: Boolean,
    onToggleTheme: () -> Unit,
    showAcademyWeb: Boolean,
    onOpenAcademy: () -> Unit,
    onOpenHome: () -> Unit,
    onOpenSettings: () -> Unit,
    onDrawerOpening: () -> Unit,
    userProfile: LiveUserProfile,
    webView: WebView
) {
    val drawerState = rememberDrawerState(DrawerValue.Closed)
    val scope = rememberCoroutineScope()

    ModalNavigationDrawer(
        drawerState = drawerState,
        drawerContent = {
            LamhahDrawerContent(
                profile = userProfile,
                onNavigateSection = { sectionKey, keyword ->
                    scope.launch { drawerState.close() }
                    onOpenAcademy()
                    navigateToAcademySection(webView, sectionKey, keyword)
                },
                onOpenSettings = {
                    scope.launch { drawerState.close() }
                    onOpenSettings()
                }
            )
        }
    ) {
        Scaffold(
            topBar = {
                TopAppBar(
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = MaterialTheme.colorScheme.surface,
                        titleContentColor = MaterialTheme.colorScheme.onSurface
                    ),
                    navigationIcon = {
                        IconButton(onClick = {
                            onDrawerOpening()
                            scope.launch { drawerState.open() }
                        }) {
                            Icon(Icons.Rounded.Menu, contentDescription = "القائمة", tint = MaterialTheme.colorScheme.primary)
                        }
                    },
                    title = {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Image(
                                painter = painterResource(R.drawable.ic_launcher),
                                contentDescription = "شعار لمحة",
                                modifier = Modifier.size(30.dp).clip(CircleShape)
                            )
                            Spacer(Modifier.width(10.dp))
                            Column {
                                Text("أكاديمية لمحة الطبية", fontSize = 15.sp, fontWeight = FontWeight.Bold, maxLines = 1)
                                Text(
                                    "منصة التعليم الطبي المتقدم",
                                    fontSize = 10.5.sp,
                                    color = if (isDark) SoftGold else RoyalBlue
                                )
                            }
                        }
                    },
                    actions = {
                        IconButton(onClick = onToggleTheme) {
                            Icon(
                                if (isDark) Icons.Rounded.LightMode else Icons.Rounded.DarkMode,
                                contentDescription = "المظهر",
                                tint = MaterialTheme.colorScheme.primary
                            )
                        }
                    }
                )
            },
            bottomBar = {
                NavigationBar(
                    containerColor = MaterialTheme.colorScheme.surface,
                    tonalElevation = 8.dp
                ) {
                    NavigationBarItem(
                        selected = !showAcademyWeb,
                        onClick = onOpenHome,
                        icon = { Icon(Icons.Rounded.Home, contentDescription = "الرئيسية") },
                        label = { Text("الرئيسية", fontSize = 11.sp) }
                    )
                    NavigationBarItem(
                        selected = showAcademyWeb,
                        onClick = onOpenAcademy,
                        icon = { Icon(Icons.Rounded.School, contentDescription = "الأكاديمية") },
                        label = { Text("الأكاديمية", fontSize = 11.sp) }
                    )
                    NavigationBarItem(
                        selected = false,
                        onClick = { if (webView.canGoBack()) webView.goBack() else onOpenHome() },
                        icon = { Icon(Icons.Rounded.ArrowBack, contentDescription = "رجوع") },
                        label = { Text("رجوع", fontSize = 11.sp) }
                    )
                    NavigationBarItem(
                        selected = false,
                        onClick = { webView.reload() },
                        icon = { Icon(Icons.Rounded.Refresh, contentDescription = "تحديث") },
                        label = { Text("تحديث", fontSize = 11.sp) }
                    )
                    NavigationBarItem(
                        selected = false,
                        onClick = onOpenSettings,
                        icon = { Icon(Icons.Rounded.Settings, contentDescription = "الإعدادات") },
                        label = { Text("الإعدادات", fontSize = 11.sp) }
                    )
                }
            }
        ) { padding ->
            Box(Modifier.fillMaxSize().padding(padding)) {
                // Keep persistent WebView ALWAYS mounted so zero reloads happen!
                AndroidView(
                    factory = { webView },
                    modifier = Modifier.fillMaxSize()
                )
                AnimatedVisibility(
                    visible = !showAcademyWeb,
                    enter = fadeIn(tween(220)),
                    exit = fadeOut(tween(220))
                ) {
                    NativeLuxuryMedicalHome(
                        isDark = isDark,
                        onOpenAcademy = onOpenAcademy,
                        onOpenSection = { sectionKey, keyword ->
                            onOpenAcademy()
                            navigateToAcademySection(webView, sectionKey, keyword)
                        },
                        onOpenDrawer = {
                            onDrawerOpening()
                            scope.launch { drawerState.open() }
                        }
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun NativeLuxuryMedicalHome(
    isDark: Boolean,
    onOpenAcademy: () -> Unit,
    onOpenSection: (String, String) -> Unit,
    onOpenDrawer: () -> Unit
) {
    val bentoItems = remember {
        listOf(
            BentoItem("الدورات الطبية", "تصفح الدورات ودوراتي", Icons.Rounded.School, Color(0xFF3B82F6), "courses", "الدورات"),
            BentoItem("الأطلس الطبي", "التشريح والصور التفاعلية", Icons.Rounded.Biotech, Color(0xFF10B981), "atlas", "الأطلس"),
            BentoItem("الحالات الطبية", "مناقشة الحالات السريرية", Icons.Rounded.MedicalServices, Color(0xFFEC4899), "medical_cases", "الحالات الطبية"),
            BentoItem("مكتبة المعرفة", "ملفات PDF ومراجع طبية", Icons.Rounded.MenuBook, Color(0xFFF59E0B), "library", "المكتبة"),
            BentoItem("المساعد الذكي", "الذكاء الاصطناعي الطبي", Icons.Rounded.AutoAwesome, Color(0xFF8B5CF6), "ai", "الذكي"),
            BentoItem("الجلسات المباشرة", "بث حي مع المدربين", Icons.Rounded.LiveTv, Color(0xFFEF4444), "live", "الجلسات المباشرة"),
            BentoItem("مجتمع لمحة", "تفاعل الطلاب والأطباء", Icons.Rounded.Forum, Color(0xFF06B6D4), "community", "المجتمع"),
            BentoItem("القائمة الذكية", "حسب دورك وصلاحياتك", Icons.Rounded.AdminPanelSettings, LuxuryGold, "drawer", "", openDrawer = true)
        )
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .padding(horizontal = 16.dp, vertical = 12.dp)
    ) {
        // Hero Welcome Card
        Surface(
            shape = RoundedCornerShape(24.dp),
            border = BorderStroke(1.2.dp, LuxuryGold),
            shadowElevation = 10.dp,
            modifier = Modifier.fillMaxWidth()
        ) {
            Column(
                modifier = Modifier
                    .background(
                        Brush.linearGradient(
                            colors = listOf(ObsidianNavy, RoyalBlue, Color(0xFF1B4D8E))
                        )
                    )
                    .padding(20.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Image(
                        painter = painterResource(R.drawable.ic_launcher),
                        contentDescription = "شعار لمحة",
                        modifier = Modifier
                            .size(56.dp)
                            .clip(CircleShape)
                            .border(1.5.dp, LuxuryGold, CircleShape)
                    )
                    Spacer(Modifier.width(14.dp))
                    Column {
                        Text(
                            "مرحباً بك في أكاديمية لمحة",
                            color = Color.White,
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold
                        )
                        Spacer(Modifier.height(2.dp))
                        Text(
                            "تعلّم اليوم… واصنع مستقبلك الطبي",
                            color = SoftGold,
                            fontSize = 12.5.sp
                        )
                    }
                }
                Spacer(Modifier.height(16.dp))
                Button(
                    onClick = onOpenAcademy,
                    colors = ButtonDefaults.buttonColors(
                        containerColor = LuxuryGold,
                        contentColor = ObsidianNavy
                    ),
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier.fillMaxWidth().height(48.dp)
                ) {
                    Icon(Icons.Rounded.RocketLaunch, contentDescription = null, modifier = Modifier.size(20.dp))
                    Spacer(Modifier.width(8.dp))
                    Text("دخول الأكاديمية المباشر", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                }
            }
        }

        Spacer(Modifier.height(16.dp))
        Text(
            "أقسام الأكاديمية الطبية",
            color = MaterialTheme.colorScheme.onBackground,
            fontWeight = FontWeight.Bold,
            fontSize = 15.sp,
            modifier = Modifier.padding(bottom = 10.dp)
        )

        LazyVerticalGrid(
            columns = GridCells.Fixed(2),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            modifier = Modifier.fillMaxSize()
        ) {
            items(bentoItems) { item ->
                ElevatedCard(
                    onClick = {
                        if (item.openDrawer) onOpenDrawer()
                        else onOpenSection(item.sectionKey, item.matchKeyword)
                    },
                    shape = RoundedCornerShape(20.dp),
                    colors = CardDefaults.elevatedCardColors(
                        containerColor = MaterialTheme.colorScheme.surface
                    ),
                    elevation = CardDefaults.elevatedCardElevation(defaultElevation = if (isDark) 4.dp else 3.dp)
                ) {
                    Column(Modifier.padding(16.dp)) {
                        Box(
                            contentAlignment = Alignment.Center,
                            modifier = Modifier
                                .size(44.dp)
                                .clip(RoundedCornerShape(14.dp))
                                .background(item.accent.copy(alpha = 0.16f))
                        ) {
                            Icon(item.icon, contentDescription = item.title, tint = item.accent, modifier = Modifier.size(24.dp))
                        }
                        Spacer(Modifier.height(12.dp))
                        Text(
                            item.title,
                            fontWeight = FontWeight.Bold,
                            fontSize = 14.sp,
                            color = MaterialTheme.colorScheme.onSurface,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Spacer(Modifier.height(3.dp))
                        Text(
                            item.subtitle,
                            fontSize = 11.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun LamhahDrawerContent(
    profile: LiveUserProfile,
    onNavigateSection: (String, String) -> Unit,
    onOpenSettings: () -> Unit
) {
    val roleLabel = when (profile.role) {
        "admin" -> "مدير عام"
        "staff" -> "موظف • ${profile.staffRoleName ?: "صلاحيات مخصّصة"}"
        "instructor" -> "مدرب معتمد"
        "student" -> "طالب أكاديمية لمحة"
        else -> "زائر"
    }

    val sections = remember(profile) {
        when (profile.role) {
            "admin" -> listOf(
                "لوحة الإدارة" to Icons.Rounded.Dashboard,
                "المستخدمون والموظفون" to Icons.Rounded.Group,
                "المدربون والدورات والدروس" to Icons.Rounded.School,
                "المدفوعات والمحافظ" to Icons.Rounded.Payments,
                "الاختبارات والشهادات" to Icons.Rounded.WorkspacePremium,
                "مكتبة المعرفة والجلسات" to Icons.Rounded.MenuBook,
                "الأطلس والحالات الطبية" to Icons.Rounded.Biotech,
                "المجتمع والذكاء الاصطناعي" to Icons.Rounded.AutoAwesome,
                "التقارير وسجل العمليات" to Icons.Rounded.Analytics
            )
            "staff" -> buildList {
                add("الرئيسية" to Icons.Rounded.Home)
                val p = profile.permissions
                if ("view_users" in p) add("المستخدمون" to Icons.Rounded.Group)
                if ("view_instructors" in p) add("المدربون" to Icons.Rounded.Person)
                if ("manage_courses" in p || "manage_lessons" in p) add("الدورات والدروس" to Icons.Rounded.School)
                if ("view_payments" in p || "review_payments" in p) add("المدفوعات" to Icons.Rounded.Payments)
                if ("manage_atlas" in p) add("الأطلس الطبي" to Icons.Rounded.Biotech)
                if ("view_medical_cases" in p || "manage_medical_cases" in p) add("الحالات الطبية" to Icons.Rounded.MedicalServices)
                if ("moderate_community" in p) add("مجتمع لمحة" to Icons.Rounded.Forum)
                if ("view_library" in p) add("مكتبة المعرفة" to Icons.Rounded.MenuBook)
                if ("view_live" in p) add("الجلسات المباشرة" to Icons.Rounded.LiveTv)
                if ("view_progress" in p) add("متابعة التقدّم" to Icons.Rounded.TrendingUp)
            }
            "instructor" -> listOf(
                "لوحة المدرب" to Icons.Rounded.Dashboard,
                "دوراتي وإدارة الدروس" to Icons.Rounded.School,
                "الطلاب والاختبارات" to Icons.Rounded.Group,
                "مستحقاتي المالية" to Icons.Rounded.AccountBalanceWallet,
                "الإشعارات والملف الشخصي" to Icons.Rounded.Notifications
            )
            "student" -> listOf(
                "الرئيسية وتصفح الدورات" to Icons.Rounded.Home,
                "دوراتي ومكتبتي التعليمية" to Icons.Rounded.School,
                "الاختبارات والشهادات" to Icons.Rounded.WorkspacePremium,
                "الأطلس والحالات الطبية" to Icons.Rounded.Biotech,
                "الجلسات المباشرة" to Icons.Rounded.LiveTv,
                "المجتمع والمساعد الذكي" to Icons.Rounded.AutoAwesome,
                "الإشعارات والملف الشخصي" to Icons.Rounded.Notifications
            )
            else -> listOf(
                "تصفح الأكاديمية" to Icons.Rounded.School,
                "تسجيل الدخول" to Icons.Rounded.Login
            )
        }
    }

    ModalDrawerSheet(
        drawerContainerColor = MaterialTheme.colorScheme.surface,
        modifier = Modifier.width(300.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(16.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(vertical = 8.dp)) {
                Image(
                    painter = painterResource(R.drawable.ic_launcher),
                    contentDescription = null,
                    modifier = Modifier.size(50.dp).clip(CircleShape).border(1.5.dp, LuxuryGold, CircleShape)
                )
                Spacer(Modifier.width(12.dp))
                Column {
                    Text(profile.name, fontWeight = FontWeight.Bold, fontSize = 15.sp, color = MaterialTheme.colorScheme.onSurface)
                    Text(roleLabel, fontSize = 12.sp, color = MaterialTheme.colorScheme.primary)
                }
            }
            HorizontalDivider(Modifier.padding(vertical = 12.dp), color = MaterialTheme.colorScheme.outline)
            sections.forEach { (title, icon) ->
                NavigationDrawerItem(
                    label = { Text(title, fontSize = 14.sp) },
                    selected = false,
                    onClick = { onNavigateSection(title, title.split(" ").firstOrNull() ?: title) },
                    icon = { Icon(icon, contentDescription = title) },
                    modifier = Modifier.padding(vertical = 2.dp)
                )
            }
            HorizontalDivider(Modifier.padding(vertical = 12.dp), color = MaterialTheme.colorScheme.outline)
            NavigationDrawerItem(
                label = { Text("إعدادات التطبيق", fontSize = 14.sp) },
                selected = false,
                onClick = onOpenSettings,
                icon = { Icon(Icons.Rounded.Settings, contentDescription = null) }
            )
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun LamhahSettingsSheet(
    isDark: Boolean,
    prefs: android.content.SharedPreferences,
    webView: WebView,
    onToggleTheme: (Boolean) -> Unit,
    onDismiss: () -> Unit,
    onLogoutDone: () -> Unit
) {
    val ctx = LocalContext.current
    var notifEnabled by remember { mutableStateOf(prefs.getBoolean("notif", true)) }
    var dataSaver by remember { mutableStateOf(prefs.getBoolean("data_saver", false)) }

    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp)) {
            Text("إعدادات أكاديمية لمحة", fontWeight = FontWeight.Bold, fontSize = 18.sp)
            Text("الإصدار 4.0.0-compose (Build 10)", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Spacer(Modifier.height(16.dp))

            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                Text("المظهر الداكن الملكي", fontSize = 14.sp)
                Switch(checked = isDark, onCheckedChange = onToggleTheme)
            }
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                Text("تفعيل الإشعارات", fontSize = 14.sp)
                Switch(checked = notifEnabled, onCheckedChange = {
                    notifEnabled = it
                    prefs.edit().putBoolean("notif", it).apply()
                })
            }
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                Text("وضع توفير البيانات", fontSize = 14.sp)
                Switch(checked = dataSaver, onCheckedChange = {
                    dataSaver = it
                    prefs.edit().putBoolean("data_saver", it).apply()
                    webView.settings.cacheMode = if (it) WebSettings.LOAD_CACHE_ELSE_NETWORK else WebSettings.LOAD_DEFAULT
                })
            }

            Spacer(Modifier.height(12.dp))
            OutlinedButton(
                onClick = {
                    try { ctx.startActivity(Intent(DownloadManager.ACTION_VIEW_DOWNLOADS)) } catch (_: Exception) {}
                },
                modifier = Modifier.fillMaxWidth()
            ) {
                Icon(Icons.Rounded.Download, contentDescription = null)
                Spacer(Modifier.width(8.dp))
                Text("مدير التنزيلات")
            }
            Spacer(Modifier.height(8.dp))
            OutlinedButton(
                onClick = {
                    webView.clearCache(true)
                    Toast.makeText(ctx, "تم مسح الملفات المؤقتة دون تسجيل الخروج", Toast.LENGTH_SHORT).show()
                    onDismiss()
                },
                modifier = Modifier.fillMaxWidth()
            ) {
                Icon(Icons.Rounded.CleaningServices, contentDescription = null)
                Spacer(Modifier.width(8.dp))
                Text("مسح الملفات المؤقتة (Cache)")
            }
            Spacer(Modifier.height(8.dp))
            Button(
                onClick = {
                    CookieManager.getInstance().removeAllCookies(null)
                    CookieManager.getInstance().flush()
                    webView.clearCache(true)
                    webView.loadUrl(ACADEMY_URL)
                    Toast.makeText(ctx, "تم تسجيل الخروج بنجاح", Toast.LENGTH_SHORT).show()
                    onLogoutDone()
                },
                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFB91C1C), contentColor = Color.White),
                modifier = Modifier.fillMaxWidth()
            ) {
                Icon(Icons.Rounded.Logout, contentDescription = null)
                Spacer(Modifier.width(8.dp))
                Text("تسجيل الخروج")
            }
            Spacer(Modifier.height(24.dp))
        }
    }
}

@Composable
private fun CinematicMedicalSplash() {
    val inf = rememberInfiniteTransition(label = "ecg")
    val phase by inf.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(1500, easing = LinearEasing)),
        label = "phase"
    )
    Box(
        contentAlignment = Alignment.Center,
        modifier = Modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(listOf(ObsidianNavy, DeepNavy, RoyalBlue)))
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .size(128.dp)
                    .clip(CircleShape)
                    .border(2.dp, LuxuryGold, CircleShape)
            ) {
                Image(
                    painter = painterResource(R.drawable.ic_launcher),
                    contentDescription = "شعار لمحة",
                    modifier = Modifier.size(104.dp).clip(CircleShape)
                )
            }
            Spacer(Modifier.height(20.dp))
            Text("أكاديمية لمحة", color = Color.White, fontSize = 26.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(6.dp))
            Text("تعلّم اليوم… واصنع مستقبلك.", color = SoftGold, fontSize = 14.sp, textAlign = TextAlign.Center)
            Spacer(Modifier.height(20.dp))
            Canvas(modifier = Modifier.width(220.dp).height(44.dp)) {
                val mid = size.height * 0.55f
                val cx = size.width * (0.18f + 0.64f * phase)
                val p = Path().apply {
                    moveTo(0f, mid)
                    lineTo((cx - 75f).coerceAtLeast(0f), mid)
                    lineTo(cx - 45f, mid - 12f)
                    lineTo(cx - 25f, mid + 10f)
                    lineTo(cx - 8f, mid - 40f)
                    lineTo(cx + 10f, mid + 26f)
                    lineTo(cx + 28f, mid - 14f)
                    lineTo(cx + 50f, mid)
                    lineTo(size.width, mid)
                }
                drawPath(p, color = LuxuryGold, style = Stroke(width = 4.5f, cap = StrokeCap.Round, join = StrokeJoin.Round))
            }
        }
    }
}
