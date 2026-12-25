# souce —— ozhtty 源码根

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
| 6.12 | 历史基线 | 老素材仍归档于 `WORK/BUILD/kernel-cjktty-archive/`，只读参考 |

## 内核树状态

`kernel/tree/linux-6.18.71/` 为 **kernel.org 原版源码树**（2026-12-25 解包）：

- 来源 `sourcepkg/linux-6.18.71.tar.xz`（用户下载，SHA256 与 kernel.org
  `sha256sums.asc` 比对一致：`d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536`）
- 已施加 KIF 补丁（`0002` + `0003`），`kernel/printk/`、`drivers/tty/vt/` 编译通过
- 重置回基线：删除该目录后重新解包
  `cd kernel/tree && tar xf sourcepkg/linux-6.18.71.tar.xz`

## KIF 补丁（`kernel/patches/kif/6.18/`）

| 文件 | 内容 |
|------|------|
| `0002-kif-hook.patch` | printk.c / nbcon.c 挂钩调用、`ozhtty-kif.h`、`ozhtty-kif.c`、`Makefile`、vt.c 导出 `vt_console_device` |
| `0003-kif-config.patch` | `CONFIG_OZHTTY_KIF`（init/Kconfig）、`ozhtty.lang=` 参数文档、MAINTAINERS |
| `ozhtty-kif.h` / `ozhtty-kif.c` | 新文件的规范源码（编辑源，补丁为生成物） |

应用方式：

```bash
cd kernel/tree/linux-6.18.71
patch -p1 < ../../patches/kif/6.18/0002-kif-hook.patch
patch -p1 < ../../patches/kif/6.18/0003-kif-config.patch
```

接口约定（版本可移植性最小面）：

- `ozhtty_kif_register()/unregister()`（EXPORT_SYMBOL_GPL）：模块注册翻译回调
- `ozhtty_kif_console_translate()`：由 printk/nbcon 在格式化后、写 console 前调用
- 语言开关：启动参数 `ozhtty.lang=zh_CN`，运行时 `/proc/sys/kernel/ozhtty_lang`
- 强制跳过：panic/oops、extended（kmsg/msgid）console、串口/netconsole、nbcon atomic 路径

## CJKTTY 显示层补丁（`kernel/patches/cjktty/6.18/`）

上游 gentoo-zh/cjktty-patches 明确支持 6.18.71（SUPPORTED.md 标注测试通过），采用拆分式补丁。

| 顺序 | 文件 | 大小 | 来源 / 作用 |
|---:|---|---:|---|
| 1 | `cjktty-font-unifont-18.0.01.patch` | 12.4 MB | 上游根目录；16x16 字体数据（Unifont 18.0.01），并创建空的 `font_cjk_32x32.h` |
| 2 | `cjktty-code-6.18.63.patch` | 30 KB | 上游 `v6.x/`；VT/fbcon CJK 渲染、选区、旋转适配，新增 `FONT_CJK*` Kconfig |
| 3 | `cjktty-add-cjk32x32-font-data.patch` | 44.7 MB | 32x32 字体数据；采用 GPL-2.0 文件头旧版（来自 WORK 归档，与 WORK README 记录哈希一致；上游现为 OFL-1.1，避免 GPL 内核混入 OFL 数据） |
| 4 | `ozhtty-cjktty-font-header-bidi-fix.patch` | 2 KB | ozhtty 增补：去掉两个字体头注释里 4 个原始双向控制字符（U+200E 等），修复 GCC 15 `-Wbidi-chars` + `CONFIG_WERROR=y` 下的编译失败；仅改注释，不改字形数据 |

补充说明：

- 上游代码补丁基于 6.18.63 生成，在 6.18.71 上以 `--fuzz=0` 应用成功（仅行偏移：vt.c +2、fbcon.c +29 行等，无 reject）
- 字体头补丁应用后已用 SHA256 校验（见上文 `kernel/patches/README` 与 WORK 记录）：`afb193cf…` / `c648ff21…`
- 配置项：`CONFIG_FONT_CJK_16x16=y`、`CONFIG_FONT_CJK_32x32=y`（依赖 `FRAMEBUFFER_CONSOLE && VT_CONSOLE`），片段见 `kernel/configs/ozhtty.config`

## 一键应用补丁集

```bash
# 需从干净的 kernel.org 6.18.71 树开始
souce/scripts/apply-kernel-patches.sh souce/kernel/tree/linux-6.18.71
```

脚本按「字体 16x16 → cjktty 代码 → 字体 32x32 → bidi 注释修复 → KIF hook → KIF config」顺序应用，
全部 `--fuzz=0 --batch --forward`。

## 构建环境备注（宿主缺依赖时）

宿主未装 `flex` / `bison` / `m4` / `libelf-dev`，目前从 WORK 的 mkosi 构建根借用
（只读，不改 WORK）：

```bash
BR=/home/z00/WORK/BUILD/cjktty-6.12.122/buildroot/out/buildroot
export PATH=/tmp/ozhtty-tools:$PATH         # 软链 flex/bison/m4
export BISON_PKGDATADIR=$BR/usr/share/bison M4=/tmp/ozhtty-tools/m4
export CPATH=/tmp/ozhtty-tools/include      # gelf.h/libelf.h 拷贝
export LIBRARY_PATH=/tmp/ozhtty-tools/lib LD_LIBRARY_PATH=/tmp/ozhtty-tools/lib
```

模块构建（树外，需先在内核树 `make defconfig` + `CONFIG_OZHTTY_KIF=y` + `make modules_prepare`）：

```bash
cd i18n/src && make KBUILD_MODPOST_WARN=1   # 内核未完整构建时加 KBUILD_MODPOST_WARN
```

## 待办

- [x] KIF 挂钩补丁 0002/0003 + 翻译模块骨架 + 占位符校验脚本（阶段一）
- [x] cjktty 6.18.71 显示层补丁放入 `kernel/patches/cjktty/6.18/` 并合入补丁集
- [ ] 完整内核构建 + qemu 运行时验证（文档阶段一第 4 步）
- [ ] 7.3 源码树与补丁（预留）
