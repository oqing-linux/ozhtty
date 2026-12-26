# source —— ozhtty 源码根

## 快速开始

与 cjktty-patches 相同的用法：仓库只含补丁，内核原包自行下载。

```bash
wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.18.71.tar.xz
echo "d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536  linux-6.18.71.tar.xz" | sha256sum -c
tar xf linux-6.18.71.tar.xz -C kernel/tree/
../../build.sh            # 打补丁 → 配置 → 编译内核 → 翻译模块 → 测试 ISO
```

依赖见下文「构建环境」。`../../build.sh deb` 另出 `.deb` 安装包；`../../build.sh test`
只跑匹配器单元测试（不需要内核源码）。

## 目录职责

| 目录 | 职责 |
|------|------|
| `kernel/patches/cjktty/<版本>/` | CJKTTY 显示层补丁（帧缓冲中文渲染） |
| `kernel/patches/kif/<版本>/` | KIF 翻译框架：printk 控制台输出路径挂钩点补丁 |
| `kernel/tree/<版本>/` | 解包的内核源码树（git-ignored，构建/打补丁用） |
| `kernel/tree/sourcepkg/` | 上游源码包原件（tarball / `.dsc` 等，git-ignored） |
| `kernel/configs/` | 内核 config 片段（`CONFIG_OZHTTY_KIF`、`CONFIG_FONT_CJK_*` 等） |
| `i18n/src/` | `ozhtty-i18n` 翻译模块（LKM）源码 |
| `i18n/po/` | 翻译表（PO/JSON，英文原串 → 中文） |
| `i18n/tools/` | 翻译表占位符静态校验脚本（构建时强制） |
| `fonts/cjktty/` | 16x16/32x32 点阵字库（含许可证说明） |
| `fonts/fallback/` | Plan B：层峦同音归并 PSF2 字体 |
| `scripts/` | 构建/打包/校验脚本 |
| `docs/` | 开发文档（kernel-changes、术语表等） |

## 版本锚定

| 版本 | 角色 | 说明 |
|------|------|------|
| **6.18.71** | **主锚点（kernel.org 原版）** | 2026-12-23 发布，6.18 LTS 分支（维护至 2028-12），含 CVE-2026-98432 等修复；不再背负 Debian 私有补丁（Debian 官方不维护 6.18.y） |
| 6.18.15 | 历史基线（已淘汰） | 原 Debian trixie-backports 源码包，落后 56 个点版本，仅 sourcepkg 留档 |
| 7.3 | 预留跟踪 | 2026 LTS（至 2028-10）；cjktty 7.x 补丁尚新，待成熟后迁移 |

## 内核树状态

`kernel/tree/linux-6.18.71/` 为 **kernel.org 原版源码树**（2026-12-25 解包）：

- 来源 kernel.org `linux-6.18.71.tar.xz`（自行下载，SHA256 与官方 `sha256sums.asc` 一致：
  `d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536`）
- 已施加全套补丁（cjktty 显示层 + KIF + 内置表 + console-printk UTF-8），完整编译
  bzImage 并在 qemu / 实体机验证（见下文）
- 重置回基线：删除该目录后重新解包原包，再执行 `./build.sh patch`

## KIF 补丁（`kernel/patches/kif/6.18/`）

| 文件 | 内容 |
|------|------|
| `0002-kif-hook.patch` | printk.c / nbcon.c 挂钩调用、`ozhtty-kif.h`、`ozhtty-kif.c`（含内置表默认 ops）、`Makefile`、vt.c 导出 `vt_console_device` |
| `0003-kif-config.patch` | `CONFIG_OZHTTY_KIF` + `CONFIG_OZHTTY_KIF_BUILTIN`（init/Kconfig）、`ozhtty.lang=` 参数文档、MAINTAINERS |
| `0004-kif-builtin.patch` | `kernel/printk/ozhtty-kif-builtin.c`（include 生成的表）+ Makefile 条目 |
| `ozhtty-kif.h` / `ozhtty-kif.c` / `ozhtty-kif-builtin.c` | 新文件的规范源码（编辑源，补丁为生成物；由 `0002`/`0004` 生成） |

翻译表两种模式（文档 4.2.2）：

- **编译内置模式**（`CONFIG_OZHTTY_KIF_BUILTIN=y`，默认 y）：核心 100 条表编进内核只读数据，
  `ozhtty.lang=zh_CN` 下**开机第一条控制台日志起即生效**（`parse_args` 早于 `console_init`
  的回放）
- **可加载模块模式**：`ozhtty_i18n.ko` 注册后覆盖内置表，翻译更新无需重编译内核；
  卸载后回退到内置表

