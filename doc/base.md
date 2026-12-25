# 幻念计算器 · 技术基线

> 最后更新：2026-12-26
> 维护规则：稳定技术事实写入本文档；任务状态、闸门/冒烟/提交记录写入 [roadmap.md](roadmap.md)。

## 1. 软件信息

| 项目 | 值 |
|---|---|
| 软件名 | 幻念计算器 |
| 包名 / applicationId / namespace | `com.fnthink.FnthinkCalculator` |
| 当前版本 | `0.3.06+15` |
| 版本规则 | `A.B.CC+BUILD`，补丁位两位；当前发布 `0.3.06+15`（`0.2.0+4` 为规则前历史版本，tag 不移动） |
| 平台 | Android（首版）；Flutter 代码保持跨平台 |
| 语言 | 简体中文 |
| 最低系统 | Android 8.0（API 28） |
| 目标系统 | API 37 |
| 编译 SDK | API 37 |
| 屏幕 | 竖屏为主；科学模式支持横屏；适配平板最大宽度 |
| 主题 | 亮色 + 深色，跟随系统并可手动切换 |
| 网络 | 汇率换算需 INTERNET（release 已声明）；其余功能离线可用 |
| 广告 / 统计 | 无广告、无统计、无多余权限 |
| 设计参考 | 小米计算器 17.3.9 的布局、配色与交互；唯一标准见 [xiaomi-reference.md](xiaomi-reference.md)；不使用小米商标、图标、字体等素材 |

当前状态：T0–T17、T12.1、T15.1 与 R1–R4 已完成（2026-10-30，T14 `9552af9`、T12.1 `d25b57e`、T16 `1e71501`、T17 `bf60d5c`）；两标签壳、整宽子页标题栏、20 个换算入口、三行汇率与 109 币种、单位全表、进制/BMI/称呼/个税（31 省社保基数）/比例、房贷清单、时间五个独立页、Edge 离线语音包均已落地；计算器/换算用内置键盘，表单页用系统数字键盘；212 项测试与 UI 标准守卫全绿。2026-10-31 应用更名为「幻念计算器」、重绘启动图标，修复时长键盘重复退格键，统一大写/进制键盘圆键尺寸，加入 900dp 大屏内容上限、3–6 列换算网格与折叠屏重排，并将版本订正为 0.1.0+2；随后按新发版流程提升到 0.1.1+3，完成 212 项测试、签名纯 arm64 构建与模拟器核心冒烟。release 0.1.1+3 纯 arm64、19.7MB（SHA-256 `6803e2d5d989fc4fd184ba86351947815cda79a5f522e19d522ee022dbf7efc7`）、真实 keystore 签名。当前源码已增加计算链闸门、`integration_test` 模拟器冒烟与 GitHub CI 工作流，拆分时间计算/时差计算，并加入首启隐私弹窗/设置页底部隐私政策。release 0.2.01+5 纯 arm64、19.7MB（SHA-256 `a30ce9cf295d6f9992827b9f1845b5a060241044888c2f10b99c0a9aee2dc748`）、真实 keystore 签名，225 项测试与模拟器 smoke 通过。release 0.2.02+6 修复时间计算输入/结果两态布局跳动，总时长改为 `HH:MM:SS`、默认累计小时；纯 arm64、19.7MB（SHA-256 `c959642accbc8efb230d3a5194d4b1359866500a8f63f28162569f85407a6309`）、真实 keystore 签名，226 项测试与模拟器 smoke 通过。release 0.2.03+7 新增时间/日期/汇率桌面快捷方式（含深色模式图标），统一换算类数值右对齐、修复顶部标签选中态配色，称呼词表扩充至 380 条；纯 arm64、19.8MB（SHA-256 `5a5749b10cdf35ba336df4f2744764ed1a50cf1db59811d540bf2110a8704610`）、真实 keystore 签名，240 项测试与模拟器 smoke 通过。2026-11-03 启动图标补齐深色模式：`values-night` / `mipmap-night` / 夜间自适应图标，系统浅色/深色自动切换；新增 3 项图标守卫，全量 243 项测试通过。同日时间计算新增乘除：仅允许时间乘除非负整数/小数，乘除优先、禁止时间乘除时间、除零报错、内部精确计算并四舍五入到秒；时间键盘改为 4×6，全量 263 项测试通过。release 0.3.00+8 新增标准/时间/科学桌面小组件（标准与时间 3×3/4×4、科学 4×4，组件内直接计算），时间计算乘除同步到组件；纯 arm64、19.9MB（SHA-256 `99065704973f17981375da4b5555f6eb0b95cee6c04c03a1a7e00f68e6ce0238`）、真实 keystore 签名，263 项 Flutter 测试 + 12 项 Android 单元测试与模拟器 smoke 通过。release 0.3.01+9 顶部标签改为单一滑动指示块；时间页移除芯片改为大显示区直接点选并新增历史记录；下拉完整显示长名称；科学组件补齐 %/1/x/x!；纯 arm64、19.9MB（SHA-256 `d610aada80c3176e8b81ea1122d9af6c52fe8c8d444105957c60569759a0e5d2`）、真实 keystore 签名，269 项 Flutter 测试 + 12 项 Android 单元测试与模拟器 smoke 通过。release 0.3.02+10 计算与换算页支持左右滑动切换，指示块随拖动实时跟随，点击与滑动共用同一页面容器；纯 arm64、19.9MB（SHA-256 `2d66e73b78a0f3abfbd3dcea65f36ff03d95b147ad2d08eb3c0856b012403e45`）、真实 keystore 签名，279 项 Flutter 测试 + 12 项 Android 单元测试与模拟器 smoke 通过。release 0.3.03+11 新增结果态点击小字算式放大继续编辑（点击位置定位闪烁光标、结果转为预览），修复 `1/x` 倒数键「未知函数」并在解析器补齐 `reciprocal`，退格改为整体删除单键写入的函数名/幂/括号/小数等片段；纯 arm64、19.9MB（SHA-256 `04c39d1480b63a3767e47eecf1ae98d780c3687b5437fbc3ae7245e12dea17d4`）、真实 keystore 签名，285 项 Flutter 测试 + 12 项 Android 单元测试与模拟器 smoke 通过。release 0.3.04+12 将 `1/x` 改为 `^(-1)` 后缀写法（如 `4^(-1)`），结果态可继续求倒数，`^(-1)` 片段退格整体删除；纯 arm64、19.9MB（SHA-256 `3e44797f1aac1259a30562df97c2ae7a6cc1cad320f89709836dcb6d9dd2e194`）、真实 keystore 签名，286 项 Flutter 测试 + 12 项 Android 单元测试与模拟器 smoke 通过。release 0.3.05+13 修复点击函数片段内部可落光标与逐字删除的问题（片段改为原子单位、光标吸附到片段右端），平方根/立方根改为 `√(`/`∛(` 数学符号显示；纯 arm64、19.9MB（SHA-256 `2f7d501f47a98cdaab8c380f51bc95303cee9b2f78e0fe4594d221b097361232`）、真实 keystore 签名，292 项 Flutter 测试 + 12 项 Android 单元测试与模拟器 smoke 通过。release 0.3.06+15 时间计算页「共」改为当前算式实时结果预览、下方算式支持计算中/结果态/报错态块级点选与间隙光标编辑（结果态退格删最后一项进编辑）、时间键盘改为 4 列 5 行等宽圆键（末行 `0 / : / − / =`）；纯 arm64、19.9MB（SHA-256 `5375d3d175eea7095c98f7dfb2ee64bd026b795c2fbb54d324fd4cee2db1bdb2`）、真实 keystore 签名，302 项 Flutter 测试 + 12 项 Android 单元测试与模拟器 smoke 通过。

