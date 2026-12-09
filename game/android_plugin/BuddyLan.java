package org.bombbuddies.lan;

import android.content.ClipData;
import android.content.Context;
import android.content.Intent;
import android.net.DhcpInfo;
import android.net.Uri;
import android.net.wifi.WifiManager;
import androidx.core.content.FileProvider;
import java.io.File;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import org.json.JSONArray;
import org.json.JSONObject;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** Failure containment for optional LAN and sharing services. No storage permission. */
public final class BuddyLan extends GodotPlugin {
    private WifiManager.MulticastLock lock;
    private final ArrayDeque<JSONObject> events = new ArrayDeque<>();
    public BuddyLan(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "BuddyLan"; }
    private synchronized void event(String operation, Exception error) {
        JSONObject entry = new JSONObject();
        try {
            entry.put("error", error != null);
            entry.put("message", error == null ? operation : "Android " + operation + " failed: " + error.getClass().getSimpleName() + ". Offline play remains available.");
            if (events.size() >= 128) events.removeFirst();
            events.addLast(entry);
        } catch (org.json.JSONException ignored) { /* String/boolean values cannot fail. */ }
    }
    private WifiManager wifi() {
        if (getActivity() == null) throw new IllegalStateException("Activity unavailable");
        WifiManager manager = (WifiManager) getActivity().getApplicationContext().getSystemService(Context.WIFI_SERVICE);
        if (manager == null) throw new IllegalStateException("Wi-Fi service unavailable");
        return manager;
    }
    @UsedByGodot public synchronized boolean acquire() {
        try {
            if (lock == null) {
                lock = wifi().createMulticastLock("BombBuddiesDiscovery");
                lock.setReferenceCounted(false);
            }
            if (!lock.isHeld()) lock.acquire();
            event("multicast lock acquired", null);
            return true;
        } catch (RuntimeException failure) { event("multicast lock", failure); return false; }
    }
    @UsedByGodot public synchronized boolean release() {
        try {
            if (lock != null && lock.isHeld()) lock.release();
            event("multicast lock released", null);
            return true;
        } catch (RuntimeException failure) { event("multicast release", failure); return false; }
    }
    @UsedByGodot public String gateway() {
        try {
            DhcpInfo info = wifi().getDhcpInfo();
            if (info == null || info.gateway == 0) {
                event("No DHCP gateway; subnet probe and room code remain available", null);
                return "";
            }
            int address = info.gateway;
            return (address & 255) + "." + ((address >>> 8) & 255) + "." + ((address >>> 16) & 255) + "." + ((address >>> 24) & 255);
        } catch (RuntimeException failure) { event("gateway lookup", failure); return ""; }
    }
    @UsedByGodot public synchronized String status_json() {
        try { return "{\"multicast_lock_held\":" + (lock != null && lock.isHeld()) + "}"; }
        catch (RuntimeException failure) { event("multicast status", failure); return "{\"multicast_lock_held\":null}"; }
    }
    @UsedByGodot public synchronized String drain_events() {
        JSONArray result = new JSONArray();
        while (!events.isEmpty()) result.put(events.removeFirst());
        return result.toString();
    }
    @UsedByGodot public boolean share_logs(String text) {
        try {
            final android.app.Activity activity = getActivity();
            if (activity == null) throw new IllegalStateException("Activity unavailable");
            File directory = new File(activity.getCacheDir(), "diagnostics");
            if (!directory.isDirectory() && !directory.mkdirs()) throw new java.io.IOException("Cannot create folder");
            File file = new File(directory, "BombBuddies-" + System.currentTimeMillis() + ".txt");
            try (FileOutputStream output = new FileOutputStream(file)) { output.write(text.getBytes(StandardCharsets.UTF_8)); }
            Uri uri = FileProvider.getUriForFile(activity, activity.getPackageName() + ".diagnostics", file);
            Intent send = new Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_STREAM, uri);
            send.setClipData(ClipData.newRawUri("BombBuddies logs", uri));
            send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            activity.runOnUiThread(() -> {
                try { activity.startActivity(Intent.createChooser(send, "Export Bomb Buddies logs")); event("share sheet opened", null); }
                catch (RuntimeException failure) { event("opening share sheet", failure); }
            });
            return true;
        } catch (java.io.IOException | RuntimeException failure) { event("log sharing", failure); return false; }
    }
    @Override public void onMainPause() { release(); }
    @Override public void onMainResume() { acquire(); }
    @Override public void onMainDestroy() { release(); }
}
