package com.lamhah.academy.lite

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.app.Activity
import android.app.AlertDialog
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.view.animation.LinearInterpolator
import android.webkit.*
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import org.json.JSONArray
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : Activity() {

    private lateinit var rootLayout: FrameLayout
    private lateinit var webView: WebView
    private lateinit var splashOverlay: FrameLayout
    private var ecgAnimator: ValueAnimator? = null
    private var splashDismissed = false
    private var filePathCallback: ValueCallback<Array<Uri>>? = null
    private var fullscreenView: View? = null
    private var fullscreenCallback: WebChromeClient.CustomViewCallback? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    companion object {
        private const val ACADEMY_URL = "https://lamhaacademy.web.app/"
        private const val SUPABASE_REST_SETTINGS_URL =
            "https://ebsnhvrdabbvtcmzenqo.supabase.co/rest/v1/platform_settings?id=eq.1&select=block_screenshots"
        private const val SUPABASE_ANON_KEY =
            "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVic25odnJkYWJidnRjbXplbnFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MjU1NjIsImV4cCI6MjExMjQwMTU2Mn0.sRicYHJzTPWZcpNn-H1YbtQ6jKxBj-mNsovsfFz5yy8"
        private const val FILE_CHOOSER_REQ = 3001
        private val ALLOWED_HOSTS = listOf(
            "lamhaacademy.web.app", "firebaseapp.com", "supabase.co",
            "youtube.com", "youtu.be", "youtube-nocookie.com",
            "gstatic.com", "googleapis.com"
        )
    }

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    private fun applyScreenshotProtection(enabled: Boolean) {
        if (enabled) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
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
                        val block = arr.getJSONObject(0).optBoolean("block_screenshots", false)
                        runOnUiThread { applyScreenshotProtection(block) }
                    }
                }
                conn.disconnect()
            } catch (_: Exception) {
            }
        }.start()
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        window.statusBarColor = Color.parseColor("#040D1A")
        window.navigationBarColor = Color.parseColor("#040D1A")
        applyScreenshotProtection(false)

        rootLayout = FrameLayout(this).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(Color.parseColor("#040D1A"))
        }

        // 1. Full-screen WebView mounted IMMEDIATELY with real screen dimensions
        webView = WebView(this).apply {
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
                    pollUntilFlutterPainted(0)
                }
            }
            webChromeClient = object : WebChromeClient() {
                override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                    fullscreenView = view
                    fullscreenCallback = callback
                    requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                    rootLayout.addView(view)
                }

                override fun onHideCustomView() {
                    fullscreenView?.let { rootLayout.removeView(it) }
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
        }
        rootLayout.addView(webView)

        // 2. Ultra-Luxury Cinematic Golden ECG Splash Overlay ON TOP of WebView
        splashOverlay = buildLuxurySplashOverlay()
        rootLayout.addView(splashOverlay)

        setContentView(rootLayout)

        if (savedInstanceState != null) {
            webView.restoreState(savedInstanceState)
            dismissSplashSmoothly()
        } else {
            webView.loadUrl(ACADEMY_URL)
            // Safety cap (12s) so splash never blocks forever on very slow networks
            mainHandler.postDelayed({ dismissSplashSmoothly() }, 12_000L)
        }
    }

    private fun pollUntilFlutterPainted(attempt: Int) {
        if (splashDismissed || attempt > 30) {
            dismissSplashSmoothly()
            return
        }
        webView.evaluateJavascript(
            "(function(){return !!(document.querySelector('flutter-view,flt-glass-pane') && document.querySelector('flutter-view,flt-glass-pane').getBoundingClientRect().height > 100);})();"
        ) { res ->
            if (res == "true") {
                // Give Flutter Web 400ms to finish its very first frame paint behind the splash
                mainHandler.postDelayed({ dismissSplashSmoothly() }, 400L)
            } else {
                mainHandler.postDelayed({ pollUntilFlutterPainted(attempt + 1) }, 350L)
            }
        }
    }

    private fun dismissSplashSmoothly() {
        if (splashDismissed) return
        splashDismissed = true
        splashOverlay.animate()
            .alpha(0f)
            .setDuration(450L)
            .withEndAction {
                ecgAnimator?.cancel()
                splashOverlay.visibility = View.GONE
            }
            .start()
    }

    private fun buildLuxurySplashOverlay(): FrameLayout {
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

        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }

        // Golden ring + original ic_launcher
        val ringBg = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.parseColor("#08162B"))
            setStroke(dp(2), Color.parseColor("#E6B84C"))
        }
        val logoWrap = FrameLayout(this).apply {
            background = ringBg
            layoutParams = LinearLayout.LayoutParams(dp(124), dp(124))
            setPadding(dp(12), dp(12), dp(12), dp(12))
        }
        val logo = ImageView(this).apply {
            setImageResource(R.drawable.ic_launcher)
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }
        logoWrap.addView(logo)
        col.addView(logoWrap)

        val title = TextView(this).apply {
            text = "أكاديمية لمحة"
            setTextColor(Color.WHITE)
            textSize = 26f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, dp(20), 0, dp(6))
        }
        col.addView(title)

        val sub = TextView(this).apply {
            text = "تعلّم اليوم… واصنع مستقبلك"
            setTextColor(Color.parseColor("#F6DE9D"))
            textSize = 14f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(22))
        }
        col.addView(sub)

        val ecgView = EcgPulseView(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(220), dp(46))
        }
        ecgAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 1500L
            repeatCount = ValueAnimator.INFINITE
            interpolator = LinearInterpolator()
            addUpdateListener { ecgView.setPhase(it.animatedValue as Float) }
            start()
        }
        col.addView(ecgView)

        overlay.addView(col)
        return overlay
    }

    override fun onResume() {
        super.onResume()
        syncCentralSettingsAsync()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        webView.saveState(outState)
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        when {
            fullscreenView != null -> webView.webChromeClient?.onHideCustomView()
            webView.canGoBack() -> webView.goBack()
            else -> {
                AlertDialog.Builder(this)
                    .setTitle("هل ترغب في مغادرة الأكاديمية؟")
                    .setMessage("نتمنى رؤيتك مجدداً في أكاديمية لمحة")
                    .setPositiveButton("البقاء في الأكاديمية", null)
                    .setNegativeButton("خروج") { _, _ -> finish() }
                    .show()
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
}

private class EcgPulseView(ctx: Context) : View(ctx) {
    private var phase = 0f
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#E6B84C")
        style = Paint.Style.STROKE
        strokeWidth = 5f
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
        path.lineTo(cx - 8f, mid - 40f)
        path.lineTo(cx + 10f, mid + 26f)
        path.lineTo(cx + 28f, mid - 14f)
        path.lineTo(cx + 50f, mid)
        path.lineTo(w, mid)
        canvas.drawPath(path, paint)
    }
}
