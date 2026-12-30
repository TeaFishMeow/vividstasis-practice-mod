# vivid/stasis Practice Mod

**Windows · Steam 6.2.2.2 [F3D3B703] · v1.1.0**

[下载 Windows 安装包](https://github.com/TeaFishMeow/vividstasis-practice-mod/releases/download/v1.1.0/vividstasis-practice-mod-v1.1.0.zip) · [查看所有版本](https://github.com/TeaFishMeow/vividstasis-practice-mod/releases) · [English guide](docs/installation.md) · [反馈问题](https://github.com/TeaFishMeow/vividstasis-practice-mod/issues)

练一段难谱，换一套顺手的键位。这个非官方 Mod 在游戏内加入四轨改键、不计分练习、变速和区间循环，还提供三档性能设置和 Windows 输入法窗口兼容脚本。

## 三步安装或升级

1. 退出游戏，解压上方的 `vividstasis-practice-mod-v1.1.0.zip`。双击 `Install-Mod.cmd`，无需安装 Python。
2. 核对自动检测到的 Steam 目录。也可以用 `Browse...` 选择同时包含 `VIVIDSTASIS.exe` 和 `data.win` 的目录。
3. 点击 **Install / Update**。完成后从 Steam 正常启动游戏。已装 v1.0.0 且保留原版备份的玩家可以直接升级。

首次安装建议预留 6 GB 空间，用于保留原版备份并生成临时文件。请使用 Release 附件，核对同页的 `.sha256`。安装包未做代码签名。只在确认来源和校验值后运行。

## 在设置里改四轨键位

打开 **Settings → Gameplay → Lane Keys**，这是 Gameplay 第一行。在默认的 Video / Performance 页按两次 `E`，再按两次 `Enter`，即可依次录入四个键。

![游戏内的四轨键位面板，初始焦点在 Set all](PracticeMod/preview/lane-keys.png)

| 想做什么 | 操作 |
| --- | --- |
| 换整套布局 | 选 `Set all`，按从左到右的顺序依次按四个键，例如 `D F J K`。重复键会提示重选。 |
| 只改一轨 | 点对应键帽或用方向键选中并确认。按到其他轨的键时，两轨交换。 |
| 试按 | 录入结束后直接按键，键帽会亮起。布局中包含方向键时，用 `Shift + 方向键` 移动焦点。 |
| 保存 | 选 `Apply`，普通和练习模式立即共用新键位，重启后保留。 |
| 恢复默认 | 选 `Reset`，再选 `Apply` 恢复 `S D J K`。 |
| 取消 | 录入中按 `Esc` 撤销本次录入，再按一次退出。`Cancel` 放弃整次编辑。 |

![录入 DFJK 后，K 键亮起，Apply 等待确认](PracticeMod/preview/lane-dfjk.png)

支持英文字母、数字、常用标点、小键盘、方向键和空格。确认、返回和已启用的快速重试键会被保留。要调整菜单键或重试键，请打开同页末尾的原版 `Keyboard Configuration`。

按 `Apply` 只保存有变化的轨道键位，沿用游戏自身的 `system` 设置。卸载后这些键位依然生效。要恢复默认键位，请先执行 `Reset → Apply`。

## 练习难段

在普通单人选曲的进曲调整栏中，将 `Gauge Type` 下方的 **Practice Mode** 改为 `ON / NO SCORE`，然后选 `START PRACTICE`。每次重新进曲默认关闭练习。

| 操作 | 效果 |
| --- | --- |
| 单击或拖动底部进度条 | 跳转。拖动时预览音符，松开从预览位置播放。 |
| `Shift + 拖动` | 设置 A–B 循环，从 A 点播放。也可按住 Shift 分两次点击。 |
| 右键或 `Ctrl + 单击` 进度条、`CLEAR` | 清除循环 |
| `←` / `→` 或左上角的 −5s / +5s | 快退或快进 5 秒。跳出选区会清除循环。 |
| `Space` 或点击左上角暂停行 | 暂停或继续。`Esc` 打开原版暂停菜单。 |
| `[` / `]` 或底部的 `−` / `+` | 每次调 0.05 倍，按住 `Shift` 调 0.25 倍。范围为 0.25× 至 2.00×。 |
| 点击倍速数字 | 恢复 1.00× |
| 快速重试 | 有循环时回到 A 点，否则回到曲首。 |

轨道键优先于练习快捷键。空格或方向键绑定为轨道时，使用左上角的鼠标控制。练习期间不会保存成绩、最高分、奖励或解锁，也不会把临时调整写回原有设置。少数依赖不可逆时间线的特殊演出在跳转后可能无法完整重放。

## 性能和窗口

在 **Settings → Video / Performance → Optimization Mode** 选择档位。

| 档位 | 效果 |
| --- | --- |
| Off | 保留原版预加载和视觉效果 |
| Balanced | 减少粒子和发光缓冲，部分大型纹理按需加载 |
| Maximum | 进一步减少预加载，关闭普通打歌场景的部分后处理和粒子 |

按需加载可能让部分剧情画面首次出现时短暂停顿。Windows 输入法兼容脚本随游戏启动，针对游戏窗口处理输入法候选框引起的异常缩放。

## 校验和恢复

- 双击 `Verify-Mod.cmd` 或选 `Verify Files` 校验安装包、当前游戏文件和已有备份。校验不会创建备份或改变游戏文件。
- 双击 `Uninstall-Mod.cmd` 或选 `Restore Original` 恢复经过校验的 `data.win.original.bak`。安装器只移除由它安装且未经修改的输入法脚本。
- 安装器不访问存档目录。遇到未知版本、其他 Mod、缺失或损坏的备份时，请先查看[安装和恢复指南](docs/installation.md)。不要把修补过的 `data.win` 改名当作原版备份。
- 游戏更新后请核对支持版本。所有文件指纹均可在 [version.json](PracticeMod/version.json) 查看。

## 开发与反馈

[操作说明](docs/controls.md) · [构建和测试](docs/technical-notes.md) · [更新日志](CHANGELOG.md) · [参与贡献](https://github.com/TeaFishMeow/vividstasis-practice-mod/blob/main/CONTRIBUTING.md)

报告问题时请附游戏版本、Mod 版本、优化档位、操作步骤和错误文字。键位问题请说明原键位和目标键位。请勿上传存档或游戏本体。

本项目与 vivid/stasis 的作者、发行商和 Steam 没有隶属关系。需要你自己的受支持游戏副本。代码以 [MIT 许可证](LICENSE) 发布，原作权利归原权利人所有，详见 [NOTICE.md](NOTICE.md)。
