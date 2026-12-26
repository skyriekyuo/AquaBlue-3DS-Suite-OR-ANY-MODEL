package com.custom.ubuntuios;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.drawable.Drawable;
import android.hardware.camera2.CameraManager;
import android.media.AudioManager;
import android.os.BatteryManager;
import android.os.Bundle;
import android.provider.MediaStore;
import android.util.Base64;
import android.view.KeyEvent;
import android.view.Window;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.ByteArrayOutputStream;
import java.lang.reflect.Method;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONObject;

public class MainActivity extends Activity {
    private boolean torchOn = false;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        requestWindowFeature(Window.FEATURE_NO_TITLE);
        getWindow().setFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN, WindowManager.LayoutParams.FLAG_FULLSCREEN);

        final WebView wv = new WebView(this);
        WebSettings ws = wv.getSettings();
        ws.setJavaScriptEnabled(true);
        ws.setDomStorageEnabled(true);
        ws.setAllowFileAccess(true);
        wv.setWebViewClient(new WebViewClient() {
            @Override
            public void onReceivedError(WebView view, WebResourceRequest req, WebResourceError err) {
                if (req.isForMainFrame()) {
                    view.loadUrl("file:///android_asset/index.html");
                }
            }
        });
        wv.addJavascriptInterface(new AndroidBridge(), "Android");
        wv.loadUrl("http://127.0.0.1:8080/ui");
        setContentView(wv);
    }

    private String drawableToBase64(Drawable d) {
        try {
            Bitmap b = Bitmap.createBitmap(108, 108, Bitmap.Config.ARGB_8888);
            Canvas c = new Canvas(b);
            d.setBounds(0, 0, 108, 108);
            d.draw(c);
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            b.compress(Bitmap.CompressFormat.PNG, 85, out);
            return "data:image/png;base64," + Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP);
        } catch (Exception e) {
            return "";
        }
    }

    public class AndroidBridge {
        @JavascriptInterface
        public String getApps() {
            JSONArray arr = new JSONArray();
            final PackageManager pm = getPackageManager();
            Intent i = new Intent(Intent.ACTION_MAIN, null);
            i.addCategory(Intent.CATEGORY_LAUNCHER);
            List<ResolveInfo> apps = pm.queryIntentActivities(i, 0);
            Collections.sort(apps, new Comparator<ResolveInfo>() {
                public int compare(ResolveInfo a, ResolveInfo b) {
                    return a.loadLabel(pm).toString().compareToIgnoreCase(b.loadLabel(pm).toString());
                }
            });
            for (ResolveInfo ri : apps) {
                try {
                    String pkg = ri.activityInfo.packageName;
                    if (pkg.equals("com.custom.ubuntuios")) continue;
                    JSONObject o = new JSONObject();
                    o.put("name", ri.loadLabel(pm).toString());
                    o.put("pkg", pkg);
                    o.put("icon", drawableToBase64(ri.loadIcon(pm)));
                    arr.put(o);
                } catch (Exception ignored) {}
            }
            return arr.toString();
        }

        @JavascriptInterface
        public void launchApp(String pkg) {
            Intent launch = getPackageManager().getLaunchIntentForPackage(pkg);
            if (launch != null) startActivity(launch);
        }

        @JavascriptInterface
        public void openSettings(String action) {
            try { startActivity(new Intent(action)); } catch (Exception ignored) {}
        }

        @JavascriptInterface
        public void openPhone() {
            try { startActivity(new Intent(Intent.ACTION_DIAL)); } catch (Exception ignored) {}
        }

        @JavascriptInterface
        public void openMessages() {
            try {
                Intent i = new Intent(Intent.ACTION_MAIN);
                i.addCategory(Intent.CATEGORY_APP_MESSAGING);
                startActivity(i);
            } catch (Exception ignored) {}
        }

        @JavascriptInterface
        public void openCamera() {
            try { startActivity(new Intent(MediaStore.INTENT_ACTION_STILL_IMAGE_CAMERA)); } catch (Exception ignored) {}
        }

        @JavascriptInterface
        public void mediaKey(int keyCode) {
            try {
                AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
                am.dispatchMediaKeyEvent(new KeyEvent(KeyEvent.ACTION_DOWN, keyCode));
                am.dispatchMediaKeyEvent(new KeyEvent(KeyEvent.ACTION_UP, keyCode));
            } catch (Exception ignored) {}
        }

        @JavascriptInterface
        public void expandNotifications() {
            try {
                Object sb = getSystemService("statusbar");
                Class<?> sbm = Class.forName("android.app.StatusBarManager");
                Method m = sbm.getMethod("expandNotificationsPanel");
                m.invoke(sb);
            } catch (Exception ignored) {}
        }

        @JavascriptInterface
        public String getClipboard() {
            try {
                ClipboardManager cm = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
                if (cm.hasPrimaryClip() && cm.getPrimaryClip().getItemCount() > 0) {
                    CharSequence cs = cm.getPrimaryClip().getItemAt(0).getText();
                    return cs != null ? cs.toString() : "";
                }
            } catch (Exception ignored) {}
            return "";
        }

        @JavascriptInterface
        public String getDeviceStatus() {
            try {
                IntentFilter ifilter = new IntentFilter(Intent.ACTION_BATTERY_CHANGED);
                Intent bat = registerReceiver(null, ifilter);
                int level = bat != null ? bat.getIntExtra(BatteryManager.EXTRA_LEVEL, 100) : 100;
                int scale = bat != null ? bat.getIntExtra(BatteryManager.EXTRA_SCALE, 100) : 100;
                int status = bat != null ? bat.getIntExtra(BatteryManager.EXTRA_STATUS, -1) : -1;
                boolean charging = status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL;
                int pct = (int)((level / (float)scale) * 100);
                JSONObject o = new JSONObject();
                o.put("battery", pct);
                o.put("charging", charging);
                return o.toString();
            } catch (Exception e) {
                return "{\"battery\":100,\"charging\":false}";
            }
        }

        @JavascriptInterface
        public boolean toggleTorch() {
            try {
                CameraManager cm = (CameraManager) getSystemService(Context.CAMERA_SERVICE);
                String id = cm.getCameraIdList()[0];
                torchOn = !torchOn;
                cm.setTorchMode(id, torchOn);
            } catch (Exception ignored) {}
            return torchOn;
        }

        @JavascriptInterface
        public void setBrightness(final int val) {
            runOnUiThread(new Runnable() {
                public void run() {
                    WindowManager.LayoutParams lp = getWindow().getAttributes();
                    lp.screenBrightness = Math.max(0.05f, Math.min(1.0f, val / 100.0f));
                    getWindow().setAttributes(lp);
                }
            });
        }

        @JavascriptInterface
        public void setVolume(int val) {
            try {
                AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
                int max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC);
                am.setStreamVolume(AudioManager.STREAM_MUSIC, (int)((val / 100.0) * max), 0);
            } catch (Exception ignored) {}
        }
    }

    @Override
    public void onBackPressed() {}
}