## 2. 技术栈

| 层 | 版本 / 选择 |
|---|---|
| Flutter | 3.47.7 stable |
| Dart | 3.13.5 |
| Gradle | 9.8.2（wrapper 走腾讯云镜像） |
| Android Gradle Plugin | 9.4.1 |
| Kotlin 编译 | AGP 9 内置 Kotlin（`android.builtInKotlin=true`） |
| Kotlin 版本来源 | `settings.gradle.kts` 中 `org.jetbrains.kotlin.android` 2.4.21，仅 classpath，`apply false` |
| JVM / 字节码 | JDK 21；`sourceCompatibility`/`targetCompatibility` = 21；`jvmTarget` = 21 |
| Android SDK | Platform 37、build-tools 37.0.0 |
| 状态管理 | `ChangeNotifier` + `ListenableBuilder`，不引入重型状态库 |
| 本地存储 | `shared_preferences` ^2.5.3（已接入） |
| 格式化 | `intl`（由 flutter_localizations 提供，直接使用待 T7/T8） |
| 网络 | `http` 1.5.0（汇率接口，release 声明 INTERNET） |
| 测试 | `flutter_test`（单元/widget/golden/守卫）+ `integration_test`（模拟器冒烟） |

### 2.1 Kotlin 编译决策

- Android 源码由 **AGP 9 内置 Kotlin** 编译，不通过 `org.jetbrains.kotlin.android` 插件 apply。
- KGP 2.4.21 只作为 classpath 依赖放在 `settings.gradle.kts`，由 Gradle 冲突解析把 AGP 自带的 KGP 抬到 2.4.21。
- AGP 9.4.1 自带 KGP 为 2.2.10；AGP 对内置 Kotlin 只设下限 2.1.0、不设上限。
- 不要把 `apply false` 改成 `apply true`，否则会重新触发 KGP 弃用警告。
- 字节码目标 21 已用 `javap -verbose` 验证，`major version: 65`。
- `android.newDsl=false` 仍保留，因为 Flutter Gradle 插件仍在使用旧 variant API；AGP 会给出弃用警告，属于已知警告。

### 2.2 桌面快捷方式

