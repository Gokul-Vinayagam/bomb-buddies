package org.bombbuddies.lan;

import android.content.ClipData;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.net.wifi.WifiManager;
import androidx.core.content.FileProvider;
import java.io.File;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import org.json.JSONArray;
import org.json.JSONObject;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** Failure containment for optional LAN and sharing services. No storage permission. */
public final class BuddyLan extends GodotPlugin {
    private WifiManager.MulticastLock lock;
    private final ArrayDeque<JSONObject> events = new ArrayDeque<>();
    private final ScheduledExecutorService worker = Executors.newSingleThreadScheduledExecutor();
    private volatile String cachedStatus = "{\"state\":\"waiting for first sample\"}";
    private volatile String cachedGateway = "";
    private volatile boolean foreground = true;
    private volatile boolean sampling = false;
    private volatile boolean discoveryRequested = false;
    public BuddyLan(Godot godot) {
        super(godot);
        worker.scheduleWithFixedDelay(this::sample, 0, 5, TimeUnit.SECONDS);
    }
    private void sample() {
        if (!foreground || sampling) return;
        sampling = true;
        try {
            if (getActivity() == null) throw new IllegalStateException("Activity unavailable");
            JSONObject status = DeviceStatus.sample(getActivity().getApplicationContext(), this::event);
            cachedGateway = status.optString("gateway", "");
            cachedStatus = status.toString();
        } catch (Exception failure) { event("device sample; resume the game to retry", failure); }
        finally { sampling = false; }
    }
    @UsedByGodot public void refresh_status() {
        try { worker.execute(this::sample); }
        catch (RuntimeException failure) { event("status refresh; reopen the game", failure); }
    }
    @Override public String getPluginName() { return "BuddyLan"; }
    private synchronized void event(String operation, Exception error) {
        JSONObject entry = new JSONObject();
        try {
            entry.put("error", error != null);
            entry.put("unix_ms", System.currentTimeMillis());
            entry.put("message", error == null ? operation : "Android " + operation + " failed: " + error.getClass().getSimpleName() + ". " + (error instanceof SecurityException ? "Permission denied; check Android app permissions. " : "") + "Try a room code/local IP or export this report. Offline play remains available.");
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
        discoveryRequested = true;
        return acquireLock();
    }
    private synchronized boolean acquireLock() {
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
        discoveryRequested = false;
        return releaseLock();
    }
    private synchronized boolean releaseLock() {
        try {
            if (lock != null && lock.isHeld()) lock.release();
            event("multicast lock released", null);
            return true;
        } catch (RuntimeException failure) { event("multicast release", failure); return false; }
    }
    @UsedByGodot public String gateway() { return cachedGateway; }
    @UsedByGodot public synchronized String status_json() {
        try {
            JSONObject result = new JSONObject(cachedStatus);
            result.put("multicast_lock_held", lock != null && lock.isHeld());
            result.put("foreground", foreground);
            return result.toString();
        } catch (Exception failure) { event("multicast status; try a room code", failure); return "{\"multicast_lock_held\":null}"; }
    }
    @UsedByGodot public synchronized String drain_events() {
        JSONArray result = new JSONArray();
        while (!events.isEmpty()) result.put(events.removeFirst());
        return result.toString();
    }
    @UsedByGodot public boolean share_logs(String text) {
        if (text == null || text.length() > 1024 * 1024) {
            event("log sharing; report exceeds 1 MiB limit", new IllegalArgumentException());
            return false;
        }
        try { worker.execute(() -> writeAndShare(text)); return true; }
        catch (RuntimeException failure) { event("log sharing; reopen game and retry", failure); return false; }
    }
    private void writeAndShare(String text) {
        try {
            final android.app.Activity activity = getActivity();
            if (activity == null) throw new IllegalStateException("Activity unavailable");
            File directory = new File(activity.getCacheDir(), "diagnostics");
            if (!directory.isDirectory() && !directory.mkdirs()) throw new java.io.IOException("Cannot create folder");
            File[] old = directory.listFiles();
            if (old != null) for (File previous : old) {
                if (System.currentTimeMillis() - previous.lastModified() > 86400000L && !previous.delete())
                    event("old shared-log cleanup; clear app cache if space is low", new java.io.IOException());
            }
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
        } catch (java.io.IOException | RuntimeException failure) { event("log sharing; check free space and a text-sharing app", failure); }
    }
    @Override public void onMainPause() { foreground = false; event("lifecycle paused", null); releaseLock(); }
    @Override public void onMainResume() { foreground = true; event("lifecycle resumed", null); if (discoveryRequested) acquireLock(); refresh_status(); }
    @Override public void onMainDestroy() { event("lifecycle destroyed", null); release(); worker.shutdownNow(); }
}
