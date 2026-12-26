# ozhtty 内核日志术语表（zh_CN）

版本：0.2（2026-12-26）
适用：`source/i18n/po/ozhtty-zh_CN.po` 所有 msgid/msgstr 的审校依据
规则来源：ozhtty 技术文档（`ozhtty/ozhtty中文TTY汉化技术文档.md`）第 12 章「翻译审校与社区协作」、12.1「翻译价值分级与选条策略」

## 1. 总则

1. **术语表是唯一译名依据**：新增术语先入表，后翻译；表外术语不得自行生造。
2. **保留英文原则**：硬件/总线/架构缩写与专有名词保留原文（首次出现也不加中文括注，避免日志变长）。
3. **不译代码标识符**：函数名、寄存器名、错误码（`-ENOMEM`）、路径、设备名、模块名、符号和格式说明符一律保留原样。
4. **句式**：采用简洁的陈述式，省略主语（「启用」「检测到」「正在…」），句末标点跟随原串（原文无句号则译文不加）。
5. **大小写**：英文专有名词保持原大小写（ACPI、PCIe、CPU）。
6. **标点**：冒号一律用**半角冒号 + 空格**（`: `），含纯中文语境；全表统一，不再用全角「：」。
7. **状态四词固定**：失败类只用「**失败**」（禁：出错、报错、出了问题）；错误类只用「**错误**」；警告类只用「**警告**」；超时类只用「**超时**」。成功类只用「**已注册 / 已完成 / 已启用 / 成功**」——同一概念全表只用同一个词，保证扫读一致性。

## 2. 保留英文（不翻译）术语

| 类别 | 保留英文的术语 |
|------|----------------|
| 架构/总线 | CPU、SMP、APIC、ACPI、PCI、PCIe、IOMMU、DMA、IRQ、NMI、MCE、TLB、MMIO、PIO、APIC、x86、EFI、UEFI、BIOS |
| 子系统/缩写 | KVM、NUMA、RCU、SLUB、KASLR、KASAN、KCSAN、lockdep、ftrace、perf、BPF、cgroup、HZ |
| 存储/文件系统 | inode、dentry、UUID、ext4、btrfs、XFS、NVMe、AHCI、SCSI、VFS（保留，不造「虚拟文件系统」缩写） |
| 资源类 | OOM（`Out of memory` 译「内存不足」，但 `oom-killer` 保留）、PID、UID、GID、TTY、VT、fbcon、console 可译「控制台」 |
| 引导/用户态 | init、initramfs、systemd、kernel 保留作内核（文件系统外的专名如 `Linux version` 保留 Linux） |

## 3. 统一译名表

| 英文 | 中文 | 备注 |
|------|------|------|
| kernel | 内核 | |
| memory | 内存 | |
| cache / caches | 缓存 | |
| page | 页 | |
| driver | 驱动 | |
| device | 设备 | |
| bus | 总线 | |
| interrupt | 中断 | |
| scheduler | 调度器 | |
| filesystem / file system | 文件系统 | |
| block device | 块设备 | |
| process | 进程 | |
| thread | 线程 | |
| module | 模块 | |
| console | 控制台 | |
| firmware | 固件 | |
| boot / booting | 启动 | |
| command line | 命令行 | 内核启动参数语境 |
| available | 可用 | |
| reserved | 保留 | |
| allocated | 已分配 | |
| detected | 检测到 | |
| registered | 已注册 | |
| initialized | 已初始化 | |
| enabled / disabled | 已启用 / 已禁用 | |
| warning | 警告 | |
| error | 错误 | |
| failed | 失败 | |
| timeout | 超时 | |
| unsupported | 不支持 | |
| root filesystem | 根文件系统 | |
| initramfs | initramfs | 保留英文 |
| mount | 挂载 | |
| memory available | 可用内存 | |
| kernel code | 内核代码 | |
| read-only data | 只读数据 | |
| rwdata / rodata | 读写数据 / 只读数据 | |

## 4. 翻译价值分级（2026-12-26 新增）

策略来源：用户「状态感知优先」定调——只翻成功/失败状态与错误告警，驱动探测细节保持英文。新增条目只收 A/B 级，选条以关键词扫描锁定、人工剔除误报。

| 级别 | 范围 | 判据 | 处理 |
|------|------|------|------|
| **A 必翻** | 失败/错误/告警——坏了的事 | 关键词锁定：`failed`、`error`、`cannot`、`unable`、`timeout`、`disabled`、`corrupt`、`denied`、`exceeded`、`OOM`、`hung` | 全部中文，扫一眼可定位故障 |
| **B 里程碑** | 系统级关键状态 | 用户会想确认「发生没有」的五件套：根分区挂载、Run /init、显示初始化、存储识别、网络 up | 中文；新增收窄——每设备一行的小注册类不再新增 |
| **C 保持英文** | 过程细节、数字流水、dump | 判据：用户看完不会采取任何不同行动 | 保持英文原样，不视为欠账 |

- 存量条目中的 C 级内容不撤（已翻译无害）。
- 「500 条」数字目标取消；完成口径 = 实机屏幕上「坏了的事」和「关键状态」全中文。

## 5. 待审校/未决项

- `console`：在「serial console」中保留英文更清晰还是统一「串口控制台」？（当前：专指串口时写「串口」，vt/fbcon 写「控制台」）
- `init process`：译「init 进程」。
- 设备前缀（如 `ACPI: ...`、`PCI: ...`）保留原样作为字面量前缀。
