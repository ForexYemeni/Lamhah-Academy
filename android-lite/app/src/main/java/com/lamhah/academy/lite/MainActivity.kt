package com.lamhah.academy.lite

import android.Manifest
import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.app.Activity
import android.app.Dialog
import android.app.DownloadManager
import android.app.KeyguardManager
import android.app.PictureInPictureParams
import android.content.ContentValues
import android.content.res.ColorStateList
import android.content.Context
import android.content.pm.PackageManager
import android.util.Base64
import android.webkit.JavascriptInterface
import com.google.firebase.messaging.FirebaseMessaging
import android.content.Intent
import android.database.Cursor
import android.content.pm.ActivityInfo
import android.graphics.*
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Rational
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.view.Window
import android.view.WindowManager
import android.view.animation.LinearInterpolator
import android.webkit.*
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import android.widget.Toast
import org.json.JSONArray
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : Activity() {

    private lateinit var rootLayout: FrameLayout
    private lateinit var webView: WebView
    private lateinit var splashOverlay: FrameLayout
    private lateinit var offlineOverlay: FrameLayout
    private lateinit var offlineReadingBanner: TextView
    private var ecgAnimator: ValueAnimator? = null
    private var splashDismissed = false
    private var filePathCallback: ValueCallback<Array<Uri>>? = null
    private var fullscreenView: View? = null
    private var fullscreenCallback: WebChromeClient.CustomViewCallback? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var pullStartY = 0f
    private val mainHandler = Handler(Looper.getMainLooper())
    // Feature #23: Smart Dual-Server Auto-Failover (Vercel Primary <-> Firebase Backup)
    @Volatile
    private var activeBaseUrl: String = PRIMARY_URL
    private var hasTriedFailover: Boolean = false
    // Flutter navigator depth reported by the web back bridge (1 = home root).
    @Volatile
    private var flutterRouteDepth: Int = 0
    @Volatile
    private var updateDownloadPollingActive = false

    companion object {
        private const val PRIMARY_URL = "https://lamhah-academy.vercel.app/"
        private const val BACKUP_URL = "https://lamhaacademy.web.app/"
        private const val ACADEMY_URL = PRIMARY_URL
        private const val PREFS_NAME = "lamhah_lite_v6"
        private const val KEY_LAST_URL = "last_url"
        private const val KEY_APP_LOCK = "app_lock_enabled"
        private const val SUPABASE_REST_SETTINGS_URL =
            "https://ebsnhvrdabbvtcmzenqo.supabase.co/rest/v1/platform_settings?id=eq.1&select=block_screenshots,lite_maintenance_mode,lite_maintenance_message,lite_latest_version_code,lite_update_url,lite_update_message"
        private const val SUPABASE_ANON_KEY =
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVic25odnJkYWJidnRjbXplbnFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MjU1NjIsImV4cCI6MjExMjQwMTU2Mn0.sRicYHJzTPWZcpNn-H1YbtQ6jKxBj-mNsovsfFz5yy8"
        private const val FILE_CHOOSER_REQ = 3001
        private const val APP_LOCK_REQ = 3002
        private val ALLOWED_HOSTS = listOf(
            "lamhah-academy.vercel.app", "vercel.app",
            "lamhaacademy.web.app", "firebaseapp.com", "supabase.co",
            "youtube.com", "youtu.be", "youtube-nocookie.com",
            "gstatic.com", "googleapis.com"
        )
        private val EXTERNAL_SCHEMES = listOf("whatsapp:", "tel:", "mailto:", "tg:", "sms:", "intent:")
    }

    private fun isAcademyUrl(url: String?): Boolean {
        if (url.isNullOrBlank()) return false
        return url.startsWith(PRIMARY_URL) || url.startsWith(BACKUP_URL)
    }

    private fun isDeviceOnline(): Boolean {
        return try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val net = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(net) ?: return false
            caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        } catch (_: Exception) {
            true
        }
    }

    private fun tryFailoverToBackupServer(view: WebView, failedUrl: String?, onBothFailed: () -> Unit) {
        if (hasTriedFailover || !isDeviceOnline()) {
            onBothFailed()
            return
        }
        hasTriedFailover = true
        // Hide WebView immediately so Android's default "Webpage not available" page NEVER flashes
        view.visibility = View.INVISIBLE
        val nextBase = if (activeBaseUrl == PRIMARY_URL) BACKUP_URL else PRIMARY_URL
        val suffix = when {
            failedUrl != null && failedUrl.startsWith(PRIMARY_URL) -> failedUrl.removePrefix(PRIMARY_URL)
            failedUrl != null && failedUrl.startsWith(BACKUP_URL) -> failedUrl.removePrefix(BACKUP_URL)
            else -> ""
        }
        val targetUrl = nextBase + suffix
        val serverLabel = if (nextBase == PRIMARY_URL) "Vercel" else "Firebase"

        // Probe the backup server in background first: only switch if it genuinely responds HTTP 200
        Thread {
            var backupHealthy = false
            try {
                val conn = (URL(nextBase).openConnection() as HttpURLConnection).apply {
                    requestMethod = "HEAD"
                    connectTimeout = 3500
                    readTimeout = 3500
                    useCaches = false
                }
                val code = conn.responseCode
                conn.disconnect()
                backupHealthy = code in 200..399
            } catch (_: Exception) {
                backupHealthy = false
            }

            runOnUiThread {
                if (isFinishing || isDestroyed) return@runOnUiThread
                if (backupHealthy) {
                    activeBaseUrl = nextBase
                    Toast.makeText(
                        this@MainActivity,
                        "⚡ تم التحويل تلقائياً إلى السيرفر الاحتياطي ($serverLabel)",
                        Toast.LENGTH_SHORT
                    ).show()
                    view.loadUrl(targetUrl)
                } else {
                    hasTriedFailover = false
                    onBothFailed()
                }
            }
        }.start()
    }

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    private fun saveBase64ToDownloads(dataUrl: String, fileName: String, mimeType: String) {
        Thread {
            try {
                val base64Part = if (dataUrl.contains(",")) dataUrl.substringAfter(",") else dataUrl
                val bytes = Base64.decode(base64Part, Base64.DEFAULT)
                val finalName = if (fileName.contains(".")) fileName else "$fileName.pdf"

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val values = ContentValues().apply {
                        put(MediaStore.Downloads.DISPLAY_NAME, finalName)
                        put(MediaStore.Downloads.MIME_TYPE, mimeType)
                        put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                    }
                    val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    if (uri != null) {
                        contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                    }
                } else {
                    val dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
                    if (!dir.exists()) dir.mkdirs()
                    java.io.File(dir, finalName).writeBytes(bytes)
                }

                runOnUiThread {
                    Toast.makeText(this@MainActivity, "✅ تم حفظ الملف في التنزيلات: $finalName", Toast.LENGTH_LONG).show()
                }
            } catch (_: Exception) {
                runOnUiThread {
                    Toast.makeText(this@MainActivity, "تعذر حفظ الملف في التنزيلات", Toast.LENGTH_SHORT).show()
                }
            }
        }.start()
    }

    private fun applyScreenshotProtection(enabled: Boolean) {
        if (enabled) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    private fun initPushNotifications() {
        LamhahFirebaseMessagingService.ensureChannel(this)
        if (Build.VERSION.SDK_INT >= 33) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 3003)
            }
        }
        try {
            FirebaseMessaging.getInstance().token.addOnSuccessListener { token ->
                if (!token.isNullOrBlank()) {
                    getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        .edit().putString(LamhahFirebaseMessagingService.KEY_FCM_TOKEN, token).apply()
                    syncPushTokenWithSupabase()
                }
            }
        } catch (_: Exception) {}
    }

    // Fixed: was 8s — that hit Supabase REST up to 10,800 times/day per logged-in
    // user (battery + DB load). 60s is plenty for token rotation and unread alerts.
    private val sessionWatcherRunnable = object : Runnable {
        override fun run() {
            if (isFinishing || isDestroyed) return
            syncPushTokenWithSupabase()
            mainHandler.postDelayed(this, 60_000)
        }
    }

    private fun startSessionWatcher() {
        mainHandler.removeCallbacks(sessionWatcherRunnable)
        mainHandler.postDelayed(sessionWatcherRunnable, 3000)
    }

    private fun syncPushTokenWithSupabase() {
        if (!::webView.isInitialized || isFinishing || isDestroyed) return
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val fcmToken = prefs.getString(LamhahFirebaseMessagingService.KEY_FCM_TOKEN, null)
        val js = "(function(){try{for(var i=0;i<localStorage.length;i++){var k=localStorage.key(i);if(k&&k.indexOf('auth-token')!==-1){var v=JSON.parse(localStorage.getItem(k)||'{}');if(v&&v.access_token){return JSON.stringify({t:v.access_token,u:(v.user&&v.user.id)||''});}}}}catch(e){}return '';})()"
        mainHandler.post {
            try {
                webView.evaluateJavascript(js) { raw ->
                    val cleaned = raw?.trim()?.removeSurrounding("\"")?.replace("\\\"", "\"") ?: ""
                    var jwt = ""
                    var uid = ""
                    if (cleaned.startsWith("{")) {
                        try {
                            val obj = org.json.JSONObject(cleaned)
                            jwt = obj.optString("t", "")
                            uid = obj.optString("u", "")
                        } catch (_: Exception) {}
                    }
                    if (jwt.length > 20) {
                        val lastUid = prefs.getString("last_logged_uid", "") ?: ""
                        val accountSwitched = uid.isNotEmpty() && uid != lastUid
                        prefs.edit()
                            .putBoolean(LamhahFirebaseMessagingService.KEY_IS_LOGGED_IN, true)
                            .putString("last_logged_uid", uid)
                            .apply()
                        Thread {
                            if (!fcmToken.isNullOrBlank() && accountSwitched) {
                                try {
                                    val url = URL("https://ebsnhvrdabbvtcmzenqo.supabase.co/rest/v1/rpc/register_push_token")
                                    val conn = (url.openConnection() as HttpURLConnection).apply {
                                        requestMethod = "POST"
                                        doOutput = true
                                        connectTimeout = 5000
                                        readTimeout = 5000
                                        setRequestProperty("Content-Type", "application/json")
                                        setRequestProperty("apikey", SUPABASE_ANON_KEY)
                                        setRequestProperty("Authorization", "Bearer $jwt")
                                    }
                                    val payload = "{\"p_fcm_token\":\"$fcmToken\",\"p_platform\":\"android\"}"
                                    conn.outputStream.use { it.write(payload.toByteArray(Charsets.UTF_8)) }
                                    conn.responseCode
                                    conn.disconnect()
                                } catch (_: Exception) {}
                            }
                            alertUnreadOnSignIn(jwt, uid)
                        }.start()
                    } else {
                        // Logged out: strictly block external push notifications until next sign-in
                        prefs.edit()
                            .putBoolean(LamhahFirebaseMessagingService.KEY_IS_LOGGED_IN, false)
                            .putString("last_logged_uid", "")
                            .apply()
                    }
                }
            } catch (_: Exception) {}
        }
    }

    private fun alertUnreadOnSignIn(jwt: String, uid: String) {
        try {
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val keyLastNotif = "last_alerted_notif_${uid.ifEmpty { "default" }}"
            val lastAlertedId = prefs.getString(keyLastNotif, "") ?: ""
            val url = URL("https://ebsnhvrdabbvtcmzenqo.supabase.co/rest/v1/notifications?is_read=eq.false&order=created_at.desc&limit=5&select=id,title,body")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 5000
                readTimeout = 5000
                setRequestProperty("apikey", SUPABASE_ANON_KEY)
                setRequestProperty("Authorization", "Bearer $jwt")
            }
            if (conn.responseCode in 200..299) {
                val text = conn.inputStream.bufferedReader().use { it.readText() }
                val arr = org.json.JSONArray(text)
                if (arr.length() > 0) {
                    val latest = arr.getJSONObject(0)
                    val latestId = latest.optString("id", "")
                    if (latestId.isNotEmpty() && latestId != lastAlertedId) {
                        prefs.edit().putString(keyLastNotif, latestId).apply()
                        val title = latest.optString("title", "إشعارات جديدة من أكاديمية لمحة")
                        val body = latest.optString("body", "")
                        val summaryTitle = if (arr.length() > 1) {
                            "$title (+${arr.length() - 1} إشعارات أخرى)"
                        } else {
                            title
                        }
                        LamhahFirebaseMessagingService.showSystemNotification(
                            this,
                            summaryTitle,
                            body,
                            notifId = latestId.hashCode()
                        )
                    }
                }
            }
            conn.disconnect()
        } catch (_: Exception) {}
    }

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
                        val maint = obj.optBoolean("lite_maintenance_mode", false)
                        val maintMsg = obj.optString("lite_maintenance_message", "التطبيق في وضع الصيانة المؤقتة. نعود قريباً.")
                        // Admin-authored, user-facing update note (NEVER the
                        // technical GitHub release body).
                        val userMsg = obj.optString("lite_update_message", "")
                        if (userMsg.isNotBlank()) {
                            getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                                .edit().putString("lite_update_message_user", userMsg).apply()
                        }
                        runOnUiThread {
                            applyScreenshotProtection(block)
                            if (maint) {
                                android.app.AlertDialog.Builder(this@MainActivity)
                                    .setTitle("صيانة مؤقتة")
                                    .setMessage(maintMsg)
                                    .setCancelable(false)
                                    .setPositiveButton("إعادة المحاولة") { _, _ -> syncCentralSettingsAsync() }
                                    .show()
                            }
                        }
                    }
                }
                conn.disconnect()
            } catch (_: Exception) {
            }
        }.start()
    }

    @SuppressLint("SetJavaScriptEnabled", "ClickableViewAccessibility")
    private fun createConfiguredWebView(): WebView {
        return WebView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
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

            // Pull-to-Refresh intentionally disabled to prevent accidental WebView reloads while scrolling Flutter pages.

            setBackgroundColor(Color.parseColor("#0A1628"))

            addJavascriptInterface(object {
                @JavascriptInterface
                fun saveBase64File(dataUrl: String, fileName: String, mimeType: String) {
                    saveBase64ToDownloads(dataUrl, fileName, mimeType)
                }
            }, "LamhahBlobDownloader")

            // Feature #24: Exact First-Frame Bridge (keeps Royal Splash smoothly visible until Flutter paints its first real frame)
            // + Back bridge: Flutter reports navigator depth so hardware back
            //   pops Flutter routes in-app (exit dialog only at the root).
            addJavascriptInterface(object {
                @JavascriptInterface
                fun onAppReady() {
                    runOnUiThread { dismissSplashSmoothly() }
                }

                @JavascriptInterface
                fun setRouteDepth(depth: Int) {
                    flutterRouteDepth = depth
                }
            }, "LamhahLite")

            // Feature #11: PDF & Certificate Downloads (supports HTTP/HTTPS + blob: + data: without crashing!)
            setDownloadListener { url, userAgent, contentDisposition, mimetype, _ ->
                try {
                    val safeMime = if (mimetype.isNullOrBlank()) "application/pdf" else mimetype
                    val guessed = URLUtil.guessFileName(url, contentDisposition, safeMime)
                    val fileName = if (guessed.endsWith(".bin") || guessed == "downloadfile") {
                        "Lamhah_Certificate_${System.currentTimeMillis()}.pdf"
                    } else guessed

                    when {
                        url.startsWith("blob:") -> {
                            val escapedUrl = url.replace("'", "\\'")
                            val escapedName = fileName.replace("'", "\\'")
                            val escapedMime = safeMime.replace("'", "\\'")
                            val js = "(function(){fetch('$escapedUrl').then(function(r){return r.blob();}).then(function(b){var fr=new FileReader();fr.onloadend=function(){if(window.LamhahBlobDownloader){window.LamhahBlobDownloader.saveBase64File(fr.result,'$escapedName','$escapedMime');}};fr.readAsDataURL(b);}).catch(function(){});})();"
                            webView.evaluateJavascript(js, null)
                            Toast.makeText(this@MainActivity, "جاري حفظ الشهادة: $fileName...", Toast.LENGTH_SHORT).show()
                        }
                        url.startsWith("data:") -> {
                            saveBase64ToDownloads(url, fileName, safeMime)
                        }
                        else -> {
                            val req = DownloadManager.Request(Uri.parse(url)).apply {
                                setTitle(fileName)
                                setDescription("أكاديمية لمحة — تنزيل الملف")
                                setMimeType(safeMime)
                                addRequestHeader("User-Agent", userAgent)
                                setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                                setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, "أكاديمية لمحة/$fileName")
                            }
                            (getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager).enqueue(req)
                            Toast.makeText(this@MainActivity, "بدأ تنزيل: $fileName", Toast.LENGTH_SHORT).show()
                        }
                    }
                } catch (_: Exception) {
                    try {
                        if (url.startsWith("http://") || url.startsWith("https://")) {
                            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                        } else {
                            Toast.makeText(this@MainActivity, "تعذر تنزيل الملف، يرجى المحاولة مجدداً", Toast.LENGTH_SHORT).show()
                        }
                    } catch (_: Exception) {}
                }
            }

            webViewClient = object : WebViewClient() {
                // Feature #6: Native handling of WhatsApp, Tel, Mailto, Telegram + external links
                override fun shouldOverrideUrlLoading(view: WebView, req: WebResourceRequest): Boolean {
                    val raw = req.url.toString()
                    val lower = raw.lowercase()
                    if (EXTERNAL_SCHEMES.any { lower.startsWith(it) }) {
                        return try {
                            startActivity(Intent(Intent.ACTION_VIEW, req.url))
                            true
                        } catch (_: Exception) {
                            Toast.makeText(this@MainActivity, "لا يوجد تطبيق مناسب لفتح الرابط", Toast.LENGTH_SHORT).show()
                            true
                        }
                    }
                    val host = req.url.host?.lowercase() ?: return false
                    if (ALLOWED_HOSTS.any { host == it || host.endsWith(".$it") }) return false
                    return try {
                        startActivity(Intent(Intent.ACTION_VIEW, req.url))
                        true
                    } catch (_: Exception) { false }
                }

                private var hasMainFrameError = false

                override fun onPageStarted(view: WebView, url: String?, favicon: android.graphics.Bitmap?) {
                    super.onPageStarted(view, url, favicon)
                    hasMainFrameError = false
                    // Paint Royal Navy background immediately & hook Flutter's native 'flutter-first-frame' event
                    view.evaluateJavascript(
                        "(function(){try{document.documentElement.style.background='#0A1628';if(document.body)document.body.style.background='#0A1628';if(!window.__lamhahReadyHooked){window.__lamhahReadyHooked=true;window.addEventListener('flutter-first-frame',function(){try{LamhahLite.onAppReady();}catch(e){}},{once:true});}}catch(e){}})();",
                        null
                    )
                }

                override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
                    super.onReceivedError(view, request, error)
                    if (request.isForMainFrame) {
                        hasMainFrameError = true
                        view.visibility = View.INVISIBLE
                        tryFailoverToBackupServer(view, request.url?.toString()) {
                            offlineOverlay.visibility = View.VISIBLE
                            dismissSplashSmoothly()
                        }
                    }
                }

                override fun onReceivedHttpError(
                    view: WebView,
                    request: WebResourceRequest,
                    errorResponse: WebResourceResponse
                ) {
                    super.onReceivedHttpError(view, request, errorResponse)
                    if (request.isForMainFrame && errorResponse.statusCode in listOf(402, 403, 429, 500, 502, 503, 504)) {
                        hasMainFrameError = true
                        view.visibility = View.INVISIBLE
                        tryFailoverToBackupServer(view, request.url?.toString()) {
                            offlineOverlay.visibility = View.VISIBLE
                            dismissSplashSmoothly()
                        }
                    }
                }

                override fun onPageFinished(view: WebView, url: String) {
                    super.onPageFinished(view, url)
                    if (hasMainFrameError) {
                        view.visibility = View.INVISIBLE
                        offlineOverlay.visibility = View.VISIBLE
                        dismissSplashSmoothly()
                        return
                    }
                    hasTriedFailover = false
                    // Feature #7: Save last visited Academy page
                    if (isAcademyUrl(url)) {
                        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                            .edit().putString(KEY_LAST_URL, url).apply()
                    }
                    view.evaluateJavascript(
                        "(function(){try{document.documentElement.style.background='#0A1628';if(document.body)document.body.style.background='#0A1628';if(!window.__lamhahReadyHooked){window.__lamhahReadyHooked=true;window.addEventListener('flutter-first-frame',function(){try{LamhahLite.onAppReady();}catch(e){}},{once:true});}}catch(e){}})();",
                        null
                    )
                    view.visibility = View.VISIBLE
                    offlineOverlay.visibility = View.GONE
                    pollUntilFlutterPainted(0)
                    mainHandler.postDelayed({ syncPushTokenWithSupabase() }, 3500L)
                }

                // Feature #19: Automatic WebView crash recovery (onRenderProcessGone)
                override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
                    val lastUrl = view.url ?: ACADEMY_URL
                    rootLayout.removeView(view)
                    view.destroy()
                    webView = createConfiguredWebView()
                    rootLayout.addView(webView, 0)
                    webView.loadUrl(lastUrl)
                    return true
                }
            }

            webChromeClient = object : WebChromeClient() {
                override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                    fullscreenView = view
                    fullscreenCallback = callback
                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                    rootLayout.addView(view)
                }

                override fun onHideCustomView() {
                    hideFullscreenVideo()
                }

                // Feature #10: Camera + Gallery chooser for payment receipts & uploads
                override fun onShowFileChooser(
                    webView: WebView,
                    callback: ValueCallback<Array<Uri>>,
                    params: FileChooserParams
                ): Boolean {
                    filePathCallback?.onReceiveValue(null)
                    filePathCallback = callback
                    return try {
                        val contentIntent = params.createIntent()
                        val cameraIntent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                        val chooser = Intent.createChooser(contentIntent, "اختر ملفاً أو التقط صورة").apply {
                            putExtra(Intent.EXTRA_INITIAL_INTENTS, arrayOf(cameraIntent))
                        }
                        startActivityForResult(chooser, FILE_CHOOSER_REQ)
                        true
                    } catch (_: Exception) {
                        filePathCallback = null
                        false
                    }
                }
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        window.statusBarColor = Color.parseColor("#040D1A")
        window.navigationBarColor = Color.parseColor("#040D1A")
        applyScreenshotProtection(false)

        // Feature #15: Optional Device / Biometric Lock on launch
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getBoolean(KEY_APP_LOCK, false)) {
            val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            if (km.isDeviceSecure) {
                @Suppress("DEPRECATION")
                val lockIntent = km.createConfirmDeviceCredentialIntent(
                    "أكاديمية لمحة",
                    "تأكيد الهوية للدخول إلى الأكاديمية"
                )
                if (lockIntent != null) startActivityForResult(lockIntent, APP_LOCK_REQ)
            }
        }

        rootLayout = FrameLayout(this).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(Color.parseColor("#040D1A"))
        }

        webView = createConfiguredWebView()
        rootLayout.addView(webView)

        offlineOverlay = buildLuxuryOfflineOverlay()
        rootLayout.addView(offlineOverlay)

        // Feature #21: Luxury Royal Navy × 24K Gold Offline Reading Banner
        offlineReadingBanner = TextView(this).apply {
            text = "📖 وضع القراءة بدون إنترنت — تتصفح النسخة المحفوظة"
            setTextColor(Color.parseColor("#F5D76E"))
            textSize = 12f
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(8), dp(16), dp(8))
            visibility = View.GONE
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(Color.parseColor("#0D2347"), Color.parseColor("#132D57"))
            ).apply {
                cornerRadius = dp(20).toFloat()
                setStroke(dp(1), Color.parseColor("#D4AF37"))
            }
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
                Gravity.TOP or Gravity.CENTER_HORIZONTAL
            ).apply {
                topMargin = dp(10)
            }
        }
        rootLayout.addView(offlineReadingBanner)

        // Warm open (re-opened within 12h, or after backgrounding): NO splash
        // at all — the WebView is visible immediately (owner requirement:
        // instant 100% open, minSplash = 0). First open of the day keeps the
        // full royal splash with the same academy logo.
        val nowMs = System.currentTimeMillis()
        val lastOpenMs = prefs.getLong("last_open_ms", 0L)
        val warmOpen = lastOpenMs > 0 && (nowMs - lastOpenMs) < (12L * 60 * 60 * 1000)
        prefs.edit().putLong("last_open_ms", nowMs).apply()
        if (warmOpen) {
            // splashDismissed=true turns every dismissal path into a no-op,
            // so the splash overlay is simply never shown nor attached.
            splashDismissed = true
        } else {
            splashOverlay = buildLuxurySplashOverlay(warm = false)
        }
        if (!warmOpen) rootLayout.addView(splashOverlay)

        rootLayout.fitsSystemWindows = true
        if (Build.VERSION.SDK_INT >= 35) {
            rootLayout.setOnApplyWindowInsetsListener { v, insets ->
                val bars = insets.getInsets(android.view.WindowInsets.Type.systemBars())
                v.setPadding(bars.left, bars.top, bars.right, bars.bottom)
                insets
            }
        }
        setContentView(rootLayout)

        registerNetworkMonitor()

        // Feature #5 & #7 & #13 & #23: Handle Deep Link / App Shortcut / Last Visited URL (prefer Vercel Primary)
        val deepLinkUrl = intent?.dataString?.takeIf { isAcademyUrl(it) }
        val savedLastUrl = prefs.getString(KEY_LAST_URL, null)
        val normalizedSavedUrl = when {
            savedLastUrl != null && savedLastUrl.startsWith(BACKUP_URL) ->
                PRIMARY_URL + savedLastUrl.removePrefix(BACKUP_URL)
            savedLastUrl != null && savedLastUrl.startsWith(PRIMARY_URL) -> savedLastUrl
            else -> PRIMARY_URL
        }
        val startUrl = deepLinkUrl ?: normalizedSavedUrl

        if (savedInstanceState != null) {
            webView.restoreState(savedInstanceState)
            dismissSplashSmoothly()
        } else {
            webView.loadUrl(startUrl)
            mainHandler.postDelayed({ dismissSplashSmoothly() }, 30_000L)
        }

        // Feature #20: Silent In-App Auto-Updater (checks GitHub Releases 4s after boot)
        mainHandler.postDelayed({ checkForLiteAppUpdate() }, 4_000L)

        // Feature #22: Automatic Web Version Sync (clears stale WebView cache ONLY when a new web deploy is live)
        checkForWebVersionSync()
    }

    private var lastVersionCheckMs: Long = 0L

    private fun checkForWebVersionSync() {
        val now = System.currentTimeMillis()
        if (now - lastVersionCheckMs < 45_000L) return
        lastVersionCheckMs = now
        Thread {
            try {
                val base = activeBaseUrl.trimEnd('/')
                val url = java.net.URL("$base/version.json?t=$now")
                val conn = (url.openConnection() as java.net.HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 5000
                    readTimeout = 5000
                    useCaches = false
                }
                if (conn.responseCode != 200) return@Thread
                val body = conn.inputStream.bufferedReader().use { it.readText() }
                conn.disconnect()
                val remoteSig = body.hashCode().toString()
                val prefs = getSharedPreferences("lamhah_lite_prefs", Context.MODE_PRIVATE)
                val lastSig = prefs.getString("last_web_version_sig", null)
                if (lastSig == null) {
                    // First launch / after Clear Data: already loading fresh from server, just record signature without reloading
                    prefs.edit().putString("last_web_version_sig", remoteSig).apply()
                } else if (lastSig != remoteSig) {
                    prefs.edit().putString("last_web_version_sig", remoteSig).apply()
                    runOnUiThread {
                        if (isFinishing || isDestroyed) return@runOnUiThread
                        webView.settings.cacheMode = WebSettings.LOAD_DEFAULT
                        webView.clearCache(true)
                        // Unregister stale Flutter Service Worker & clear CacheStorage so new deploy loads 100% immediately
                        webView.evaluateJavascript(
                            "(async()=>{try{if('serviceWorker' in navigator){const regs=await navigator.serviceWorker.getRegistrations();for(const r of regs){await r.unregister();}}if('caches' in window){const ks=await caches.keys();for(const k of ks){await caches.delete(k);}}}catch(e){}location.replace('$base/?v=$now');})();",
                            null
                        )
                    }
                }
            } catch (_: Exception) {
                // Silent best-effort sync
            }
        }.start()
    }

    private fun checkForLiteAppUpdate() {
        Thread {
            try {
                val url = java.net.URL("https://api.github.com/repos/ForexYemeni/Lamhah-Academy/releases/latest")
                val conn = (url.openConnection() as java.net.HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 6000
                    readTimeout = 6000
                    setRequestProperty("Accept", "application/vnd.github+json")
                    setRequestProperty("User-Agent", "LamhahAcademyLite")
                }
                if (conn.responseCode != 200) return@Thread
                val body = conn.inputStream.bufferedReader().use { it.readText() }
                conn.disconnect()
                val json = org.json.JSONObject(body)
                val tag = json.optString("tag_name", "").trim()
                if (!tag.contains("lite", ignoreCase = true)) return@Thread
                val currentVer = packageManager.getPackageInfo(packageName, 0).versionName ?: ""
                val cleanTag = tag.removePrefix("v").removePrefix("V")
                if (cleanTag.isEmpty() || cleanTag == currentVer) return@Thread

                var apkUrl = ""
                val assets = json.optJSONArray("assets")
                if (assets != null) {
                    for (i in 0 until assets.length()) {
                        val asset = assets.optJSONObject(i) ?: continue
                        val name = asset.optString("name", "")
                        if (name.endsWith(".apk", ignoreCase = true)) {
                            apkUrl = asset.optString("browser_download_url", "")
                            break
                        }
                    }
                }
                if (apkUrl.isEmpty()) return@Thread

                runOnUiThread {
                    if (isFinishing || isDestroyed) return@runOnUiThread
                    showLuxuryUpdateDialog(tag, apkUrl)
                }
            } catch (_: Exception) {
                // Silent background check — never disrupts UX
            }
        }.start()
    }

    private fun showLuxuryUpdateDialog(tag: String, apkUrl: String) {
        val dialog = Dialog(this)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(26), dp(24), dp(22))
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#0D2347"), Color.parseColor("#07152C"))
            ).apply {
                cornerRadius = dp(24).toFloat()
                setStroke(dp(2), Color.parseColor("#D4AF37"))
            }
        }

        // Royal Gold circular emblem
        val badge = TextView(this).apply {
            text = "✨"
            textSize = 26f
            gravity = Gravity.CENTER
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(Color.parseColor("#F5D76E"), Color.parseColor("#C9A227"))
            ).apply {
                shape = GradientDrawable.OVAL
            }
            layoutParams = LinearLayout.LayoutParams(dp(62), dp(62)).apply {
                bottomMargin = dp(14)
            }
        }
        card.addView(badge)

        // Version pill
        val pill = TextView(this).apply {
            text = "إصدار جديد  •  $tag"
            setTextColor(Color.parseColor("#F5D76E"))
            textSize = 12.5f
            setTypeface(null, Typeface.BOLD)
            setPadding(dp(14), dp(5), dp(14), dp(5))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1A3561"))
                cornerRadius = dp(20).toFloat()
                setStroke(dp(1), Color.parseColor("#D4AF37"))
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12) }
        }
        card.addView(pill)

        // Title
        val titleTv = TextView(this).apply {
            text = "تحديث فاخر متاح الآن"
            setTextColor(Color.WHITE)
            textSize = 19f
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(8) }
        }
        card.addView(titleTv)

        // Subtitle
        val msgTv = TextView(this).apply {
            text = "يتوفر إصدار أحدث وأسرع من تطبيق أكاديمية لمحة الطبية بتحسينات أداء وتجربة استخدام أكثر سلاسة."
            setTextColor(Color.parseColor("#CBD5E1"))
            textSize = 13.5f
            gravity = Gravity.CENTER
            setLineSpacing(dp(3).toFloat(), 1f)
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(22) }
        }
        card.addView(msgTv)

        // "What's new" — ONLY the admin-authored user-facing message from
        // platform_settings. The technical GitHub release body (package id,
        // signing, URLs) is never displayed to users.
        val userNotes = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString("lite_update_message_user", "") ?: ""
        if (userNotes.isNotBlank()) {
            val notesTv = TextView(this).apply {
                text = "\u2726 \u062c\u062f\u064a\u062f \u0647\u0630\u0627 \u0627\u0644\u0625\u0635\u062f\u0627\u0631\n$userNotes"
                setTextColor(Color.parseColor("#F6DE9D"))
                textSize = 12.5f
                gravity = Gravity.START
                setLineSpacing(dp(3).toFloat(), 1f)
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#0A1D38"))
                    cornerRadius = dp(14).toFloat()
                    setStroke(dp(1), Color.parseColor("#2A4166"))
                }
                setPadding(dp(14), dp(10), dp(14), dp(10))
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(16) }
            }
            card.addView(notesTv)
        }

        // Primary 24K Gold Button
        val updateBtn = TextView(this).apply {
            text = "تحديث الآن"
            setTextColor(Color.parseColor("#0A1D3D"))
            textSize = 15f
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(13), dp(16), dp(13))
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(Color.parseColor("#F5D76E"), Color.parseColor("#C9A227"))
            ).apply {
                cornerRadius = dp(14).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(10) }
            setOnClickListener {
                startLuxuryInAppDownload(dialog, card, tag, apkUrl)
            }
        }
        card.addView(updateBtn)

        // Secondary subtle glass button
        val laterBtn = TextView(this).apply {
            text = "لاحقاً"
            setTextColor(Color.parseColor("#94A3B8"))
            textSize = 13.5f
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(dp(14), dp(10), dp(14), dp(10))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#14284B"))
                cornerRadius = dp(14).toFloat()
                setStroke(dp(1), Color.parseColor("#2A4166"))
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
            setOnClickListener { dialog.dismiss() }
        }
        card.addView(laterBtn)

        dialog.setContentView(card)
        dialog.window?.setLayout((resources.displayMetrics.widthPixels * 0.88).toInt(), ViewGroup.LayoutParams.WRAP_CONTENT)
        dialog.show()
    }

    // Luxury in-app updater: downloads the signed APK with a live gold
    // progress bar inside the update card, then opens the Android installer
    // automatically. DownloadManager keeps the notification as a fallback,
    // so a dismissed card never loses the download.
    private fun startLuxuryInAppDownload(dialog: Dialog, card: LinearLayout, tag: String, apkUrl: String) {
        val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        val downloadId: Long = try {
            val req = DownloadManager.Request(Uri.parse(apkUrl)).apply {
                setTitle("تحديث أكاديمية لمحة Lite ($tag)")
                setDescription("جاري تنزيل أحدث إصدار...")
                setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, "lamhah-academy-lite-$tag.apk")
            }
            dm.enqueue(req)
        } catch (_: Exception) {
            try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(apkUrl))) } catch (_: Exception) {}
            dialog.dismiss()
            return
        }

        card.removeAllViews()
        card.addView(TextView(this).apply {
            text = "✨ الإصدار $tag"
            setTextColor(Color.parseColor("#F5D76E"))
            textSize = 14f
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, dp(4), 0, dp(10))
        })
        val bar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 100
            progressTintList = ColorStateList.valueOf(Color.parseColor("#F5D76E"))
            progressBackgroundTintList = ColorStateList.valueOf(Color.parseColor("#132D57"))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(10) }
        }
        card.addView(bar)
        val statusTv = TextView(this).apply {
            text = "جاري التنزيل داخل التطبيق… 0%"
            setTextColor(Color.parseColor("#CBD5E1"))
            textSize = 12.5f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(6))
        }
        card.addView(statusTv)
        card.addView(TextView(this).apply {
            text = "يمكنك مواصلة تصفح الأكاديمية — سيفتح المثبّت تلقائياً عند اكتمال التنزيل"
            setTextColor(Color.parseColor("#94A3B8"))
            textSize = 11f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(14))
        })
        val hideBtn = TextView(this).apply {
            text = "إخفاء (التنزيل مستمر)"
            setTextColor(Color.parseColor("#93C5FD"))
            textSize = 12.5f
            gravity = Gravity.CENTER
            setPadding(dp(12), dp(8), dp(12), dp(8))
            setOnClickListener { dialog.dismiss() }
        }
        card.addView(hideBtn)

        updateDownloadPollingActive = true
        dialog.setOnDismissListener { updateDownloadPollingActive = false }

        fun pollDownload() {
            if (!updateDownloadPollingActive || isFinishing || isDestroyed) return
            try {
                val q = DownloadManager.Query().setFilterById(downloadId)
                val c: Cursor? = dm.query(q)
                var done = false
                var failed = false
                var percent = 0
                c?.use { cur ->
                    if (cur.moveToFirst()) {
                        val status = cur.getInt(cur.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                        when (status) {
                            DownloadManager.STATUS_SUCCESSFUL -> done = true
                            DownloadManager.STATUS_FAILED -> failed = true
                            DownloadManager.STATUS_RUNNING -> {
                                val got = cur.getLong(cur.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                                val total = cur.getLong(cur.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
                                if (total > 0) percent = ((got * 100) / total).toInt().coerceIn(0, 100)
                            }
                        }
                    }
                }
                if (done) {
                    updateDownloadPollingActive = false
                    bar.progress = 100
                    statusTv.text = "اكتمل التنزيل ✓ — جاري فتح المثبّت…"
                    try {
                        val uri = dm.getUriForDownloadedFile(downloadId)
                        val install = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(install)
                    } catch (_: Exception) {
                        Toast.makeText(this@MainActivity, "اكتمل التنزيل — افتح الملف من الإشعارات لتثبيت التحديث", Toast.LENGTH_LONG).show()
                    }
                    dialog.dismiss()
                    return
                }
                if (failed) {
                    updateDownloadPollingActive = false
                    Toast.makeText(this@MainActivity, "تعذر إكمال التنزيل — أعد المحاولة من الإشعارات", Toast.LENGTH_LONG).show()
                    dialog.dismiss()
                    return
                }
                bar.progress = percent
                statusTv.text = "جاري التنزيل داخل التطبيق… $percent%"
            } catch (_: Exception) {
            }
            mainHandler.postDelayed({ pollDownload() }, 400L)
        }
        mainHandler.postDelayed({ pollDownload() }, 400L)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        val url = intent?.dataString
        if (!url.isNullOrBlank() && isAcademyUrl(url)) {
            webView.loadUrl(url)
        }
    }

    // Feature #4 & #21: Auto-reconnect + Smart Offline Reading Mode (LOAD_CACHE_ELSE_NETWORK)
    private fun registerNetworkMonitor() {
        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            // Check initial connectivity so offline cold-start immediately reads from cache
            val activeNet = cm.activeNetwork
            val caps = cm.getNetworkCapabilities(activeNet)
            val initiallyOnline = caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true
            if (!initiallyOnline) {
                webView.settings.cacheMode = WebSettings.LOAD_CACHE_ELSE_NETWORK
                offlineReadingBanner.visibility = View.VISIBLE
            }

            val req = NetworkRequest.Builder()
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .build()
            networkCallback = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {
                    runOnUiThread {
                        webView.settings.cacheMode = WebSettings.LOAD_DEFAULT
                        if (offlineReadingBanner.visibility == View.VISIBLE) {
                            offlineReadingBanner.visibility = View.GONE
                            Toast.makeText(this@MainActivity, "✅ عاد الاتصال بالإنترنت", Toast.LENGTH_SHORT).show()
                        }
                        if (offlineOverlay.visibility == View.VISIBLE) {
                            offlineOverlay.visibility = View.GONE
                            webView.reload()
                        }
                    }
                }

                override fun onLost(network: Network) {
                    runOnUiThread {
                        webView.settings.cacheMode = WebSettings.LOAD_CACHE_ELSE_NETWORK
                        offlineReadingBanner.visibility = View.VISIBLE
                    }
                }
            }
            cm.registerNetworkCallback(req, networkCallback!!)
        } catch (_: Exception) {
        }
    }

    // Feature #9: Picture-in-Picture (PiP) when pressing Home during fullscreen video
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (fullscreenView != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                val params = PictureInPictureParams.Builder()
                    .setAspectRatio(Rational(16, 9))
                    .build()
                enterPictureInPictureMode(params)
            } catch (_: Exception) {
            }
        }
    }

    private fun pollUntilFlutterPainted(attempt: Int) {
        // Do NOT dismiss early! Wait for Flutter's native 'flutter-first-frame' event (LamhahLite.onAppReady)
        // which fires the exact millisecond the Login/Home screen is painted. Only check if it already fired before hook attached.
        if (splashDismissed || attempt > 80) return
        webView.evaluateJavascript(
            "(function(){try{var fv=document.querySelector('flutter-view,flt-glass-pane');if(!fv||fv.getBoundingClientRect().height<100)return false;var sr=fv.shadowRoot;var c=(sr&&sr.querySelector('canvas'))||document.querySelector('flutter-view canvas,flt-scene-host canvas');return !!(c&&c.width>100&&c.height>100);}catch(e){return false;}})();"
        ) { res ->
            if (res == "true") {
                dismissSplashSmoothly()
            } else {
                mainHandler.postDelayed({ pollUntilFlutterPainted(attempt + 1) }, 80L)
            }
        }
    }

    private fun dismissSplashSmoothly() {
        if (splashDismissed) return
        splashDismissed = true
        splashOverlay.animate()
            .alpha(0f)
            .setDuration(250L)
            .withEndAction {
                ecgAnimator?.cancel()
                splashOverlay.visibility = View.GONE
            }
            .start()
    }

    private fun buildLuxuryOfflineOverlay(): FrameLayout {
        val bg = GradientDrawable(
            GradientDrawable.Orientation.TOP_BOTTOM,
            intArrayOf(Color.parseColor("#040D1A"), Color.parseColor("#0A1D38"))
        )
        val box = FrameLayout(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            background = bg
            visibility = View.GONE
        }
        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(28), dp(28), dp(28), dp(28))
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }
        col.addView(TextView(this).apply {
            text = "تعذّر الاتصال بالإنترنت"
            setTextColor(Color.WHITE)
            textSize = 21f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
        })
        col.addView(TextView(this).apply {
            text = "ستعود أكاديمية لمحة تلقائياً فور عودة الاتصال بالشبكة"
            setTextColor(Color.parseColor("#F6DE9D"))
            textSize = 14f
            gravity = Gravity.CENTER
            setPadding(0, dp(10), 0, dp(24))
        })
        val retryBg = GradientDrawable(
            GradientDrawable.Orientation.LEFT_RIGHT,
            intArrayOf(Color.parseColor("#F3C969"), Color.parseColor("#D49B2A"))
        ).apply { cornerRadius = dp(14).toFloat() }
        col.addView(TextView(this).apply {
            text = "إعادة المحاولة الآن"
            setTextColor(Color.parseColor("#040D1A"))
            textSize = 15f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            background = retryBg
            setPadding(dp(28), dp(12), dp(28), dp(12))
            setOnClickListener {
                it.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                box.visibility = View.GONE
                webView.loadUrl(ACADEMY_URL)
            }
        })
        box.addView(col)
        return box
    }

    private fun buildLuxurySplashOverlay(warm: Boolean = false): FrameLayout {
        val bg = GradientDrawable(
            GradientDrawable.Orientation.TOP_BOTTOM,
            intArrayOf(
                Color.parseColor("#040D1A"),
                Color.parseColor("#0A1D38"),
                Color.parseColor("#133A70")
            )
        )
        val overlay = FrameLayout(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            background = bg
        }

        val auraView = LuxuryAuraView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }
        if (!warm) overlay.addView(auraView)

        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }

        val ringBg = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.parseColor("#0A1D38"))
            setStroke(dp(2), Color.parseColor("#F0C75E"))
        }
        val logoWrap = FrameLayout(this).apply {
            background = ringBg
            layoutParams = LinearLayout.LayoutParams(dp(132), dp(132))
            setPadding(dp(8), dp(8), dp(8), dp(8))
            elevation = dp(12).toFloat()
        }
        val logo = ImageView(this).apply {
            setImageResource(R.drawable.lamhah_logo)
            scaleType = ImageView.ScaleType.CENTER_CROP
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            outlineProvider = object : ViewOutlineProvider() {
                override fun getOutline(view: View, outline: Outline) {
                    outline.setOval(0, 0, view.width, view.height)
                }
            }
            clipToOutline = true
        }
        logoWrap.addView(logo)
        col.addView(logoWrap)

        col.addView(TextView(this).apply {
            text = "أكاديمية لمحة"
            setTextColor(Color.WHITE)
            textSize = 28f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, dp(22), 0, dp(6))
        })

        col.addView(TextView(this).apply {
            text = "كل معرفة تبدأ بـــ لمحة"
            setTextColor(Color.parseColor("#F6DE9D"))
            textSize = 14.5f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(26))
        })

        if (!warm) {
            val ecgView = EcgPulseView(this).apply {
                layoutParams = LinearLayout.LayoutParams(dp(240), dp(52))
            }
            ecgAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
                duration = 1600L
                repeatCount = ValueAnimator.INFINITE
                interpolator = LinearInterpolator()
                addUpdateListener {
                    val p = it.animatedValue as Float
                    ecgView.setPhase(p)
                    auraView.setPhase(p)
                }
                start()
            }
            col.addView(ecgView)
        }

        overlay.addView(col)
        return overlay
    }

    private fun showLuxuryExitDialog() {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val lockEnabled = prefs.getBoolean(KEY_APP_LOCK, false)

        val dialog = Dialog(this)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))

        val cardBg = GradientDrawable(
            GradientDrawable.Orientation.TOP_BOTTOM,
            intArrayOf(Color.parseColor("#0D2345"), Color.parseColor("#040D1A"))
        ).apply {
            cornerRadius = dp(24).toFloat()
            setStroke(dp(2), Color.parseColor("#E6B84C"))
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            background = cardBg
            setPadding(dp(24), dp(26), dp(24), dp(22))
        }

        val ringBg = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.parseColor("#0A1D38"))
            setStroke(dp(2), Color.parseColor("#E6B84C"))
        }
        val logoWrap = FrameLayout(this).apply {
            background = ringBg
            layoutParams = LinearLayout.LayoutParams(dp(68), dp(68))
            setPadding(dp(5), dp(5), dp(5), dp(5))
        }
        val logo = ImageView(this).apply {
            setImageResource(R.drawable.lamhah_logo)
            scaleType = ImageView.ScaleType.CENTER_CROP
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            outlineProvider = object : ViewOutlineProvider() {
                override fun getOutline(view: View, outline: Outline) {
                    outline.setOval(0, 0, view.width, view.height)
                }
            }
            clipToOutline = true
        }
        logoWrap.addView(logo)
        card.addView(logoWrap)

        card.addView(TextView(this).apply {
            text = "هل ترغب في مغادرة الأكاديمية؟"
            setTextColor(Color.WHITE)
            textSize = 18.5f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, dp(16), 0, dp(8))
        })

        card.addView(TextView(this).apply {
            text = "نتمنى رؤيتك مجدداً في أكاديمية لمحة"
            setTextColor(Color.parseColor("#F6DE9D"))
            textSize = 14f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(16))
        })

        // Feature #15 toggle: Optional Biometric / Device Lock
        val lockToggle = TextView(this).apply {
            text = if (lockEnabled) "🔒 قفل التطبيق بالبصمة: مفعّل (اضغط للتعطيل)" else "🔓 تفعيل قفل التطبيق بالبصمة / الرمز"
            setTextColor(Color.parseColor("#93C5FD"))
            textSize = 12.5f
            gravity = Gravity.CENTER
            setPadding(dp(8), dp(6), dp(8), dp(18))
            setOnClickListener {
                it.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                val next = !prefs.getBoolean(KEY_APP_LOCK, false)
                prefs.edit().putBoolean(KEY_APP_LOCK, next).apply()
                Toast.makeText(
                    this@MainActivity,
                    if (next) "تم تفعيل قفل التطبيق بالبصمة ✓" else "تم تعطيل قفل التطبيق",
                    Toast.LENGTH_SHORT
                ).show()
                dialog.dismiss()
            }
        }
        card.addView(lockToggle)

        val btnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
        }

        val stayBg = GradientDrawable(
            GradientDrawable.Orientation.LEFT_RIGHT,
            intArrayOf(Color.parseColor("#F3C969"), Color.parseColor("#D49B2A"))
        ).apply { cornerRadius = dp(14).toFloat() }

        val stayBtn = TextView(this).apply {
            text = "البقاء في الأكاديمية"
            setTextColor(Color.parseColor("#040D1A"))
            textSize = 14f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            background = stayBg
            layoutParams = LinearLayout.LayoutParams(0, dp(46), 1.4f).apply {
                setMargins(dp(6), 0, 0, 0)
            }
            setOnClickListener {
                it.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                dialog.dismiss()
            }
        }

        val exitBg = GradientDrawable().apply {
            cornerRadius = dp(14).toFloat()
            setColor(Color.parseColor("#2A1215"))
            setStroke(dp(1), Color.parseColor("#EF4444"))
        }

        val exitBtn = TextView(this).apply {
            text = "خروج"
            setTextColor(Color.parseColor("#FCA5A5"))
            textSize = 14f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            background = exitBg
            layoutParams = LinearLayout.LayoutParams(0, dp(46), 0.9f).apply {
                setMargins(0, 0, dp(6), 0)
            }
            setOnClickListener {
                it.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                dialog.dismiss()
                // Owner requirement: exit = move to background, NOT destroy.
                // The WebView (and the whole Flutter web app state) survives,
                // so reopening from recents lands on the exact same page 100%
                // instantly — no splash, no reload, no re-download.
                moveTaskToBack(true)
            }
        }

        btnRow.addView(exitBtn)
        btnRow.addView(stayBtn)
        card.addView(btnRow)

        dialog.setContentView(card)
        dialog.window?.setLayout((resources.displayMetrics.widthPixels * 0.88).toInt(), ViewGroup.LayoutParams.WRAP_CONTENT)
        dialog.show()
    }

    override fun onResume() {
        super.onResume()
        syncCentralSettingsAsync()
        initPushNotifications()
        startSessionWatcher()
    }

    override fun onDestroy() {
        mainHandler.removeCallbacks(sessionWatcherRunnable)
        networkCallback?.let {
            try {
                (getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager).unregisterNetworkCallback(it)
            } catch (_: Exception) {
            }
        }
        ecgAnimator?.cancel()
        super.onDestroy()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        webView.saveState(outState)
    }

    @Deprecated("Deprecated in Java")
    // Fixed: previously called webView.webChromeClient (API 26+) while minSdk=23,
    // which crashed Android 6/7 devices when pressing back during fullscreen video.
    //
    // Back order (v7.3.3 — deterministic): 1) close fullscreen video, 2) ask
    // Dart on EVERY back press via window.__lamhahPopRoute(): "true" = Dart
    // popped a route in-app (maybePop, honors PopScope exam guards) or
    // navigated home from a deep-restored start — done. "false" = Flutter is
    // at its home root → server history, else the luxury exit dialog.
    // "nobridge" (function not exported yet) degrades to the exact old
    // behavior, never worse. Every channel is production-proven: Dart→JS via
    // dart:js_interop externals, JS→Kotlin via @JavascriptInterface,
    // Kotlin→JS result via evaluateJavascript callback (syncPushToken).
    override fun onBackPressed() {
        if (fullscreenView != null) {
            hideFullscreenVideo()
            return
        }
        webView.evaluateJavascript(
            "(function(){try{return (typeof window.__lamhahPopRoute==='function')?String(window.__lamhahPopRoute()):'nobridge';}catch(e){return 'nobridge';}})()"
        ) { res ->
            val handled = res?.trim()?.removeSurrounding("\"") == "true"
            if (!handled) {
                if (webView.canGoBack()) webView.goBack() else showLuxuryExitDialog()
            }
        }
    }

    private fun hideFullscreenVideo() {
        fullscreenView?.let { rootLayout.removeView(it) }
        fullscreenView = null
        fullscreenCallback?.onCustomViewHidden()
        fullscreenCallback = null
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode)
        // Leaving PiP must restore the normal portrait web view, not a stuck landscape video overlay.
        if (!isInPictureInPictureMode && fullscreenView != null) hideFullscreenVideo()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == APP_LOCK_REQ && resultCode != RESULT_OK) {
            finish()
            return
        }
        if (requestCode == FILE_CHOOSER_REQ) {
            val res = if (resultCode == RESULT_OK && data?.data != null) arrayOf(data.data!!) else null
            filePathCallback?.onReceiveValue(res)
            filePathCallback = null
        }
    }
}

