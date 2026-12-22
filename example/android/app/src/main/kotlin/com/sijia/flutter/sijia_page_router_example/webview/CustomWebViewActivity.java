package com.sijia.flutter.sijia_page_router_example.webview;

import android.os.Bundle;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.LinearLayout;
import android.widget.Toolbar;

import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;
import com.sijia.flutter.sijia_page_router_example.router.page.MyNativeActivity;
import com.sijia.flutter.sijia_page_router_example.router.interceptor.WebWhiteList;

public class CustomWebViewActivity extends MyNativeActivity {
    private WebView webView;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        SJPageRouteRequest request = getPageRouteRequest();
        if (request == null) {
            finish();
            return;
        }

        String url = WebWhiteList.routeUrl(request);
        WebWhiteList allowlist = WebWhiteList.getInstance();
        if (allowlist.interceptURL(url)) {
            finish();
            return;
        }

        Toolbar toolbar = new Toolbar(this);
        toolbar.setTitle(request.getString("title", ""));
        toolbar.setSubtitle(request.getString("subtitle", ""));
        toolbar.setNavigationIcon(android.R.drawable.ic_media_previous);
        toolbar.setNavigationContentDescription(android.R.string.cancel);
        toolbar.setNavigationOnClickListener(view -> finish());

        webView = new WebView(this);
        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setJavaScriptCanOpenWindowsAutomatically(true);
        settings.setDomStorageEnabled(true);
        settings.setUseWideViewPort(true);
        settings.setLoadWithOverviewMode(true);
        settings.setSupportZoom(false);
        settings.setAllowFileAccess(false);
        webView.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest navigation) {
                return allowlist.interceptURL(navigation.getUrl().toString());
            }
        });

        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.addView(toolbar);
        layout.addView(webView, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1));
        setContentView(layout);
        webView.loadUrl(url);
    }

    @Override
    protected void onDestroy() {
        if (webView != null) {
            ((LinearLayout) webView.getParent()).removeView(webView);
            webView.destroy();
        }
        super.onDestroy();
    }
}
