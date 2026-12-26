# ozhtty —— Linux 内核中文 TTY 本地化

**中文** | [English](README.en.md)

**ozhtty**（oqing + zh + tty）是基于 CJKTTY 补丁的中文 TTY 内核补丁项目：显示层沿用
CJKTTY，翻译层自研——让内核启动日志与字符终端真正显示中文，同时不污染日志管道、
不牺牲安全性。

> **基于 CJKTTY 补丁**：中文显示层——帧缓冲控制台（VT/fbcon）的中文渲染与 16x16 / 32x32
> 点阵字体——直接取自上游 [gentoo-zh/cjktty-patches](https://github.com/gentoo-zh/cjktty-patches)，
> 本项目是在它之上做加法。ozhtty 新增的是两样：内核 printk 输出的中文渲染（上游只处理了
> 用户态 tty 写入）和自研的内核日志翻译框架（KIF）。补丁明细见文末「致谢」。

- 主锚点 [kernel.org 原版 6.18.71 LTS](https://kernel.org/)（6.18 分支维护至 2028-12），不背发行版私有补丁
- 补丁集按内核系列组织，同时支持 **6.12.x / 6.18.x / 7.3.x**（脚本从源码树自动识别版本并选补丁清单）
- qemu 端到端验证通过：**帧缓冲屏幕中文 / 串口日志全英文**，运行时可切换
- 实体机验证通过：Ventoy 启动测试 ISO，在真实硬件上显示中文内核日志（一台笔记本，见「当前状态」）
- 克隆后一条命令出可启动的测试 ISO（见「快速开始」）

## 效果预览

qemu 虚拟机截图（实体机照片待补）：

| 启动过程中的内核日志 | 测试环境 shell（横幅 + 常用命令） |
|---|---|
| ![启动日志](docs/images/boot-log.png) | ![测试 shell](docs/images/test-shell.png) |

未翻译的行（如 `asus_wmi: ASUS WMI generic driver loaded`）是按策略保留英文的驱动探测细节；
串口与 `dmesg` 里始终是英文原版。

> **⚠️ AI 辅助生成声明 / AI-Assisted Disclaimer**
>
> 本项目的代码与文档**由 AI 辅助生成**，**未经人工逐项审核**，也**未经实体机等
> 实际环境充分检测**（目前仅通过 qemu 验证，实体机只在一台笔记本上跑过测试 ISO）。
>
> 内核级代码存在导致系统不稳定、无法启动甚至数据丢失的风险。本项目仅供
> 学习与研究参考，**请勿用于生产环境**。使用即表示你了解上述风险并自行承担。
>
> 本项目包含大量 AI 生成代码，未经完整人工验证。使用前请阅读
> [DISCLAIMER.md](DISCLAIMER.md)（AI 风险免责声明，中英双语）查看完整风险提示与免责条款。

## 架构：三层解耦

| 层 | 载体 | 解决的问题 |
|---|---|---|
| **CJKTTY 显示层** | 内核补丁（VT/fbcon） | 帧缓冲中文渲染——「能不能显示中文」 |
| **KIF 翻译框架** | printk 挂钩补丁 + 翻译表 | 内核是否输出中文——「说什么语言」 |
| **用户态联动** | locale / systemd | 全链路体验一致（规划中） |

### KIF 翻译框架要点

- **极小挂钩面**：只在 printk 控制台输出路径（`console_emit_next_record` /
  nbcon）调用一个翻译函数，各 callsite 不做任何改动
- **模板匹配器**：6.18 环形缓冲区存的是已格式化文本，运行时按英文模板捕获
  占位符的实际值，再按中文模板重组（支持 `%N$` 编号重排）；首字节 256 桶
  索引，未命中/超容量逐条回退英文
- **编译内置表**（`CONFIG_OZHTTY_KIF_BUILTIN`）：核心表编进内核只读数据，
  `ozhtty.lang=zh_CN` 下开机第一条控制台日志即中文，无需等模块加载
- **安全边界（强制英文）**：panic、Oops、中断上下文、串口/netconsole/
  extended console、nbcon 原子路径一律跳过翻译；输出经 UTF-8 合法性校验，
  非法即回退英文，杜绝乱码进入关键日志

### 运行时控制

```bash
# 启动参数激活（默认英文，按需启用）
ozhtty.lang=zh_CN

# 运行时切换（1=中文，0=英文）
cat /proc/sys/kernel/ozhtty_lang
echo 0 > /proc/sys/kernel/ozhtty_lang

# 翻译更新无需重编内核：可加载模块 ozhtty_i18n.ko 注册后接管内置表，
# 卸载后自动回退
```

## 当前状态（2026-12）

- [x] 阶段一：KIF 挂钩 + 内置表 100 条 + qemu 端到端验证（屏幕中文/串口英文）
- [x] 运行时切换与 LKM 加载/卸载回退联动（qemu initramfs 实测）
- [x] 容错加固：panic/Oops/中断强制英文 + 输出 UTF-8 校验（33/33 单测）
- [x] 翻译表现有 **387 条**，qemu 启动日志翻译命中率 **81%**（按「状态感知优先」
      策略只翻错误告警与系统里程碑，驱动探测细节保持英文；不设条数目标）
- [x] 翻译表批次三/四错误专项：触摸板、NVMe、USB、ext4/XFS、i915、SCSI/ATA、
      md/raid、网卡等故障告警
- [x] 实体机 TTY 测试 ISO（Ventoy 引导）：真实硬件中文日志上屏；
      defconfig 缺失的触摸板/网络命名空间等驱动已补入 config 片段
      （实测范围：**一台**华硕 TigerLake-H 笔记本 + Ventoy，BIOS/UEFI 均可；
      其他机型未测）
- [x] 字形缺失兜底（扩展区字符显示占位块）
- [ ] systemd/locale 全链路验证
- [ ] deb 安装路线的实体机桌面验证（触摸板）

## 仓库结构

```
build.sh                   一键构建（补丁 → 内核 → 翻译模块 → 测试 ISO）
ozhtty/                    技术文档 + 全部内核补丁
├── ozhtty中文TTY汉化技术文档.md        技术规格书
├── series/                各内核系列的补丁应用顺序清单
├── cjktty/                CJKTTY 显示层补丁与字体数据（上游）
└── kif/                   KIF 翻译框架补丁与源码
source/                     源码根（详见 source/README.md）
├── kernel/configs/        内核 config 片段
├── i18n/                  翻译模块（LKM）、PO 翻译表、生成器与单元测试
├── scripts/               补丁应用、测试 ISO、deb 打包、qemu 验证脚本
└── docs/                  术语表
docs/images/               README 截图
```

16x16 / 32x32 点阵字体数据不在独立目录里，随跨版本共用的补丁文件提供
（`ozhtty/cjktty/common/`）；版本相关代码补丁在各版本子目录
（`ozhtty/cjktty/<版本>/`），应用顺序见 `ozhtty/series/<major.minor>`。

## 快速开始

本仓库和 cjktty-patches 一样只放补丁与脚本，**内核源码请自行下载**。

```bash
git clone https://github.com/oqing-linux/ozhtty.git && cd ozhtty

# 依赖（Debian/Ubuntu；其他发行版装同名包）
sudo apt install build-essential bc libncurses-dev libelf-dev libssl-dev \
    flex bison libudev-dev dwarves zstd cpio kmod rsync patch \
    busybox-static genisoimage mtools grub-pc-bin grub-efi-amd64-bin

# 1. 自行下载 kernel.org 原版内核并校验、解包（示例 6.18.71；也支持 6.12.x / 7.3.x，
#    其他版本的 SHA256 见 build.sh 报错提示）
wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.18.71.tar.xz
echo "d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536  linux-6.18.71.tar.xz" | sha256sum -c
tar xf linux-6.18.71.tar.xz -C source/kernel/tree/

# 2. 一条命令：打补丁 → 配置 → 编译内核 → 翻译模块 → 测试 ISO
./build.sh
```

产物 `source/kernel/tree/ozhtty-6.18.71-ttytest.iso`：拷进 Ventoy U 盘即可在实体机
启动，不动硬盘，进入带中文内核日志的 busybox 测试 shell。

> **关于内核配置**：`source/kernel/configs/ozhtty.config` 是在 x86_64 defconfig 基础上、
> 为一台测试机（华硕 TigerLake-H 笔记本）补出来的**最小测试配置**，不是通用发行版内核
> 配置。在其他机器上，触摸板、无线网卡、声卡等驱动很可能缺失。想在自己的机器上日常
> 使用，应以发行版自带的内核配置为底，只合入 ozhtty 相关的几项（`CONFIG_OZHTTY_KIF`、
> `CONFIG_OZHTTY_KIF_BUILTIN`、`CONFIG_FONT_CJK_16x16`、`CONFIG_FRAMEBUFFER_CONSOLE`
> 及其依赖 `CONFIG_DRM_FBDEV_EMULATION`）。

其他目标：

| 命令 | 产物 |
|---|---|
| `./build.sh test` | 翻译匹配器单元测试（不需要内核源码） |
| `./build.sh deb` | `linux-image/headers/libc-dev` 三个 deb（独立版本名 `-ozhtty`） |
| `./build.sh kernel` | 只编译内核 |
| `source/scripts/qemu-iso-test.sh [bios\|uefi]` | 无头启动 ISO 做冒烟验证（需 qemu + socat） |

`./build.sh` 不会替你下载任何东西：源码树不在默认位置时直接报错并提示上面的步骤。
选项：`JOBS=N` 并行度、`TREE=DIR` 源码树位置、`KVER=X.Y.Z` 指定默认树名、`OUT=DIR` 产物目录。
源码树未指定时自动选择 `source/kernel/tree/linux-*` 中版本号最高的树。

> **验证范围**：补丁应用 + 配置 + 完整内核编译（`bzImage`/`vmlinux` + 模块）已在全新解压的
> 6.12.122 与 7.3.11 干净树上实测通过（6.18.71 主树此前已验证）；从全新树一步走到
> 翻译模块 / ISO / deb 的完整链路尚未整套实测。

## 启动后应看到什么

把 ISO 拷进 Ventoy U 盘启动，正常流程是：

1. GRUB 菜单两项：「中文TTY测试」和「英文对照」，5 秒后自动进第一项。
2. 屏幕滚动**中文**内核日志，最后停在中文横幅和 `#` 提示符的 busybox shell。
3. 横幅之后的 失败 / 错误 / 超时 行是**演示注入**，用来验证翻译，不是你的硬件坏了。
4. 整个过程不碰硬盘（内存盘），`reboot` / `poweroff` 可直接重启关机。

不对劲时：

| 现象 | 多半是 |
|---|---|
| 全程英文 | 启动参数没带 `ozhtty.lang=zh_CN`（手动改过 GRUB 命令行时注意是 `=` 不是 `+`） |
| 开头几行是方框，之后正常 | 见下方「已知限制」第 1 条 |
| 一直是方框或乱码 | 显卡帧缓冲没接管，可在 GRUB 选「英文对照」确认是否与翻译无关 |
| 黑屏 | 同上先用「英文对照」排除；仍黑屏则该机型的显示驱动未适配 |

### 已知限制

1. **BIOS 启动的最初几秒汉字显示为方框。**Legacy BIOS 下显卡先处于 VGA 文本模式（80×25），
   这一阶段无法渲染 16×16 点阵汉字；帧缓冲控制台接管后即正常。UEFI 启动从一开始就是
   帧缓冲，没有这个现象。

   ![VGA 文本模式阶段](docs/images/vga-text-mode.png)

2. 只支持 x86_64 的 kernel.org 原版 6.12.x / 6.18.x / 7.3.x（主锚点 6.18.71），其他版本和架构没有补丁。
3. 翻译只覆盖错误告警和系统里程碑（387 条），驱动探测细节保持英文。
4. 扩展区生僻字（`𰻝` 这类）显示为占位块，不在点阵字体范围内。

## 开发者上手

```bash
# 全流程由 build.sh 驱动，分步等价于：
./build.sh patch    # 1. 应用全套补丁
./build.sh config   # 2. defconfig + config 片段

# 3. 翻译表工作流（改 source/i18n/po/ozhtty-zh_CN.po 后）
make -C source/i18n/src table   # 占位符校验 + 重新生成内置表
make -C source/i18n/src test    # 匹配器单元测试

# 4. qemu 验证：console=tty0 看中文屏幕，console=ttyS0 对照英文日志
```

构建环境依赖与实体机 deb 打包等细节见 [source/README.md](source/README.md)。

## 实体机安装（测试版）

> **⚠️ 这条路线尚未在实体机上验证完成。**deb 能打出来、qemu 能启动，但触摸板和桌面
> 在真机上是否可用还没确认（之前定位到的触摸板驱动缺口已补进 config，未复测）。
> 想先看效果请用上面的 Ventoy 测试 ISO。

```bash
sudo dpkg -i linux-image-6.18.71-ozhtty_*.deb   # 独立版本名，不覆盖发行版内核
# GRUB 选 6.18.71-ozhtty，在 linux 行末追加： ozhtty.lang=zh_CN
```

- 测试内核独立命名（`-ozhtty`），原内核保留为 GRUB 回退项
- 串口/SSH 侧 `dmesg` 仍为英文，日志环形缓冲区不被翻译污染
- NVIDIA 专有驱动暂不可用（nouveau/simpledrm 兜底基础显示）

## 致谢

中文显示层基于 [CJKTTY](https://github.com/gentoo-zh/cjktty-patches)（上游仓库
gentoo-zh/cjktty-patches）。`ozhtty/cjktty/common/` 里的 16x16 Unifont
字体与 32x32 字体数据补丁原样应用，`cjktty/6.18/` 的 VT/fbcon 中文渲染代码补丁取自上游
（`cjktty-code-6.18.63.patch`），6.12 / 7.3 的代码补丁按对应版本适配；ozhtty 在其上增补
小补丁（字体头注释清理、`vt_console_print` 的 UTF-8 解码），补丁明细见
[source/README.md](source/README.md)。内核日志翻译框架（KIF）与翻译表为 ozhtty 自研。

## 许可

- 许可证全文见 [LICENSE](LICENSE)
- 内核补丁随内核：**GPL-2.0**
- 32x32 字体数据采用 GPL-2.0 文件头；16x16 基于 GNU Unifont（GPL-2.0+ /
  SIL OFL 1.1 双许可）
- AI 风险免责声明（独立于许可证，不改变许可证赋予的权利义务）：[DISCLAIMER.md](DISCLAIMER.md)，
  中英双语，文档本体以 CC0-1.0 发布
