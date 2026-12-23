# mi-card-shortcut

**给小米系统内置的「卡包」创建一个桌面快捷方式图标——无广告、零权限、点击直达卡包首页。**

![卡包首页](docs/card-home.png)

## 为什么做这个

恶心的小米钱包 App 广告太多。

小米手机里其实还内置了一个**系统级「卡包」**（`com.miui.tsmclient`），它就是我们想要的干净界面：交通卡、门卡、Mi Pay、车钥匙、身份证都在一个页面里，没有乱七八糟的广告和推荐。

但这个系统卡包**没有桌面图标**——你只能从钱包 App 里绕进去，或者用小米自己的「快捷方式设置」添加（那个入口藏得很深，而且打开的是分类页不是首页）。

于是就有了这个项目：装一个极小的 App，它会**在桌面生成一个「卡包」快捷方式**，点一下就直接打开系统卡包首页。整个过程无广告、无后台、零权限。

图标直接取自手机上的「钱包」App（`com.mipay.wallet`），原样导出、非手工绘制，外观和钱包一致，但点开的是无广告的系统卡包。

## 效果

安装 APK 后，系统会自动在桌面放置一个「卡包」图标（图标来自官方钱包 App，非手工绘制）。点击图标：

- 直接打开卡包首页 `CardHolderAndroidVEntranceActivity`
- 透明 Activity 瞬间拉起卡包后立刻退出，看起来就像点开了一个原生图标
- 没有任何中间界面、没有广告

## 原理

参照 [hrsthrt74/Jump](https://github.com/hrsthrt74/Jump) 的思路：

1. 声明一个带 `MAIN` / `LAUNCHER` 的**透明 Activity**，名字和图标都设成「卡包」。
2. Android / MIUI 在安装时会自动为 LAUNCHER Activity 在桌面生成图标——不需要任何 `INSTALL_SHORTCUT` 权限或用户确认弹窗。
3. 点击图标时，这个透明 Activity 用下面这个 URI 拉起系统卡包首页，然后立刻 `finish()`：

   ```
   tsmclient://card?type=all&action=com.miui.tsmclient.action.CARD_HOLDER
   ```

   注意必须带 `setPackage("com.miui.tsmclient")`，否则会进入「选择交通卡」页面而不是卡包首页。

4. 图标是调用 `PackageManager.getApplicationIcon("com.mipay.wallet")` 从手机「钱包」App **原样导出**的 PNG，因此和钱包的图标完全一致（v1.0.0 曾使用系统卡包 `com.miui.tsmclient` 的图标，v1.1.0 起改为钱包图标）。

### 为什么不用 requestPinShortcut

试过 `ShortcutManager.requestPinShortcut`，在 MIUI 上会被静默拦截：图标 intent 指向外部包时 MIUI 直接拒绝受理，且本版本不弹确认框。所以改用 Jump 这种「LAUNCHER 透明 Activity」方案，安装即生成图标，零权限、无需确认。

## 使用

直接下载 [mi-card-shortcut.apk](mi-card-shortcut.apk) 安装即可。安装后桌面会自动出现「卡包」图标（可能在最后一屏）。

> 该 App 无界面、无后台服务、无网络请求，仅有一个透明的跳转 Activity。

## 自己构建

只需 Android SDK 命令行工具和 JDK，不需要 Gradle / Android Studio：

```bash
export ANDROID_HOME=/path/to/android-sdk   # 含 build-tools 与 platforms/android-*
export JAVA_HOME=/path/to/jdk              # JDK 17+
./build.sh
```

产物为 `mi-card-shortcut.apk`。构建脚本会自动挑选本机最新的 build-tools 和 platform，签名用仓库内生成的 `debug.jks`（首次构建自动生成）。

## 已知限制

- **卸载这个 App，桌面图标会一起消失**——这是 Jump 方案的固有特性：图标归属本 App 自己的包。想要「卸载也不消失」，可以用卡包自带的「设置 → 快捷方式设置」添加，但那个图标打开的是分类页，不是首页。
- 依赖小米系统卡包 `com.miui.tsmclient`，仅适用于 MIUI / HyperOS。其他品牌或已移除系统卡包的设备不可用。

## 目录结构

```
.
├── app/
│   ├── src/
│   │   ├── AndroidManifest.xml
│   │   └── com/example/cardjump/CardLauncherActivity.java
│   └── res/
│       ├── values/          # 应用名、透明主题
│       └── mipmap-*/        # 从「钱包」App 导出的图标（各分辨率）
├── docs/card-home.png       # 卡包首页效果图
├── build.sh                 # 零依赖构建脚本
└── mi-card-shortcut.apk     # 可直接安装的 APK
```

## License

MIT
