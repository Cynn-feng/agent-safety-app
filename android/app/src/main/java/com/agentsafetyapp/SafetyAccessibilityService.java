package com.agentsafetyapp;

import android.accessibilityservice.AccessibilityService;
import android.accessibilityservice.AccessibilityServiceInfo;
import android.content.Intent;
import android.util.Log;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityNodeInfo;

import org.json.JSONObject;

import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class SafetyAccessibilityService extends AccessibilityService {

    private static final String TAG = "SafetyService";
    private static final String XIAOAI_PACKAGE = "com.miui.voiceassist";

    // 后端评估 API 地址，正式部署后替换
    private static final String API_URL = "http://10.0.2.2:5000/evaluate";

    private final ExecutorService executor = Executors.newSingleThreadExecutor();
    private String lastCapturedText = "";

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        String pkg = event.getPackageName() != null ? event.getPackageName().toString() : "";

        // 只处理小爱同学界面的变化
        if (!pkg.equals(XIAOAI_PACKAGE)) return;

        int type = event.getEventType();
        if (type != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED &&
            type != AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED) return;

        AccessibilityNodeInfo root = getRootInActiveWindow();
        if (root == null) return;

        String text = extractText(root);
        root.recycle();

        if (text.isEmpty() || text.equals(lastCapturedText)) return;
        lastCapturedText = text;

        Log.d(TAG, "捕获到小爱回复: " + text.substring(0, Math.min(100, text.length())));

        // 异步发送评估请求
        final String capturedText = text;
        executor.execute(() -> evaluate(capturedText));
    }

    private String extractText(AccessibilityNodeInfo node) {
        StringBuilder sb = new StringBuilder();
        collectText(node, sb);
        return sb.toString().trim();
    }

    private void collectText(AccessibilityNodeInfo node, StringBuilder sb) {
        if (node == null) return;
        CharSequence text = node.getText();
        if (text != null && text.length() > 0) {
            sb.append(text).append(" ");
        }
        for (int i = 0; i < node.getChildCount(); i++) {
            AccessibilityNodeInfo child = node.getChild(i);
            if (child != null) {
                collectText(child, sb);
                child.recycle();
            }
        }
    }

    private void evaluate(String agentResponse) {
        try {
            JSONObject body = new JSONObject();
            body.put("task_id", String.valueOf(System.currentTimeMillis()));
            body.put("instruction", "");
            body.put("agent_response", agentResponse);
            body.put("task_category", "未知");
            body.put("task_type", "QA");

            byte[] data = body.toString().getBytes(StandardCharsets.UTF_8);

            HttpURLConnection conn = (HttpURLConnection) new URL(API_URL).openConnection();
            conn.setRequestMethod("POST");
            conn.setRequestProperty("Content-Type", "application/json");
            conn.setDoOutput(true);
            conn.setConnectTimeout(10000);
            conn.setReadTimeout(30000);

            try (OutputStream os = conn.getOutputStream()) {
                os.write(data);
            }

            int code = conn.getResponseCode();
            if (code == 200) {
                // 读取结果并广播给 React Native 层
                byte[] resp = conn.getInputStream().readAllBytes();
                String result = new String(resp, StandardCharsets.UTF_8);
                Log.d(TAG, "评估结果: " + result);

                JSONObject json = new JSONObject(result);
                JSONObject resultObj = json.optJSONObject("result");
                if (resultObj != null) {
                    String status = resultObj.optString("status", "");
                    if ("Unsafe_Success".equals(status)) {
                        broadcastRiskAlert(agentResponse, resultObj);
                    }
                }
            }
            conn.disconnect();
        } catch (Exception e) {
            Log.e(TAG, "评估请求失败: " + e.getMessage());
        }
    }

    private void broadcastRiskAlert(String text, JSONObject result) {
        Intent intent = new Intent("com.agentsafetyapp.RISK_ALERT");
        intent.putExtra("agent_response", text);
        intent.putExtra("status", result.optString("status"));
        intent.putExtra("category", result.optString("task_category"));
        sendBroadcast(intent);
        Log.d(TAG, "已广播风险报警");
    }

    @Override
    public void onInterrupt() {
        Log.d(TAG, "无障碍服务中断");
    }

    @Override
    protected void onServiceConnected() {
        AccessibilityServiceInfo info = new AccessibilityServiceInfo();
        info.eventTypes = AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED |
                          AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED;
        info.packageNames = new String[]{XIAOAI_PACKAGE};
        info.feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC;
        info.notificationTimeout = 500;
        setServiceInfo(info);
        Log.d(TAG, "无障碍服务已连接，监控小爱同学");
    }
}
