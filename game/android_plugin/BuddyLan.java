package org.bombbuddies.lan;

import android.content.Context;
import android.net.DhcpInfo;
import android.net.wifi.WifiManager;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** Local-only LAN support. A denied permission never prevents offline play. */
public final class BuddyLan extends GodotPlugin {
    private WifiManager.MulticastLock lock;
    public BuddyLan(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "BuddyLan"; }
    @UsedByGodot public boolean acquire() {
        try {
            if (getActivity() == null) return false;
            WifiManager wifi = (WifiManager) getActivity().getApplicationContext()
                .getSystemService(Context.WIFI_SERVICE);
            if (wifi == null) return false;
            if (lock == null) {
                lock = wifi.createMulticastLock("BombBuddiesDiscovery");
                lock.setReferenceCounted(false);
            }
            if (!lock.isHeld()) lock.acquire();
            return true;
        } catch (SecurityException denied) { return false; }
    }
    @UsedByGodot public void release() {
        if (lock != null && lock.isHeld()) lock.release();
    }
    @UsedByGodot public String gateway() {
        try {
            if (getActivity() == null) return "";
            WifiManager wifi = (WifiManager) getActivity().getApplicationContext()
                .getSystemService(Context.WIFI_SERVICE);
            if (wifi == null) return "";
            DhcpInfo info = wifi.getDhcpInfo();
            if (info == null || info.gateway == 0) return "";
            int address = info.gateway;
            return (address & 255) + "." + ((address >>> 8) & 255) + "."
                + ((address >>> 16) & 255) + "." + ((address >>> 24) & 255);
        } catch (SecurityException denied) { return ""; }
    }
    @Override public void onMainPause() { release(); }
    @Override public void onMainResume() { acquire(); }
    @Override public void onMainDestroy() { release(); }
}
