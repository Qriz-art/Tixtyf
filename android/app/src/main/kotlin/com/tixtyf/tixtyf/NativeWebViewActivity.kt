package com.tixtyf.tixtyf

import android.annotation.SuppressLint
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.RippleDrawable
import android.net.Uri
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.webkit.CookieManager
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import android.widget.Toast

class NativeWebViewActivity : Activity() {
    companion object {
        const val EXTRA_URL = "url"
        const val EXTRA_PROFILE_URL = "profile_url"
        const val EXTRA_NAME = "name"
        const val EXTRA_USER_AGENT = "user_agent"

        private const val BACKGROUND = 0xFF0A0A0F.toInt()
        private const val SURFACE = 0xFF12121A.toInt()
        private const val ACCENT = 0xFF25F4EE.toInt()
        private const val FILE_CHOOSER_REQUEST = 4001
    }

    private lateinit var webView: WebView
    private lateinit var progressBar: ProgressBar
    private lateinit var homeUrl: String
    private lateinit var profileUrl: String
    private var fileCallback: ValueCallback<Array<Uri>>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = BACKGROUND
        window.navigationBarColor = BACKGROUND

        homeUrl = intent.getStringExtra(EXTRA_URL) ?: run {
            finish()
            return
        }
        profileUrl = intent.getStringExtra(EXTRA_PROFILE_URL) ?: homeUrl
        val name = intent.getStringExtra(EXTRA_NAME) ?: "Tixtyf"
        val userAgent = intent.getStringExtra(EXTRA_USER_AGENT)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(BACKGROUND)
        }
        val content = FrameLayout(this)
        webView = buildWebView(userAgent)
        progressBar = ProgressBar(
            this,
            null,
            android.R.attr.progressBarStyleHorizontal,
        ).apply {
            max = 100
            progressTintList = ColorStateList.valueOf(ACCENT)
            visibility = View.GONE
        }
        content.addView(
            webView,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
        content.addView(
            progressBar,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(2),
                Gravity.TOP,
            ),
        )
        root.addView(
            content,
            LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                0,
                1f,
            ),
        )
        root.addView(
            View(this).apply { setBackgroundColor(0x22FFFFFF) },
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(1)),
        )
        root.addView(
            buildBottomBar(name),
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(60)),
        )
        setContentView(root)
        webView.loadUrl(homeUrl)
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun buildWebView(userAgent: String?): WebView {
        return WebView(this).apply {
            setBackgroundColor(BACKGROUND)
            settings.apply {
                javaScriptEnabled = true
                domStorageEnabled = true
                databaseEnabled = true
                mediaPlaybackRequiresUserGesture = true
                javaScriptCanOpenWindowsAutomatically = false
                setSupportMultipleWindows(false)
                loadsImagesAutomatically = true
                allowFileAccess = false
                allowContentAccess = false
                cacheMode = WebSettings.LOAD_DEFAULT
                mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
                builtInZoomControls = false
                displayZoomControls = false
                userAgent
                    ?.takeIf { it.isNotBlank() }
                    ?.let { userAgentString = it }
            }
            CookieManager.getInstance().setAcceptCookie(true)
            CookieManager.getInstance().setAcceptThirdPartyCookies(this, true)
            webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(
                    view: WebView,
                    request: WebResourceRequest,
                ): Boolean = blockUnsupported(request.url)

                @Deprecated("Deprecated in Java")
                override fun shouldOverrideUrlLoading(
                    view: WebView,
                    url: String,
                ): Boolean = blockUnsupported(Uri.parse(url))

                override fun onPageFinished(view: WebView, url: String) {
                    super.onPageFinished(view, url)
                    progressBar.visibility = View.GONE
                    CookieManager.getInstance().flush()
                }

                override fun onReceivedError(
                    view: WebView,
                    request: WebResourceRequest,
                    error: WebResourceError,
                ) {
                    super.onReceivedError(view, request, error)
                    if (request.isForMainFrame) {
                        progressBar.visibility = View.GONE
                        Toast.makeText(
                            this@NativeWebViewActivity,
                            error.description ?: "Unable to load this page.",
                            Toast.LENGTH_SHORT,
                        ).show()
                    }
                }
            }
            webChromeClient = object : WebChromeClient() {
                override fun onProgressChanged(view: WebView, newProgress: Int) {
                    super.onProgressChanged(view, newProgress)
                    progressBar.progress = newProgress
                    progressBar.visibility =
                        if (newProgress in 0..99) View.VISIBLE else View.GONE
                }

                override fun onShowFileChooser(
                    view: WebView,
                    callback: ValueCallback<Array<Uri>>,
                    params: FileChooserParams,
                ): Boolean {
                    fileCallback?.onReceiveValue(null)
                    fileCallback = callback
                    val types = params.acceptTypes
                        .flatMap { it.split(",") }
                        .map { it.trim() }
                        .filter { it.contains("/") }
                        .toTypedArray()
                    val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = if (types.size == 1) types.first() else "*/*"
                        if (types.isNotEmpty()) {
                            putExtra(Intent.EXTRA_MIME_TYPES, types)
                        }
                        if (params.mode == FileChooserParams.MODE_OPEN_MULTIPLE) {
                            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                        }
                    }
                    return try {
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, FILE_CHOOSER_REQUEST)
                        true
                    } catch (_: ActivityNotFoundException) {
                        fileCallback = null
                        false
                    }
                }
            }
        }
    }

    private fun blockUnsupported(uri: Uri): Boolean {
        val scheme = uri.scheme?.lowercase()
        return !(scheme == "http" ||
            scheme == "https" ||
            scheme == "about" ||
            scheme == "blob")
    }

    private fun buildBottomBar(name: String): View {
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(SURFACE)
            setPadding(dp(6), dp(4), dp(6), dp(4))
        }
        bar.addView(actionButton("Home") { webView.loadUrl(homeUrl) })
        bar.addView(actionButton("Refresh") { webView.reload() })
        bar.addView(actionButton("Profile") { webView.loadUrl(profileUrl) })
        bar.addView(actionButton(name, accent = true) { finish() })
        return bar
    }

    private fun actionButton(
        label: String,
        accent: Boolean = false,
        onClick: () -> Unit,
    ): TextView {
        return TextView(this).apply {
            text = label
            isAllCaps = false
            gravity = Gravity.CENTER
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTextColor(if (accent) ACCENT else 0xFFE8E8EF.toInt())
            setTypeface(typeface, if (accent) Typeface.BOLD else Typeface.NORMAL)
            setPadding(dp(2), dp(10), dp(2), dp(10))
            background = RippleDrawable(
                ColorStateList.valueOf(0x33FFFFFF),
                null,
                ColorDrawable(Color.WHITE),
            )
            isClickable = true
            isFocusable = true
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f)
            setOnClickListener { onClick() }
            contentDescription = label
        }
    }

    private fun dp(value: Int): Int {
        return (value * resources.displayMetrics.density).toInt()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (::webView.isInitialized && webView.canGoBack()) {
            webView.goBack()
        } else {
            super.onBackPressed()
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != FILE_CHOOSER_REQUEST) {
            return
        }
        val callback = fileCallback ?: return
        fileCallback = null
        if (resultCode != RESULT_OK) {
            callback.onReceiveValue(null)
            return
        }
        val clipData = data?.clipData
        val uris: Array<Uri> = when {
            clipData != null -> Array(clipData.itemCount) {
                clipData.getItemAt(it).uri
            }
            data?.data != null -> arrayOf(data.data!!)
            else -> emptyArray()
        }
        callback.onReceiveValue(uris)
    }

    override fun onPause() {
        if (::webView.isInitialized) {
            webView.onPause()
            WebView.pauseTimers()
            CookieManager.getInstance().flush()
        }
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (::webView.isInitialized) {
            WebView.resumeTimers()
            webView.onResume()
        }
    }

    override fun onDestroy() {
        fileCallback?.onReceiveValue(null)
        fileCallback = null
        if (::webView.isInitialized) {
            webView.stopLoading()
            webView.loadUrl("about:blank")
            webView.destroy()
        }
        CookieManager.getInstance().flush()
        super.onDestroy()
    }
}
