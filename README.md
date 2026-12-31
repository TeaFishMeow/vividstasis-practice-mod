# vivid/stasis Practice Mod

**Windows Steam 6.2.2.2 [F3D3B703] · v1.2.0**

[下载 Windows 安装包](https://github.com/TeaFishMeow/vividstasis-practice-mod/releases/download/v1.2.0/vividstasis-practice-mod-v1.2.0.zip) · [查看全部版本](https://github.com/TeaFishMeow/vividstasis-practice-mod/releases) · [English installation guide](docs/installation.md) · [反馈问题](https://github.com/TeaFishMeow/vividstasis-practice-mod/issues)

这是一个面向 Windows Steam 版本的非官方练习 Mod。它把选曲前的调整栏扩展成一个独立的练习入口，并提供不计分的时间控制、逐帧预览、A-B 循环、自适应速度、固定流速、轨道改键和性能档位。

## 主要功能

- **练习模式** 不写入成绩、成就、个人进度、奖励或正式存档
- **时间控制** 点击和拖动进度条预览音符，松手从预览位置开始
- **A-B 循环** 使用 `Shift + 拖动` 设置区间，也可以用 `Shift + 点击` 依次设置 A 和 B
- **键盘控制** `Space` 暂停或继续，左右方向键跳转 5 秒，`Shift + 左右` 按住后缓慢连续移动
- **练习速度** 支持 `0.10x` 到 `5.00x`，可以按每次 `0.05x` 或按住 Shift 每次 `0.25x` 调整
- **自适应速度** 根据命中情况更新充能条，达到阈值后逐步加速或减速
- **固定流速** 保持音符视觉下落速度，单独改变音频和练习时钟
- **Lane Keys** 在 Settings → Gameplay 中改四条轨道的键位，默认仍为 `S D J K`
- **Optimization Mode** 在 Settings → Video / Performance 中选择 Off、Balanced 或 Maximum
- **IME 保护** 修复拼音候选框导致窗口缩小或全屏异常退出的问题
- **GUI 安装器** 不需要 Python、Mod Loader 或额外运行库

## 安装

1. 退出游戏，并等待 Steam 完成更新或文件验证
2. 下载 ZIP 和同名 `.sha256` 文件
3. 先校验 ZIP，再解压到单独文件夹
4. 双击 `Install-Mod.cmd`
5. 选择包含 `VIVIDSTASIS.exe` 和 `data.win` 的游戏目录
6. 点击 **Install / Update**，完成后从 Steam 启动游戏

安装器会自动发现常见 Steam 库，也可以使用 **Browse...** 手动选择目录。首次安装会保留经过校验的 `data.win.original.bak`，之后更新和卸载都会复用它。安装过程不读取或修改存档目录。

安装包需要 Windows PowerShell 5.1 和 Windows Forms，这些组件随受支持的 Windows 系统提供。玩家电脑不需要 Python。

## 练习设置

进入普通单人选曲的关卡调整栏，在 `Gauge Type` 下方选择 `Practice Mode`，然后选择 `ON / NO SCORE`。下面三个选项只对本次练习有效。

| 选项 | 作用 |
| --- | --- |
| Adaptive Speed | `OFF`、`GENTLE`、`TRAINING`、`AGGRESSIVE`。档位越高，速度变化越快，失误带来的减速也越明显 |
| Speed Range | `STANDARD` 为 `0.25x–2.00x`，`WIDE` 为 `0.10x–3.00x`，`EXTREME` 为 `0.10x–5.00x` |
| Fixed Scroll Speed | 开启后，调整音频速度时保持音符的视觉下落速度 |

自适应速度从中间充能开始。A.CRITICAL 和 CRITICAL 少量增加充能，GREAT 轻微减少，GOOD、FAILED 和漏按减少更多。充能到顶会增加速度，降到零会降低速度。速度变化带有短暂冷却，避免连续音符让速度跳动。

## 练习操作

| 输入 | 作用 |
| --- | --- |
| 点击进度条 | 跳到点击位置 |
| 拖动进度条 | 实时预览当前音符和长按状态 |
| 松开普通拖动 | 从预览位置开始播放 |
| `Shift + 拖动` | 设置 A-B 循环并从 A 开始 |
| `Shift + 点击` | 依次设置 A 和 B |
| `Ctrl + 点击`、右键进度条或 `CLEAR` | 清除循环 |
| `Left / Right` | 快退或快进 5 秒，跳出循环区间会清除循环 |
| `Shift + Left / Right` 按住 | 暂停并缓慢连续移动，七条轨道会同步重建 |
| `Space` | 暂停或继续 |
| `[` / `]` 或底部 `-` / `+` | 调整速度 |
| 按住 `Shift` 调整速度 | 每次调整 `0.25x` |
| 点击速度数字 | 恢复 `1.00x` |
| `Esc` | 打开原版暂停菜单 |

轨道键和菜单键优先于练习快捷键。如果把 Space 或方向键改成轨道键，可以使用左上角鼠标控制和底部按钮。

## 改键

打开 **Settings → Gameplay → Lane Keys**。可以使用 **Set all** 从左到右录入四个键，也可以单独编辑某一轨。编辑过程中可以直接试按，重复键会交换轨道。点击 **Apply** 后保存，**Cancel** 会丢弃本次编辑，**Reset** 会选择默认的 `S D J K`。

## 性能和输入法

**Optimization Mode** 提供三个档位。Balanced 减少粒子、发光缓存和不必要的纹理常驻。Maximum 进一步跳过普通打歌场景的部分后处理和粒子。档位只影响渲染和资源驻留，练习时钟、谱面和存档逻辑保持原样。

游戏启动时会运行一个隐藏的本地 IME 守护脚本。它会持续检查游戏线程，并在窗口句柄全屏切换后重新禁用 Windows IME 关联。拼音候选框不会再把候选窗口挂到游戏窗口上，也不会触发游戏窗口缩小或全屏异常退出。系统输入法和其他程序不受影响。

## 安全和恢复

- 安装前会检查游戏版本、原版备份、补丁校验和当前 `data.win`
- 更新可以直接从 v1.0.0 或 v1.1.0 进入 v1.2.0
- `Verify-Mod.cmd` 只读检查文件，不会改写存档或游戏文件
- `Uninstall-Mod.cmd` 恢复经过校验的原版 `data.win`
- 已由玩家自行修改的 IME 脚本不会被覆盖或删除
- 不要把修补后的 `data.win` 改名成原版备份

项目与 vivid/stasis 的作者、发行商和 Steam 没有隶属关系。原游戏版权归原权利人所有，Mod 代码以 MIT 许可证发布，详见 [NOTICE.md](NOTICE.md)。

## 开发和验证

开发者可以使用兼容的原版游戏文件、已校验的 `data.win.original.bak`、Python 3.10+ 和 `.tools/umt-cli/UndertaleModCli.exe`。

```powershell
python PracticeMod\build.py both
python PracticeMod\verify.py --all
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\PracticeMod\test\matrix.ps1 -Cases 'controls-normal,controls-gm,shift-seek,adaptive-normal,adaptive-gm,speed-range,fixed-scroll'
```

发布包只包含补丁、安装器、文档和必要截图，不包含 `data.win`、游戏 EXE、DLL、音乐、谱面、视频或存档。