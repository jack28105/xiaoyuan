# 小圆 · Mac 桌面 AI 陪伴

[访问小圆官网](https://yclgogogo.eu.cc/xiaoyuan/) · 官网是产品展示页，提供造型预览和示例对话。尚未开放公开下载、注册或支付。

小圆在 Mac 上通过 Ollama 生成中文回复。可用键盘或普通话输入，打断系统朗读，切换桌面模式，或在四套静态造型之间切换。人物没有实时口型或动作。

## 本地运行

测试环境为 Apple 芯片 Mac、macOS 26 和 Xcode 命令行工具。安装 Homebrew 后，在仓库根目录运行以下命令。

```bash
brew install ollama
bash build.sh
open 小圆.app
```

应用会尝试从 `/opt/homebrew/bin/ollama` 启动本地服务。首次使用需下载模型，在应用打开后执行以下命令。

```bash
OLLAMA_HOST=127.0.0.1:11547 ollama pull qwen3:1.7b
```

点击应用顶部的连接状态刷新。输入“今天有点累，想聊聊”，再试“换成职业装”。语音输入需要麦克风权限和设备端中文语音识别支持。模型接收最近 14 条消息，应用退出后不保留聊天记录。内置签名仅用于本机测试。

## 官网与测试

- 运行 `python3 landing/build.py` 生成独立的 `public-xiaoyuan/index.html`。可打开 `landing/mobile-test.html` 查看两种窄屏布局。网页不连接本地模型。
- `TestChat.swift` 使用虚构对话检查换装和消息数量。保持 Ollama 运行，在项目根目录执行以下命令，手动核对最后一轮能否回忆海报的制作时长。

```bash
tmp=$(mktemp -d)
sed '/^@main struct Yuan/,$d' Yuan.swift > "$tmp/Core.swift"
swiftc -parse-as-library Desktop.swift Voice.swift "$tmp/Core.swift" TestChat.swift -o "$tmp/test"
"$tmp/test"
```
