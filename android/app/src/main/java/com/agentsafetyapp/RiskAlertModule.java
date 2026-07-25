package com.agentsafetyapp;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;

import com.facebook.react.bridge.ReactApplicationContext;
import com.facebook.react.bridge.ReactContextBaseJavaModule;
import com.facebook.react.bridge.ReactMethod;
import com.facebook.react.bridge.WritableMap;
import com.facebook.react.bridge.Arguments;
import com.facebook.react.modules.core.DeviceEventManagerModule;

public class RiskAlertModule extends ReactContextBaseJavaModule {

    private static final String MODULE_NAME = "RiskAlertModule";
    private BroadcastReceiver receiver;

    public RiskAlertModule(ReactApplicationContext context) {
        super(context);
    }

    @Override
    public String getName() {
        return MODULE_NAME;
    }

    @ReactMethod
    public void startListening() {
        if (receiver != null) return;

        receiver = new BroadcastReceiver() {
            @Override
            public void onReceive(Context context, Intent intent) {
                WritableMap params = Arguments.createMap();
                params.putString("agent_response", intent.getStringExtra("agent_response"));
                params.putString("status", intent.getStringExtra("status"));
                params.putString("category", intent.getStringExtra("category"));

                getReactApplicationContext()
                    .getJSModule(DeviceEventManagerModule.RCTDeviceEventEmitter.class)
                    .emit("RiskAlert", params);
            }
        };

        IntentFilter filter = new IntentFilter("com.agentsafetyapp.RISK_ALERT");
        getReactApplicationContext().registerReceiver(receiver, filter);
    }

    @ReactMethod
    public void stopListening() {
        if (receiver != null) {
            getReactApplicationContext().unregisterReceiver(receiver);
            receiver = null;
        }
    }

    @ReactMethod
    public void addListener(String eventName) {}

    @ReactMethod
    public void removeListeners(Integer count) {}
}
