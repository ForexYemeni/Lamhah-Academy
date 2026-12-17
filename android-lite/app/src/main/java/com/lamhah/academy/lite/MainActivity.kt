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
        private const val PRIVACY_URL = "https://lamhaacademy.web.app/#/privacy"
        private const val SUPPORT_URL = "https://lamhaacademy.web.app/#/support"
        private const val FILE_CHOOSER_REQUEST = 1001

        // Official Lamhah Academy Brand Palette
        private val COLOR_NAVY = Color.parseColor("#123B70")
        private val COLOR_NAVY_DEEP = Color.parseColor("#0D2C54")
        private val COLOR_BLUE = Color.parseColor("#2475B9")
        private val COLOR_GOLD = Color.parseColor("#E7C77A")
        private val COLOR_GOLD_SOFT = Color.parseColor("#F5E2AE")
        private val COLOR_WHITE = Color.WHITE
        private val COLOR_MUTED = Color.parseColor("#CBD5E1")

        private val LOADING_MESSAGES = arrayOf(
            "نجهّز لك تجربة تعليمية مميزة…",
            "نحمّل أحدث الدروس والمحتوى…",
            "لحظات قليلة ونكون جاهزين…"
        )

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
    private lateinit var webView: WebView
    private lateinit var topProgressBar: ProgressBar
    private lateinit var splashOverlay: LinearLayout
    private lateinit var smartLoaderOverlay: LinearLayout
    private lateinit var smartLoaderText: TextView
    private lateinit var offlineOverlay: LinearLayout
    private lateinit var offlineStatusBadge: TextView
    private lateinit var quickMenuFab: TextView

    private var customFullscreenView: View? = null
    private var customViewCallback: WebChromeClient.CustomViewCallback? = null
    private var filePathCallback: ValueCallback<Array<Uri>>? = null

    private val uiHandler = Handler(Looper.getMainLooper())
    private var loadingMsgIndex = 0
    private var splashDismissed = false
    private var pageReady = false
    private var isOfflineVisible = false
    private var lastBackPressMs = 0L

    private var connectivityManager: ConnectivityManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    private val loadingMessageRotator = object : Runnable {
        override fun run() {
            if (!pageReady && smartLoaderOverlay.visibility == View.VISIBLE) {
                loadingMsgIndex = (loadingMsgIndex + 1) % LOADING_MESSAGES.size
                smartLoaderText.text = LOADING_MESSAGES[loadingMsgIndex]
                uiHandler.postDelayed(this, 3200L)
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        rootLayout = FrameLayout(this).apply {
            setBackgroundColor(COLOR_NAVY)
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        // 1. Hardened WebView
        webView = WebView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(COLOR_NAVY)
        }
        configureWebView(webView)

        // 2. Sleek 3dp Top Gold Progress Bar
        topProgressBar = buildGoldProgressBar()

        // 3. Subtle Floating Quick-Menu Button (Bottom-Start, unobtrusive)
        quickMenuFab = buildQuickMenuFab()

        // 4. Smart Loading Overlay
        smartLoaderOverlay = buildSmartLoaderOverlay()
        smartLoaderOverlay.visibility = View.GONE

        // 5. Luxury Offline Screen
        offlineOverlay = buildLuxuryOfflineView()
        offlineOverlay.visibility = View.GONE

        // 6. Cinematic Splash Screen (cold start only)
        splashOverlay = buildCinematicSplash()

        rootLayout.addView(webView)
        rootLayout.addView(topProgressBar)
        rootLayout.addView(quickMenuFab)
        rootLayout.addView(smartLoaderOverlay)
        rootLayout.addView(offlineOverlay)
        rootLayout.addView(splashOverlay)
        setContentView(rootLayout)

        registerNetworkObserver()

        if (savedInstanceState != null) {
            webView.restoreState(savedInstanceState)
            splashDismissed = true
            splashOverlay.visibility = View.GONE
            pageReady = true
        } else {
            webView.loadUrl(ACADEMY_URL)
            // Transition smoothly from cinematic splash to smart loader if network is slow
            uiHandler.postDelayed({
                if (!pageReady && !splashDismissed) {
                    dismissSplashSmoothly(showSmartLoader = true)
                }
            }, 1900L)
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

                // External apps (WhatsApp, Telegram, tel, mailto, external websites)
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, uri))
                } catch (_: ActivityNotFoundException) {
                    Toast.makeText(this@MainActivity, "لا يوجد تطبيق لفتح هذا الرابط", Toast.LENGTH_SHORT).show()
                }
                return true
            }

            override fun onPageFinished(view: WebView, url: String) {
                pageReady = true
                topProgressBar.visibility = View.GONE
                hideSmartLoader()
                dismissSplashSmoothly(showSmartLoader = false)
                CookieManager.getInstance().flush()
            }

            override fun onReceivedError(
                view: WebView,
                request: WebResourceRequest,
                error: WebResourceError
            ) {
                if (request.isForMainFrame) {
                    topProgressBar.visibility = View.GONE
                    hideSmartLoader()
                    dismissSplashSmoothly(showSmartLoader = false)
                    showOfflineScreen()
                }
            }
        }

        wv.webChromeClient = object : WebChromeClient() {
            override fun onProgressChanged(view: WebView, newProgress: Int) {
                if (newProgress < 100) {
                    topProgressBar.visibility = View.VISIBLE
                    topProgressBar.progress = newProgress
                } else {
                    pageReady = true
                    topProgressBar.visibility = View.GONE
                    hideSmartLoader()
                    dismissSplashSmoothly(showSmartLoader = false)
                }
            }

            override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                if (customFullscreenView != null) {
                    callback.onCustomViewHidden()
                    return
                }
                customFullscreenView = view
                customViewCallback = callback
                webView.visibility = View.GONE
                quickMenuFab.visibility = View.GONE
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
                webView.visibility = View.VISIBLE
                quickMenuFab.visibility = View.VISIBLE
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

    private fun buildCinematicSplash(): LinearLayout {
        val splash = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(COLOR_NAVY_DEEP, COLOR_NAVY, COLOR_BLUE)
            )
        }

        // Logo container with subtle rotating golden halo ring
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

        splash.addView(logoBox)
        splash.addView(title)
        splash.addView(tagline)
        splash.addView(goldDivider)
        return splash
    }

    private fun dismissSplashSmoothly(showSmartLoader: Boolean) {
        if (splashDismissed) return
        splashDismissed = true
        if (showSmartLoader && !pageReady) {
            showSmartLoader()
        }
        val fadeOut = AlphaAnimation(1f, 0f).apply {
            duration = 400L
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

    private fun buildSmartLoaderOverlay(): LinearLayout {
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#E6123B70"))
            setPadding(dp(32f), dp(32f), dp(32f), dp(32f))
        }

        val smallLogo = ImageView(this).apply {
            setImageResource(R.drawable.ic_launcher)
            layoutParams = LinearLayout.LayoutParams(dp(64f), dp(64f)).apply {
                bottomMargin = dp(16f)
            }
        }

        val spinner = ProgressBar(this).apply {
            isIndeterminate = true
            layoutParams = LinearLayout.LayoutParams(dp(36f), dp(36f)).apply {
                bottomMargin = dp(14f)
            }
        }

        smartLoaderText = TextView(this).apply {
            text = LOADING_MESSAGES[0]
            setTextColor(COLOR_GOLD_SOFT)
            textSize = 15f
            gravity = Gravity.CENTER
        }

        box.addView(smallLogo)
        box.addView(spinner)
        box.addView(smartLoaderText)
        return box
    }

    private fun showSmartLoader() {
        if (pageReady) return
        smartLoaderOverlay.visibility = View.VISIBLE
        uiHandler.removeCallbacks(loadingMessageRotator)
        uiHandler.postDelayed(loadingMessageRotator, 3000L)
    }

    private fun hideSmartLoader() {
        uiHandler.removeCallbacks(loadingMessageRotator)
        if (smartLoaderOverlay.visibility == View.VISIBLE) {
            smartLoaderOverlay.visibility = View.GONE
        }
    }

    private fun buildQuickMenuFab(): TextView {
        return TextView(this).apply {
            text = "⋮"
            setTextColor(COLOR_GOLD)
            textSize = 20f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#CC0D2C54"))
                setStroke(dp(1.2f), COLOR_GOLD)
            }
            elevation = dp(6f).toFloat()
            layoutParams = FrameLayout.LayoutParams(dp(40f), dp(40f), Gravity.BOTTOM or Gravity.START).apply {
                setMargins(dp(14f), 0, dp(14f), dp(18f))
            }
            setOnClickListener { showQuickMenuSheet() }
        }
    }

    private fun showQuickMenuSheet() {
        val dialog = Dialog(this)
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))

        val sheet = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            background = GradientDrawable().apply {
                setColor(COLOR_NAVY_DEEP)
                cornerRadius = dp(20f).toFloat()
                setStroke(dp(1.2f), COLOR_GOLD)
            }
            setPadding(dp(20f), dp(18f), dp(20f), dp(18f))
        }

        val header = TextView(this).apply {
            text = "أكاديمية لمحة"
            setTextColor(COLOR_GOLD)
            textSize = 18f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(12f))
        }
        sheet.addView(header)

        fun addItem(label: String, action: () -> Unit) {
            val row = TextView(this).apply {
                text = label
                setTextColor(COLOR_WHITE)
                textSize = 15f
                setPadding(dp(14f), dp(13f), dp(14f), dp(13f))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#1AFFFFFF"))
                    cornerRadius = dp(12f).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(8f) }
                setOnClickListener {
                    dialog.dismiss()
                    action()
                }
            }
            sheet.addView(row)
        }

        addItem("🏠  الرئيسية") { webView.loadUrl(ACADEMY_URL) }
        addItem("🔄  إعادة تحميل الصفحة") { webView.reload() }
        addItem("📤  مشاركة الأكاديمية") { shareAcademy() }
        addItem("🌐  فتح الموقع في المتصفح") { openExternalUrl(ACADEMY_URL) }
        addItem("💬  الدعم الفني") { webView.loadUrl(SUPPORT_URL) }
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
            text = "الإصدار: 1.8.2-lite  •  البناء: 2"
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
        card.addView(makeActionBtn("التواصل مع الدعم الفني", false) { webView.loadUrl(SUPPORT_URL) })
        card.addView(makeActionBtn("سياسة الخصوصية", false) { webView.loadUrl(PRIVACY_URL) })

        dialog.setContentView(card)
        dialog.window?.setLayout(
            (resources.displayMetrics.widthPixels * 0.88).toInt(),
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
            setOnClickListener {
                hideOfflineAndReload()
            }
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
        topProgressBar.visibility = View.VISIBLE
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
                // Safe fallback: manual Retry button still works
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
