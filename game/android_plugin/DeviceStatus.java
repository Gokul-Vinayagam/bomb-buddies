package org.bombbuddies.lan;

import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.net.ConnectivityManager;
import android.net.LinkAddress;
import android.net.LinkProperties;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.net.RouteInfo;
import android.net.wifi.WifiManager;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Debug;
import android.os.PowerManager;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.net.NetworkInterface;
import java.util.Collections;
import org.json.JSONArray;
import org.json.JSONObject;

/** Allowlisted diagnostics: no SSID, BSSID, MAC, serial, accounts or location. */
final class DeviceStatus {
    interface Failure { void report(String operation, Exception error); }
    static JSONObject sample(Context context, Failure failure) throws Exception {
        JSONObject result = new JSONObject();
        result.put("device_model", Build.MODEL);
        result.put("android_version", Build.VERSION.RELEASE);
        result.put("android_sdk", Build.VERSION.SDK_INT);
        result.put("sample_unix_ms", System.currentTimeMillis());
        result.put("hotspot_source", "unavailable: Android does not identify whether a Wi-Fi AP is a phone hotspot");
        result.put("gateway", "unavailable");
        result.put("wifi_connected", false);
        result.put("gpu_time_ms", "unavailable: use a supported GPU profiler");
        try {
            WifiManager wifi = (WifiManager) context.getSystemService(Context.WIFI_SERVICE);
            result.put("wifi_state", wifi == null ? "service unavailable" : wifi.getWifiState());
            if (wifi == null) throw new IllegalStateException("Wi-Fi service unavailable");
        } catch (Exception error) { result.put("wifi_state", "unavailable"); failure.report("Wi-Fi status; check Wi-Fi settings", error); }
        JSONArray routes = new JSONArray();
        try {
            ConnectivityManager manager = (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
            if (manager == null) throw new IllegalStateException("Connectivity service unavailable");
            for (Network network : manager.getAllNetworks()) {
                LinkProperties links = manager.getLinkProperties(network);
                NetworkCapabilities caps = manager.getNetworkCapabilities(network);
                if (links == null || caps == null) continue;
                boolean wifi = caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI);
                boolean ethernet = caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET);
                if (wifi) result.put("wifi_connected", true);
                // Cellular and VPN routes are not needed for offline LAN diagnosis.
                if (!wifi && !ethernet) continue;
                JSONObject route = new JSONObject();
                route.put("interface", links.getInterfaceName());
                route.put("transport", wifi ? "wifi" : "ethernet");
                JSONArray addresses = new JSONArray();
                for (LinkAddress address : links.getLinkAddresses()) {
                    if (address.getAddress() instanceof Inet4Address)
                        addresses.put(address.getAddress().getHostAddress() + "/" + address.getPrefixLength());
                }
                route.put("ipv4", addresses);
                JSONArray gateways = new JSONArray();
                for (RouteInfo info : links.getRoutes()) {
                    InetAddress gateway = info.getGateway();
                    if (info.isDefaultRoute() && gateway instanceof Inet4Address && !gateway.isAnyLocalAddress()) {
                        gateways.put(gateway.getHostAddress());
                        if (wifi || result.optString("gateway").equals("unavailable")) result.put("gateway", gateway.getHostAddress());
                    }
                }
                route.put("gateways", gateways);
                routes.put(route);
            }
        } catch (Exception error) { failure.report("LAN routes; check network permission and reconnect Wi-Fi", error); }
        result.put("lan_routes", routes);
        JSONArray interfaces = new JSONArray();
        try {
            for (NetworkInterface device : Collections.list(NetworkInterface.getNetworkInterfaces())) {
                if (!device.isUp() || device.isLoopback()) continue;
                for (InetAddress address : Collections.list(device.getInetAddresses())) {
                    if (address instanceof Inet4Address && (address.isSiteLocalAddress() || address.isLinkLocalAddress())) {
                        JSONObject entry = new JSONObject();
                        entry.put("interface", device.getName());
                        entry.put("ipv4", address.getHostAddress());
                        interfaces.put(entry);
                    }
                }
            }
        } catch (Exception error) { failure.report("local interfaces; reconnect the hotspot", error); }
        result.put("interfaces", interfaces);
        try {
            PowerManager power = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
            result.put("thermal_status", Build.VERSION.SDK_INT >= 29 && power != null ? power.getCurrentThermalStatus() : "unavailable: requires Android 10+");
            result.put("power_save", power == null ? "unavailable" : power.isPowerSaveMode());
            BatteryManager battery = (BatteryManager) context.getSystemService(Context.BATTERY_SERVICE);
            int current = battery == null ? Integer.MIN_VALUE : battery.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW);
            int charge = battery == null ? Integer.MIN_VALUE : battery.getIntProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER);
            result.put("battery_current_microamps", current == Integer.MIN_VALUE ? "unavailable" : current);
            result.put("battery_charge_microamp_hours", charge == Integer.MIN_VALUE ? "unavailable" : charge);
            Intent state = context.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
            if (state != null) {
                int level = state.getIntExtra(BatteryManager.EXTRA_LEVEL, -1);
                int scale = state.getIntExtra(BatteryManager.EXTRA_SCALE, -1);
                result.put("battery_percent", scale > 0 && level >= 0 ? level * 100.0 / scale : "unavailable");
                int temp = state.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Integer.MIN_VALUE);
                result.put("battery_temperature_c", temp == Integer.MIN_VALUE ? "unavailable" : temp / 10.0);
                result.put("battery_plugged", state.getIntExtra(BatteryManager.EXTRA_PLUGGED, -1));
            }
            Debug.MemoryInfo memory = new Debug.MemoryInfo();
            Debug.getMemoryInfo(memory);
            result.put("process_pss_kib", memory.getTotalPss());
        } catch (Exception error) { failure.report("power/memory sample; readings unavailable on this device", error); }
        result.put("power_note", "Whole-device readings, not game-only energy use; thermal status is not measured GPU throttling.");
        return result;
    }
}
