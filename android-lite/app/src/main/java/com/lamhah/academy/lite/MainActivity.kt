package com.lamhah.academy.lite

import android.annotation.SuppressLint
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.graphics.Color as AndroidColor
import android.net.Uri
import android.os.Bundle
import android.os.Environment
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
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
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.compose.ui.window.Dialog
import androidx.core.view.WindowCompat
import kotlinx.coroutines.delay
import org.json.JSONArray
import java.net.HttpURLConnection
import java.net.URL

private const val ACADEMY_URL = "https://lamhaacademy.web.app/"
private const val SUPABASE_REST_SETTINGS_URL =
    "https://ebsnhvrdabbvtcmzenqo.supabase.co/rest/v1/platform_settings?id=eq.1&select=block_screenshots"
private const val SUPABASE_ANON_KEY =
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVic25odnJkYWJidnRjbXplbnFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MjU1NjIsImV4cCI6MjExMjQwMTU2Mn0.sRicYHJzTPWZcpNn-H1YbtQ6jKxBj-mNsovsfFz5yy8"
private const val APP_VERSION_NAME = "5.2.0-lite"
private const val APP_VERSION_CODE = 16

private val ObsidianNavy = Color(0xFF040D1A)
private val DeepNavy = Color(0xFF0A1D38)
private val RoyalBlue = Color(0xFF133A70)
private val LuxuryGold = Color(0xFFE6B84C)
private val SoftGold = Color(0xFFF6DE9D)

/**
 * Central admin-controlled configuration for Lamhah Lite.
 * blockScreenshots defaults to false — NEVER hardcoded ON. Controlled centrally by Super Admin.
 */
data class LiteAdminConfig(
    val blockScreenshots: Boolean = false,
    val blockCopy: Boolean = false,
    val allowExternalLinks: Boolean = true,
    val forcedTheme: String = "none", // "none" | "light" | "dark"
    val maintenanceMode: Boolean = false,
    val maintenanceMessage: String = "الأكاديمية في وضع الصيانة حالياً، نعود قريباً.",
    val minVersionCode: Int = 1,
    val allowOldVersions: Boolean = true,
    val updateMessage: String = "يتوفر إصدار أحدث من تطبيق أكاديمية لمحة."
)

class MainActivity : ComponentActivity() {

    private var filePathCallback: ValueCallback<Array<Uri>>? = null
    private var fullscreenView: View? = null
    private var fullscreenCallback: WebChromeClient.CustomViewCallback? = null
    private lateinit var webView: WebView

    private var onPageReadyCallback: (() -> Unit)? = null
    private var onOfflineErrorCallback: ((Boolean) -> Unit)? = null
    private var onFullscreenChangedCallback: ((Boolean) -> Unit)? = null
    private var onRemoteConfigUpdated: ((LiteAdminConfig) -> Unit)? = null
    private var currentAdminConfig = LiteAdminConfig()

    private fun syncCentralSettingsAsync() {
        Thread {
            try {
                val conn = (URL(SUPABASE_REST_SETTINGS_URL).openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 5000
                    readTimeout = 5000
                    setRequestProperty("apikey", SUPABASE_ANON_KEY)
                    setRequestProperty("Authorization", "Bearer $SUPABASE_ANON_KEY")
                }
                if (conn.responseCode in 200..299) {
                    val body = conn.inputStream.bufferedReader().use { it.readText() }
                    val arr = JSONArray(body)
                    if (arr.length() > 0) {
                        val obj = arr.getJSONObject(0)
                        val block = obj.optBoolean("block_screenshots", false)
                        val updated = currentAdminConfig.copy(blockScreenshots = block)
                        currentAdminConfig = updated
                        runOnUiThread {
                            applyScreenshotProtection(block)
                            onRemoteConfigUpdated?.invoke(updated)
                        }
                    }
                }
                conn.disconnect()
            } catch (_: Exception) {
                // Keep last known safe state (default false) if offline
            }
        }.start()
    }