接口约定（版本可移植性最小面）：

- `ozhtty_kif_register()/unregister()`（EXPORT_SYMBOL_GPL）：模块注册翻译回调
- `ozhtty_kif_console_translate()`：由 printk/nbcon 在格式化后、写 console 前调用
- 语言开关：启动参数 `ozhtty.lang=zh_CN`，运行时 `/proc/sys/kernel/ozhtty_lang`
- 强制跳过：panic（`panic_in_progress()`）、oops（`oops_in_progress`）、中断上下文
  （`in_interrupt()`）、extended（kmsg/msgid）console、串口/netconsole、nbcon atomic 路径
- 终端能力检测：内核未编入 CJK 字体（`CONFIG_FONT_CJK_16x16/32x32` 均无）时全局禁用翻译
- 翻译输出做 UTF-8 合法性校验，非法则回退英文（文档 5.1）

## CJKTTY 显示层补丁（`kernel/patches/cjktty/6.18/`）

上游 gentoo-zh/cjktty-patches 明确支持 6.18.71（SUPPORTED.md 标注测试通过），采用拆分式补丁。

| 顺序 | 文件 | 大小 | 来源 / 作用 |
|---:|---|---:|---|
| 1 | `cjktty-font-unifont-18.0.01.patch` | 12.4 MB | 上游根目录；16x16 字体数据（Unifont 18.0.01），并创建空的 `font_cjk_32x32.h` |
| 2 | `cjktty-code-6.18.63.patch` | 30 KB | 上游 `v6.x/`；VT/fbcon CJK 渲染、选区、旋转适配，新增 `FONT_CJK*` Kconfig |
| 3 | `cjktty-add-cjk32x32-font-data.patch` | 44.7 MB | 32x32 字体数据；采用 GPL-2.0 文件头旧版（上游现为 OFL-1.1，避免 GPL 内核混入 OFL 数据） |
| 4 | `ozhtty-cjktty-font-header-bidi-fix.patch` | 2 KB | ozhtty 增补：去掉两个字体头注释里 4 个原始双向控制字符（U+200E 等），修复 GCC 15 `-Wbidi-chars` + `CONFIG_WERROR=y` 下的编译失败；仅改注释，不改字形数据 |
| 5 | `ozhtty-console-printk-utf8.patch` | 5 KB | ozhtty 增补：`vt_console_print` 增加 UTF-8 解码，按 CJKTTY 单元表示写宽字符（首格 0xff / 次格 0xfe + Unicode 影子数组 `vc_uni_lines`）。**上游 cjktty 只改造了用户态 tty 写入路径，未处理 printk 控制台输出**，没有此补丁中文翻译在屏幕上会逐字节乱码 |

补充说明：

- 上游代码补丁基于 6.18.63 生成，在 6.18.71 上以 `--fuzz=0` 应用成功（仅行偏移：vt.c +2、fbcon.c +29 行等，无 reject）
- 字体头补丁应用后的 SHA256（回归核对用）：`afb193cf…` / `c648ff21…`
- 配置项：`CONFIG_FONT_CJK_16x16=y`、`CONFIG_FONT_CJK_32x32=y`（依赖 `FRAMEBUFFER_CONSOLE && VT_CONSOLE`），片段见 `kernel/configs/ozhtty.config`

## 一键应用补丁集

```bash
# 需从干净的 kernel.org 6.18.71 树开始
source/scripts/apply-kernel-patches.sh source/kernel/tree/linux-6.18.71
```

脚本按「字体 16x16 → cjktty 代码 → 字体 32x32 → bidi 注释修复 → KIF hook →
KIF config → KIF builtin → console-printk UTF-8」顺序应用，全部 `--fuzz=0 --batch --forward`，
最后把生成的 `i18n/src/ozhtty_i18n_table.inc` 复制到 `kernel/printk/ozhtty-i18n-table.inc`。

## 翻译表（阶段二进行中 · 387 条）

- 术语表：`docs/terminology.md`（术语表先行，文档第 12 章）
- 翻译目录：`i18n/po/ozhtty-zh_CN.po` —— 100 条，msgid 为内核原始格式模板（含 `%lu` 等），
  条目取自 6.18.71 qemu 真实启动日志；每条带 `#. src: file:line`
