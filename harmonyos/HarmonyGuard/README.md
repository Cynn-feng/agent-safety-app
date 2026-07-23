# HarmonyGuard HarmonyOS 客户端

ArkTS + ArkUI 原生 Stage 模型工程，目标兼容 HarmonyOS 5.0（API 12）及以上环境。

客户端实现：自然语言 Agent 任务输入、行动计划可视化、`PASS / CONFIRM / BLOCK` 结果展示、受控工具状态展示，以及 `CONFIRM` 决策的鸿蒙设备端授权/拒绝操作。网络层使用 `@kit.NetworkKit`。

## 运行前配置

模拟器默认使用：

```typescript
http://10.0.2.2:5000
```

需要切换服务端时调用 `SafetyGateway.configure('https://your-gateway.example')`。

真机与服务端电脑需在同一局域网，并确保 Windows 防火墙允许 TCP 5000 端口。正式版本应改用 HTTPS，并限制允许访问的服务端域名。

## DevEco Studio

使用 DevEco Studio 打开本目录，完成 SDK 同步与自动签名后运行 `entry` 模块。当前版本已在 HarmonyOS 6.1.1（API 24）Pura 90 模拟器通过构建、安装和 PASS/CONFIRM/BLOCK 端到端验证。
