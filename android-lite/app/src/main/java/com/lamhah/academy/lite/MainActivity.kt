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
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.DarkMode
import androidx.compose.material.icons.rounded.LightMode
import androidx.compose.material.icons.rounded.Logout
import androidx.compose.material.icons.rounded.Tune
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
import kotlinx.coroutines.delay

private const val ACADEMY_URL = "https://lamhaacademy.web.app/"

private val ObsidianNavy = Color(0xFF040D1A)
private val DeepNavy = Color(0xFF0A1D38)
private val RoyalBlue = Color(0xFF133A70)
private val LuxuryGold = Color(0xFFE6B84C)
private val SoftGold = Color(0xFFF6DE9D)

class MainActivity : ComponentActivity() {

    private var filePathCallback: ValueCallback<Array<Uri>>? = null
    private var fullscreenView: View? = null
    private var fullscreenCallback: WebChromeClient.CustomViewCallback? = null
    private lateinit var webView: WebView
    private var onPageReadyCallback: (() -> Unit)? = null

    companion object {
        private const val FILE_CHOOSER_REQ = 3001
        private val ALLOWED_HOSTS = listOf(
            "lamhaacademy.web.app", "firebaseapp.com", "supabase.co",
            "youtube.com", "youtu.be", "youtube-nocookie.com",
            "gstatic.com", "googleapis.com"
        )
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        webView = WebView(this).apply {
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
                    return try {
                        startActivity(Intent(Intent.ACTION_VIEW, req.url))
                        true
                    } catch (_: Exception) { false }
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
            if (savedInstanceState != null) {
                restoreState(savedInstanceState)
            } else {
                loadUrl(ACADEMY_URL)
            }
        }

        setContent {
            val prefs = remember { getSharedPreferences("lamhah_lite_v5", Context.MODE_PRIVATE) }
            var isDark by remember { mutableStateOf(prefs.getBoolean("dark_mode", false)) }
            var showSplash by remember { mutableStateOf(savedInstanceState == null) }
            var showQuickSheet by remember { mutableStateOf(false) }

            DisposableEffect(Unit) {
                onPageReadyCallback = { showSplash = false }
                onDispose { onPageReadyCallback = null }
            }

            // Safety cap in case of slow connection so splash never blocks forever
            LaunchedEffect(Unit) {
                delay(6000L)
                showSplash = false
            }

            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                MaterialTheme(
                    colorScheme = if (isDark) darkColorScheme(primary = LuxuryGold, surface = DeepNavy)
                    else lightColorScheme(primary = RoyalBlue)
                ) {
                    Box(Modifier.fillMaxSize()) {
                        // 100% Full-Screen Official Website — zero extra bars or drawers
                        AndroidView(
                            factory = { webView },
                            modifier = Modifier.fillMaxSize()
                        )

                        // Minimal floating button for ONLY the 2 allowed options (Theme + Logout)
                        if (!showSplash) {
                            SmallFloatingActionButton(
                                onClick = { showQuickSheet = true },
                                containerColor = DeepNavy.copy(alpha = 0.82f),
                                contentColor = LuxuryGold,
                                modifier = Modifier
                                    .align(Alignment.BottomEnd)
                                    .padding(14.dp)
                            ) {
                                Icon(Icons.Rounded.Tune, contentDescription = "خيارات")
                            }
                        }

                        if (showQuickSheet) {
                            MinimalQuickOptionsSheet(
                                isDark = isDark,
                                webView = webView,
                                onToggleTheme = { dark ->
                                    isDark = dark
                                    prefs.edit().putBoolean("dark_mode", dark).apply()
                                    val scheme = if (dark) "dark" else "light"
                                    webView.evaluateJavascript(
                                        "try{document.documentElement.style.colorScheme='$scheme';localStorage.setItem('theme_mode','$scheme');}catch(e){}",
                                        null
                                    )
                                },
                                onDismiss = { showQuickSheet = false }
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

            BackHandler(enabled = true) {
                if (webView.canGoBack()) webView.goBack() else finish()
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

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun MinimalQuickOptionsSheet(
    isDark: Boolean,
    webView: WebView,
    onToggleTheme: (Boolean) -> Unit,
    onDismiss: () -> Unit
) {
    val ctx = LocalContext.current
    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp, vertical = 12.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        if (isDark) Icons.Rounded.DarkMode else Icons.Rounded.LightMode,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary
                    )
                    Spacer(Modifier.width(10.dp))
                    Text("الوضع الداكن / الفاتح", fontSize = 15.sp, fontWeight = FontWeight.Medium)
                }
                Switch(checked = isDark, onCheckedChange = onToggleTheme)
            }

            Spacer(Modifier.height(12.dp))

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