- 静态快捷方式声明在 `android/app/src/main/res/xml/shortcuts.xml`，Manifest 的 `MainActivity` 挂 `android.app.shortcuts`；三项固定为 `time_calculation`、`date_calculation`、`currency`。
- 每个快捷方式通过 `shortcut_type` extra 启动 `MainActivity`；`MainActivity` 用 `fnthink/app_shortcuts` 通道提供 `getInitialShortcut`，并在 `onNewIntent` 推送热启动事件。
- Flutter 侧 `lib/app/app_shortcuts.dart` 负责 id 映射与页面路由；`AppShell` 在冷启动/热启动时打开对应页面，未同意隐私时暂存到同意后再打开，打开前回到导航栈首层避免叠页。
- 图标：`res/drawable/ic_shortcut_*.xml` 为日间（`#FF6900`），`res/drawable-night/ic_shortcut_*.xml` 为深色模式（`#FFB27A`），由系统夜间资源限定符自动切换。
- 守卫：`test/guards/app_shortcuts_guard_test.dart` 校验快捷方式 id、intent、`shortcut_type`、Manifest 挂载与日夜图标形状一致；`test/app/app_shortcuts_test.dart` 覆盖冷启动、热启动与隐私暂存路由。

## 3. 仓库与镜像

### 3.1 Gradle 发行包

文件：`android/gradle/wrapper/gradle-wrapper.properties`

```properties
distributionUrl=https\://mirrors.cloud.tencent.com/gradle/gradle-9.8.2-all.zip
```

### 3.2 Android 仓库地址

两个文件都配置同一套仓库，顺序为“阿里云优先 + 上游兜底”：

1. `android/settings.gradle.kts`：`pluginManagement.repositories`
2. `android/build.gradle.kts`：`allprojects.repositories`

顺序：

1. 当 `useUpstreamFirst=true`：`google()`、`mavenCentral()`、`gradlePluginPortal()`
2. 阿里云：
   - `https://maven.aliyun.com/repository/releases`
   - `https://maven.aliyun.com/repository/google`
   - `https://maven.aliyun.com/repository/central`
   - `https://maven.aliyun.com/repository/gradle-plugin`
   - `https://maven.aliyun.com/repository/public`
   - `https://maven.aliyun.com/repository/snapshots`
3. `https://jitpack.io`
4. `$flutterStorageBaseUrl/download.flutter.io`
5. 当 `useUpstreamFirst=false`：`google()`、`mavenCentral()`、`gradlePluginPortal()` 兜底

开关：`android/gradle.properties` 中 `useUpstreamFirst=false`。两个构建脚本都会先读 `gradle.properties`，再读 `local.properties`，因此两边行为一致。

`flutterStorageBaseUrl` 默认 `https://storage.flutter-io.cn`；可在 `android/local.properties` 覆盖 `flutter.storage.base.url`。

### 3.3 Gradle 缓存

本机 `GRADLE_USER_HOME=D:\gradle`。Gradle 9.8.2、AGP 9.4.1、Kotlin 2.4.21 已在该缓存中。

## 4. 构建、运行与测试

在项目根目录执行：

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

APK 路径：

```text
build/app/outputs/flutter-apk/app-debug.apk       # 调试（多 ABI）
build/app/outputs/flutter-apk/app-release.apk     # release，仅 arm64-v8a（约 20.0MB）
```

release 构建（必须走脚本）：

```bash
tool/release.sh --preflight   # 版本/签名/工作区/tag 预检
tool/release.sh               # 格式→analyze→全量测试→构建→归档
```

单次打包与纯净检查：

```bash
tool/build_release_arm64.sh
```

ABI 口径：`tool/build_release_arm64.sh` 传 `--android-project-arg arm64Only=true`，release 才启用 arm64 过滤与 packaging excludes；debug/integration 不传，保留 x86_64 供模拟器运行。release 纯净检查仍要求仅 arm64-v8a。

签名：

- Gradle 读取 `android/key.properties`（已 gitignore），`storeFile` 指向仓库外的 keystore。
- **keystore、key.properties 与密码禁止提交/上传 GitHub**；仓库只保留读取逻辑和占位说明。
- `key.properties` 缺失时 Gradle 回退 debug 签名，只允许本机开发；发布包必须用 `tool/check_apk_purity.sh` 检查证书不是 debug。
- 当前签名证书：`CN=fnthinklevi, OU=fnthink, O=fnthink, L=xian, ST=shaanxi, C=cn`。

纯净度检查：

```bash
tool/check_apk_purity.sh build/app/outputs/flutter-apk/app-release.apk
```

检查项：仅 `lib/arm64-v8a`；无 armeabi-v7a/x86/x86_64；无密钥、TTS 模型/裸 WAV、诊断入口、测试资源；允许内置 `assets/voice/*.mp3`；`apksigner` 证书非 `CN=Android Debug`。通过输出 `PURITY CHECK PASSED`、APK 大小与 SHA-256。

> 换签名后，已安装的 debug 签名包不能直接覆盖；安装前需卸载旧包（会清除应用数据），需明确确认。

模拟器：

```bash
flutter emulators --launch ci_api34_pixel6
adb -s emulator-5556 wait-for-device
adb -s emulator-5556 shell getprop sys.boot_completed
adb -s emulator-5556 install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s emulator-5556 shell am start -W -n com.fnthink.FnthinkCalculator/.MainActivity
adb -s emulator-5556 exec-out screencap -p > smoke.png
adb -s emulator-5556 emu kill
```

设备约定：

- 本机模拟器为 `ci_api34_pixel6`，API 34，1080×2400，density 420。
- 所有 adb 命令必须带 `-s emulator-<n>`（本次会话为 `emulator-5554`），禁止裸 adb 指向真机。
- 冒烟结束用 `adb -s emulator-5554 emu kill` 关闭模拟器。