    override fun onResume() {
        super.onResume()
        syncCentralSettingsAsync()
    }

    companion object {
        private const val FILE_CHOOSER_REQ = 3001
        private val ALLOWED_HOSTS = listOf(
            "lamhaacademy.web.app", "firebaseapp.com", "supabase.co",
            "youtube.com", "youtu.be", "youtube-nocookie.com",
            "gstatic.com", "googleapis.com"
        )
    }

    private fun applyScreenshotProtection(enabled: Boolean) {
        if (enabled) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    private fun applySystemBarTheme(isDark: Boolean) {
        window.statusBarColor = if (isDark) AndroidColor.parseColor("#040D1A") else AndroidColor.parseColor("#FFFFFF")
        window.navigationBarColor = if (isDark) AndroidColor.parseColor("#040D1A") else AndroidColor.parseColor("#FFFFFF")
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.isAppearanceLightStatusBars = !isDark
        controller.isAppearanceLightNavigationBars = !isDark
    }

    private fun syncThemeAndSecurityToWebView(isDark: Boolean, blockCopy: Boolean) {
        val scheme = if (isDark) "dark" else "light"
        val copyCss = if (blockCopy) "none" else "auto"
        val js = """
            (function(){
              try {
                document.documentElement.style.colorScheme = '$scheme';
                document.documentElement.dataset.theme = '$scheme';
                localStorage.setItem('theme_mode', '$scheme');
                document.documentElement.style.userSelect = '$copyCss';
                document.documentElement.style.webkitUserSelect = '$copyCss';
              } catch(e) {}
            })();
        """.trimIndent()
        webView.evaluateJavascript(js, null)
    }

    private fun exitFullscreenVideo() {
        fullscreenView?.let { (window.decorView as FrameLayout).removeView(it) }
        fullscreenView = null
        fullscreenCallback?.onCustomViewHidden()
        fullscreenCallback = null
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        onFullscreenChangedCallback?.invoke(false)
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Apply default FLAG_SECURE immediately before first frame
        applyScreenshotProtection(currentAdminConfig.blockScreenshots)

        webView = WebView(this).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(AndroidColor.parseColor("#040D1A"))
            settings.apply {
                javaScriptEnabled = true
                domStorageEnabled = true
                databaseEnabled = true
                mediaPlaybackRequiresUserGesture = false
                allowFileAccess = true
                allowContentAccess = true
                useWideViewPort = true
                loadWithOverviewMode = true
                javaScriptCanOpenWindowsAutomatically = true
                cacheMode = WebSettings.LOAD_DEFAULT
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
                    if (!currentAdminConfig.allowExternalLinks) {
                        Toast.makeText(this@MainActivity, "فتح الروابط الخارجية معطّل من الإدارة", Toast.LENGTH_SHORT).show()
                        return true
                    }
                    return try {
                        startActivity(Intent(Intent.ACTION_VIEW, req.url))
                        true
                    } catch (_: Exception) { false }
                }

                override fun onReceivedError(
                    view: WebView,
                    request: WebResourceRequest,
                    error: WebResourceError
                ) {
                    super.onReceivedError(view, request, error)
                    if (request.isForMainFrame) {
                        onOfflineErrorCallback?.invoke(true)
                        onPageReadyCallback?.invoke()
                    }
                }

                override fun onPageFinished(view: WebView, url: String) {
                    super.onPageFinished(view, url)
                    onPageReadyCallback?.invoke()
                }
            }
            webChromeClient = object : WebChromeClient() {
                override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                    fullscreenView = view
                    fullscreenCallback = callback
                    requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                    (window.decorView as FrameLayout).addView(view)
                    onFullscreenChangedCallback?.invoke(true)
                }

                override fun onHideCustomView() {
                    exitFullscreenVideo()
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
            if (savedInstanceState != null) {
                restoreState(savedInstanceState)
            }
            // IMPORTANT: Do NOT call loadUrl() here while WebView is detached (0x0 viewport breaks Flutter Web CanvasKit!).
            // loadUrl() is called via webView.post {} right after AndroidView attaches it with full screen dimensions.
        }

        setContent {
            val prefs = remember { getSharedPreferences("lamhah_lite_v5", Context.MODE_PRIVATE) }
            val systemDark = isSystemInDarkTheme()
            var adminConfig by remember { mutableStateOf(currentAdminConfig) }
            var userThemePref by remember { mutableStateOf(prefs.getString("theme_mode", "system") ?: "system") }
            var showSplash by remember { mutableStateOf(savedInstanceState == null) }
            var showQuickSheet by remember { mutableStateOf(false) }
            var showExitDialog by remember { mutableStateOf(false) }
            var isOffline by remember { mutableStateOf(false) }
            var isFullscreenVideo by remember { mutableStateOf(false) }

            val effectiveDark = when (adminConfig.forcedTheme) {
                "dark" -> true
                "light" -> false
                else -> when (userThemePref) {
                    "dark" -> true
                    "light" -> false
                    else -> systemDark
                }
            }

            LaunchedEffect(effectiveDark, adminConfig.blockCopy, adminConfig.blockScreenshots) {
                currentAdminConfig = adminConfig
                applyScreenshotProtection(adminConfig.blockScreenshots)
                applySystemBarTheme(effectiveDark)
                syncThemeAndSecurityToWebView(effectiveDark, adminConfig.blockCopy)
            }

            DisposableEffect(Unit) {
                onPageReadyCallback = {
                    syncThemeAndSecurityToWebView(effectiveDark, adminConfig.blockCopy)
                }
                onOfflineErrorCallback = { offline -> isOffline = offline }
                onFullscreenChangedCallback = { fs -> isFullscreenVideo = fs }
                onDispose {
                    onPageReadyCallback = null
                    onOfflineErrorCallback = null
                    onFullscreenChangedCallback = null
                }
            }

            // Wait until Flutter Web actually paints (flt-glass-pane / flutter-view) so user NEVER sees a blank white screen
            LaunchedEffect(Unit) {
                repeat(30) {
                    if (!showSplash) return@LaunchedEffect
                    delay(350L)
                    webView.evaluateJavascript(
                        "(function(){return !!(document.querySelector('flutter-view,flt-glass-pane') || (document.body && document.body.innerText && document.body.innerText.trim().length > 20));})();"
                    ) { result ->
                        if (result == "true") showSplash = false
                    }
                }
                showSplash = false
            }

            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                MaterialTheme(
                    colorScheme = if (effectiveDark) darkColorScheme(primary = LuxuryGold, surface = DeepNavy)
                    else lightColorScheme(primary = RoyalBlue)
                ) {
                    Box(Modifier.fillMaxSize()) {
                        // 100% Full-Screen Official Website — loadUrl runs ONLY after WebView is attached with real dimensions
                        AndroidView(
                            factory = {
                                webView.apply {
                                    post {
                                        if (url.isNullOrBlank()) {
                                            loadUrl(ACADEMY_URL)
                                        }
                                    }
                                }
                            },
                            modifier = Modifier.fillMaxSize()
                        )

                        // Maintenance Overlay (Admin-controlled)
                        if (adminConfig.maintenanceMode) {
                            LuxuryStatusOverlay(
                                icon = Icons.Rounded.Build,
                                title = "وضع الصيانة",
                                message = adminConfig.maintenanceMessage,
                                actionLabel = "إعادة المحاولة",
                                onAction = { webView.reload() }
                            )
                        } else if (!adminConfig.allowOldVersions && APP_VERSION_CODE < adminConfig.minVersionCode) {
                            LuxuryStatusOverlay(
                                icon = Icons.Rounded.SystemUpdate,
                                title = "تحديث مطلوب",
                                message = adminConfig.updateMessage,
                                actionLabel = "إغلاق",
                                onAction = { finish() }
                            )
                        } else if (isOffline) {
                            LuxuryStatusOverlay(
                                icon = Icons.Rounded.WifiOff,
                                title = "تعذّر الاتصال بالإنترنت",
                                message = "تحقّق من اتصالك بالشبكة ثم أعد المحاولة للعودة إلى أكاديمية لمحة.",
                                actionLabel = "إعادة المحاولة",
                                onAction = {
                                    isOffline = false
                                    webView.loadUrl(ACADEMY_URL)
                                }
                            )
                        }

                        // Minimal floating button for ONLY the 3 allowed user options
                        if (!showSplash && !isFullscreenVideo && !isOffline) {
                            SmallFloatingActionButton(
                                onClick = { showQuickSheet = true },
                                containerColor = DeepNavy.copy(alpha = 0.85f),
                                contentColor = LuxuryGold,
                                modifier = Modifier
                                    .align(Alignment.BottomEnd)
                                    .padding(14.dp)
                            ) {
                                Icon(Icons.Rounded.Tune, contentDescription = "خيارات")
                            }
                        }

                        if (showQuickSheet) {
                            UserSettingsSheet(
                                userThemePref = userThemePref,
                                forcedTheme = adminConfig.forcedTheme,
                                webView = webView,
                                onSelectTheme = { mode ->
                                    userThemePref = mode
                                    prefs.edit().putString("theme_mode", mode).apply()
                                },
                                onDismiss = { showQuickSheet = false }
                            )
                        }

                        if (showExitDialog) {
                            LuxuryExitConfirmationDialog(
                                onStay = { showExitDialog = false },
                                onExit = {
                                    showExitDialog = false
                                    finish()
                                }
                            )
                        }

                        AnimatedVisibility(
                            visible = showSplash,
                            enter = fadeIn(),
                            exit = fadeOut(tween(500))
                        ) {
                            CinematicMedicalSplash()
                        }
                    }
                }
            }

            // Full priority Back Button handling
            BackHandler(enabled = true) {
                when {
                    isFullscreenVideo || fullscreenView != null -> exitFullscreenVideo()
                    showQuickSheet -> showQuickSheet = false
                    showExitDialog -> showExitDialog = false
                    webView.canGoBack() -> webView.goBack()
                    else -> showExitDialog = true
                }
            }
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        webView.saveState(outState)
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
}

@Composable
private fun LuxuryExitConfirmationDialog(
    onStay: () -> Unit,
    onExit: () -> Unit
) {
    Dialog(onDismissRequest = onStay) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(24.dp))
                .background(Brush.verticalGradient(listOf(DeepNavy, ObsidianNavy)))
                .border(1.5.dp, LuxuryGold.copy(alpha = 0.7f), RoundedCornerShape(24.dp))
                .padding(24.dp)
        ) {
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .size(64.dp)
                    .clip(CircleShape)
                    .border(1.5.dp, LuxuryGold, CircleShape)
            ) {
                Image(
                    painter = painterResource(R.drawable.ic_launcher),
                    contentDescription = "شعار لمحة",
                    modifier = Modifier.size(52.dp).clip(CircleShape)
                )
            }
            Spacer(Modifier.height(16.dp))
            Text(
                "هل ترغب في مغادرة الأكاديمية؟",
                color = Color.White,
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold,
                textAlign = TextAlign.Center
            )
            Spacer(Modifier.height(8.dp))
            Text(
                "نتمنى رؤيتك مجدداً في أكاديمية لمحة",
                color = SoftGold,
                fontSize = 14.sp,
                textAlign = TextAlign.Center
            )
            Spacer(Modifier.height(22.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Button(
                    onClick = onStay,
                    colors = ButtonDefaults.buttonColors(
                        containerColor = LuxuryGold,
                        contentColor = ObsidianNavy
                    ),
                    modifier = Modifier.weight(1.4f).height(46.dp),
                    shape = RoundedCornerShape(12.dp)
                ) {
                    Text("البقاء في الأكاديمية", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                }
                OutlinedButton(
                    onClick = onExit,
                    colors = ButtonDefaults.outlinedButtonColors(contentColor = Color(0xFFFCA5A5)),
                    modifier = Modifier.weight(0.9f).height(46.dp),
                    shape = RoundedCornerShape(12.dp)
                ) {
                    Text("خروج", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                }
            }
        }
    }
}

