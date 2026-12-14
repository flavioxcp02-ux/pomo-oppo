package app.pomooppo;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.util.Log;
import android.view.View;
import android.view.Window;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.webkit.ConsoleMessage;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;

import java.io.File;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;

/**
 * The whole app is one screen: a WebView with the same pages, engine and pixel art as the Windows app
 * (assets come from windows/app, plus android.html and android.js). This class gives the page what a
 * browser can't: saved data, alarms and notifications, links, and the system bars' colors.
 */
public class MainActivity extends Activity {
    private static final String TAG = "PomoOppo";
    private WebView web;
    private FrameLayout root;
    private boolean resumed;
    private Premium premium;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        Alarms.createChannels(this);
        Window w = getWindow();
        w.setDecorFitsSystemWindows(false);  // edge to edge; the page is padded below

        root = new FrameLayout(this);
        root.setBackgroundColor(0xFFF6F4D2);
        web = new WebView(this);
        web.setBackgroundColor(Color.TRANSPARENT);
        web.setOverScrollMode(View.OVER_SCROLL_NEVER);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);  // the chimes
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setTextZoom(100);
        s.setSupportZoom(false);
        WebView.setWebContentsDebuggingEnabled((getApplicationInfo().flags & android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0);
        web.addJavascriptInterface(new Bridge(), "PomoNative");
        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                openExternal(r.getUrl());  // links never navigate the app itself
                return true;
            }
        });
        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onConsoleMessage(ConsoleMessage m) {
                Log.i(TAG, "js: " + m.message());
                return true;
            }
        });
        root.addView(web, new FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        root.setOnApplyWindowInsetsListener((v, insets) -> {
            android.graphics.Insets bars = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
            v.setPadding(bars.left, bars.top, bars.right, bars.bottom);
            return WindowInsets.CONSUMED;
        });
        setContentView(root);

        // Premium (Google Play): decide who's a founder before anything is saved, then connect.
        premium = new Premium(this, () -> runOnUiThread(() -> {
            if (web != null) web.evaluateJavascript("window.__android && __android.premiumChanged()", null);
        }));
        premium.checkFounder(dataFile());
        premium.connect();

        // The automated test mode only exists in debug builds.
        boolean debuggable = (getApplicationInfo().flags & android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0;
        boolean smoke = debuggable && getIntent() != null && getIntent().getBooleanExtra("smoke", false);
        web.loadUrl("file:///android_asset/android.html" + (smoke ? "?smoke=1" : ""));

        if (Build.VERSION.SDK_INT >= 33) {
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
                    android.window.OnBackInvokedDispatcher.PRIORITY_DEFAULT, this::goBack);
        }
    }

    @SuppressWarnings("deprecation")
    @Override
    public void onBackPressed() {
        goBack();
    }

    /** Back goes to the TIMER tab first, then sends the app to the background (the timer keeps going). */
    private void goBack() {
        web.evaluateJavascript("window.__android ? __android.back() : false", (r) -> {
            if (!"true".equals(r)) moveTaskToBack(true);
        });
    }

    @Override
    protected void onResume() {
        super.onResume();
        resumed = true;
        web.onResume();
        web.resumeTimers();
        web.evaluateJavascript("window.__android && __android.resumed()", null);
        if (premium != null) premium.connect();  // a purchase made or refunded elsewhere shows up here
    }

    @Override
    protected void onPause() {
        resumed = false;
        // Hand the countdown over to Android's alarms, then let the page sleep.
        web.evaluateJavascript("window.__android && __android.paused()", (r) -> {
            if (!resumed) {
                web.pauseTimers();
                web.onPause();
            }
        });
        super.onPause();
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
    }

    @Override
    public void onConfigurationChanged(Configuration c) {
        super.onConfigurationChanged(c);
        web.evaluateJavascript("window.__android && __android.themeChanged()", null);
    }

    @Override
    protected void onDestroy() {
        if (premium != null) premium.end();
        if (web != null) web.destroy();
        super.onDestroy();
    }

    private void openExternal(Uri uri) {
        String scheme = uri.getScheme();
        if (!"https".equals(scheme) && !"mailto".equals(scheme)) return;
        try {
            startActivity(new Intent(Intent.ACTION_VIEW, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Exception e) {
            Log.w(TAG, "no app for " + uri);
        }
    }

    private File dataFile() {
        return new File(getFilesDir(), "pomo-oppo.json");
    }

    /** What the page can ask for. Called on a background thread. */
    private final class Bridge {
        @JavascriptInterface
        public String load() {
            try {
                File f = dataFile();
                return f.exists() ? new String(Files.readAllBytes(f.toPath()), StandardCharsets.UTF_8) : "";
            } catch (Exception e) {
                Log.w(TAG, "load failed", e);
                return "";
            }
        }

        @JavascriptInterface
        public void save(String json) {
            File f = dataFile(), tmp = new File(getFilesDir(), "pomo-oppo.json.tmp");
            try (FileOutputStream out = new FileOutputStream(tmp)) {
                out.write(json.getBytes(StandardCharsets.UTF_8));
                out.getFD().sync();
            } catch (Exception e) {
                Log.w(TAG, "save failed", e);
                return;
            }
            if (!tmp.renameTo(f)) Log.w(TAG, "rename failed");  // never leaves a half-written file
        }

        @JavascriptInterface
        public void schedule(String plan) {
            Alarms.apply(MainActivity.this, plan);
        }

        @JavascriptInterface
        public String version() {
            try {
                return getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
            } catch (PackageManager.NameNotFoundException e) {
                return "";
            }
        }

        @JavascriptInterface
        public boolean isDark() {
            return (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES;
        }

        /** SHARE: copies the website's link. */
        @JavascriptInterface
        public boolean copyLink() {
            try {
                android.content.ClipboardManager cm = (android.content.ClipboardManager) getSystemService(CLIPBOARD_SERVICE);
                cm.setPrimaryClip(android.content.ClipData.newPlainText("Pomo Oppo", "https://flavioxcp02-ux.github.io/pomo-oppo/?ref=app-share"));
                return true;
            } catch (Exception e) {
                Log.w(TAG, "could not copy the link");
                return false;
            }
        }

        @JavascriptInterface
        public void open(String which) {
            // No "support" (Cafecito) link on Android: Google Play only allows payments through Google Play.
            Uri uri = "email".equals(which) ? Uri.parse("mailto:pomooppooficial@gmail.com?subject=Pomo%20Oppo") : null;
            if (uri != null) runOnUiThread(() -> openExternal(uri));
        }

        @JavascriptInterface
        public void askForNotifications() {
            if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                runOnUiThread(() -> requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 1));
            }
        }

        @JavascriptInterface
        public void moveToBack() {
            runOnUiThread(() -> moveTaskToBack(true));
        }

        @JavascriptInterface
        public void vibrate(int ms) {
            Vibrator v = getSystemService(Vibrator.class);
            if (v != null && v.hasVibrator()) v.vibrate(VibrationEffect.createOneShot(Math.max(1, Math.min(ms, 400)), VibrationEffect.DEFAULT_AMPLITUDE));
        }

        /** The palette's background behind the system bars, with light or dark icons to match. */
        @JavascriptInterface
        public void theme(String paper, boolean dark) {
            runOnUiThread(() -> {
                try {
                    root.setBackgroundColor(Color.parseColor(paper));
                    getWindow().getDecorView().setBackgroundColor(Color.parseColor(paper));
                } catch (IllegalArgumentException ignored) {
                    return;
                }
                WindowInsetsController c = getWindow().getInsetsController();
                if (c != null) {
                    int light = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS | WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS;
                    c.setSystemBarsAppearance(dark ? 0 : light, light);
                }
            });
        }

        /** REPORT A BUG: an email to pomooppooficial@gmail.com with the app's version and the phone filled in. */
        @JavascriptInterface
        public void reportBug(String subject, String question) {
            String body = question + "\n\n\n\n---\nPomo Oppo " + version() + " (Android)\n"
                    + Build.MANUFACTURER + " " + Build.MODEL + ", Android " + Build.VERSION.RELEASE + "\n";
            Uri uri = Uri.parse("mailto:pomooppooficial@gmail.com?subject=" + Uri.encode(subject) + "&body=" + Uri.encode(body));
            runOnUiThread(() -> openExternal(uri));
        }

        /** Premium: what's owned, whether Google Play is there and the price, as JSON. */
        @JavascriptInterface
        public String premium() {
            return premium.state();
        }

        /** UNLOCK: opens Google Play's payment sheet. */
        @JavascriptInterface
        public boolean buyPremium() {
            return premium.buy();
        }

        /** True in the test build (debug APK): SETUP then shows the TEST buttons. */
        @JavascriptInterface
        public boolean isTestBuild() {
            return (getApplicationInfo().flags & android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0;
        }

        /** Test builds only: true the first time the test build starts (it then turns everything on). */
        @JavascriptInterface
        public boolean testFirstRun() {
            if (!isTestBuild()) return false;
            android.content.SharedPreferences p = getSharedPreferences("test", MODE_PRIVATE);
            if (p.getBoolean("started", false)) return false;
            p.edit().putBoolean("started", true).apply();
            return true;
        }

        /** Test builds only: "owned", "founder" or "none". */
        @JavascriptInterface
        public void debugPremium(String mode) {
            if ((getApplicationInfo().flags & android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) == 0) return;
            premium.debugSet(mode);
        }

        @JavascriptInterface
        public void log(String msg) {
            Log.i(TAG, msg);
        }

        /** Test builds only: draws the home-screen widget off screen and saves it as a PNG for the smoke test. */
        @JavascriptInterface
        public String widgetSnapshot(String name) {
            if ((getApplicationInfo().flags & android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) == 0) return "release build";
            final String[] result = {"timeout"};
            final java.util.concurrent.CountDownLatch done = new java.util.concurrent.CountDownLatch(1);
            runOnUiThread(() -> {
                try {
                    float dp = getResources().getDisplayMetrics().density;
                    int w = Math.round(250 * dp), h = Math.round(150 * dp);
                    FrameLayout host = new FrameLayout(MainActivity.this);
                    View v = OppoWidget.build(MainActivity.this, Alarms.lastPlan(MainActivity.this)).apply(MainActivity.this, host);
                    host.addView(v, new FrameLayout.LayoutParams(w, h));
                    host.measure(View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(h, View.MeasureSpec.EXACTLY));
                    host.layout(0, 0, w, h);
                    android.graphics.Bitmap bmp = android.graphics.Bitmap.createBitmap(w, h, android.graphics.Bitmap.Config.ARGB_8888);
                    host.draw(new android.graphics.Canvas(bmp));
                    File out = new File(getFilesDir(), name + ".png");
                    try (FileOutputStream f = new FileOutputStream(out)) { bmp.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, f); }
                    result[0] = "ok";
                } catch (Throwable t) {
                    result[0] = String.valueOf(t);
                }
                done.countDown();
            });
            try { done.await(5, java.util.concurrent.TimeUnit.SECONDS); } catch (InterruptedException ignored) {}
            return result[0];
        }
    }
}