## 5. 目录架构

### 5.1 现有结构（T8 时点）

```text
FnthinkCalculator/
├── android/                     # Android 工程、Gradle 配置、图标资源
├── assets/icon/                 # 图标源图、512 图、自适应前景图
├── doc/
│   ├── base.md                  # 本文档
│   ├── xiaomi-reference.md      # 小米 17.3.9 UI/交互/验收标准
│   ├── roadmap.md               # 任务、状态、闸门/冒烟/提交记录
│   ├── update.md                # 版本变更记录（每次发版/交付新增一条）
│   └── release.md               # 标准发版流程与授权边界
├── lib/
│   ├── main.dart                # 加载 prefs，创建应用级控制器
│   ├── app/                     # app、app_scope、settings_controller、settings_repository、shell
│   ├── theme/                   # tokens、app_theme
│   ├── widgets/                 # numeric_keypad 共享数字键盘
│   ├── core/
│   │   ├── math/                # 有理数、词法、解析、AST、求值、格式化、引擎
│   │   └── utils/               # 人民币大写、日期、时长、时间运算、房贷
│   └── features/
│       ├── calculator/          # 控制器、页面、历史仓库、显示/键盘/科学面板/历史弹层
│       ├── converter/           # 7 类单位、汇率币种/仓库/控制器/页面、首页与详情页
│       ├── multifunction/       # 多功能首页、大写数字、time/ 四个时间子页、mortgage/ 房贷
│       └── settings/            # 设置页、隐私政策页
├── integration_test/            # 设备级 integration smoke
├── test/
│   ├── app/                     # 壳与设置仓库
│   ├── core/math/               # 引擎/格式化/有理数
│   ├── core/utils/              # 人民币大写、日期、时长
│   ├── features/                # 计算/换算/多功能/持久化/历史仓库
│   ├── guards/                  # UI/键盘/响应式/计算链守卫
│   ├── widgets/                 # 数字键盘/规则
│   └── golden/                  # 亮/暗布局 golden
├── .github/workflows/           # ci.yml / smoke.yml / release-check.yml
├── tool/release.sh              # 发版闸门：格式/测试/构建/归档
├── tool/smoke_emulator.sh       # 模拟器 integration 冒烟
├── tool/make_icons.py           # 图标生成脚本
├── pubspec.yaml
└── analysis_options.yaml
```

### 5.2 计划结构

```text
lib/
├── main.dart
├── app/
│   ├── app.dart                 # MaterialApp、主题、路由
│   └── shell.dart               # 顶部三标签与菜单壳
├── theme/
│   ├── app_theme.dart           # ThemeData
│   └── tokens.dart              # 颜色、圆角、间距、字号
├── core/
│   ├── math/
│   │   ├── value.dart           # 有理数 + double 数值层
│   │   ├── token.dart
│   │   ├── lexer.dart
│   │   ├── ast.dart
│   │   ├── parser.dart
│   │   ├── evaluator.dart
│   │   └── formatter.dart       # 千分位、科学计数法、≈
│   ├── storage/
│   │   ├── history_repository.dart
│   │   └── settings_repository.dart
│   └── utils/
│       ├── date_only.dart
│       ├── date_calc.dart
│       ├── duration_calc.dart
│       └── chinese_upper.dart
├── features/
│   ├── calculator/              # 标准/科学计算页与控制器
│   ├── converter/               # 7 类单位换算
│   ├── multifunction/           # 多功能页 + 时间计算
│   └── settings/                # 设置/关于
└── l10n/                        # 中文本地化资源（后续按需）

test/
├── math/
├── features/
├── utils/
└── widget/

integration_test/                # 设备级 integration smoke
```

## 6. 核心实现约束

### 6.1 表达式引擎

- 自研 Lexer → 递归下降解析 → AST → 求值，不引入通用表达式求值库。
- 支持：`+ - × ÷`、括号、一元负号、`^`、后缀 `!`、后缀 `%`、函数、常量 π/e。
- 按 `=` 时自动补齐未闭合的右括号；括号不匹配、非法字符返回错误对象，不抛未捕获异常。
- 键盘在需要时自动补乘号，表达式内部保持显式运算符，避免隐式乘法歧义。
- 错误类型至少包括：除以零、定义域错误、溢出、非法表达式、结果过大。

### 6.2 数值与显示

- 数值层采用“有理数 + double 超越函数”的混合方案：
  - 四则运算、百分比、整数幂用精确有理数。
  - 三角、对数、开方等用 double，显示前按有效数字收敛。
- 目标：`0.1 + 0.2 = 0.3`，不出现浮点尾数。
- 有限小数精确显示；无限小数保留 12 位有效数字并标记 `≈`；超大/超小用科学计数法。
- 负数零归一为 0；大数字千分位；显示区自适应字号并可横向滚动。
- 阶乘只接受非负整数并设上限；`0! = 1`；`0^0`、`tan(90°)` 等边界规则在实现时固定并写测试。

### 6.3 百分比口径（按小米）

| 表达式 | 结果 |
|---|---|
| `10% + 10%` | `0.11` |
| `100 + 10%` | `110` |
| `100 - 10%` | `90` |
| `100 × 10%` | `10` |
| `100 ÷ 10%` | `1000` |

