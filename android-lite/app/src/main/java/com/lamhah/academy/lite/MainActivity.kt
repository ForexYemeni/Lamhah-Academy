package com.lamhah.academy.lite

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.app.Activity
import android.app.Dialog
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.graphics.*
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.view.Gravity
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

        // Animated cinematic ambient golden aura + floating stardust particles behind everything
        val auraView = LuxuryAuraView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }
        overlay.addView(auraView)

        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }

        // Perfectly circular ic_launcher inside a glowing golden ring (ZERO square corners!)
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
            setImageResource(R.drawable.ic_launcher)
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

        val title = TextView(this).apply {
            text = "أكاديمية لمحة"
            setTextColor(Color.WHITE)
            textSize = 28f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, dp(22), 0, dp(6))
        }
        col.addView(title)

        val sub = TextView(this).apply {
            text = "تعلّم اليوم… واصنع مستقبلك"
            setTextColor(Color.parseColor("#F6DE9D"))
            textSize = 14.5f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(26))
        }
        col.addView(sub)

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

        overlay.addView(col)
        return overlay
    }

    private fun showLuxuryExitDialog() {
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

        // Circular golden-ringed logo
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
            setImageResource(R.drawable.ic_launcher)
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
            setPadding(0, 0, 0, dp(22))
        })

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
            setOnClickListener { dialog.dismiss() }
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
                dialog.dismiss()
                finish()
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
            else -> showLuxuryExitDialog()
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

        // Slowly rotating golden orbital ring
        canvas.save()
        canvas.rotate(phase * 360f, cx, cy)
        canvas.drawCircle(cx, cy, width * 0.25f, ringPaint)
        canvas.restore()

        // Subtle floating golden stardust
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
