# ozhtty —— Linux 内核中文 TTY 本地化

**ozhtty**（oqing + zh + tty）为自研中文 TTY 支持补丁内核：让内核启动日志与字符终端
真正显示中文，同时不污染日志管道、不牺牲安全性。

- 内核锚定 [kernel.org 原版 6.18.71 LTS](https://kernel.org/)（6.18 分支维护至 2028-12），不背发行版私有补丁
- qemu 端到端验证通过：**帧缓冲屏幕中文 / 串口日志全英文**，运行时可切换
- 实体机验证通过：Ventoy 启动测试 ISO，在真实硬件上显示中文内核日志
- 克隆后一条命令出可启动的测试 ISO（见「快速开始」）

> **⚠️ AI 辅助生成声明 / AI-Assisted Disclaimer**
>
> 本项目的代码与文档**由 AI 辅助生成**，**未经人工逐项审核**，也**未经实体机等
> 实际环境充分检测**（目前仅通过 qemu 虚拟环境初步验证）。
>
> 内核级代码存在导致系统不稳定、无法启动甚至数据丢失的风险。本项目仅供
> 学习与研究参考，**请勿用于生产环境**。使用即表示你了解上述风险并自行承担。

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
- [x] 字形缺失兜底（扩展区字符显示占位块）
- [ ] systemd/locale 全链路验证
- [ ] deb 安装路线的实体机桌面验证（触摸板）

## 仓库结构

```
build.sh                   一键构建（补丁 → 内核 → 翻译模块 → 测试 ISO）
ozhtty/                    项目文档
├── ozhtty中文TTY汉化技术文档_V1.2.md   技术规格书
└── guifan.md              开发规范
source/                     源码根（详见 source/README.md）
├── kernel/patches/        内核补丁：cjktty 显示层 + KIF 翻译框架（6.18）
├── kernel/configs/        内核 config 片段
├── i18n/                  翻译模块（LKM）、PO 翻译表、生成器与单元测试
├── fonts/                 字体（16x16/32x32 点阵、回退方案）
├── scripts/               补丁应用、测试 ISO、deb 打包、qemu 验证脚本
└── docs/                  术语表等开发文档
```

## 快速开始

本仓库和 cjktty-patches 一样只放补丁与脚本，**内核源码请自行下载**。

```bash
git clone https://github.com/oqing-linux/ozhtty.git && cd ozhtty

# 依赖（Debian/Ubuntu；其他发行版装同名包）
sudo apt install build-essential bc libncurses-dev libelf-dev libssl-dev \
    flex bison libudev-dev dwarves zstd cpio kmod rsync patch \
    busybox-static genisoimage mtools grub-pc-bin grub-efi-amd64-bin

# 1. 自行下载 kernel.org 原版 6.18.71 并校验、解包
wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.18.71.tar.xz
echo "d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536  linux-6.18.71.tar.xz" | sha256sum -c
tar xf linux-6.18.71.tar.xz -C source/kernel/tree/

# 2. 一条命令：打补丁 → 配置 → 编译内核 → 翻译模块 → 测试 ISO
./build.sh
```

产物 `source/kernel/tree/ozhtty-6.18.71-ttytest.iso`：拷进 Ventoy U 盘即可在实体机
启动，不动硬盘，进入带中文内核日志的 busybox 测试 shell。

其他目标：

| 命令 | 产物 |
|---|---|
| `./build.sh test` | 翻译匹配器单元测试（不需要内核源码） |
| `./build.sh deb` | `linux-image/headers/libc-dev` 三个 deb（独立版本名 `-ozhtty`） |
| `./build.sh kernel` | 只编译内核 |
| `source/scripts/qemu-iso-test.sh [bios\|uefi]` | 无头启动 ISO 做冒烟验证（需 qemu + socat） |

`./build.sh` 不会替你下载任何东西：源码树不在默认位置时直接报错并提示上面的步骤。
选项：`JOBS=N` 并行度、`TREE=DIR` 源码树位置、`OUT=DIR` 产物目录。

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

```bash
sudo dpkg -i linux-image-6.18.71-ozhtty_*.deb   # 独立版本名，不覆盖发行版内核
# GRUB 选 6.18.71-ozhtty，在 linux 行末追加： ozhtty.lang=zh_CN
```

- 测试内核独立命名（`-ozhtty`），原内核保留为 GRUB 回退项
- 串口/SSH 侧 `dmesg` 仍为英文，日志环形缓冲区不被翻译污染
- NVIDIA 专有驱动暂不可用（nouveau/simpledrm 兜底基础显示）

## 许可

- 内核补丁随内核：**GPL-2.0**
- 32x32 字体数据采用 GPL-2.0 文件头；16x16 基于 GNU Unifont（GPL-2.0+ /
  SIL OFL 1.1 双许可）
