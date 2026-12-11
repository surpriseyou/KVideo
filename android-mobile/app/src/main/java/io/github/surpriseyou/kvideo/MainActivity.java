package io.github.surpriseyou.kvideo;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.app.AlertDialog;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.CookieManager;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.window.OnBackInvokedDispatcher;

public final class MainActivity extends Activity {
    private static final int BACKGROUND = 0xff101419;
    private FrameLayout root, content;
    private LinearLayout shell, error;
    private WebView web;
    private View fullscreen;
    private WebChromeClient.CustomViewCallback fullscreenCallback;
    private String server;
    private String failedUrl;
    private boolean clearHistoryOnLoad;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        server = ServerAddress.normalize(getPreferences(MODE_PRIVATE).getString("server", null));
        root = new FrameLayout(this);
        root.setBackgroundColor(BACKGROUND);
        shell = new LinearLayout(this);
        shell.setOrientation(LinearLayout.VERTICAL);
        root.addView(shell, new FrameLayout.LayoutParams(-1, -1));
        setupInsets();

        LinearLayout header = new LinearLayout(this);
        header.setGravity(Gravity.CENTER_VERTICAL);
        header.setPadding(dp(16), 0, dp(8), 0);
        TextView title = new TextView(this);
        title.setText("KVideo");
        title.setTextColor(Color.WHITE);
        title.setTextSize(18);
        header.addView(title, new LinearLayout.LayoutParams(0, -2, 1));
        Button settings = new Button(this, null, android.R.attr.borderlessButtonStyle);
        settings.setText(R.string.server_settings);
        settings.setOnClickListener(v -> configureServer());
        header.addView(settings, new LinearLayout.LayoutParams(-2, dp(48)));
        shell.addView(header, new LinearLayout.LayoutParams(-1, -2));

