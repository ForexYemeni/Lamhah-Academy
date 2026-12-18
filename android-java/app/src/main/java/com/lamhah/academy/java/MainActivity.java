package com.lamhah.academy.java;

import android.annotation.SuppressLint;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.CookieManager;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import androidx.appcompat.app.AppCompatActivity;
import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.bottomnavigation.BottomNavigationView;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;

public class MainActivity extends AppCompatActivity {

    private static final String ACADEMY_URL = "https://lamhaacademy.web.app/";
    private WebView webView;
    private ScrollView homeView;

    @SuppressLint("SetJavaScriptEnabled")
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        root.setBackgroundColor(Color.parseColor("#061326"));

        MaterialToolbar toolbar = new MaterialToolbar(this);
        toolbar.setTitle("أكاديمية لمحة الطبية • Java M3");
        toolbar.setTitleTextColor(Color.parseColor("#E6B84C"));
        toolbar.setBackgroundColor(Color.parseColor("#0A1D38"));
        root.addView(toolbar);

        FrameLayout content = new FrameLayout(this);
        content.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));

        webView = new WebView(this);
        webView.setLayoutParams(new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        WebSettings ws = webView.getSettings();
        ws.setJavaScriptEnabled(true);
        ws.setDomStorageEnabled(true);
        ws.setDatabaseEnabled(true);
        ws.setMediaPlaybackRequiresUserGesture(false);
        CookieManager.getInstance().setAcceptCookie(true);
        CookieManager.getInstance().setAcceptThirdPartyCookies(webView, true);
        webView.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest req) {
                String h = req.getUrl().getHost();
                if (h != null && (h.contains("lamhaacademy") || h.contains("supabase") || h.contains("youtube") || h.contains("youtu.be"))) {
                    return false;
                }
                startActivity(new Intent(Intent.ACTION_VIEW, req.getUrl()));
                return true;
            }
        });
        webView.setWebChromeClient(new WebChromeClient());
        webView.loadUrl(ACADEMY_URL);

        homeView = buildJavaMaterialHome();

        content.addView(webView);
        content.addView(homeView);
        root.addView(content);

        BottomNavigationView nav = new BottomNavigationView(this);
        nav.setBackgroundColor(Color.parseColor("#0A1D38"));
        nav.getMenu().add(0, 1, 0, "الرئيسية").setIcon(android.R.drawable.ic_menu_compass);
        nav.getMenu().add(0, 2, 1, "الأكاديمية").setIcon(android.R.drawable.ic_menu_agenda);
        nav.getMenu().add(0, 3, 2, "رجوع").setIcon(android.R.drawable.ic_menu_revert);
        nav.getMenu().add(0, 4, 3, "تحديث").setIcon(android.R.drawable.ic_popup_sync);
        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == 1) { homeView.setVisibility(View.VISIBLE); return true; }
            if (id == 2) { homeView.setVisibility(View.GONE); return true; }
            if (id == 3) {
                if (homeView.getVisibility() == View.GONE && webView.canGoBack()) webView.goBack();
                else homeView.setVisibility(View.VISIBLE);
                return true;
            }
            if (id == 4) { webView.reload(); return true; }
            return false;
        });
        root.addView(nav);

        setContentView(root);
    }

    private ScrollView buildJavaMaterialHome() {
        ScrollView sv = new ScrollView(this);
        sv.setLayoutParams(new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        sv.setBackgroundColor(Color.parseColor("#061326"));

        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        int pad = dp(16);
        col.setPadding(pad, pad, pad, pad);

        // Hero Card
        MaterialCardView hero = new MaterialCardView(this);
        hero.setRadius(dp(22));
        hero.setStrokeColor(Color.parseColor("#E6B84C"));
        hero.setStrokeWidth(dp(1));
        hero.setCardBackgroundColor(Color.parseColor("#102B54"));
        LinearLayout.LayoutParams hlp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        hlp.bottomMargin = dp(16);
        hero.setLayoutParams(hlp);

        LinearLayout hc = new LinearLayout(this);
        hc.setOrientation(LinearLayout.VERTICAL);
        hc.setPadding(dp(20), dp(20), dp(20), dp(20));

        TextView t1 = new TextView(this);
        t1.setText("أكاديمية لمحة الطبية (Java Edition)");
        t1.setTextColor(Color.WHITE);
        t1.setTextSize(19f);
        t1.setTypeface(Typeface.DEFAULT_BOLD);
        hc.addView(t1);

        TextView t2 = new TextView(this);
        t2.setText("تعلّم اليوم… واصنع مستقبلك الطبي");
        t2.setTextColor(Color.parseColor("#F5DF9D"));
        t2.setTextSize(13f);
        t2.setPadding(0, dp(4), 0, dp(14));
        hc.addView(t2);

        MaterialButton enter = new MaterialButton(this);
        enter.setText("دخول الأكاديمية المباشر");
        enter.setTextColor(Color.parseColor("#061326"));
        enter.setBackgroundColor(Color.parseColor("#E6B84C"));
        enter.setCornerRadius(dp(14));
        enter.setOnClickListener(v -> homeView.setVisibility(View.GONE));
        hc.addView(enter);
        hero.addView(hc);
        col.addView(hero);

        String[][] cards = {
            {"الدورات الطبية", "تصفح الدورات ودوراتي"},
            {"الأطلس الطبي", "التشريح والصور التفاعلية"},
            {"الحالات الطبية", "مناقشة الحالات السريرية"},
            {"مكتبة المعرفة", "ملفات PDF ومراجع طبية"},
            {"المساعد الذكي", "الذكاء الاصطناعي الطبي"},
            {"الجلسات المباشرة", "بث حي مع المدربين"}
        };

        for (String[] c : cards) {
            MaterialCardView card = new MaterialCardView(this);
            card.setRadius(dp(16));
            card.setCardBackgroundColor(Color.parseColor("#0E2242"));
            card.setStrokeColor(Color.parseColor("#44E6B84C"));
            card.setStrokeWidth(dp(1));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = dp(10);
            card.setLayoutParams(lp);
            card.setOnClickListener(v -> homeView.setVisibility(View.GONE));

            LinearLayout inner = new LinearLayout(this);
            inner.setOrientation(LinearLayout.VERTICAL);
            inner.setPadding(dp(16), dp(14), dp(16), dp(14));

            TextView ct = new TextView(this);
            ct.setText(c[0]);
            ct.setTextColor(Color.WHITE);
            ct.setTextSize(15f);
            ct.setTypeface(Typeface.DEFAULT_BOLD);
            inner.addView(ct);

            TextView cs = new TextView(this);
            cs.setText(c[1]);
            cs.setTextColor(Color.parseColor("#94A3B8"));
            cs.setTextSize(12f);
            inner.addView(cs);

            card.addView(inner);
            col.addView(card);
        }

        sv.addView(col);
        return sv;
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    @Override
    public void onBackPressed() {
        if (homeView.getVisibility() == View.GONE && webView.canGoBack()) {
            webView.goBack();
        } else if (homeView.getVisibility() == View.GONE) {
            homeView.setVisibility(View.VISIBLE);
        } else {
            super.onBackPressed();
        }
    }
}
