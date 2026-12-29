# 追光猫 · PounceCat

在桌面上养一只会追光标的猫，或者选择杰克罗素梗小 Pie。慢移时它迈小步，甩动鼠标时它会压低身体冲刺。

| 小 Pie · 杰克罗素梗 | 小猫 · 线描虎斑 |
| :---: | :---: |
| ![小 Pie 追网球、站起来拜拜、翻身露肚皮和睡觉](Pie.gif) | ![虎斑猫追逐光标、翻身露肚皮和睡觉](Preview.gif) |

## 互动动作

![三花和小 Pie 的单爪扑击](Pounce.gif)

- 选择 **小 Pie** 后，箭头尖端默认会出现一颗随鼠标滚动的网球。球心对准点击位置，系统指针依然可见。
- 想看小 Pie **拜拜**，把鼠标停在它身外约 2 秒，或点菜单里的「小 Pie 拜拜」。它会转向你，后腿站稳，两只前爪一起拜三下，然后转回去。
- 按下 **左键**，伙伴蹬地起跳，一只前爪按住点击位置，另一只前爪负责支撑。长按保持，松开后收回。小 Pie 会先压低前胸，蹬腿扑向球，落地时眨眼，松爪后网球回弹。
- 按下 **右键**，猫咪玩毛线球，小 Pie 玩网球。
- 想 **摸摸** 它，把鼠标留在伙伴身上 3 秒，它会躺下露出肉垫，伸懒腰、交替蹬腿、够鼠标和蜷起来撒娇。移开鼠标就会恢复追逐。
- 把鼠标移到伙伴外面，静止约 7 秒后它会蜷起来 **睡觉**。

![五位伙伴的正面、侧面和互动姿态](Poses.png)

预览使用模拟轨迹，扑击动画放慢播放，睡前等待时间已缩短。

应用的透明窗口不接收点击，不会改变鼠标的实际点击位置。它只在本机读取指针位置和左右键状态，不保存轨迹或上传数据，无需安装驱动或开启录屏权限。

## 下载和安装

从 [GitHub Releases](https://github.com/hky1999/PounceCat/releases) 下载对应系统的 ZIP。也可在 [Actions](https://github.com/hky1999/PounceCat/actions/workflows/release.yml) 打开已通过的构建，从 Artifacts 下载开发版。

| 系统 | 安装与控制 |
| --- | --- |
| macOS 13+，Apple 芯片或 Intel | 解压后将 PounceCat.app 拖入“应用程序”并打开。点菜单栏的爪印，在“伙伴”里切换宠物，调整大小、追赶速度和距离，暂停或退出。在「指针」里选网球、黑点或系统原样。小 Pie 和猫咪分别记住指针设置。 |
| Windows 10/11 x64 | 解压并运行 PounceCat.exe。点击系统托盘的小猫图标打开菜单，点击伙伴名字切换。选小 Pie 时可勾选或关闭「网球指针」。点击大小、速度或距离可循环切换档位，也可暂停或退出。 |

四只猫和小 Pie 都支持连续转身和三种步态。macOS 根据每一帧的朝向绘制，Windows 使用同一套绘图代码生成的 48 个角度样本并在相邻角度间插值。

更新前先从菜单退出旧版。卸载时退出并删除应用即可。

## 下载安全

CI 生成的 Mac 应用只有本地临时签名，未经过 Apple 公证，Windows 程序也没有发布者签名。下载后请对照发布页的 SHA256SUMS 核对校验值。确认来源可信且内容完整后，Mac 若提示无法验证开发者，可参考 [Apple 的安全打开说明](https://support.apple.com/zh-cn/102445)。请勿关闭系统安全保护。

## 开发

macOS 安装 Xcode 或 Command Line Tools 后，在项目根目录运行以下命令。

```bash
./test.sh
./build.sh
open build/PounceCat.app
```

修改伙伴绘制逻辑后，在 Mac 上运行 `./art.sh`，一起提交更新后的 Windows/*.png、Preview.gif、Pie.gif、Pounce.gif 和 Poses.png。仓库中的图集允许 Windows 独立编译。

Windows 使用 Go 1.23 或更高版本，在 PowerShell 中运行以下命令，无需额外安装运行库。

```powershell
cd Windows
go test ./...
go build -trimpath -ldflags="-s -w -H=windowsgui" -o PounceCat.exe .
```

## 发布

推送 main、打开 PR 或手动运行工作流都会测试和编译优化版，分别生成 macOS Universal 和 Windows x64 压缩包。只有推送与 Info.plist 版本一致的 v 开头标签才会自动创建 GitHub Release。两项构建都必须成功。

```bash
git tag v1.7.0
git push origin v1.7.0
```

正式签名的 Mac 版本可使用本地 `release.sh`。先在钥匙串中安装 Developer ID Application 证书并配置公证凭据，然后将示例身份替换为证书全名。脚本会提交 Apple 公证、附加公证票据并复验压缩包。请将签名版本作为独立文件发布，避免与 CI 的临时签名版本重名。

```bash
xcrun notarytool store-credentials PounceCatNotary
SIGN_ID='Developer ID Application: Your Name (TEAMID)' NOTARY_PROFILE=PounceCatNotary ./release.sh
```