        content = new FrameLayout(this);
        shell.addView(content, new LinearLayout.LayoutParams(-1, 0, 1));
        setupWebView();
        setupError();
        setContentView(root);
        if (Build.VERSION.SDK_INT >= 33) {
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
                    OnBackInvokedDispatcher.PRIORITY_DEFAULT, this::handleBack);
        }

        Bundle webState = state == null ? null : state.getBundle("web");
        if (server == null) configureServer();
        else if (webState == null || web.restoreState(webState) == null) load(server);
    }

    private void setupInsets() {
        if (Build.VERSION.SDK_INT >= 30) {
            getWindow().setDecorFitsSystemWindows(false);
            shell.setOnApplyWindowInsetsListener((view, insets) -> {
                android.graphics.Insets safe = insets.getInsets(
                        android.view.WindowInsets.Type.systemBars()
                                | android.view.WindowInsets.Type.displayCutout()
                                | android.view.WindowInsets.Type.ime());
                view.setPadding(safe.left, safe.top, safe.right, safe.bottom);
                return insets;
            });
        }
    }

    private void setupWebView() {
        web = new WebView(this);
        content.addView(web, new FrameLayout.LayoutParams(-1, -1));
        WebSettings s = web.getSettings();
        // KVideo uses JavaScript and local storage; no native bridge is exposed to any page.
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setUserAgentString(s.getUserAgentString() + " KVideoAndroid/0.1");
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        s.setMediaPlaybackRequiresUserGesture(true);
        CookieManager.getInstance().setAcceptThirdPartyCookies(web, false);
        web.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                if (!request.isForMainFrame()) return false;
                return !ServerAddress.sameOrigin(server, request.getUrl().toString());
            }

            @Override public void onPageStarted(WebView view, String url, android.graphics.Bitmap favicon) {
                if (!ServerAddress.sameOrigin(server, url)) {
                    view.stopLoading();
                    showError(server);
                }
            }

            @Override public void onPageFinished(WebView view, String url) {
                if (clearHistoryOnLoad && ServerAddress.sameOrigin(server, url) && failedUrl == null) {
                    view.clearHistory();
                    clearHistoryOnLoad = false;
                }
            }

            @Override public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
                if (request.isForMainFrame()) showError(request.getUrl().toString());
            }

            @Override public void onReceivedHttpError(WebView view, WebResourceRequest request, WebResourceResponse response) {
                if (request.isForMainFrame() && response.getStatusCode() >= 500) {
                    showError(request.getUrl().toString());
                }
            }
        });
        web.setWebChromeClient(new WebChromeClient() {
            @Override public void onShowCustomView(View view, CustomViewCallback callback) {
                if (fullscreen != null) {
                    callback.onCustomViewHidden();
                    return;
                }
                fullscreen = view;
                fullscreenCallback = callback;
                root.addView(view, new FrameLayout.LayoutParams(-1, -1));
                shell.setVisibility(View.INVISIBLE);
                setFullscreenBars(true);
            }

            @Override public void onHideCustomView() {
                leaveFullscreen();
            }
        });
    }

    private void setupError() {
        error = new LinearLayout(this);
        error.setOrientation(LinearLayout.VERTICAL);
        error.setGravity(Gravity.CENTER);
        error.setPadding(dp(24), 0, dp(24), 0);
        error.setBackgroundColor(BACKGROUND);
        error.setVisibility(View.GONE);
        error.setClickable(true);
        TextView message = new TextView(this);
        message.setText(R.string.page_error);
        message.setGravity(Gravity.CENTER);
        error.addView(message);
        Button retry = new Button(this);
        retry.setText(R.string.retry);
        retry.setOnClickListener(v -> load(ServerAddress.sameOrigin(server, failedUrl) ? failedUrl : server));
        error.addView(retry);
        content.addView(error, new FrameLayout.LayoutParams(-1, -1));
    }

    private void showError(String url) {
        failedUrl = url == null ? "" : url;
        web.setVisibility(View.INVISIBLE);
        error.setVisibility(View.VISIBLE);
    }

    private void load(String url) {
        if (url == null) return;
        failedUrl = null;
        web.setVisibility(View.VISIBLE);
        error.setVisibility(View.GONE);
        web.loadUrl(url);
    }

    private void configureServer() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_URI);
        input.setSingleLine(true);
        input.setHint(R.string.server_hint);
        if (server != null) input.setText(server);
        FrameLayout holder = new FrameLayout(this);
        holder.setPadding(dp(24), 0, dp(24), 0);
        holder.addView(input, new FrameLayout.LayoutParams(-1, -2));
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(R.string.server_title)
                .setMessage(R.string.server_message)
                .setView(holder)
                .setNegativeButton(android.R.string.cancel, null)
                .setPositiveButton(R.string.server_connect, null)
                .create();
        dialog.setOnShowListener(d -> dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
            String address = ServerAddress.normalize(input.getText().toString());
            if (address == null) {
                input.setError(getString(R.string.server_invalid));
                return;
            }
            web.stopLoading();
            server = address;
            getPreferences(MODE_PRIVATE).edit().putString("server", address).apply();
            clearHistoryOnLoad = true;
            load(address);
            dialog.dismiss();
        }));
        dialog.show();
    }

    private void setFullscreenBars(boolean enabled) {
        if (Build.VERSION.SDK_INT >= 30) {
            android.view.WindowInsetsController c = getWindow().getInsetsController();
            if (c == null) return;
            if (enabled) {
                c.setSystemBarsBehavior(android.view.WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
                c.hide(android.view.WindowInsets.Type.systemBars());
            } else {
                c.show(android.view.WindowInsets.Type.systemBars());
            }
        } else {
            getWindow().getDecorView().setSystemUiVisibility(enabled ? (
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
                    | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION) : 0);
        }
    }

    private void leaveFullscreen() {
        if (fullscreen == null) return;
        root.removeView(fullscreen);
        fullscreen = null;
        WebChromeClient.CustomViewCallback callback = fullscreenCallback;
        fullscreenCallback = null;
        shell.setVisibility(View.VISIBLE);
        setFullscreenBars(false);
        callback.onCustomViewHidden();
    }

    private void handleBack() {
        if (fullscreen != null) {
            leaveFullscreen();
            return;
        }
        android.webkit.WebBackForwardList history = web.copyBackForwardList();
        int previous = history.getCurrentIndex() - 1;
        if (previous >= 0 && ServerAddress.sameOrigin(server, history.getItemAtIndex(previous).getUrl())) {
            failedUrl = null;
            web.setVisibility(View.VISIBLE);
            error.setVisibility(View.GONE);
            web.goBack();
        } else {
            finish();
        }
    }

    // API 33+ uses the OnBackInvokedDispatcher registered in onCreate.
    @SuppressLint("GestureBackNavigation")
    @Override public void onBackPressed() {
        if (Build.VERSION.SDK_INT < 33) handleBack();
    }

    @Override protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        if (failedUrl == null && !clearHistoryOnLoad) {
            Bundle state = new Bundle();
            web.saveState(state);
            out.putBundle("web", state);
        }
    }

    @Override protected void onPause() {
        if (ServerAddress.sameOrigin(server, web.getUrl())) {
            web.evaluateJavascript("document.querySelectorAll('video,audio').forEach(media=>media.pause())", null);
        }
        CookieManager.getInstance().flush();
        web.onPause();
        super.onPause();
    }

    @Override protected void onResume() {
        super.onResume();
        web.onResume();
    }

    @Override protected void onDestroy() {
        leaveFullscreen();
        ((ViewGroup) web.getParent()).removeView(web);
        web.destroy();
        super.onDestroy();
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