- 生成器：`i18n/tools/gen-table.py` 把校验后的 PO 编成 `i18n/src/ozhtty_i18n_table.inc`：
  - 匹配对象是**已格式化**的 printk 文本（`vprintk_store` 用 `printk_sprint` 先完成 vsnprintf），
    故运行时按模板捕获占位符的格式化值，再按中文模板重排填入（支持 `%N$` 编号重排）
  - 首字面量字节分桶索引（256 桶）+ 以占位符开头的模板（如 `%s hash table entries`）走通用表
  - 匹配前仅剥离 `[timestamp]` 后的单个分隔空格，消息自身前导缩进保留（如缩进 2 空的条目）
  - 逐条回退英文；输出超过 512 字节或缓冲区不足时保持原英文
- 校验关卡：`i18n/tools/check-placeholders.py`（数量/类型/顺序、长度修饰符、`*` 宽度、`%N$` 重排）
- 单元测试：`i18n/tools/test_table.c`（42 项：数字捕获、字符串锚定、编号重排、无匹配回退、
  容量保护，含 7 项 UTF-8 用例；构建闸门另校验指针扩展（%p 后跟字母）与重复 msgid）

```bash
make -C source/i18n/src table   # 校验 PO + 重新生成 ozhtty_i18n_table.inc
make -C source/i18n/src test    # 用户态匹配器单元测试
```

## qemu 运行时验证（2026-12-25，文档阶段一第 4 步）

配置：x86_64 defconfig + `configs/ozhtty.config`（`DRM_VIRTIO_GPU`、`FRAMEBUFFER_CONSOLE`、
`FONTS`、`FONT_CJK_16x16/32x32`、`OZHTTY_KIF`、`OZHTTY_KIF_BUILTIN`），`qemu -device virtio-vga`：

| 启动参数 | fbcon 屏幕（screendump 人工核对） | 串口 ttyS0 日志 |
|---|---|---|
| `console=tty0 console=ttyS0 ozhtty.lang=zh_CN panic=0` | **中文**（如「usbcore: 已注册新的接口驱动 usblp」「md: 正在自动检测 RAID 阵列」「clocksource: 已切换到时钟源 tsc」等） | **全英文**（0 个中文字符，日志环形缓冲区未被污染） |
| `console=tty0 console=ttyS0 panic=0`（无 `ozhtty.lang`） | 全英文（默认按需启用，文档 1.2） | 全英文 |

注：英文原串未在 100 条表中的消息保持英文（如 `cfg80211`、`/dev/root` 等），属预期回退。

### 运行时切换与 LKM 联动（2026-12-25，qemu + busybox initramfs）

最小 initramfs 挂载 proc/sys/devtmpfs 后依次触发（`/dev/kmsg` 注入 `Command line: ...`）：

| 步骤 | 操作 | 屏幕结果 |
|---|---|---|
| T1 | 启动带 `ozhtty.lang=zh_CN`，`cat /proc/sys/kernel/ozhtty_lang` = 1 | `命令行：zh-1`（内置表） |
| T2 | `echo 0 > /proc/sys/kernel/ozhtty_lang`，读回 0 | `Command line: off-en`（英文，关闭生效） |
| T3 | `echo 1 > /proc/sys/kernel/ozhtty_lang`，读回 1 | `命令行：zh-2`（重新启用） |
| T4 | `insmod ozhtty_i18n.ko`（日志 registered 99 entries） | `命令行：zh-lkm`（模块表接管） |
| T5 | `rmmod ozhtty_i18n`（日志 unregistered） | `命令行：zh-after-unload`（回退内置表） |

串口 ttyS0 全程英文（含 panic/栈回溯），验证“帧缓冲中文、日志英文”。
提示：qemu 默认 virtio-gpu 的 fbcon 延迟刷屏在 panic 后不再更新主机画面，
panic 强制英文以串口日志为准（面板停在 T5），属 qemu 显示刷新限制。

## 实体机测试（2026-12-25 起）

qemu 锚定 config 缺少真机必备驱动，`kernel/configs/ozhtty.config` 已补充：

- `NVME_CORE` / `BLK_DEV_NVME` =y（NVMe 固态挂根）
- `DRM_SIMPLEDRM` / `FB_SIMPLE` =y（UEFI GOP 早期帧缓冲，GPU 驱动加载前先出 fbcon）
- `DRM_AMDGPU` / `DRM_NOUVEAU` =m（AMD/NVIDIA 显卡，走发行版 initramfs）
- Intel i915 已是 defconfig `=y`

打包（宿主无 debhelper 时的可行路径，见 `source/scripts/package-deb.sh`）：