@Composable
private fun LuxuryStatusOverlay(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    title: String,
    message: String,
    actionLabel: String,
    onAction: () -> Unit
) {
    Box(
        contentAlignment = Alignment.Center,
        modifier = Modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(listOf(ObsidianNavy, DeepNavy)))
            .padding(28.dp)
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Icon(icon, contentDescription = null, tint = LuxuryGold, modifier = Modifier.size(56.dp))
            Spacer(Modifier.height(16.dp))
            Text(title, color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
            Spacer(Modifier.height(8.dp))
            Text(message, color = SoftGold, fontSize = 14.sp, textAlign = TextAlign.Center)
            Spacer(Modifier.height(24.dp))
            Button(
                onClick = onAction,
                colors = ButtonDefaults.buttonColors(containerColor = LuxuryGold, contentColor = ObsidianNavy),
                shape = RoundedCornerShape(12.dp)
            ) {
                Text(actionLabel, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun UserSettingsSheet(
    userThemePref: String,
    forcedTheme: String,
    webView: WebView,
    onSelectTheme: (String) -> Unit,
    onDismiss: () -> Unit
) {
    val ctx = LocalContext.current
    val isForced = forcedTheme != "none"

    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp, vertical = 12.dp)
        ) {
            Text("المظهر", fontSize = 15.sp, fontWeight = FontWeight.Bold)
            if (isForced) {
                Spacer(Modifier.height(4.dp))
                Text(
                    "الوضع مفروض من إدارة الأكاديمية",
                    fontSize = 12.sp,
                    color = MaterialTheme.colorScheme.primary
                )
            }
            Spacer(Modifier.height(10.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                listOf("system" to "تلقائي", "light" to "فاتح", "dark" to "داكن").forEach { (key, label) ->
                    val selected = if (isForced) forcedTheme == key else userThemePref == key
                    FilterChip(
                        selected = selected,
                        enabled = !isForced,
                        onClick = { onSelectTheme(key) },
                        label = { Text(label, modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center) },
                        modifier = Modifier.weight(1f)
                    )
                }
            }

            Spacer(Modifier.height(16.dp))
            HorizontalDivider()
            Spacer(Modifier.height(12.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("إصدار التطبيق", fontSize = 14.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                Text("$APP_VERSION_NAME (Build $APP_VERSION_CODE)", fontSize = 14.sp, fontWeight = FontWeight.Medium)
            }

            Spacer(Modifier.height(16.dp))

            Button(
                onClick = {
                    val clearAuthJs = """
                        (function(){
                          try {
                            for (var i = localStorage.length - 1; i >= 0; i--) {
                              var k = localStorage.key(i);
                              if (k && k.indexOf('sb-') === 0) localStorage.removeItem(k);
                            }
                            sessionStorage.clear();
                          } catch(e) {}
                        })();
                    """.trimIndent()
                    webView.evaluateJavascript(clearAuthJs) {
                        CookieManager.getInstance().removeAllCookies(null)
                        CookieManager.getInstance().flush()
                        webView.loadUrl(ACADEMY_URL)
                        Toast.makeText(ctx, "تم تسجيل الخروج بنجاح", Toast.LENGTH_SHORT).show()
                        onDismiss()
                    }
                },
                colors = ButtonDefaults.buttonColors(
                    containerColor = Color(0xFFB91C1C),
                    contentColor = Color.White
                ),
                modifier = Modifier.fillMaxWidth().height(48.dp)
            ) {
                Icon(Icons.Rounded.Logout, contentDescription = null)
                Spacer(Modifier.width(8.dp))
                Text("تسجيل الخروج", fontWeight = FontWeight.Bold)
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
            Text("تعلّم اليوم… واصنع مستقبلك", color = SoftGold, fontSize = 14.sp, textAlign = TextAlign.Center)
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
