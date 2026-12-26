# ⚠️ AI Risk Disclaimer / AI 风险免责声明

> **Translation Notice / 翻译声明**
>
> The English version of this document is machine-translated by AI. It is provided for reference only. In case of any discrepancy or conflict between the Chinese and English versions, the Chinese version shall prevail.
>
> 本文档英文版由 AI 机器翻译生成，仅供参考。如中英文版本存在任何歧义或冲突，请以中文版本为准。

---

##  License & Scope / 许可与适用范围

The document itself is released under **CC0-1.0 Universal (Public Domain Dedication)**.

This is an independent risk notification document, **not** a software open-source license.

This file does not replace or modify the software's original open-source license (GPL-2.0); the rights to copy, distribute, and modify the software are fully governed by the project's original open-source license. This statement only addresses risk and liability issues, and the two do not conflict.

本文档本体采用 **CC0-1.0 Universal（公共领域弃权）** 发布。

这仅为一份独立风险告知文档，**不是**软件开源许可证。

本文件不替代、不修改软件本身的开源许可证（GPL-2.0）；软件的复制、分发、修改权利完全遵循该项目原本自带的开源许可证。本声明只处理风险与责任问题，二者互不冲突。

---

---

##  English Version

### 0. Relationship to Original License

The project software itself has an independent open-source license (GPL-2.0). This file is merely an additional AI-generated content risk disclaimer and does not alter any rights and obligations granted to you by the original license. Your copying, modifying, and distributing of the software must fully comply with the project's original open-source license.

### 1. AI Generation Notice

The core code, low-level drivers, kernel patches, and related configurations of this software are largely generated with AI assistance, without complete manual verification, manual review, or full stress testing.

### 2. AI Generation Risk List & Usage Warnings

Before running this software, you must be aware of and voluntarily accept the following potential risks.

**Note:** The following list is a generalized risk inventory for kernel-level software, not exclusively tailored to the specific modification scope of this project. It covers common scenarios but is not exhaustive:

- **(a) Failure to boot**: The system may fail to boot normally, getting stuck on the splash screen, black screen, looping reboots, or having no display output at all.
- **(b) Kernel Panic**: Kernel crashes may be triggered at any time during runtime, instantly freezing the system and requiring a forced power-off restart.
- **(c) System file corruption**: Critical system files, configurations, and boot records may be incorrectly overwritten or deleted, rendering the system unrecoverable.
- **(d) Data loss**: User data, documents, project code, databases, etc., may be permanently lost due to file system corruption or partition table overwriting.
- **(e) Storage device anomalies**: SSD/HDD controller firmware may malfunction, SMART info may become corrupted, leading to bad sectors, drive drop-offs, or unrecognized drives.
- **(f) File system crashes**: File systems like ext4/btrfs/xfs may suffer metadata corruption due to kernel-mode errors, requiring manual fsck or becoming irreparable.
- **(g) Hardware overheating**: Abnormalities in cooling strategies, fan control, or power management logic may cause CPU/GPU thermal throttling, thermal shutdown, or even burning.
- **(h) Physical hardware damage**: In extreme cases, errors in voltage regulation or power management code may cause irreversible damage to components like the motherboard, RAM, or GPU.
- **(i) Bricked devices**: Firmware, BIOS/UEFI variables, or embedded device partitions may be corrupted, making them unrevivable by conventional means.
- **(j) Driver incompatibility**: AI-generated driver code may be incompatible with your GPU, NIC, sound card, etc., causing functional failures or system instability.
- **(k) Instruction set errors**: AI may generate assembly or inline code mismatched with the target architecture, triggering illegal instruction exceptions.
- **(l) Memory leaks and exhaustion**: Kernel-mode memory leaks may cause the OOM Killer to mistakenly kill critical processes, or freeze the entire system.
- **(m) Deadlocks and race conditions**: Errors in lock mechanism implementations may cause system deadlocks, requiring a reboot to recover.
- **(n) Privilege escalation vulnerabilities**: AI code may introduce privilege escalation flaws, allowing normal users to gain root privileges, or conversely causing root privileges to fail.
- **(o) Lack of security audits**: This software has not undergone formal security audits and may contain unknown backdoors, buffer overflows, or format string vulnerabilities.
- **(p) Network anomalies**: Errors in network protocol stack or driver-related code may cause network disconnections, IP conflicts, or routing table chaos.
- **(q) Time and timezone confusion**: System clock, RTC, or NTP synchronization may malfunction, leading to incorrect log timestamps or certificate validation failures.
- **(r) Service startup failures**: Critical service managers like systemd or init may fail to start properly due to dependency errors.
- **(s) Package manager corruption**: Databases for package managers like pacman, apt, or dnf may be corrupted, preventing software installation, upgrading, or uninstallation.
- **(t) Bootloader corruption**: Boot configurations for GRUB, systemd-boot, rEFInd, etc., may be destroyed, requiring repair from a Live USB.
- **(u) VM/Container escape**: If used in a virtualized environment, kernel vulnerabilities may lead to container escape or VM escape.
- **(v) Production environment accidents**: If deployed on servers, industrial controls, or embedded systems, it may cause service interruptions, business losses, or even physical equipment damage.
- **(w) Chain reactions**: The above risks may occur individually or in combination, triggering unpredictable chain failures that are extremely difficult to troubleshoot.
- **(x) Time cost**: Fixing any of the above issues may take hours to days of debugging, reinstalling, or data recovery, and may even be unfixable.
- **(y) Lack of debugging info**: In case of a crash, valid core dumps, kdumps, or logs may not be generated, making the issue impossible to locate, reproduce, or fix.
- **(z) Unforeseeable risks**: The behavior of AI-generated code is uncertain. There may be other unknown risks not listed in this inventory, and the consequences are likewise borne by the user.