private class LuxuryAuraView(ctx: Context) : View(ctx) {
    private var phase = 0f
    private val glowPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val ringPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(70, 230, 184, 76)
        style = Paint.Style.STROKE
        strokeWidth = 2.5f
        pathEffect = DashPathEffect(floatArrayOf(18f, 14f), 0f)
    }
    private val starPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(120, 246, 222, 157)
        style = Paint.Style.FILL
    }

    fun setPhase(p: Float) {
        phase = p
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val cx = width / 2f
        val cy = height * 0.42f
        val pulse = 1f + 0.08f * kotlin.math.sin(phase * 2.0 * Math.PI).toFloat()
        val radius = width * 0.42f * pulse
        glowPaint.shader = RadialGradient(
            cx, cy, radius,
            intArrayOf(Color.argb(65, 230, 184, 76), Color.argb(18, 230, 184, 76), Color.TRANSPARENT),
            floatArrayOf(0f, 0.55f, 1f),
            Shader.TileMode.CLAMP
        )
        canvas.drawCircle(cx, cy, radius, glowPaint)

        canvas.save()
        canvas.rotate(phase * 360f, cx, cy)
        canvas.drawCircle(cx, cy, width * 0.25f, ringPaint)
        canvas.restore()

        for (i in 0 until 14) {
            val angle = (i * 25.7f + phase * 36f) * (Math.PI / 180.0)
            val dist = width * (0.28f + (i % 4) * 0.08f)
            val sx = cx + (kotlin.math.cos(angle) * dist).toFloat()
            val sy = cy + (kotlin.math.sin(angle) * dist * 1.15).toFloat()
            canvas.drawCircle(sx, sy, 2.5f + (i % 3), starPaint)
        }
    }
}

private class EcgPulseView(ctx: Context) : View(ctx) {
    private var phase = 0f
    private val bloomPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(95, 230, 184, 76)
        style = Paint.Style.STROKE
        strokeWidth = 12f
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#F6DE9D")
        style = Paint.Style.STROKE
        strokeWidth = 4.5f
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val path = Path()

    fun setPhase(p: Float) {
        phase = p
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat()
        val h = height.toFloat()
        val mid = h * 0.55f
        val cx = w * (0.18f + 0.64f * phase)
        path.reset()
        path.moveTo(0f, mid)
        path.lineTo((cx - 75f).coerceAtLeast(0f), mid)
        path.lineTo(cx - 45f, mid - 12f)
        path.lineTo(cx - 25f, mid + 10f)
        path.lineTo(cx - 8f, mid - 42f)
        path.lineTo(cx + 10f, mid + 28f)
        path.lineTo(cx + 28f, mid - 14f)
        path.lineTo(cx + 50f, mid)
        path.lineTo(w, mid)
        canvas.drawPath(path, bloomPaint)
        canvas.drawPath(path, paint)
    }
}