规则：`A ± B% = A ± A×B%`；乘除时 `%` 按 `/100` 处理。所有边界写测试，不能按“普通数学百分比”实现。

### 6.4 日期与时间计算（T8/T19 已实现）

- 实现文件：`lib/core/utils/date_calc.dart`、`duration_calc.dart`；页面在 `lib/features/multifunction/time/`。
- 日期用 `DateOnly` 语义，天数差用 UTC 日期计算，避免夏令时。
- 月末夹取：`1/31 + 1 月 = 2/28 或 2/29`；`2/29 + 1 年 = 2/28`。
- 日期差：按“整年 → 整月 → 剩余天数”递推，避免月末差额为负；支持含起始日开关。
- 工作日只排除周六日，界面注明不含法定节假日。
- 日期推算支持年/月/周/天、之前/之后、0–9999 数量与快捷预设。
- 时间计算页使用内置计算器键盘与分段编辑：大显示区的 时:分:秒 数字本身可点击切换当前段，当前段橙色高亮；数字键只修改当前段，默认在“时”，可直接输入 96 小时。
- 冒号键按 时→分→秒→时 循环切换当前段；每输入一位即按 60 进制归一化，`96:52` 显示为 `96:52:00`，`96:64` 自动变为 `97:04:00`。
- 分/秒段最多 2 位、时段最多 5 位；支持加减乘除、正负、退格/撤回、清空、双零。
- 乘除只允许“时间 ×/÷ 非负整数或小数”。按下 ×/÷ 后自动进入倍数输入：大显示区切换为倍数数字（不再显示时分秒分段），冒号键变为小数点，± 禁用；标量不能作为左操作数，因此时间×时间、时间÷时间、数字÷时间均不可达，求值层再校验一次。
- 求值顺序为乘除优先、加减其后；内部用 `BigRational` 精确保存秒数，最终四舍五入到秒，`1:00 ÷ 7 × 7` 仍为 `1:00`。
- 除以零显示“不能除以 0”并可继续操作；倍数不能为负；结果超过 10^12 秒时提示结果过大。
- 时间键盘为 4 列 × 6 行：C/00/±/⌫、数字与 ×/÷/+/−、0/冒号或点、底部宽等号；标量模式复用冒号键位置输入小数点。
- 结果格式默认「累计小时」（`25:00:00`），可切换「进到日」（`1天 01:00:00`）；输入显示始终累计小时。
- 右上角「共」在未出结果时实时预览当前算式结果（含正在输入的尾部，格式 `HH:MM:SS` 始终累计小时，由 `time_math.dart` 的 `tryPreviewTimeExpression` 纯函数求值）：末尾未输入值的空挂运算符暂不计入，倍数输入中也不再显示「倍数」字样；输入中暂时除零或超限时显示「共 —」，按 `=` 才进入报错态。
- 输入态、倍数态、结果态与算式编辑态共用同一卡片结构与固定显示高度，卡片高度与键盘直径不随状态变化；输入态大显示区按时/分/秒可点击切换。
- 下方小字算式（`duration-calc-expression`）在计算中、结果态和报错态均可点击修改：块级点选＋间隙光标（不引入 `TextField`），时间块载入大显示区时/分/秒分段、倍数块载入小数标量（首数字整值替换）、运算符按 `+ − × ÷` 直接替换（同类互换保留右操作数，跨类别切换重置右操作数为对应类型 0 并附着待输）、空格/末尾进入自由间隙插入；编辑态始终保持 `_operands.length == _operators.length + 1` 且每次按键立即写回列表，上方「共」同步预览。
- 算式编辑态用 15 sp 富文本（key 保留 `duration-calc-expression`）渲染、选中块橙色高亮加 4 px 橙色静态竖光标（不闪烁），算式末尾不带 ` =`，再按 `=` 成功后退出编辑恢复 ` =` 并记历史；单行高度固定、超宽可横向滑动并自动跟随光标，卡片高度与按键尺寸不随编辑变化。结果态直接按退格进入编辑并删最后一项；报错态点击算式直接清除错误恢复修改；编辑态按 `=` 除零自动附着除数 0 待改而不锁死报错页。
- 每次 `=` 成功后把完整公式写入时间历史（连续公式只记一条），显示区右上角历史按钮可查看与清空；历史持久化在 `timeHistory.v1`，上限 100 条。
- 时差计算页采用 24 小时制；结束早于开始时按次日计算，使用系统时钟选择时刻。
- 年龄：周岁按满年、虚岁按年份口径；2 月 29 日在非闰年按 2 月 28 日处理。
- 当前时间工具五个独立页：日期差、日期推算、时间计算、时差计算、年龄计算；时间计算与时差计算不再共用分段标签，也不再共用同一个入口。

### 6.5 UI