**If you still choose to run this software, please make sure to:**

- Fully back up all important data in advance (multiple off-site backups recommended);
- Prepare a bootable Live USB or installation media;
- Be mentally and materially prepared for system reinstallation or hardware replacement;
- **NEVER** run this in production environments, critical business systems, or devices without backups.

### 3. No Warranty

This software is provided without any express or implied warranties, including but not limited to implied warranties of merchantability, fitness for a particular purpose, and non-infringement.

### 4. Limitation of Liability

To the maximum extent permitted by law: the original project authors shall not be held liable for any direct or indirect losses arising from downloading, compiling, running, or using this software. The software contains a large amount of insufficiently reviewed AI-generated code, and the risks are known; users voluntarily use it with full awareness, and the relevant liability belongs to the user themselves.

### 5. Acceptance Condition

If you cannot accept all the risks described above, please do not download, compile, run, or use any code from this project.

### 6. Severability & Governing Law

The interpretation and validity of this statement shall be governed by the laws of the user's jurisdiction. If local laws do not recognize certain disclaimer clauses, those clauses shall be reduced to the maximum extent permitted by law to take effect, while the rest of the statement remains valid.

### 7. Copying and Distribution

You are free to copy and distribute this disclaimer document. If you modify the text of this disclaimer, please change the document name to distinguish the modified version.

---

---

##  中文版本

### 0. 与原许可证的关系

本项目软件本身拥有独立开源许可证（GPL-2.0），本文件仅仅是附加的 AI 生成内容风险免责告知，不改变原有许可证赋予你的任何权利与义务。你对软件的复制、修改、分发行为全部遵守项目原本的开源许可。

### 1. AI 生成声明

本软件的核心代码、底层驱动、内核补丁及相关配置大量由人工智能（AI）辅助生成，并未经过完整人工验证、人工审核、完整压力测试。

### 2. AI生成风险清单与使用告诫

在运行本软件前，你必须清楚并自愿接受以下潜在风险。

**注意：** 以下为内核级软件的通用风险清单，非针对本项目改动面定制。以下列举仅为常见情形，不构成完整穷尽：