```bash
make -C source/kernel/tree/linux-6.18.71 -j6 bindeb-pkg LOCALVERSION=-ozhtty DPKG_FLAGS=-d \
	|| { make -C source/kernel/tree/linux-6.18.71 debian LOCALVERSION=-ozhtty && \
	     source/scripts/package-deb.sh source/kernel/tree/linux-6.18.71; }
# bindeb-pkg 需要 debhelper（dh_*），缺失时退化为 debian/ 元数据生成 + 手工打包
# 产物在 source/kernel/tree/*.deb（内核名 linux-image-6.18.71-ozhtty）
```

首次打包实测：`bindeb-pkg` 因缺 debhelper 产出空包，改用
`make debian` + `package-deb.sh` 成功产出 image/headers/libc-dev 三个 deb。
qemu 冒烟测试通过（屏幕中文、串口英文）。

安装与启动（用户自行执行，保留原内核作为回退）：

```bash
sudo dpkg -i source/kernel/tree/linux-image-6.18.71-ozhtty*.deb
# initramfs 由发行版钩子自动生成；开机在 GRUB 选 "6.18.71-ozhtty"，
# 编辑启动项在 linux 行末尾追加： ozhtty.lang=zh_CN
```

验证清单：开机日志中文（内置表即刻生效）、串口/SSH（dmesg 远程）仍英文、
`cat /proc/sys/kernel/ozhtty_lang` 为 1、`echo 0 >` 后新日志回英文。
风险提示：测试内核独立命名（-ozhtty），不覆盖发行版内核；如黑屏可从 GRUB
回退原内核；旧 NVIDIA 专有驱动不可用（nouveau 为模块兜底，或用 simpledrm 基础显示）。

## 实体机 TTY 测试 ISO（Ventoy 引导，2026-12-26）

不动硬盘的实体机测试路径：`source/scripts/build-test-iso.sh` 产出混合引导 ISO
（内核 + busybox 静态 initramfs，含 ozhtty_i18n.ko）：

```bash
source/scripts/build-test-iso.sh source/kernel/tree/linux-6.18.71 \
	source/kernel/tree/ozhtty-6.18.71-ttytest.iso
```

- BIOS 引导：GRUB cdboot 核心从 ISO9660 加载（isohybrid 只认 isolinux 签名，
  GRUB ISO 跳过，Ventoy 以映射 CD 方式引导不受影响）
- UEFI 引导：`grub-mkstandalone` 把内核+initramfs+配置**全部内嵌**进
  bootx64.efi，放进 El Torito EFI FAT 镜像，自包含无需文件系统搜索
- 依赖：busybox-static、genisoimage、mtools、grub-pc-bin、grub-efi-amd64-bin
- 使用：ISO 拷进 Ventoy U 盘根目录 → 启动选中即可；GRUB 菜单两项
  （默认 5s 进「中文TTY测试」，第二项为无翻译英文对照）

qemu 验证（BIOS + OVMF UEFI 双模式均通过）：屏幕中文内核日志与中文
busybox 横幅、shell 可用、串口 0 中文字符。实机测试要点：TigerLake i915
显示 + cjktty 渲染、翻译生效、键盘输入、NVMe/触摸板（ELAN i2c-hid，
驱动已编内置）枚举是否正常；initramfs 为内存盘，不写硬盘。

真机驱动补齐（2026-12-25 诊断，已进入 `kernel/configs/ozhtty.config`）：
触摸板三件套（I2C_DESIGNWARE——注意需先开 CORE，且依赖 COMMON_CLK——
MFD_INTEL_LPSS、I2C_HID_ACPI + HID_MULTITOUCH）、USER_NS（systemd 沙箱）、
NF_TABLES（docker/iptables-nft）、ASUS_WMI/WIRELESS/INTEL_HID_EVENT。

## 构建环境

完整依赖（Debian/Ubuntu 包名，其他发行版装同名包）：

| 用途 | 包 |
|---|---|
| 编译内核 | `build-essential bc libncurses-dev libelf-dev libssl-dev flex bison libudev-dev dwarves zstd cpio kmod rsync` |
| 测试 ISO | `busybox-static genisoimage mtools grub-pc-bin grub-efi-amd64-bin` |
| deb 打包 | `dpkg-dev` |
| qemu 验证 | `qemu-system-x86 ovmf socat` |

另需 `patch` 与 `xz`（解包内核）。`./build.sh` 每一步都会先检查所需命令，缺什么直接报名字。

翻译模块（`i18n/src`）始终树外构建，依赖已配置好的内核树
（`./build.sh config` 即可，完整内核未编完时加 `KBUILD_MODPOST_WARN=1`）：

```bash
./build.sh lkm            # 或 make -C source/i18n/src
```

## 阶段二进展（2026-12-25）

