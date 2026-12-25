# ozhtty 内核日志术语表（zh_CN）

版本：0.1（2026-12-25）
适用：`souce/i18n/po/ozhtty-zh_CN.po` 所有 msgid/msgstr 的审校依据
规则来源：ozhtty 技术文档 V1.2 第 12 章「翻译审校与社区协作」

## 1. 总则

1. **术语表是唯一译名依据**：新增术语先入表，后翻译；表外术语不得自行生造。
2. **保留英文原则**：硬件/总线/架构缩写与专有名词保留原文（首次出现也不加中文括注，避免日志变长）。
3. **不译代码标识符**：函数名、寄存器名、错误码（`-ENOMEM`）、路径、设备名、模块名、符号和格式说明符一律保留原样。
4. **句式**：采用简洁的陈述式，省略主语（「启用」「检测到」「正在…」），句末标点跟随原串（原文无句号则译文不加）。
5. **大小写**：英文专有名词保持原大小写（ACPI、PCIe、CPU）。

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

## 4. 待审校/未决项

- `console`：在「serial console」中保留英文更清晰还是统一「串口控制台」？（当前：专指串口时写「串口」，vt/fbcon 写「控制台」）
- `init process`：译「init 进程」。
- 设备前缀（如 `ACPI: ...`、`PCI: ...`）保留原样作为字面量前缀。
