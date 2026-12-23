package org.noel.retro;

import android.app.Activity;
import android.os.Bundle;
import android.webkit.*;
import android.util.Log;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.Collections;

public final class Player extends Activity {
    private WebView screen;
    private static final String HOME = "https://appassets.androidplatform.net/";
    private WebResourceResponse local(String url) {
        if (url.startsWith(HOME)) {
            String file = url.substring(HOME.length()).split("[?]", 2)[0];
            if (file.matches("[A-Za-z0-9_./-]+") && !file.contains("..")) {
                String mime = file.endsWith(".html") ? "text/html" :
                    file.endsWith(".js") ? "application/javascript" :
                    file.endsWith(".css") ? "text/css" :
                    file.endsWith(".json") ? "application/json" :
                    file.endsWith(".wasm") ? "application/wasm" : "application/octet-stream";
                try {
                    return new WebResourceResponse(mime, null, getAssets().open(file));
                } catch (IOException missing) { Log.w("NoelRetro", "Falta " + file); }
            }
        }
        return new WebResourceResponse("text/plain", "utf-8", 404, "Not Found",
            Collections.emptyMap(), new ByteArrayInputStream(new byte[0]));
    }
    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        screen = new WebView(this);
        setContentView(screen);
        WebSettings options = screen.getSettings();
        options.setAllowFileAccess(false);
        options.setAllowContentAccess(false);
        options.setJavaScriptEnabled(true);
        options.setDomStorageEnabled(true);
        options.setMediaPlaybackRequiresUserGesture(false);
        screen.setWebViewClient(new WebViewClient(){
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) { return true; }
            @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) {
                return local(r.getUrl().toString());
            }
        });
        screen.setWebChromeClient(new WebChromeClient(){
            @Override public boolean onConsoleMessage(ConsoleMessage m) {
                Log.i("NoelRetro",m.message());
                return true;
            }
        });
        screen.loadUrl(HOME + "index.html");
    }
    @Override protected void onPause(){ screen.onPause(); screen.pauseTimers(); super.onPause(); }
    @Override protected void onResume(){ super.onResume(); screen.resumeTimers(); screen.onResume(); }
    @Override protected void onDestroy(){ screen.destroy(); super.onDestroy(); }
}
