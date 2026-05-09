**以下是对你在使用 ProxyBridge 过程中遇到的配置问题的完整总结：**

### 核心问题
**ProxyBridge 无法有效捕获 Antigravity 的主要网络流量**，尤其是其**核心子进程**，导致 Antigravity 整体不走代理（日志中一直是 DIRECT）。

### 具体配置问题列表

1. **子进程匹配困难（最主要问题）**
   - Antigravity 有多个子进程：
     - `Antigravity Helper (Plugin)`
     - `language_server_macos_arm` （这是核心 AI 请求进程）
     - 可能还有 `com.google.antigravity.helper` 等
   - 你添加的 `com.google.antigravity` 和 `Antigravity` 只能捕获部分辅助进程，无法覆盖真正产生流量的 `language_server`。
   - 结果：日志里能看到 Antigravity 相关进程，但一直是 **DIRECT** 而非 **PROXY**。

2. **规则匹配不精准**
   - 早期规则使用了 `Antigravity;edge`，导致意外匹配其他应用（如 Teams），造成 Teams 日历超时。
   - 规则顺序不合理（未严格把 Antigravity 相关规则放在最顶部）。
   - 通配符支持有限（`*antigravity*` 可能无效）。

3. **保存规则时的 UI 问题**
   - 曾经出现点击 “Save Rule” 没反应的情况（后来通过重启 ProxyBridge + 先保存 Proxy Settings 解决）。

4. **与 Clash 的配合问题**
   - 当你想同时让浏览器、Node.js 工具（npm、docker 等）走代理时，ProxyBridge 需要额外加大量规则，违背了你原本用 Clash System Proxy 就能覆盖大部分应用的简单体验。
   - ProxyBridge 开启后，即使规则是 DIRECT，也可能对某些应用（如 Teams）产生副作用。

5. **工具本身的局限性**
   - ProxyBridge 的 macOS 版本对 Electron / Go 语言应用的多进程支持不够强大，尤其对 `language_server` 这类后台子进程匹配效果差。
   - 需要反复 Quit + 重启 ProxyBridge 才能让规则生效。

6. 规则好像是有顺序和优先级的，但是界面上却不支持调整。
---

### 当前状态总结
- Clash System Proxy 正常工作（浏览器等多数应用可走代理）
- ProxyBridge 仅能部分拦截 Antigravity，但**未能拦截核心流量**
- 规则虽已添加 `com.google.antigravity` 和 `Antigravity`，但仍不足以解决问题

---

我使用的系统是 mac os 26. 我们主要优化 mac m 系列的处理器 系统。