- 视觉参考小米 HyperOS 计算器：浅灰页面、白色大圆角按键、橙色运算符、橙色实心等号、顶部文字标签、右对齐大显示区。
- 亮色 tokens：主橙 `#FF6A00`，页面 `#F5F5F5`，按键 `#FFFFFF`，主文字 `#111111`，次要文字 `#8C8C8C`。
- 键盘：4 列 × 5 行，16dp 外边距、8dp 间距、圆角 22、键高约 72–76dp。
- 显示：字号 24–72sp 自适应，千分位，历史 2 行 + 历史弹层，预览行 `= ...`。
- 结果态点击上方小字算式可回到输入态继续编辑：算式放大为主行字号，光标落在点击位置并闪烁，结果降为下方预览行。
- 科学：竖屏功能条 + 标准键盘；横屏完整科学面板；`2nd`、`DEG/RAD`。
- 交互：按键缩放 + 触感；长按退格清当前，长按 C 清历史（确认），长按结果复制；错误态可一键恢复。
- 换算类页面数值列统一右对齐：数值侧使用 `Expanded + FittedBox(alignment: centerRight)`，不要用 `Spacer + Flexible` 平分剩余宽度。
- 顶部胶囊标签：选中文字用主文字色并加粗，未选中用次要文字色，两态不得同色；选中背景为单一滑动指示块，任何时刻只有一个选中框。
- 锚定下拉选择器：宽度不小于 224dp（且不超出屏幕），标题优先分配宽度；可视高度按整行取整，避免名称截断与半行裁切。
- 适配 360–430dp 手机、横屏、平板最大宽度、字体缩放 1.3、深色模式。
- 动效：统一令牌快 120 ms / 标准 180 ms / 慢 260 ms；二级页右滑入、标签淡入、键盘切换与显示变化淡入、锚定选择器缩放；系统「移除动画」时直接落位；关闭 Android 系统预见式返回，避免与自定义转场叠加。
- 历史记录：存储保持最新在前（兼容 `history.v1`），界面展示按时间正序、最新在最底部；历史带最多 3 条，最新一条紧贴当前主行。

### 6.6 存储（T5 已实现）

- 使用 `shared_preferences`，键：
  - `history.v1`
  - `settings.themeMode.v1`
  - `settings.haptics.v1`
  - `settings.angleUnit.v1`
- `HistoryRepository`（`lib/features/calculator/history_repository.dart`）：JSON 序列化、200 条上限、损坏数据返回空列表。
- `SettingsRepository`（`lib/app/settings_repository.dart`）：主题模式/触感/角度单位读写。
- 应用启动时 `main` 加载 prefs，创建应用级 `CalculatorController` 并注入壳；历史不再只存在页面内存里。
- 写入为异步 fire-and-forget，UI 不被磁盘阻塞。
- 不在首版采集任何个人数据。

### 6.7 输入与键盘（T8.1/T8.2 已实现）

- 所有数值输入使用内置数字键盘，`lib/` 内不再有 `TextField`；不弹系统键盘。
- 所有内置键盘左下角提供“撤回”键：每次删除一位，可连续点击；示例 `32+25 → 32+2 → 32+`。
- 主计算器中由单个按键写入的组合片段退格时整体删除：函数名/数学符号连同左括号（如 `sin(`、`√(`、`∛(`、`2×cos(`）、`x²`/`x³`、`10ˣ`、`eˣ`、`×(`、`0.` 等；手动逐字输入的相同文本仍逐字符删除。
- 组合片段是原子单位：点击片段内部时光标贴到片段右端，不能停在函数名或 `^(-1)` 等片段中间，避免片段被拆坏或退格只删掉一个字符。
- 平方根/立方根键以 `√(`、`∛(` 写入算式，不显示 `sqrt(`/`cbrt(`；解析器同时兼容符号与函数名写法。
- `1/x` 键以 `^(-1)` 后缀写入当前操作数（如 `4^(-1)`），不显示函数名；无操作数时不写入，退格整体删除该片段。
- 主计算器/科学计算：4×5 计算器键盘；撤回在左下角，科学切换在顶行。
- 时分秒加减：H:MM:SS 显示 + 内置键盘；大显示区的时/分/秒数字可点击单独修改，冒号键切换分段，输入按 60 进制即时归一化；上方「共」实时预览当前算式（含正在输入值），下方算式支持点选块与间隙光标点击修改。
- 换算详情、大写数字：只读数值显示 + 常驻 `NumericKeypad`。
- 日期推算数量：可点数量 + `showNumericKeypad` 内置键盘弹层。
- `NumericKeypad` 支持 `allowDecimal`、`allowNegative`、`showDone`；不允许的小数/正负键以禁用态显示。
- 日期/时间选择仍使用系统选择器（日历/时钟），不使用系统键盘输入。
- 共享键盘位于 `lib/widgets/numeric_keypad.dart`，复用主计算器的 `CalcKey` 样式。

### 6.8 单位换算（T7 已实现）

- 7 类：长度、面积、体积、温度、速度、时间、重量。
- 线性单位使用 BigRational 因子；温度以摄氏度为基，华氏/开尔文/兰氏度为仿射变换。
- 结果复用 `NumberFormatter`：有限小数精确显示，非终止结果标 `≈`，千分位与科学计数法一致。
- 时间明确按 `1 月 = 30 天、1 年 = 365 天`；面积标注亩按 `2000/3 m²`。
- 单位选择器为底部弹层；详情页支持实时输入、交换、复制。
- 未做输入持久化；离开页面后输入不保留。

### 6.9 汇率换算（T10 已实现）

