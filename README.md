# vivid/stasis Practice Mode Mod

一个面向 vivid/stasis 的非官方练习模式与性能优化补丁。

本项目为拥有 Steam 版游戏的玩家提供一个可回滚的 Windows 安装包。安装器会检查游戏版本和 `data.win` 的 SHA-256，创建原版备份，再应用版本锁定的差异补丁。游戏存档保持在原来的位置，补丁不会读取或修改存档。

> 本项目与 vivid/stasis 原作者、发行商和 Steam 没有隶属关系。你需要合法拥有游戏本体。仓库和 Release 都不包含游戏本体、EXE、DLL、音乐、谱面、视频或存档。

## 功能

- 关卡设置栏中的 Practice Mode 开关
- 练习模式显示 `NO SCORE`
- 练习过程中不写入分数、最高分、成就、解锁、个人进度或货币
- 游戏内实时调整倍速，范围为 `0.25x` 到 `2.00x`
- 点击进度条跳转
- 拖动进度条时实时预览音符下落情况
- 松手后从预览位置开始播放
- `Shift + 拖动` 设置 A-B 循环区间
- `Shift + 单击` 依次设置 A 点和 B 点
- 左右方向键以 5 秒为单位快退或快进
- `Space` 暂停或继续
- 在暂停菜单中继续使用练习控制
- 修复 Windows 拼音候选框导致游戏窗口异常缩小的问题
- `Optimization Mode` 提供 Off、Balanced 和 Maximum 三档
- 原版 `data.win` 自动备份与校验
- 安装失败或检测到未知文件时停止替换
- 图形化安装器，无需 Python

## 下载与安装

打开 [Releases](../../releases) 页面，下载最新的 `vividstasis-practice-mod-<version>.zip`。

1. 关闭游戏。
2. 将 ZIP 解压到任意目录。
3. 双击 `Install-Mod.cmd`。
4. 安装器会自动寻找 Steam 游戏目录。没有找到时点击 `Browse...` 手动选择包含 `VIVIDSTASIS.exe` 和 `data.win` 的目录。
5. 点击 `Install Practice Mod`，确认游戏已经关闭。
6. 启动游戏，在关卡进入前的调整栏中找到 `Practice Mode` 并选择 `ON / NO SCORE`。

Windows 可能会显示 SmartScreen 提示。请确认文件来自本项目的 GitHub Release，再选择 `More info` 和 `Run anyway`。安装包也提供 `Verify-Mod.cmd` 用于校验当前状态。

## 卸载与恢复

双击 `Uninstall-Mod.cmd`，或者在图形安装器中点击 `Restore Original`。恢复过程使用安装时创建并校验过的 `data.win.original.bak`。

Steam 更新游戏后，建议先运行 Steam 的文件验证，再重新安装对应版本的 Release。安装器遇到版本哈希不匹配时会停止，不会覆盖未知的 Mod 或更新后的游戏文件。

## 游戏内控制

| 操作 | 作用 |
| --- | --- |
| 点击进度条 | 跳转到指定位置 |
| 拖动进度条 | 预览当前音符下落，松手后开始播放 |
| `Shift + 拖动` | 设置 A-B 循环区间，松手后从 A 点播放 |
| `Shift + 单击` | 依次设置 A 点和 B 点 |
| `Ctrl + 单击` | 清除循环区间 |
| `Left` / `Right` | 后退或前进 5 秒 |
| `Space` | 暂停或继续 |
| `[` / `]` | 以 0.05x 调整倍速 |
| `Shift + [` / `Shift + ]` | 以 0.25x 调整倍速 |
| `-` / `+` | 以 0.05x 调整倍速 |
| `Retry` | 回到 A 点，没有 A 点时回到歌曲开头 |

## 优化模式

在设置的 `Video / Performance` 分类中选择 `Optimization Mode`。

| 模式 | 适用情况 |
| --- | --- |
| Off | 保留原版视觉效果和资源预取行为 |
| Balanced | 减少背景与判定粒子，跳过不必要的发光缓冲，并按需加载部分大型剧情纹理 |
| Maximum | 进一步减少粒子、额外发光、部分后处理和默认纹理预取，适合内存紧张或掉帧明显的设备 |

优化模式只影响渲染、粒子和资源驻留。音频时钟、谱面、判定、计分、普通模式和存档流程保持原有逻辑。进入关卡时会临时应用相关限制，退出关卡后恢复进入前的视觉设置。

## 兼容版本

| 项目 | 当前值 |
| --- | --- |
| 游戏版本 | `6.2.2.2 [F3D3B703]` |
| 原版 `data.win` SHA-256 | `73e98f6c77f66675af9ce5cc52e4710457e4eefc82e91ef245b7d9ba12c15e45` |
| 练习补丁生成文件 SHA-256 | `f4c19265cac7304142de35f4fea8d4f685cec9870b14ab42060a27e19f332260` |
| 差异包 SHA-256 | `65a7bb6606331a35c8e02eb3e6a4af4c30d1a53a0649b4199fba711f30bc631b` |

版本升级后请等待对应 Release。当前安装器不会把未知版本自动加入兼容列表。

## 安全与存档

- 安装前检查原版文件哈希
- 首次安装创建 `data.win.original.bak`
- 使用临时文件生成补丁，完成哈希校验后才替换 `data.win`
- 检测到未知 `data.win` 时停止
- 练习模式不会提交分数或写入存档
- 安装器不访问游戏存档目录
- Release 不包含原版游戏资源

## 仓库结构

```text
PracticeMod/                         补丁源码、差异包、开发者工具和 QA 测试
Install-VividStasisPracticeMod.ps1  图形安装器和补丁应用逻辑
Install-Mod.cmd                     双击启动安装器
Uninstall-Mod.cmd                   双击恢复原版
Verify-Mod.cmd                      双击校验当前文件
docs/                               安装、控制和技术说明
release/                            Release 打包脚本和清单模板
.github/workflows/                  基础检查工作流
```

## 开发与构建

补丁构建依赖已安装的游戏文件、UndertaleModTool CLI 和 Python。普通玩家不需要这些依赖。

在游戏目录运行以下命令可以重新构建并执行开发者校验。

```powershell
python PracticeMod\build.py release
python PracticeMod\manage.py verify
```

`PracticeMod\build.py` 会检查特定游戏版本。`PracticeMod\manage.py` 只在原版、当前练习补丁或已记录的上一版练习补丁之间切换。

## 已知限制

练习模式使用正常的 `scene_gameplay` 判定场景。少数依赖不可逆时间线的特殊演出在跳转后可能无法完整重放。普通模式没有这项行为变化。

## 反馈

请在 [Issues](../../issues) 中附上游戏版本、是否使用了 Steam 文件验证、安装器日志中的错误信息和复现步骤。不要上传 `data.win`、游戏存档、EXE、音乐或视频文件。

## 许可证

本项目代码和脚本使用 MIT License。补丁针对的游戏资源仍归原版权持有人所有，详见 [LICENSE](LICENSE) 和 [NOTICE.md](NOTICE.md)。
