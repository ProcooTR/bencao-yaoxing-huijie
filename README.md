# 本草药性汇解（离线查询 App）

根据马子密、傅延龄主编的《历代本草药性汇解》整理制作的跨平台离线中药古籍检索应用，收录 **342 味常用中药**、**17 大功效分类**、**36 部核心历代本草古籍引文**及现代药理研究，**100% 离线运行，无联网权限**。

- 当前版本：`v1.2.0`
- 制作者：**朔寅**
- GitHub 项目地址：`https://github.com/ProcooTR/bencao-yaoxing-huijie`
- 联系方式：`raymond_thai@qq.com`

---

## v1.2.0 更新说明

1. **乱码与生僻字全面校对**：对照参考文本与中医本草原典校对修复 141 处序号乱码、生僻字缺字与《熟地黄》截断；内嵌开源轻量级生僻字回退字体 `BencaoRareFallback.ttf`（仅 104.6 KB），确保 `皯`、`蟅`、`瞤`、`奭`、`喎`、`暍`、`痎`、`尪`、`鲗`、`齼` 等生僻字在各品牌 Android 与 iOS 设备上完整显示。
2. **检索跳转逻辑优化**：检索「药名 / 拼音 / 临床用名」命中并点入详情页时，自动显示全部「本草汇言」与「现代药理」内容并保留关键词高亮；「本草汇言 / 现代药理」全文匹配点入条目仍过滤仅显示包含关键字的条文。
3. **界面与关于信息完善**：目录切换栏简化为「按首字母」「按功效分类」；「我的」页面最下方新增「关于」信息卡片，支持一键复制项目地址与联系方式。
4. **新增 iOS 安装包支持**：通过 GitHub Actions 云端自动编译 Android APK（通用版 / arm64 / armv7）与未签名 iOS `.ipa` 并同步发布到 Release。

---

## 安装包下载（GitHub Releases）

前往本仓库的 **Releases** 页面下载对应平台的安装包：

- **Android 主流手机（64 位 arm64-v8a）**：`bencao-yaoxing-huijie-v1.2.0-arm64-v8a.apk`
- **Android 通用全架构（不确定机型选此项）**：`bencao-yaoxing-huijie-v1.2.0-universal.apk`
- **Android 老旧 32 位设备**：`bencao-yaoxing-huijie-v1.2.0-armeabi-v7a.apk`
- **iOS（iPhone / iPad，iOS 13.0+）**：`bencao-yaoxing-huijie-v1.2.0-ios-unsigned.ipa`

### iOS 未签名 `.ipa` 安装说明
由于 iOS 安装包未包含个人苹果开发者签名，请使用以下任意常见工具安装到你的 iPhone / iPad：
1. **AltStore / SideStore**（免费 Apple ID 自签，每 7 天自动续期）
2. **Sideloadly**（Windows / macOS 电脑连线拖入 `.ipa` 即可签名安装）
3. **TrollStore 巨魔**（支持的系统版本可直接永久安装，无需 7 天续签）

---

## 本地构建与校对脚本说明

```bash
# 安装依赖与静态检查、测试
flutter pub get
flutter analyze
flutter test

# 构建 Android 发布包
flutter build apk --release
flutter build apk --release --split-per-abi

# 构建 iOS（需 macOS + Xcode）
flutter create --platforms=ios --org com.bencao --project-name bencao_app .
python3 scripts/configure_ios.py
flutter build ios --release --no-codesign
```

## 开源字体声明
本应用内嵌的生僻字子集回退字体 `assets/fonts/BencaoRareFallback.ttf` 基于开源字体 **霞鹜文楷（LXGW WenKai）** 裁剪生成，遵循 **SIL Open Font License 1.1（OFL-1.1）** 开源协议。
