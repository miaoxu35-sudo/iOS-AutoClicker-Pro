# iOS-SimpleAutoClicker Pro（免越狱注入版）

基于 [DYY-Studio/iOS-SimpleAutoClicker](https://github.com/DYY-Studio/iOS-SimpleAutoClicker) 与改进版 `ZSFakeTouch` 二次开发的 **iOS 免越狱注入连点器**（`.dylib`）。

**零越狱、零 JIT、零 ElleKit/Substitute 依赖**，单文件 `.dylib` 直接注入即可运行，兼容 **iOS 14.0 – iOS 18+**（含 SwiftUI 与 iPad 分屏/横竖屏）。

---

## 核心功能

1. **屏幕上直接拖拽准星标点**
   - 点击悬浮条上的 `⊕`（添加点击）或 `↗`（添加滑动），直接在屏幕上生成彩色准星，手指拖动即可精准定位。
   - **轻点任意准星**可弹出快速微调弹窗（独立间隔、按压/滑动时长、单轮重复次数、启停或删除）。
   - 开始运行后，准星自动锁定并透传点击，绝不遮挡或拦截游戏/App 自身操作；也可随时点击 `◉` 一键隐藏标点。
2. **单点 / 多点循环连点 + 贝塞尔滑动手势**
   - 支持无限添加点位，支持**顺序循环模式**（按序号依次执行点击/滑动，每个点支持独立重复次数和后置延迟）与**同时多指点击模式**（修复了原版单 `UITouch` 变量互相覆盖的 Bug，实现真正多指并发触控）。
   - 滑动手势采用 **Ease-In-Out + 微弧度二次贝塞尔插值**，列表翻页、游戏滑动更自然流畅。
3. **随机防检测 + 定时/定次自动停止**
   - **随机时间抖动**（0% ~ ±50%）：每次点击间隔及按压停留时长自动微随机浮动。
   - **随机坐标微偏移**（0 ~ ±25 pt）：每次触发在目标点周围圆形区域内随机落点，模拟真人手指误差。
   - 支持设定**最大循环次数**（20 / 100 / 500 / 无限）与**定时停止时长**（1分 / 5分 / 10分 / 不限），App 切入后台也会自动安全停止并释放触控。
4. **多套方案管理 & 横竖屏自适应**
   - 按目标 App 的 `Bundle ID` 独立隔离存储，可新建、切换、重命名、复制、删除多套点击方案，并支持 **JSON 一键导出/导入剪贴板**（且自动迁移原版配置）。
   - 所有点位采用 **0~1 归一化相对坐标**存储，横竖屏旋转及 iPad 分屏尺寸变化时自动等比映射，不会跑偏或挤在角落。
5. **GitHub Actions 云端自动编译（无需 Mac）**
   - 推送代码到 GitHub 即可在 `macos-latest` 云端自动编译并签名 `SimpleAutoClicker.dylib`，在 Actions 页面直接下载产物；打上 `v*` 标签还会自动创建 GitHub Release。

---

## 零 Mac 云端编译步骤（GitHub Actions）

1. 在你自己的 GitHub 账号下新建仓库，将本目录代码推送上去：
   ```bash
   git add .
   git commit -m "feat: enhanced auto clicker with draggable markers, swipe, jitter & presets"
   git push origin main
   ```
2. 打开仓库的 **Actions** 页面，等待 `Build iOS AutoClicker Dylib` 运行完成（约 1 分钟）。
3. 点击该次运行记录，在底部 **Artifacts** 中下载 `SimpleAutoClicker-dylib`，解压即可拿到已 Ad-hoc 签名的 **`SimpleAutoClicker.dylib`**。
4. 若想自动发布到 Releases，推送标签即可：
   ```bash
   git tag v1.0.0 && git push origin v1.0.0
   ```

### 本地编译（可选）
- **macOS + Xcode**（免 Theos）：
  ```bash
  chmod +x scripts/build_dylib.sh
  ./scripts/build_dylib.sh build
  # 产物位于 build/SimpleAutoClicker.dylib
  ```
- **Theos**：
  ```bash
  make package
  ```

---

## 注入使用方法

本 `.dylib` **无需额外注入 ElleKit / Substitute / CydiaSubstrate**，直接注入单文件即可：

- **TrollFools（巨魔环境，最推荐）**
  1. 将 `SimpleAutoClicker.dylib` 传到手机「文件」App。
  2. 打开 TrollFools，选择要注入的目标 App，点击「注入」，选中 `SimpleAutoClicker.dylib` 即可。
- **LiveContainer（免越狱免巨魔）**
  1. 在 LiveContainer 的插件/模块目录中导入 `SimpleAutoClicker.dylib`（支持单 App 独立目录或全局模块）。
  2. 在 App 设置中启用该模块目录后启动目标 App。
- **Sideloadly / ESign / Feather（砸壳 IPA 重签注入）**
  1. 导入已砸壳的目标 App `.ipa`。
  2. 在注入选项中添加 `SimpleAutoClicker.dylib`（无需勾选 Substitute/ElleKit）。
  3. 重新签名并安装到 iPhone。

---

## 悬浮条按钮说明

| 图标 | 功能 |
| :---: | :--- |
| `▶` / `⏹` | 开始 / 停止连点（运行时下方实时显示已完成循环次数） |
| `⊕` | 在屏幕上添加一个**点击准星**（青色） |
| `↗` | 在屏幕上添加一组**滑动手势**（橙色起点 → 绿色终点 + 虚线箭头） |
| `⚙` | 打开 / 关闭三标签设置面板（点位动作 / 防检测与定时 / 方案管理） |
| `◉` / `◎` | 显示 / 隐藏屏幕上的准星与滑动箭头 |
| `‹` | 折叠为迷你悬浮球（点击悬浮球可随时展开，长按拖拽边缘） |

---

## 项目结构

```text
├── Tweak.x                         # 零依赖注入入口（NSNotificationCenter 监听启动）
├── src/
│   ├── ACIOHIDEvent.m              # 动态 dlsym 解析 IOKit HID + 真多指唯一身份 ID
│   ├── ACModels.{h,m}              # 归一化点位/滑动模型、多方案存储与 JSON 导入导出
│   ├── ACTouchEngine.{h,m}         # 多指并发、贝塞尔曲线滑动、防检测抖动与调度引擎
│   ├── ACOverlayViews.{h,m}        # 穿透悬浮窗、拖拽准星、滑动箭头、波纹与悬浮条
│   ├── ACSettingsPanelView.{h,m}   # 三标签毛玻璃设置面板与点位微调弹窗
│   └── ACAutoClickerController.{h,m} # 总控与横竖屏/分屏自适应逻辑
├── ZSFakeTouch/                    # KIF/ZSFakeTouch 子模块（含 iOS 18 SwiftUI 适配）
├── scripts/build_dylib.sh          # macOS Xcode 独立编译与签名脚本
├── .github/workflows/build.yml     # GitHub Actions 云端自动编译工作流
└── Makefile                        # Theos 编译配置
```

## 许可

沿用原仓库 MIT License。仅供个人学习与自动化测试使用。