- 入口：换算首页首卡“汇率”；实现文件在 `lib/features/converter/currency_page.dart`、`currency_controller.dart`、`exchange_rate_repository.dart`、`currency_data.dart`。
- 数据源：先请求 `open.er-api.com/v6/latest/CNY`，失败回退 `api.frankfurter.dev/v1/latest?from=CNY`；单次超时 8 秒。
- 缓存：`shared_preferences` 键 `fx.rates.v1`，保存 CNY 基准汇率、接口更新时间与获取时间；12 小时内直接读缓存，过期后刷新。
- 降级：刷新失败时保留缓存并提示“网络不可用，使用缓存”；无缓存时显示错误与重试入口，不影响其他页面。
- 币种：31 种常用币种；选择器按“常用/其他币种”分组，未做文字搜索，避免弹出系统键盘。
- 换算：金额与汇率均走 BigRational；结果复用 `NumberFormatter`；支持交换、复制、手动刷新，并显示更新时间与数据来源。
- 权限：release 声明 `INTERNET`，仅用于请求公开汇率；无统计、不上传用户数据。

### 6.10 房贷计算（T11 已实现）

- 入口：多功能页“房贷计算”；页面在 `lib/features/multifunction/mortgage/`，纯计算在 `lib/core/utils/mortgage_calc.dart`。
- 类型：商业贷款、公积金、组合贷；组合贷共用期限，分别输入商贷与公积金的金额、年利率。
- 方式：等额本息、等额本金；金额与利率用内置键盘弹层输入，期限支持 1–30 年与 10/20/30 年预设。
- 计算：全部以“分”为整数单位；等额本息按年金公式求月供并四舍五入到分，逐期计息；等额本金每期本金四舍五入到分；末期用剩余本金调平，保证本金求和等于贷款额。
- 结果：月供（等额本息）或首月月供与每月递减（等额本金）、贷款总额、总利息、总还款；明细表在底部弹层，逐期显示月供/本金/利息/剩余。
- 校验：金额 > 0、年利率 0–100%、期限 1–30 年；组合贷两部分金额均需 > 0；错误时禁用明细入口。
- 口径：不含提前还款、利率调整、LPR 浮动与手续费；结果仅供参考。

### 6.11 图标

- 设计：日间白色圆角底、黑色 + − ×、橙色等号键；夜间深灰底 `#1C1C1E`、浅色符号、柔橙 `#FFB27A` 等号键；随系统夜间模式自动切换。
- 源图：`assets/icon/app_icon_source.png`、`app_icon_dark_source.png`。
- 生成脚本：`tool/make_icons.py`。
- 输出：mdpi～xxxhdpi 的日间 `mipmap-*` 与夜间 `mipmap-night-*`（`ic_launcher.png`、`ic_launcher_round.png`、`ic_launcher_foreground.png`）；自适应图标在 `mipmap-anydpi-v26` 与 `mipmap-night-anydpi-v26`。
- 自适应背景色：日间 `#FFFFFF`、夜间 `#1C1C1E`（`values/` 与 `values-night/`）。
- 守卫：`test/guards/launcher_icon_guard_test.dart` 校验日夜资源、背景色与内容差异。

### 6.12 称呼计算

- 实现文件：`lib/core/utils/kinship.dart`；页面在 `lib/features/multifunction/kinship/kinship_page.dart`。
- 词表：夫/妻/父/母/子/女/兄/弟/姐/妹，最长 8 段；正向查 `_direct`，反向查 `_reciprocal`。
- 覆盖：直系四代（高祖/曾祖/祖/父与孙/曾孙/玄孙）、伯叔姑舅姨及其配偶、堂表兄弟姐妹及其配偶与子女、侄甥辈及其配偶、祖辈兄弟姐妹及其配偶、子女配偶与亲家、配偶的兄弟姐妹及其子女与配偶、配偶的伯叔姑舅姨（如 `夫父兄 → 伯公`）。
- 未收录的路径返回 `null`，页面显示「暂时无法识别」。

### 6.13 桌面小组件

- 三类 AppWidget：标准计算器、时间计算（均支持 3×3 / 4×4 自适应）、科学计算器（固定 4×4）。
- 原生 RemoteViews 实现，不依赖 Flutter 引擎；provider 位于 `android/app/src/main/kotlin/com/fnthink/FnthinkCalculator/widget/`，布局 `res/layout/widget_calculator.xml`，配置 `res/xml/widget_*_info.xml`。
- 标准/科学求值：`WidgetMath` 用 BigDecimal 做四则与乘方，函数用 double 并按 12 位有效数字收敛；科学组件固定「函数行 + 常驻数字键盘」，函数行用 `f` 在 4 页间循环（三角/对数根号/常量括号/百分号·倒数·阶乘）。
- 时间计算：`WidgetTime` 维护 operands/operators/当前段，支持 `HH:MM:SS`、冒号切段、±、连续加减，以及时间 ×/÷ 倍数（乘除优先于加减、倍数支持小数、除零报错、结果四舍五入到秒）。
- 状态按 widgetId 存在 `fnthink_widget_state` SharedPreferences；点击通过带 `widget_id`/`key` 的广播回 provider 后刷新 RemoteViews。
- 科学函数角度单位读取 Flutter 设置（`flutter.settings.angleUnit.v1`），默认角度制。
- 颜色走 `values/colors.xml` 与 `values-night/colors.xml`，随系统深色模式切换。
- 测试：`android/app/src/test/.../WidgetEngineTest.kt`（12 项，`gradlew testDebugUnitTest`）；`test/guards/app_widget_guard_test.dart` 校验 Manifest、尺寸与布局契约；`test/guards/widget_feature_parity_guard_test.dart` 校验组件与软件对应界面的能力一致（时间四则、科学函数集合、角度单位键）。

