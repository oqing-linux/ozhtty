# ozhtty —— Linux 内核中文 TTY 本地化

**ozhtty**（oqing + zh + tty）为自研中文 TTY 支持补丁内核：让内核启动日志与字符终端
真正显示中文，同时不污染日志管道、不牺牲安全性。

- 内核锚定 [kernel.org 原版 6.18.71 LTS](https://kernel.org/)（6.18 分支维护至 2028-12），不背发行版私有补丁
- qemu 端到端验证通过：**帧缓冲屏幕中文 / 串口日志全英文**，运行时可切换
- 实体机测试进行中（详见下文「当前状态」）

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
- [x] 翻译表批次一/二：**284 条**，qemu 启动日志翻译命中率 **~79%**
      （剩余为 ACPI 表转储、panic 回溯等按策略保留英文的内容）
- [ ] 翻译表批次三~四：扩展至 500 条
- [ ] 字形缺失兜底、systemd/locale 全链路验证
- [ ] 实体机兼容性测试（NVMe/simpledrm/LUKS 等驱动已适配，触摸板等
      defconfig 缺口修复中）

## 仓库结构

```
ozhtty/                    项目文档
├── ozhtty中文TTY汉化技术文档_V1.2.md   技术规格书
└── guifan.md              开发规范
souce/                     源码根（详见 souce/README.md）
├── kernel/patches/        内核补丁：cjktty 显示层 + KIF 翻译框架（6.18）
├── kernel/configs/        内核 config 片段
├── i18n/                  翻译模块（LKM）、PO 翻译表、生成器与单元测试
├── fonts/                 字体（16x16/32x32 点阵、回退方案）
├── scripts/               补丁一键应用、deb 打包脚本
└── docs/                  术语表等开发文档
```

## 开发者上手

```bash
# 1. 从干净的 kernel.org 6.18.71 树开始，一键应用全套补丁
souce/scripts/apply-kernel-patches.sh souce/kernel/tree/linux-6.18.71

# 2. 合并 config 片段（CJK 字体、OZHTTY_KIF 等）
./scripts/kconfig/merge_config.sh -m .config souce/kernel/configs/ozhtty.config
make olddefconfig && make -j

# 3. 翻译表工作流（改 souce/i18n/po/ozhtty-zh_CN.po 后）
make -C souce/i18n/src table   # 占位符校验 + 重新生成内置表
make -C souce/i18n/src test    # 匹配器单元测试

# 4. qemu 验证：console=tty0 看中文屏幕，console=ttyS0 对照英文日志
```

构建环境依赖与实体机 deb 打包等细节见 [souce/README.md](souce/README.md)。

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