- **(a) 无法开机**：系统可能无法正常引导，卡在启动画面、黑屏、循环重启，或根本无显示输出；
- **(b) 内核恐慌（Kernel Panic）**：运行过程中随时可能触发内核崩溃，系统瞬间冻结，需强制断电重启；
- **(c) 系统文件损毁**：关键系统文件、配置文件、引导记录可能被错误覆写或删除，导致系统无法恢复；
- **(d) 数据丢失**：用户数据、文档、项目代码、数据库等可能因文件系统损坏、分区表被改写而永久丢失；
- **(e) 存储设备异常**：SSD/HDD 主控固件可能异常，SMART 信息错乱，出现坏道、掉盘、无法识别；
- **(f) 文件系统崩溃**：ext4/btrfs/xfs 等文件系统可能因内核态错误导致元数据损坏，需手动 fsck 甚至无法修复；
- **(g) 硬件过热**：散热策略、风扇控制、功耗管理逻辑异常，可能导致 CPU/GPU 过热降频、热关机甚至烧毁；
- **(h) 硬件物理损坏**：极端情况下，电压调节、电源管理代码错误可能导致主板、内存、显卡等组件不可逆损坏；
- **(i) 设备变砖**：固件、BIOS/UEFI 变量、嵌入式设备分区可能被破坏，常规手段无法救活；
- **(j) 驱动不兼容**：AI 生成的驱动代码可能与你的显卡、网卡、声卡等硬件不兼容，导致功能失效或系统不稳定；
- **(k) 指令集错误**：AI 可能生成与目标架构不匹配的汇编或内联代码，触发非法指令异常；
- **(l) 内存泄漏与耗尽**：内核态内存泄漏可能导致 OOM Killer 误杀关键进程，或系统整体卡死；
- **(m) 死锁与竞态**：锁机制实现错误可能导致系统死锁，需重启才能恢复；
- **(n) 权限提升漏洞**：AI 代码可能引入提权漏洞，导致普通用户获取 root 权限，或反向导致 root 权限失效；
- **(o) 安全审计缺失**：本软件未经正规安全审计，可能存在未知后门、缓冲区溢出、格式化字符串漏洞；
- **(p) 网络异常**：网络协议栈、驱动相关代码错误可能导致断网、IP 冲突、路由表混乱；
- **(q) 时间与时区错乱**：系统时钟、RTC、NTP 同步可能异常，导致日志时间戳错误、证书验证失败；
- **(r) 服务无法启动**：systemd、init 等关键服务管理器可能因依赖错误无法正常拉起；
- **(s) 包管理器损坏**：pacman、apt、dnf 等包管理器数据库可能损坏，导致无法安装、升级、卸载软件；
- **(t) 引导加载器损坏**：GRUB、systemd-boot、rEFInd 等引导配置可能被破坏，需从 Live USB 修复；
- **(u) 虚拟机/容器逃逸**：若用于虚拟化环境，内核漏洞可能导致容器逃逸或虚拟机逃逸；
- **(v) 生产环境事故**：若部署于服务器、工控设备、嵌入式系统，可能导致服务中断、业务损失、甚至物理设备损坏；
- **(w) 连锁反应**：上述风险可能单独或组合出现，引发不可预测的连锁故障，排查难度极高；
- **(x) 时间成本**：修复上述任何问题可能需要数小时至数天的调试、重装、数据恢复，甚至无法修复；
- **(y) 调试信息缺失**：崩溃时可能无法生成有效的 core dump、kdump 或日志，导致问题无法定位、无法复现、无法修复；
- **(z) 不可预见风险**：AI 生成代码的行为具有不确定性，可能存在本清单未列举的其他未知风险，其后果同样由使用者自行承担。

**如你仍选择运行本软件，请务必：**

- 提前完整备份全部重要数据（建议多份异地备份）；
- 准备可启动的 Live USB 或安装介质；
- 做好重装系统、更换硬件的心理与物质准备；
- **切勿**在生产环境、关键业务系统、无备份设备上运行。

### 3. 免责担保

本软件不提供任何明示或者暗示担保，包括但不限于适销性、特定用途适用性、非侵权的暗示担保。

### 4. 责任限制

在法律允许的最大限度内：项目原作者不对任何因下载、编译、运行、使用本软件产生的直接、间接损失承担责任。软件包含大量未充分审核的 AI 生成代码，风险已知；使用者充分知情前提下自愿使用，相关责任归属使用者自身。

### 5. 拒绝使用条款

如果你无法接受上面描述的全部风险，请不要下载、编译、运行、使用本项目任何代码。

### 6. 可分性与法律适用

本声明的解释与效力适用使用者所在地法律。如果当地法律不认可部分免责条款，则该部分条款缩减到法律允许的最大范围生效，其余声明内容继续有效。

### 7. 复制与分发

你可以自由复制、分发这份免责声明文档。如果你修改本声明文本，请修改文档名称，区分出修改后的版本。

---

**End of Document / 文档结束**