## 7. 闸门、冒烟与提交

### 7.1 闸门测试

每个任务完成后至少执行：

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

要求：

- format 无改动、退出码 0。
- analyze 无 issue。
- 单元/组件测试全部通过。
- debug APK 构建成功。

涉及 Android/Gradle 配置时额外核对：

```bash
adb -s emulator-5556 install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s emulator-5556 shell am start -W -n com.fnthink.FnthinkCalculator/.MainActivity
```

### 7.2 冒烟测试

- 启动模拟器 `ci_api34_pixel6`，安装 debug APK，冷启动。
- 走查本任务新增的主路径；截图留证（临时目录即可，不入库）。
- 检查 `logcat` 无 `FATAL EXCEPTION`、无未捕获异常。
- 涉及持久化、日期、贷款、个税的任务，额外手工输入至少 3 组边界值。
- 冒烟结束关闭模拟器：`adb -s emulator-5556 emu kill`。

### 7.3 提交

- 每个任务一个本地 commit；只在本地提交，**不 push、不 tag、不部署**。
- 提交前 `git status` 检查，`git add` 指定文件，不使用 `git add -A`。
- 构建产物、`.dart_tool/`、`.idea/`、`local.properties`、keystore 不入库。
- 中文提交信息通过临时 `.txt` + `git commit -F`，避免编码问题。
- 提交后再开始下一个任务。

## 8. 已知警告与决策

1. `android.newDsl=false` 会触发 AGP 弃用警告；Flutter Gradle 插件仍依赖旧 variant API，暂时保留。等 Flutter 支持新 DSL 后再移除。
2. `android.builtInKotlin=true`，KGP 不 apply；`settings.gradle.kts` 的 2.4.21 仅用于抬高 classpath 版本。
3. 不要将 `org.jetbrains.kotlin.android` 改为 apply true；会重新触发 KGP 弃用警告。
4. Java/Kotlin 字节码目标 21 已验证；不要再改回 17，除非明确要求。
5. release 已声明 `INTERNET`（T10 汇率）；仅用于请求公开汇率接口，不做统计或上传用户数据。
6. T11 房贷、T12 个税、T13 称呼、T14 比例均已完成（个税/称呼并入 R3 复刻）。release 使用仓库外 keystore 本地签名；`android/key.properties` 不提交，发布前跑纯 arm64 检查。

## 9. 范围与非目标

### 首版（T2–T9）

- 标准计算、科学计算、历史记录、复制/大写、7 类单位换算、设置/深色模式。
- 时间计算：日期差、日期推算、时间计算（时长加减）、时差计算、年龄计算。
- 质量收口：fuzz、golden、无障碍、模拟器走查、APK。

### 第二批（P1）

- 汇率换算（T10）、房贷计算（T11）已完成。
- 小米 17.3.9 复刻批次 R1–R4 已完成：两标签、换算首页 16 入口、单位/汇率、大写、进制、BMI、称呼、个税、比例、房贷清单；标准见 [xiaomi-reference.md](xiaomi-reference.md)。
- T12–T14 与 T12.1（省级社保基数）全部完成；计算器/换算保留内置键盘，表单页（个税/房贷/BMI/比例）使用系统数字键盘。

### 非目标

- 首版不做 iOS/Web/Windows 发布包。
- 不做账号、云同步、广告、统计。
- 不使用小米商标、图标、字体素材。

## 10. 文档维护

- 每个任务完成后更新 [roadmap.md](roadmap.md)：状态、实现方式、闸门/冒烟结果、提交号。
- 发版严格按 [release.md](release.md) 执行：版本准备 → `tool/release.sh` 闸门 → `tool/smoke_emulator.sh` 模拟器冒烟（所有 adb 命令带 `-s emulator-<端口>`）→ 文档 → tag → 授权后推送。
- GitHub Actions：`ci.yml`（push/PR 格式/analyze/225 tests）、`smoke.yml`（tag/manual/每周模拟器 integration smoke）、`release-check.yml`（tag 版本与产物命名契约 + 全量测试）；签名包仍只在本地生成。
- 首启隐私：`PrivacyGate` 在 `privacyAccepted=false` 时弹出不可取消的《隐私政策》确认；同意后持久化到 `settings.privacyAccepted.v1`，不同意退出应用；设置页底部可打开完整政策，关于分组不再有“数据保存”。
- 每次发版或交付安装包时在 [update.md](update.md) 新增版本记录：用户可见改动、构建信息、验证结果、提交号。
- 技术事实变化时同步更新本文档；被推翻的旧结论保留原句并标注。
- 文档不写真实域名、密钥、签名信息；签名与发布信息后续单独管理。
