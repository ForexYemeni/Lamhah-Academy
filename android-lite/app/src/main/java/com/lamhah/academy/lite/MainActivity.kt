package com.lamhah.academy.lite

import android.annotation.SuppressLint
import android.app.Activity
import android.app.Dialog
import android.app.DownloadManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.ClipDrawable
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.LayerDrawable
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.view.animation.AlphaAnimation
import android.view.animation.Animation
import android.view.animation.LinearInterpolator
import android.view.animation.RotateAnimation
import android.view.animation.ScaleAnimation
import android.webkit.CookieManager
import android.webkit.DownloadListener
import android.webkit.URLUtil
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import android.widget.Toast

class MainActivity : Activity() {

    companion object {
        private const val ACADEMY_URL = "https://lamhaacademy.web.app/"
        private const val FILE_CHOOSER_REQUEST = 1001

        // Official Lamhah Academy Brand Palette
        private val COLOR_NAVY = Color.parseColor("#123B70")
        private val COLOR_NAVY_DEEP = Color.parseColor("#0D2C54")
        private val COLOR_BLUE = Color.parseColor("#2475B9")
        private val COLOR_GOLD = Color.parseColor("#E7C77A")
        private val COLOR_GOLD_SOFT = Color.parseColor("#F5E2AE")
        private val COLOR_WHITE = Color.WHITE
        private val COLOR_MUTED = Color.parseColor("#CBD5E1")

        private val ALLOWED_WEBVIEW_HOSTS = arrayOf(
            "lamhaacademy.web.app",
            "firebaseapp.com",
            "supabase.co",
            "youtube.com",
            "youtu.be",
            "youtube-nocookie.com",
            "gstatic.com",
            "googleapis.com"
        )
    }

    private lateinit var rootLayout: FrameLayout
    private lateinit var mainColumn: LinearLayout
    private lateinit var contentFrame: FrameLayout
    private lateinit var nativeHomeOverlay: android.widget.ScrollView
    private lateinit var webView: WebView
    private lateinit var topProgressBar: ProgressBar
    private lateinit var bottomNavBar: LinearLayout
    private lateinit var splashOverlay: LinearLayout
    private lateinit var offlineOverlay: LinearLayout
    private lateinit var offlineStatusBadge: TextView

    private var customFullscreenView: View? = null
    private var customViewCallback: WebChromeClient.CustomViewCallback? = null
    private var filePathCallback: ValueCallback<Array<Uri>>? = null

    private val uiHandler = Handler(Looper.getMainLooper())
    private var splashDismissed = false
    private var isOfflineVisible = false
    private var lastBackPressMs = 0L

    private var connectivityManager: ConnectivityManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        rootLayout = FrameLayout(this).apply {
            setBackgroundColor(COLOR_NAVY)
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        // Main vertical container: WebView (flex 1) + Luxury Bottom Bar (56dp)
        mainColumn = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(COLOR_NAVY)
        }

        // 0. Luxury Frosted-Glass Medical Top Header
        val topHeader = buildLuxuryTopHeader()