- 翻译表：386 条（批次一 +156 条：启动日志剩余模板、挂载/文件系统、USB、报错路径；
  批次二 +28 条：USB 存储/SCSI 磁盘、网卡链路状态、挂起/关机/OOM、init 执行失败、模块加载等运行时消息；
  批次三错误专项 +58 条：触摸板 i2c-hid、NVMe 超时/重置、USB 枚举失败、ext4/XFS/FAT 严重错误、
  NFS 无响应、GPU HANG、i8042、电源挂起失败等 A 级告警；另 29 处全角冒号统一为半角；
  批次四错误专项二 +46 条：块层 I/O 错误行、i915 GPU 重置/固件/FIFO 下溢、SCSI sd 运行时错误、
  ATA 链路重置、md/raid 阵列故障、e1000e/r8169 网卡故障）；
  翻译范围按文档 12.1「状态感知优先」分级执行：A 必翻 / B 里程碑 / C 保持英文
- 强制英文（文档 5.2）：panic、Oops（`oops_in_progress`）、硬中断/软中断/NMI
  （`in_interrupt()`）、`CONFIG_FONT_CJK*` 缺失、串口/netconsole/extended console、
  nbcon atomic 路径
- 多级乱码回退（文档 5.1）：终端能力检测（CJK 字体编译期判定）+ 翻译输出 UTF-8
  合法性校验（`ozhtty_utf8_valid`，非法即回退英文）；字形缺失兜底实测（ISO 注入
  生僻字观察行）：BMP 内字形正常渲染，扩展区字显示占位块，属预期兜底
- 运行时切换与 LKM 回退：见上文 qemu initramfs 验证

## 待办

- [x] KIF 挂钩补丁 0002/0003 + 翻译模块骨架 + 占位符校验脚本（阶段一）
- [x] cjktty 6.18.71 显示层补丁放入 `kernel/patches/cjktty/6.18/` 并合入补丁集
- [x] 内置翻译表模式（`CONFIG_OZHTTY_KIF_BUILTIN`）+ `vt_console_print` UTF-8 解码
- [x] 100 条启动翻译 + 生成器 + 单元测试 + qemu 验证（阶段一完成）
- [x] 时间戳前缀剥离只移除单个分隔空格，保留消息自身缩进（修复 `  No soundcards found.` 等条目）
- [x] `/proc/sys/kernel/ozhtty_lang` 运行时切换 + LKM 加载/卸载回退联动验证（qemu initramfs）
- [x] 阶段二：强制英文关键场景 + 输出 UTF-8 合法性校验（py 33/33 单测通过）
- [x] 阶段二批次一：+156 条（启动/挂载/USB/报错），启动日志翻译命中率 39% → 79%
- [x] 阶段二批次二：+28 条运行时消息（USB 存储/SCSI、网卡链路、挂起/关机/OOM、init 失败、模块加载），
      initramfs qemu 实测「加载树外模块」等译文上屏
- [x] 合并去重（2026-12-26）：删除 2 对完全重复条目（CPU topo / printk buffer，
      批次一二标点风格不一致所致），284 → 282 条；SMBIOS/USB 形近模板经 C 匹配器
      验证全部存活（占位符数量不同对应不同实机输出）
- [x] 阶段二批次三（错误专项，2026-12-26）：+58 条 A 级告警（触摸板 i2c-hid、NVMe 超时/重置、
      USB 枚举失败、ext4/XFS/FAT 严重错误、NFS 无响应、GPU HANG、i8042、电源挂起失败），
      282 → 340 条；29 处全角冒号统一半角；「翻译价值分级」策略入术语表 + 技术文档 12.1
- [x] 阶段二批次四（错误专项二，2026-12-26）：+46 条（块层 I/O 错误行、i915 GPU 重置/固件/
      FIFO 下沉、SCSI sd 运行时错误、ATA 链路重置、md/raid 阵列故障、e1000e/r8169 网卡故障），
      340 → 386 条（295 桶 + 61 通用表）；修复 3 处格式漂移（Buffer I/O %pg、GPU HANG 前缀、
      md/raid1 跨行记录每行带时间戳——模板用 %s 透传）；单测 42/42；ISO 注入回归清单
      qemu 实测全中文上屏；启动日志命中率重测 81%（365 行命中 298，剩余为 C 级过程细节）
- [ ] 阶段二批次五：按实机测试发现补漏（不设固定条数；「关键消息覆盖」完成口径）
- [ ] 阶段二：systemd / locale 全链路中文显示验证
- [ ] 阶段二：物理机兼容性测试（deb 路线，Plasma 桌面触摸板终局验证）
- [ ] 7.3 源码树与补丁（预留）
