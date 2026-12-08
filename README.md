# Neon Dash · 霓虹跃迁（macOS 原生版）

用 **Swift + SpriteKit** 写的原生 macOS 小游戏，Swift Package Manager 工程，无需 Xcode 工程文件，可在 Mac 或 **GitHub Actions 的 macOS runner** 上编译。

- 纯原生窗口（AppKit `NSWindow` + `SKView`）
- 二段跳、障碍、金币、视差城市、粒子、最高分（`UserDefaults`）
- 构建产物是可直接双击的 `NeonDash.app`

## 目录结构

```
NeonDash-mac/
├── Package.swift
├── Sources/NeonDash/
│   ├── main.swift        # NSApplication + 窗口 + SKView
│   └── GameScene.swift   # 游戏逻辑与渲染
├── Resources/Info.plist  # .app 的 Info.plist
├── scripts/make_app.sh   # swift build + 组装 .app + ad-hoc 签名
└── .github/workflows/build-mac.yml
```

## 在 Mac 上本地运行

需要 Xcode 或 Command Line Tools（`xcode-select --install`）。

```bash
cd NeonDash-mac
swift run                # 直接跑（无 .app 壳）
# 或者打成 .app：
chmod +x scripts/make_app.sh
./scripts/make_app.sh
open build/NeonDash.app
```

## 在 GitHub 上编译（没有 Mac 也能做）

1. 注册/登录 GitHub，点右上角 **+ → New repository**，名字随意（例如 `neon-dash`），设为 Public 或 Private 均可，**不要**勾选自动生成 README。
2. 在本机把 `NeonDash-mac` 文件夹推上去：

```bash
cd NeonDash-mac
git init
git add .
git commit -m "Neon Dash macOS"
git branch -M main
git remote add origin https://github.com/<你的用户名>/neon-dash.git
git push -u origin main
```

3. 打开仓库页面 → **Actions** 标签 → 左侧 **Build macOS app** → 右侧 **Run workflow**（如果 push 已经触发，会直接有一条运行记录）。
4. 等 1–3 分钟，点进这次运行，页面底部 **Artifacts** 下载 `NeonDash-mac`。
5. 解压得到 `NeonDash.app`：

```bash
xattr -dr com.apple.quarantine NeonDash.app   # 可选，去掉“已损坏”提示
open NeonDash.app
```

如果双击提示“无法打开，因为无法验证开发者”：右键 App → **打开** → 再点“打开”，或执行上面的 `xattr` 命令。

## 操作

| 按键 | 功能 |
|---|---|
| `空格` / `↑` / `W` / 鼠标点击 | 跳跃（空中再按一次二段跳） |
| `P` | 暂停 / 继续 |
| `R` | 结束后重开 |
| `⌘Q` | 退出 |

## 常见问题

- **Actions 报 `swift: command not found`**：确认 `runs-on: macos-14`，不要用 ubuntu。
- **`swift build` 报平台错误**：需要 macOS 12+；`Package.swift` 里已声明 `.macOS(.v12)`。
- **下载的 App 打不开**：未签名应用，用右键“打开”或 `xattr -dr com.apple.quarantine NeonDash.app`。
- **想改游戏参数**：`GameScene.swift` 顶部的 `gravity`、`speed`、`playerSize`、颜色常量都可以直接调。

## 说明

工程在 Windows 上无法编译（没有 macOS SDK），本机仅做了代码层面的检查；GitHub Actions 的 macOS runner 会完成真正的编译和打包。