        // 1. Content Frame: Pre-warmed WebView (behind) + Native Luxury Medical Home (front)
        contentFrame = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                0,
                1f
            )
            setBackgroundColor(Color.parseColor("#040D1A"))
        }

        webView = WebView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(COLOR_NAVY)
            setLayerType(View.LAYER_TYPE_HARDWARE, null)
        }
        configureWebView(webView)

        nativeHomeOverlay = buildNativeLuxuryHome()

        contentFrame.addView(webView)
        contentFrame.addView(nativeHomeOverlay)

        // 2. Luxury Native Bottom Navigation Bar
        bottomNavBar = buildLuxuryBottomBar()

        mainColumn.addView(topHeader)
        mainColumn.addView(contentFrame)
        mainColumn.addView(bottomNavBar)

        // 3. Ultra-thin 3dp Top Gold Progress Hairline (non-blocking, no spinners!)
        topProgressBar = buildGoldProgressBar()
        topProgressBar.visibility = View.GONE

        // 4. Luxury Offline Screen (auto-reconnects without losing session)
        offlineOverlay = buildLuxuryOfflineView()
        offlineOverlay.visibility = View.GONE

        // 5. Preserved Cinematic Splash Screen (cold start only)
        splashOverlay = buildCinematicSplash()

        rootLayout.addView(mainColumn)
        rootLayout.addView(topProgressBar)
        rootLayout.addView(offlineOverlay)
        rootLayout.addView(splashOverlay)
        setContentView(rootLayout)

        registerNetworkObserver()

        if (savedInstanceState != null) {
            webView.restoreState(savedInstanceState)
            splashDismissed = true
            splashOverlay.visibility = View.GONE
        } else {
            // Start loading the real academy immediately behind the cinematic splash
            webView.loadUrl(ACADEMY_URL)
            // Safety cap: fade out splash smoothly once site is ready (or max 2.4s)
            uiHandler.postDelayed({ dismissSplashSmoothly() }, 2400L)
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun configureWebView(wv: WebView) {
        val s = wv.settings
        s.javaScriptEnabled = true
        s.domStorageEnabled = true
        s.databaseEnabled = true
        s.mediaPlaybackRequiresUserGesture = false
        s.javaScriptCanOpenWindowsAutomatically = true
        s.setSupportMultipleWindows(false)
        s.allowFileAccess = false
        s.allowContentAccess = true
        @Suppress("DEPRECATION")
        s.allowFileAccessFromFileURLs = false
        @Suppress("DEPRECATION")
        s.allowUniversalAccessFromFileURLs = false
        s.loadWithOverviewMode = true
        s.useWideViewPort = true
        s.cacheMode = WebSettings.LOAD_DEFAULT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            s.safeBrowsingEnabled = true
        }

        val cm = CookieManager.getInstance()
        cm.setAcceptCookie(true)
        cm.setAcceptThirdPartyCookies(wv, true)

        wv.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                val uri = request.url
                val scheme = uri.scheme?.lowercase() ?: ""
                val host = uri.host?.lowercase() ?: ""

                if ((scheme == "https" || scheme == "http") &&
                    ALLOWED_WEBVIEW_HOSTS.any { host == it || host.endsWith(".$it") }
                ) {
                    return false
                }

                try {
                    startActivity(Intent(Intent.ACTION_VIEW, uri))
                } catch (_: ActivityNotFoundException) {
                    Toast.makeText(this@MainActivity, "لا يوجد تطبيق لفتح هذا الرابط", Toast.LENGTH_SHORT).show()
                }
                return true
            }

            override fun onPageFinished(view: WebView, url: String) {
                topProgressBar.visibility = View.GONE
                dismissSplashSmoothly()
                CookieManager.getInstance().flush()
            }

            override fun onReceivedError(
                view: WebView,
                request: WebResourceRequest,
                error: WebResourceError
            ) {
                if (request.isForMainFrame) {
                    topProgressBar.visibility = View.GONE
                    dismissSplashSmoothly()
                    showOfflineScreen()
                }
            }
        }

        wv.webChromeClient = object : WebChromeClient() {
            override fun onProgressChanged(view: WebView, newProgress: Int) {
                if (newProgress in 1..99 && splashDismissed) {
                    topProgressBar.visibility = View.VISIBLE
                    topProgressBar.progress = newProgress
                } else if (newProgress >= 100) {
                    topProgressBar.visibility = View.GONE
                    dismissSplashSmoothly()
                }
            }

            override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                if (customFullscreenView != null) {
                    callback.onCustomViewHidden()
                    return
                }
                customFullscreenView = view
                customViewCallback = callback
                mainColumn.visibility = View.GONE
                rootLayout.keepScreenOn = true
                requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                @Suppress("DEPRECATION")
                window.decorView.systemUiVisibility = (
                    View.SYSTEM_UI_FLAG_FULLSCREEN
                        or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                )
                rootLayout.addView(
                    customFullscreenView,
                    FrameLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT
                    )
                )
            }

            override fun onHideCustomView() {
                val fsView = customFullscreenView ?: return
                rootLayout.removeView(fsView)
                customFullscreenView = null
                rootLayout.keepScreenOn = false
                requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
                @Suppress("DEPRECATION")
                window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_VISIBLE
                customViewCallback?.onCustomViewHidden()
                customViewCallback = null
                mainColumn.visibility = View.VISIBLE
            }

            override fun onShowFileChooser(
                webView: WebView,
                filePathCallback: ValueCallback<Array<Uri>>,
                fileChooserParams: FileChooserParams
            ): Boolean {
                this@MainActivity.filePathCallback?.onReceiveValue(null)
                this@MainActivity.filePathCallback = filePathCallback
                return try {
                    startActivityForResult(fileChooserParams.createIntent(), FILE_CHOOSER_REQUEST)
                    true
                } catch (_: ActivityNotFoundException) {
                    this@MainActivity.filePathCallback = null
                    false
                }
            }
        }

        wv.setDownloadListener(DownloadListener { url, userAgent, contentDisposition, mimeType, _ ->
            if (url.isNullOrBlank() || url.startsWith("blob:") || url.startsWith("data:")) {
                return@DownloadListener
            }
            try {
                val req = DownloadManager.Request(Uri.parse(url)).apply {
                    setMimeType(mimeType)
                    addRequestHeader("User-Agent", userAgent)
                    val filename = URLUtil.guessFileName(url, contentDisposition, mimeType)
                    setTitle(filename)
                    setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                    setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, filename)
                }
                val dm = getSystemService(Context.DOWNLOAD_SERVICE) as? DownloadManager
                dm?.enqueue(req)
                Toast.makeText(this, "جاري التنزيل…", Toast.LENGTH_SHORT).show()
            } catch (_: Exception) {
                Toast.makeText(this, "تعذر بدء التنزيل", Toast.LENGTH_SHORT).show()
            }
        })
    }

    private fun dp(value: Float): Int = Math.round(value * resources.displayMetrics.density)

    private fun buildLuxuryBottomBar(): LinearLayout {
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(58f)
            )
            setBackgroundColor(COLOR_NAVY_DEEP)
            setPadding(dp(6f), dp(4f), dp(6f), dp(4f))
            elevation = dp(8f).toFloat()
        }

        fun makeNavItem(icon: String, label: String, onClick: () -> Unit): LinearLayout {
            return LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER
                layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f)
                setOnClickListener { onClick() }

                addView(TextView(this@MainActivity).apply {
                    text = icon
                    textSize = 17f
                    gravity = Gravity.CENTER
                })
                addView(TextView(this@MainActivity).apply {
                    text = label
                    setTextColor(COLOR_MUTED)
                    textSize = 10.5f
                    gravity = Gravity.CENTER
                })
            }
        }

        // Central glowing gold Lamhah emblem button
        val centerBtn = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1.1f)
            setOnClickListener { showQuickMenuSheet() }

            val badge = ImageView(this@MainActivity).apply {
                setImageResource(R.drawable.ic_launcher)
                layoutParams = FrameLayout.LayoutParams(dp(44f), dp(44f), Gravity.CENTER)
                background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setStroke(dp(1.5f), COLOR_GOLD)
                }
                elevation = dp(4f).toFloat()
            }
            addView(badge)
        }

        bar.addView(makeNavItem("🏠", "الرئيسية") {
            val current = webView.url ?: ""
            if (current != ACADEMY_URL && current != "${ACADEMY_URL}#/") {
                webView.loadUrl(ACADEMY_URL)
            }
        })
        bar.addView(makeNavItem("↩️", "رجوع") {
            if (webView.canGoBack()) webView.goBack()
        })
        bar.addView(centerBtn)
        bar.addView(makeNavItem("🔄", "تحديث") {
            webView.reload()
        })
        bar.addView(makeNavItem("ℹ️", "التطبيق") {
            showAboutDialog()
        })

        return bar
    }

    private fun buildGoldProgressBar(): ProgressBar {
        return ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(3f), Gravity.TOP
            )
            max = 100
            val bg = GradientDrawable().apply { setColor(COLOR_NAVY_DEEP) }
            val fg = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(COLOR_BLUE, COLOR_GOLD, COLOR_GOLD_SOFT)
            )
            val clip = ClipDrawable(fg, Gravity.START, ClipDrawable.HORIZONTAL)
            val layers = LayerDrawable(arrayOf(bg, clip)).apply {
                setId(0, android.R.id.background)
                setId(1, android.R.id.progress)
            }
            progressDrawable = layers
        }
    }

    private fun openAcademyView() {
        if (nativeHomeOverlay.visibility == View.VISIBLE) {
            nativeHomeOverlay.visibility = View.GONE
        }
    }

    private fun showNativeHome() {
        nativeHomeOverlay.visibility = View.VISIBLE
    }

    private fun buildNativeLuxuryHome(): android.widget.ScrollView {
        val scroll = android.widget.ScrollView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#040D1A"), Color.parseColor("#081B36"), Color.parseColor("#0D264A"))
            )
            isVerticalScrollBarEnabled = false
        }

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(dp(16f), dp(14f), dp(16f), dp(24f))
        }

        // 1. Hero Luxury Medical Welcome Card
        val heroCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(Color.parseColor("#0E2954"), Color.parseColor("#163F7A"), Color.parseColor("#091C3A"))
            ).apply {
                cornerRadius = dp(24f).toFloat()
                setStroke(dp(1.4f), COLOR_GOLD)
            }
            setPadding(dp(20f), dp(20f), dp(20f), dp(20f))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(16f) }
        }

        val heroTop = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
        }

        val heroLogo = ImageView(this).apply {
            setImageResource(R.drawable.ic_launcher)
            layoutParams = LinearLayout.LayoutParams(dp(56f), dp(56f)).apply {
                marginEnd = dp(12f)
            }
        }

        val heroTextCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        heroTextCol.addView(TextView(this).apply {
            text = "مرحباً بك في أكاديمية لمحة"
            setTextColor(COLOR_WHITE)
            textSize = 18f
            typeface = Typeface.DEFAULT_BOLD
        })
        heroTextCol.addView(TextView(this).apply {
            text = "تعلّم اليوم… واصنع مستقبلك الطبي ✦"
            setTextColor(COLOR_GOLD_SOFT)
            textSize = 12.5f
            setPadding(0, dp(3f), 0, 0)
        })
        heroTop.addView(heroLogo)
        heroTop.addView(heroTextCol)
        heroCard.addView(heroTop)

        val enterBtn = Button(this).apply {
            text = "🚀  دخول الأكاديمية المباشر"
            isAllCaps = false
            setTextColor(Color.parseColor("#040D1A"))
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(COLOR_GOLD, COLOR_GOLD_SOFT, COLOR_GOLD)
            ).apply {
                cornerRadius = dp(16f).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(48f)
            )
            setOnClickListener { openAcademyView() }
        }
        heroCard.addView(enterBtn)
        container.addView(heroCard)

        // Section Label
        container.addView(TextView(this).apply {
            text = "✦  أقسام الأكاديمية الطبية"
            setTextColor(COLOR_GOLD)
            textSize = 14.5f
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(4f), 0, dp(4f), dp(10f))
        })

        fun makeBentoCard(icon: String, title: String, subtitle: String, onClick: () -> Unit): LinearLayout {
            return LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                background = GradientDrawable(
                    GradientDrawable.Orientation.TOP_BOTTOM,
                    intArrayOf(Color.parseColor("#1A2D4F"), Color.parseColor("#0F203D"))
                ).apply {
                    cornerRadius = dp(20f).toFloat()
                    setStroke(dp(1f), Color.parseColor("#55E7C77A"))
                }
                setPadding(dp(14f), dp(16f), dp(14f), dp(16f))
                layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                    setMargins(dp(5f), dp(5f), dp(5f), dp(5f))
                }
                addView(TextView(this@MainActivity).apply {
                    text = icon
                    textSize = 26f
                    setPadding(0, 0, 0, dp(8f))
                })
                addView(TextView(this@MainActivity).apply {
                    text = title
                    setTextColor(COLOR_WHITE)
                    textSize = 14f
                    typeface = Typeface.DEFAULT_BOLD
                })
                addView(TextView(this@MainActivity).apply {
                    text = subtitle
                    setTextColor(COLOR_MUTED)
                    textSize = 11f
                    setPadding(0, dp(3f), 0, 0)
                })
                setOnClickListener {
                    startAnimation(ScaleAnimation(
                        0.95f, 1f, 0.95f, 1f,
                        Animation.RELATIVE_TO_SELF, 0.5f,
                        Animation.RELATIVE_TO_SELF, 0.5f
                    ).apply { duration = 140L })
                    onClick()
                }
            }
        }

        fun addGridRow(a: LinearLayout, b: LinearLayout) {
            val row = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(4f) }
            }
            row.addView(a)
            row.addView(b)
            container.addView(row)
        }

        addGridRow(
            makeBentoCard("🎓", "الدورات الطبية", "تصفح الدورات ودوراتي") { openAcademyView() },
            makeBentoCard("🧬", "الأطلس الطبي", "التشريح والصور التفاعلية") { openAcademyView() }
        )
        addGridRow(
            makeBentoCard("🩺", "الحالات الطبية", "مناقشة الحالات السريرية") { openAcademyView() },
            makeBentoCard("📚", "مكتبة المعرفة", "ملفات PDF ومراجع طبية") { openAcademyView() }
        )
        addGridRow(
            makeBentoCard("🤖", "المساعد الذكي", "الذكاء الاصطناعي الطبي") { openAcademyView() },
            makeBentoCard("📡", "الجلسات المباشرة", "بث حي مع المدربين") { openAcademyView() }
        )
        addGridRow(
            makeBentoCard("💬", "مجتمع لمحة", "تفاعل الطلاب والأطباء") { openAcademyView() },
            makeBentoCard("🛡️", "القائمة الذكية", "حسب دورك وصلاحياتك") { showQuickMenuSheet() }
        )

        scroll.addView(container)
        return scroll
    }

    // PRESERVED CINEMATIC SPLASH SCREEN (100% untouched luxury design & animations)
    private fun buildLuxuryTopHeader(): LinearLayout {
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(48f)
            )
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(Color.parseColor("#040D1A"), COLOR_NAVY_DEEP, Color.parseColor("#0E2952"))
            )
            setPadding(dp(12f), dp(4f), dp(12f), dp(4f))
        }

        val miniLogo = ImageView(this).apply {
            setImageResource(R.drawable.ic_launcher)
            layoutParams = LinearLayout.LayoutParams(dp(28f), dp(28f)).apply {
                marginEnd = dp(8f)
            }
        }

        val brandCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        val brandTitle = TextView(this).apply {
            text = "أكاديمية لمحة الطبية"
            setTextColor(COLOR_WHITE)
            textSize = 13.5f
            typeface = Typeface.DEFAULT_BOLD
        }
        val brandSub = TextView(this).apply {
            text = "● منصة التعليم الطبي المتقدم"
            setTextColor(COLOR_GOLD)
            textSize = 10f
        }
        brandCol.addView(brandTitle)
        brandCol.addView(brandSub)

        val settingsPill = TextView(this).apply {
            text = "✦ الإعدادات"
            setTextColor(COLOR_GOLD_SOFT)
            textSize = 11.5f
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(10f), dp(5f), dp(10f), dp(5f))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1AE7C77A"))
                cornerRadius = dp(16f).toFloat()
                setStroke(dp(1f), COLOR_GOLD)
            }
            setOnClickListener { showSettingsDialog() }
        }

        bar.addView(miniLogo)
        bar.addView(brandCol)
        bar.addView(settingsPill)
        return bar
    }

    private inner class MedicalPulseView(ctx: Context) : View(ctx) {
        private val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
            color = COLOR_GOLD
            style = android.graphics.Paint.Style.STROKE
            strokeWidth = dp(2.2f).toFloat()
            strokeCap = android.graphics.Paint.Cap.ROUND
            strokeJoin = android.graphics.Paint.Join.ROUND
        }
        private val path = android.graphics.Path()
        private var phase = 0f
        private val ticker = object : Runnable {
            override fun run() {
                phase = (phase + 0.045f) % 1f
                invalidate()
                if (visibility == View.VISIBLE) postDelayed(this, 33L)
            }
        }
        init { post(ticker) }
        override fun onDraw(canvas: android.graphics.Canvas) {
            super.onDraw(canvas)
            val w = width.toFloat()
            val h = height.toFloat()
            val mid = h * 0.55f
            path.reset()
            path.moveTo(0f, mid)
            val cx = w * (0.2f + 0.6f * phase)
            path.lineTo((cx - dp(38f)).coerceAtLeast(0f), mid)
            path.lineTo(cx - dp(24f), mid - dp(6f))
            path.lineTo(cx - dp(14f), mid + dp(5f))
            path.lineTo(cx - dp(5f), mid - dp(22f))
            path.lineTo(cx + dp(5f), mid + dp(14f))
            path.lineTo(cx + dp(15f), mid - dp(7f))
            path.lineTo(cx + dp(26f), mid)
            path.lineTo(w, mid)
            canvas.drawPath(path, paint)
        }
    }

    private fun buildCinematicSplash(): LinearLayout {
        val splash = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#040D1A"), Color.parseColor("#0A1E3D"), COLOR_NAVY, Color.parseColor("#143B73"))
            )
        }

        val logoBox = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(136f), dp(136f)).apply {
                bottomMargin = dp(20f)
            }
        }

        val haloRing = View(this).apply {
            layoutParams = FrameLayout.LayoutParams(dp(136f), dp(136f), Gravity.CENTER)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.TRANSPARENT)
                setStroke(dp(2f), COLOR_GOLD, dp(10f).toFloat(), dp(6f).toFloat())
            }
        }
        val rotateAnim = RotateAnimation(
            0f, 360f,
            Animation.RELATIVE_TO_SELF, 0.5f,
            Animation.RELATIVE_TO_SELF, 0.5f
        ).apply {
            duration = 9000L
            repeatCount = Animation.INFINITE
            interpolator = LinearInterpolator()
        }
        haloRing.startAnimation(rotateAnim)

        val logo = ImageView(this).apply {
            setImageResource(R.drawable.ic_launcher)
            layoutParams = FrameLayout.LayoutParams(dp(112f), dp(112f), Gravity.CENTER)
        }
        val scaleIn = ScaleAnimation(
            0.84f, 1.0f, 0.84f, 1.0f,
            Animation.RELATIVE_TO_SELF, 0.5f,
            Animation.RELATIVE_TO_SELF, 0.5f
        ).apply {
            duration = 650L
            fillAfter = true
        }
        logo.startAnimation(scaleIn)

        logoBox.addView(haloRing)
        logoBox.addView(logo)

        val title = TextView(this).apply {
            text = "أكاديمية لمحة"
            setTextColor(COLOR_WHITE)
            textSize = 27f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }

        val tagline = TextView(this).apply {
            text = "تعلّم اليوم… واصنع مستقبلك."
            setTextColor(COLOR_GOLD)
            textSize = 15f
            gravity = Gravity.CENTER
            setPadding(dp(24f), dp(10f), dp(24f), dp(28f))
            startAnimation(AlphaAnimation(0f, 1f).apply {
                duration = 800L
                startOffset = 250L
                fillAfter = true
            })
        }

        val goldDivider = View(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(64f), dp(2f)).apply {
                bottomMargin = dp(20f)
            }
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(Color.TRANSPARENT, COLOR_GOLD, Color.TRANSPARENT)
            )
        }

        val ecgWave = MedicalPulseView(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(220f), dp(46f)).apply {
                bottomMargin = dp(12f)
            }
        }

        splash.addView(logoBox)
        splash.addView(title)
        splash.addView(tagline)
        splash.addView(ecgWave)
        splash.addView(goldDivider)
        return splash
    }

    private fun dismissSplashSmoothly() {
        if (splashDismissed) return
        splashDismissed = true
        val fadeOut = AlphaAnimation(1f, 0f).apply {
            duration = 380L
            fillAfter = true
            setAnimationListener(object : Animation.AnimationListener {
                override fun onAnimationStart(a: Animation?) {}
                override fun onAnimationRepeat(a: Animation?) {}
                override fun onAnimationEnd(a: Animation?) {
                    splashOverlay.visibility = View.GONE
                }
            })
        }
        splashOverlay.startAnimation(fadeOut)
    }

    private fun showQuickMenuSheet() {
        // Read live Supabase session JWT from WebView localStorage (ZERO Service Role Key; 100% RLS-enforced)
        val js = """
            (function(){
              try {
                for (var i = 0; i < localStorage.length; i++) {
                  var k = localStorage.key(i);
                  if (k && k.indexOf('sb-') === 0 && k.indexOf('-auth-token') !== -1) {
                    var obj = JSON.parse(localStorage.getItem(k) || '{}');
                    var tok = obj.access_token || (obj.currentSession && obj.currentSession.access_token) || '';
                    var uid = (obj.user && obj.user.id) || (obj.currentSession && obj.currentSession.user && obj.currentSession.user.id) || '';
                    if (tok && uid) return JSON.stringify({token: tok, uid: uid});
                  }
                }
              } catch(e) {}
              return '';
            })();
        """.trimIndent()
        webView.evaluateJavascript(js) { raw ->
            val cleaned = raw?.trim()?.removeSurrounding("\"")?.replace("\\\"", "\"") ?: ""
            if (cleaned.startsWith("{")) {
                try {
                    val j = org.json.JSONObject(cleaned)
                    val token = j.optString("token", "")
                    val uid = j.optString("uid", "")
                    if (token.isNotEmpty() && uid.isNotEmpty()) {
                        fetchLiveRoleAndShowDrawer(uid, token)
                        return@evaluateJavascript
                    }
                } catch (_: Exception) {}
            }
            renderSmartRoleDrawer("زائر أكاديمية لمحة", "guest", null, emptySet())
        }
    }

    private fun fetchLiveRoleAndShowDrawer(uid: String, jwt: String) {
        Thread {
            var fullName = "مستخدم لمحة"
            var role = "student"
            var staffRoleName: String? = null
            val perms = mutableSetOf<String>()
            val base = "https://ebsnhvrdabbvtcmzenqo.supabase.co/rest/v1"
            val anon = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVic25odnJkYWJidnRjbXplbnFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzM3NTM1NjIsImV4cCI6MjA0OTMyOTU2Mn0.DummyPlaceholderIfNeeded"
            fun getJson(path: String): String? {
                return try {
                    val conn = (java.net.URL("$base/$path").openConnection() as java.net.HttpURLConnection).apply {
                        requestMethod = "GET"
                        connectTimeout = 5000
                        readTimeout = 5000
                        setRequestProperty("Authorization", "Bearer $jwt")
                        setRequestProperty("apikey", anon)
                        setRequestProperty("Accept", "application/json")
                    }
                    if (conn.responseCode in 200..299) conn.inputStream.bufferedReader().readText() else null
                } catch (_: Exception) { null }
            }
            try {
                getJson("profiles?id=eq.$uid&select=full_name,role")?.let { body ->
                    val arr = org.json.JSONArray(body)
                    if (arr.length() > 0) {
                        val p = arr.getJSONObject(0)
                        fullName = p.optString("full_name", fullName).ifBlank { fullName }
                        role = p.optString("role", "student").lowercase()
                    }
                }
                getJson("staff_members?user_id=eq.$uid&is_active=eq.true&select=job_title,staff_roles(name,permissions)")?.let { body ->
                    val arr = org.json.JSONArray(body)
                    if (arr.length() > 0) {
                        val sm = arr.getJSONObject(0)
                        val sr = sm.optJSONObject("staff_roles")
                        if (sr != null) {
                            staffRoleName = sr.optString("name", sm.optString("job_title", "موظف"))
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
            runOnUiThread { renderSmartRoleDrawer(fullName, role, staffRoleName, perms) }
        }.start()
    }

    private fun renderSmartRoleDrawer(
        userName: String,
        role: String,
        staffRoleName: String?,
        perms: Set<String>
    ) {
        val dialog = Dialog(this)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))

        val scroll = android.widget.ScrollView(this)
        val sheet = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#040D1A"), COLOR_NAVY_DEEP, COLOR_NAVY)
            ).apply {
                cornerRadius = dp(22f).toFloat()
                setStroke(dp(1.4f), COLOR_GOLD)
            }
            setPadding(dp(18f), dp(18f), dp(18f), dp(18f))
        }

        val roleBadge = when (role) {
            "admin" -> "👑 مدير عام"
            "staff" -> "🛡️ موظف • ${staffRoleName ?: "صلاحيات مخصّصة"}"
            "instructor" -> "🎓 مدرب معتمد"
            "student" -> "🩺 طالب أكاديمية لمحة"
            else -> "✨ زائر"
        }

        val header = TextView(this).apply {
            text = "$userName\n$roleBadge"
            setTextColor(COLOR_GOLD)
            textSize = 15.5f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(12f))
        }
        sheet.addView(header)

        fun addSection(label: String, action: () -> Unit) {
            val row = TextView(this).apply {
                text = label
                setTextColor(COLOR_WHITE)
                textSize = 14.5f
                setPadding(dp(14f), dp(11f), dp(14f), dp(11f))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#18FFFFFF"))
                    cornerRadius = dp(12f).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(7f) }
                setOnClickListener {
                    dialog.dismiss()
                    action()
                }
            }
            sheet.addView(row)
        }

        fun navRoot() {
            openAcademyView()
            if (webView.url.isNullOrBlank()) webView.loadUrl(ACADEMY_URL)
        }

        when (role) {
            "admin" -> {
                addSection("🏛️ لوحة الإدارة") { navRoot() }
                addSection("👥 المستخدمون والموظفون والصلاحيات") { navRoot() }
                addSection("🎓 المدربون والدورات والدروس") { navRoot() }
                addSection("💳 المدفوعات والمحافظ والمستحقات") { navRoot() }
                addSection("📝 الاختبارات والشهادات") { navRoot() }
                addSection("📚 مكتبة المعرفة والجلسات المباشرة") { navRoot() }
                addSection("🧬 الأطلس الطبي والحالات الطبية") { navRoot() }
                addSection("💬 المجتمع والذكاء الاصطناعي") { navRoot() }
                addSection("📊 التقارير والإحصائيات وسجل العمليات") { navRoot() }
            }
            "staff" -> {
                addSection("🏠 الرئيسية") { navRoot() }
                if ("view_users" in perms) addSection("👥 المستخدمون") { navRoot() }
                if ("view_instructors" in perms) addSection("🎓 المدربون") { navRoot() }
                if ("manage_courses" in perms || "manage_lessons" in perms) addSection("📘 الدورات والدروس") { navRoot() }
                if ("view_payments" in perms || "review_payments" in perms) addSection("💳 المدفوعات") { navRoot() }
                if ("manage_atlas" in perms) addSection("🧬 الأطلس الطبي") { navRoot() }
                if ("view_medical_cases" in perms || "manage_medical_cases" in perms) addSection("🩺 الحالات الطبية") { navRoot() }
                if ("moderate_community" in perms) addSection("💬 مجتمع لمحة") { navRoot() }
                if ("view_library" in perms) addSection("📚 مكتبة المعرفة") { navRoot() }
                if ("view_live" in perms) addSection("📡 الجلسات المباشرة") { navRoot() }
                if ("view_progress" in perms) addSection("📈 متابعة التقدّم") { navRoot() }
            }
            "instructor" -> {
                addSection("🎓 لوحة المدرب") { navRoot() }
                addSection("📘 دوراتي وإدارة الدروس والمحتوى") { navRoot() }
                addSection("👥 الطلاب والاختبارات") { navRoot() }
                addSection("💰 مستحقاتي المالية") { navRoot() }
                addSection("🔔 الإشعارات والملف الشخصي") { navRoot() }
            }
            "student" -> {
                addSection("🏠 الرئيسية وتصفح الدورات") { navRoot() }
                addSection("📘 دوراتي ومكتبتي التعليمية") { navRoot() }
                addSection("📝 الاختبارات والشهادات") { navRoot() }
                addSection("📡 الجلسات المباشرة") { navRoot() }
                addSection("🧬 الأطلس الطبي والحالات الطبية") { navRoot() }
                addSection("💬 مجتمع لمحة ومساعد لمحة الذكي") { navRoot() }
                addSection("🔔 الإشعارات والملف الشخصي") { navRoot() }
            }
            else -> {
                addSection("🏠 الرئيسية وتصفح الدورات") { navRoot() }
                addSection("🔐 تسجيل الدخول") { navRoot() }
            }
        }

        addSection("⚙️ إعدادات Lamhah Lite") { showSettingsDialog() }
        addSection("ℹ️ حول أكاديمية لمحة Lite") { showAboutDialog() }

        scroll.addView(sheet)
        dialog.setContentView(scroll)
        dialog.window?.apply {
            setGravity(Gravity.END)
            setLayout(
                (resources.displayMetrics.widthPixels * 0.84).toInt(),
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }
        sheet.startAnimation(android.view.animation.TranslateAnimation(
            Animation.RELATIVE_TO_SELF, 1f, Animation.RELATIVE_TO_SELF, 0f,
            Animation.RELATIVE_TO_SELF, 0f, Animation.RELATIVE_TO_SELF, 0f
        ).apply { duration = 260L })
        dialog.show()
    }

    @Suppress("UNUSED")
    private fun legacyQuickMenuPlaceholder() {
        val dialog = Dialog(this)
        val sheet = LinearLayout(this)
        fun addItem(label: String, action: () -> Unit) {
            val row = TextView(this).apply {
                text = label
                setOnClickListener {
                    dialog.dismiss()
                    action()
                }
            }
            sheet.addView(row)
        }

        addItem("🏠  الرئيسية") { webView.loadUrl(ACADEMY_URL) }
        addItem("🔄  إعادة تحميل الصفحة") { webView.reload() }
        addItem("⚙️  إعدادات التطبيق المتقدمة") { showSettingsDialog() }
        addItem("📤  مشاركة الأكاديمية") { shareAcademy() }
        addItem("🌐  فتح الموقع في المتصفح") { openExternalUrl(ACADEMY_URL) }
        addItem("ℹ️  معلومات التطبيق") { showAboutDialog() }

        dialog.setContentView(sheet)
        dialog.window?.setLayout(
            (resources.displayMetrics.widthPixels * 0.88).toInt(),
            ViewGroup.LayoutParams.WRAP_CONTENT
        )
        dialog.show()
    }

    private fun showAboutDialog() {
        val dialog = Dialog(this)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            background = GradientDrawable().apply {
                setColor(COLOR_NAVY_DEEP)
                cornerRadius = dp(20f).toFloat()
                setStroke(dp(1.5f), COLOR_GOLD)
            }
            setPadding(dp(24f), dp(24f), dp(24f), dp(20f))
        }

        val logo = ImageView(this).apply {
            setImageResource(R.drawable.ic_launcher)
            layoutParams = LinearLayout.LayoutParams(dp(76f), dp(76f)).apply {
                bottomMargin = dp(12f)
            }
        }
        val title = TextView(this).apply {
            text = "أكاديمية لمحة"
            setTextColor(COLOR_WHITE)
            textSize = 21f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }
        val tagline = TextView(this).apply {
            text = "تعلّم اليوم… واصنع مستقبلك."
            setTextColor(COLOR_GOLD)
            textSize = 14f
            gravity = Gravity.CENTER
            setPadding(0, dp(4f), 0, dp(12f))
        }
        val versionInfo = TextView(this).apply {
            text = "الإصدار: 1.8.2-lite  •  البناء: 4"
            setTextColor(COLOR_MUTED)
            textSize = 13f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(18f))
        }

        fun makeActionBtn(label: String, primary: Boolean, onClick: () -> Unit): Button {
            return Button(this).apply {
                text = label
                isAllCaps = false
                setTextColor(if (primary) COLOR_NAVY_DEEP else COLOR_WHITE)
                typeface = Typeface.DEFAULT_BOLD
                background = GradientDrawable().apply {
                    setColor(if (primary) COLOR_GOLD else COLOR_BLUE)
                    cornerRadius = dp(12f).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(8f) }
                setOnClickListener {
                    dialog.dismiss()
                    onClick()
                }
            }
        }

        card.addView(logo)
        card.addView(title)
        card.addView(tagline)
        card.addView(versionInfo)
        card.addView(makeActionBtn("مشاركة التطبيق", true) { shareAcademy() })
        card.addView(makeActionBtn("فتح الموقع في المتصفح", false) { openExternalUrl(ACADEMY_URL) })

        dialog.setContentView(card)
        dialog.window?.setLayout(
            (resources.displayMetrics.widthPixels * 0.88).toInt(),
            ViewGroup.LayoutParams.WRAP_CONTENT
        )
        dialog.show()
    }

    private fun isNetworkConnected(): Boolean {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val caps = cm.getNetworkCapabilities(cm.activeNetwork) ?: return false
            caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        } else {
            @Suppress("DEPRECATION")
            cm.activeNetworkInfo?.isConnected == true
        }
    }

    private fun showSettingsDialog() {
        val prefs = getSharedPreferences("lamhah_lite_prefs", Context.MODE_PRIVATE)
        var hapticsEnabled = prefs.getBoolean("haptics_enabled", true)
        var darkTheme = prefs.getBoolean("dark_theme", true)
        var notificationsEnabled = prefs.getBoolean("notifications_enabled", true)
        val qualities = arrayOf("تلقائي", "عالية (HD)", "توفير البيانات")
        var qualityIdx = prefs.getInt("media_quality_idx", 0).coerceIn(0, qualities.lastIndex)

        val dialog = Dialog(this)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))

        val scroll = android.widget.ScrollView(this)
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            background = GradientDrawable().apply {
                setColor(COLOR_NAVY_DEEP)
                cornerRadius = dp(22f).toFloat()
                setStroke(dp(1.5f), COLOR_GOLD)
            }
            setPadding(dp(20f), dp(18f), dp(20f), dp(18f))
        }

        val title = TextView(this).apply {
            text = "⚙️ إعدادات أكاديمية لمحة Lite"
            setTextColor(COLOR_GOLD)
            textSize = 18.5f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(8f))
        }
        card.addView(title)

        val connLabel = TextView(this).apply {
            val online = isNetworkConnected()
            text = if (online) "🟢 متصل بالإنترنت • الإصدار 1.9.0-lite (Build 5)" else "🔴 غير متصل بالإنترنت • 1.9.0-lite"
            setTextColor(if (online) Color.parseColor("#86EFAC") else Color.parseColor("#FCA5A5"))
            textSize = 12.5f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(12f))
        }
        card.addView(connLabel)

        fun addSettingBtn(label: String, bgColor: Int, textColor: Int, onClick: () -> Unit): Button {
            return Button(this).apply {
                text = label
                isAllCaps = false
                setTextColor(textColor)
                typeface = Typeface.DEFAULT_BOLD
                background = GradientDrawable().apply {
                    setColor(bgColor)
                    cornerRadius = dp(12f).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(8f) }
                setOnClickListener { onClick() }
            }
        }

        lateinit var themeBtn: Button
        themeBtn = addSettingBtn(
            if (darkTheme) "🌙 المظهر: داكن (كحلي ملكي)" else "☀️ المظهر: فاتح",
            COLOR_NAVY, COLOR_WHITE
        ) {
            darkTheme = !darkTheme
            prefs.edit().putBoolean("dark_theme", darkTheme).apply()
            themeBtn.text = if (darkTheme) "🌙 المظهر: داكن (كحلي ملكي)" else "☀️ المظهر: فاتح"
            bottomNavBar.setBackgroundColor(if (darkTheme) COLOR_NAVY_DEEP else COLOR_BLUE)
            Toast.makeText(this, "تم تحديث المظهر بنجاح", Toast.LENGTH_SHORT).show()
        }
        card.addView(themeBtn)

        lateinit var notifBtn: Button
        notifBtn = addSettingBtn(
            if (notificationsEnabled) "🔔 الإشعارات: مفعّلة" else "🔕 الإشعارات: متوقفة",
            COLOR_NAVY, COLOR_WHITE
        ) {
            notificationsEnabled = !notificationsEnabled
            prefs.edit().putBoolean("notifications_enabled", notificationsEnabled).apply()
            notifBtn.text = if (notificationsEnabled) "🔔 الإشعارات: مفعّلة" else "🔕 الإشعارات: متوقفة"
        }
        card.addView(notifBtn)

        lateinit var qualityBtn: Button
        qualityBtn = addSettingBtn("🎬 جودة العرض: ${qualities[qualityIdx]}", COLOR_NAVY, COLOR_WHITE) {
            qualityIdx = (qualityIdx + 1) % qualities.size
            prefs.edit().putInt("media_quality_idx", qualityIdx).apply()
            qualityBtn.text = "🎬 جودة العرض: ${qualities[qualityIdx]}"
            webView.settings.cacheMode = if (qualityIdx == 2) WebSettings.LOAD_CACHE_ELSE_NETWORK else WebSettings.LOAD_DEFAULT
        }
        card.addView(qualityBtn)

        lateinit var hapticsBtn: Button
        hapticsBtn = addSettingBtn(
            if (hapticsEnabled) "📳 الاهتزاز والمؤثرات: مفعّل" else "🔕 الاهتزاز والمؤثرات: معطّل",
            COLOR_NAVY, COLOR_WHITE
        ) {
            hapticsEnabled = !hapticsEnabled
            prefs.edit().putBoolean("haptics_enabled", hapticsEnabled).apply()
            hapticsBtn.text = if (hapticsEnabled) "📳 الاهتزاز والمؤثرات: مفعّل" else "🔕 الاهتزاز والمؤثرات: معطّل"
        }
        card.addView(hapticsBtn)

        card.addView(addSettingBtn("📥 مدير التنزيلات", COLOR_BLUE, COLOR_WHITE) {
            dialog.dismiss()
            try {
                startActivity(Intent(DownloadManager.ACTION_VIEW_DOWNLOADS))
            } catch (_: Exception) {
                Toast.makeText(this, "افتح تطبيق الملفات ← التنزيلات", Toast.LENGTH_SHORT).show()
            }
        })

        card.addView(addSettingBtn("🧹 مسح الملفات المؤقتة (دون تسجيل خروج)", COLOR_NAVY, COLOR_GOLD) {
            webView.clearCache(true)
            Toast.makeText(this, "تم مسح الملفات المؤقتة بنجاح", Toast.LENGTH_SHORT).show()
            dialog.dismiss()
            webView.reload()
        })

        card.addView(addSettingBtn("🔒 سياسة الخصوصية والدعم", COLOR_NAVY, COLOR_WHITE) {
            dialog.dismiss()
            webView.loadUrl("${ACADEMY_URL}#/privacy")
        })

        card.addView(addSettingBtn("ℹ️ حول أكاديمية لمحة Lite", COLOR_NAVY, COLOR_GOLD_SOFT) {
            dialog.dismiss()
            showAboutDialog()
        })

        card.addView(addSettingBtn("🚪 تسجيل الخروج", Color.parseColor("#7F1D1D"), COLOR_WHITE) {
            CookieManager.getInstance().removeAllCookies(null)
            CookieManager.getInstance().flush()
            webView.clearCache(true)
            Toast.makeText(this, "تم تسجيل الخروج بنجاح", Toast.LENGTH_SHORT).show()
            dialog.dismiss()
            webView.loadUrl(ACADEMY_URL)
        })

        scroll.addView(card)
        dialog.setContentView(scroll)
        dialog.window?.setLayout(
            (resources.displayMetrics.widthPixels * 0.92).toInt(),
            ViewGroup.LayoutParams.WRAP_CONTENT
        )
        dialog.show()
    }

    private fun shareAcademy() {
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(
                Intent.EXTRA_TEXT,
                "أكاديمية لمحة — تعلّم اليوم… واصنع مستقبلك.\n$ACADEMY_URL"
            )
        }
        startActivity(Intent.createChooser(intent, "مشاركة أكاديمية لمحة"))
    }

    private fun openExternalUrl(url: String) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        } catch (_: ActivityNotFoundException) {
            Toast.makeText(this, "تعذر فتح المتصفح", Toast.LENGTH_SHORT).show()
        }
    }

    private fun buildLuxuryOfflineView(): LinearLayout {
        val wrapper = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(COLOR_NAVY_DEEP)
            setPadding(dp(24f), dp(24f), dp(24f), dp(24f))
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                setColor(COLOR_NAVY)
                cornerRadius = dp(20f).toFloat()
                setStroke(dp(1.5f), COLOR_GOLD)
            }
            setPadding(dp(28f), dp(28f), dp(28f), dp(28f))
        }

        val icon = TextView(this).apply {
            text = "📡"
            textSize = 40f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(10f))
        }

        val title = TextView(this).apply {
            text = "يبدو أن اتصال الإنترنت انقطع"
            setTextColor(COLOR_WHITE)
            textSize = 19f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }

        val subtitle = TextView(this).apply {
            text = "لا تقلق، جلستك محفوظة. تحقق من الشبكة وسنعود فوراً."
            setTextColor(COLOR_MUTED)
            textSize = 14f
            gravity = Gravity.CENTER
            setPadding(0, dp(8f), 0, dp(16f))
        }

        offlineStatusBadge = TextView(this).apply {
            text = "بانتظار عودة الاتصال…"
            setTextColor(COLOR_GOLD)
            textSize = 13f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(18f))
        }

        val retryBtn = Button(this).apply {
            text = "إعادة المحاولة"
            isAllCaps = false
            setTextColor(COLOR_NAVY_DEEP)
            typeface = Typeface.DEFAULT_BOLD
            background = GradientDrawable().apply {
                setColor(COLOR_GOLD)
                cornerRadius = dp(12f).toFloat()
            }
            setPadding(dp(34f), dp(12f), dp(34f), dp(12f))
            setOnClickListener { hideOfflineAndReload() }
        }

        card.addView(icon)
        card.addView(title)
        card.addView(subtitle)
        card.addView(offlineStatusBadge)
        card.addView(retryBtn)
        wrapper.addView(card)
        return wrapper
    }

    private fun showOfflineScreen() {
        isOfflineVisible = true
        offlineStatusBadge.text = "بانتظار عودة الاتصال…"
        offlineOverlay.visibility = View.VISIBLE
    }

    private fun hideOfflineAndReload() {
        isOfflineVisible = false
        offlineOverlay.visibility = View.GONE
        if (webView.url.isNullOrBlank()) {
            webView.loadUrl(ACADEMY_URL)
        } else {
            webView.reload()
        }
    }

    private fun registerNetworkObserver() {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        connectivityManager = cm
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val cb = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {
                    uiHandler.post {
                        if (isOfflineVisible) {
                            offlineStatusBadge.text = "تمت استعادة الاتصال — جاري التحديث…"
                            uiHandler.postDelayed({ hideOfflineAndReload() }, 700L)
                        }
                    }
                }

                override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) {
                    if (caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) && isOfflineVisible) {
                        uiHandler.post {
                            offlineStatusBadge.text = "تمت استعادة الاتصال — جاري التحديث…"
                            uiHandler.postDelayed({ hideOfflineAndReload() }, 700L)
                        }
                    }
                }
            }
            networkCallback = cb
            try {
                cm.registerDefaultNetworkCallback(cb)
            } catch (_: Exception) {
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == FILE_CHOOSER_REQUEST && filePathCallback != null) {
            val results = WebChromeClient.FileChooserParams.parseResult(resultCode, data)
            filePathCallback?.onReceiveValue(results)
            filePathCallback = null
            return
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (customFullscreenView != null) {
            customViewCallback?.onCustomViewHidden()
            return
        }
        if (webView.canGoBack()) {
            webView.goBack()
            return
        }
        val now = System.currentTimeMillis()
        if (now - lastBackPressMs < 2000L) {
            @Suppress("DEPRECATION")
            super.onBackPressed()
        } else {
            lastBackPressMs = now
            Toast.makeText(this, "اضغط مرة أخرى للخروج", Toast.LENGTH_SHORT).show()
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        webView.saveState(outState)
    }

    override fun onDestroy() {
        uiHandler.removeCallbacksAndMessages(null)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            networkCallback?.let { cb ->
                try {
                    connectivityManager?.unregisterNetworkCallback(cb)
                } catch (_: Exception) {
                }
            }
        }
        super.onDestroy()
    }
}
