# ozhtty — Chinese TTY localisation for the Linux kernel

[中文](README.md) | **English**

**ozhtty** (oqing + zh + tty) is a kernel patch set for Chinese text terminals built on the
CJKTTY patches — display layer from CJKTTY, translation layer our own: kernel boot logs and
the character console display Chinese, without polluting the log pipeline or weakening safety.

> **Built on the CJKTTY patches**: the Chinese display layer — VT/fbcon rendering on the
> framebuffer console plus the 16x16 / 32x32 bitmap fonts — is taken directly from upstream
> [gentoo-zh/cjktty-patches](https://github.com/gentoo-zh/cjktty-patches); this project only
> adds on top of it. What ozhtty adds is Chinese rendering for kernel printk output (upstream
> only handles writes from user space) and the kernel-log translation framework (KIF). The
> patch-by-patch breakdown is under «Acknowledgements» at the end.

- Primary anchor: [kernel.org vanilla 6.18.71 LTS](https://kernel.org/) (6.18 is maintained
  until 2028-12); no distribution-specific patches
- The patch set is organised per kernel series and supports **6.12.x / 6.18.x / 7.3.x**
  (the scripts detect the version from the source tree and pick the matching series)
- Verified end to end in qemu: **Chinese on the framebuffer screen / English on the serial
  log**, switchable at runtime
- Verified on real hardware: the test ISO booted through Ventoy shows Chinese kernel logs
  (one laptop, see «Status»)
- One command turns a clone into a bootable test ISO (see «Quick start»)

## Preview

qemu screenshots (real-hardware photos to follow):

| Kernel log during boot | Test-environment shell (banner + common commands) |
|---|---|
| ![Boot log](docs/images/boot-log.png) | ![Test shell](docs/images/test-shell.png) |

Lines left untranslated (such as `asus_wmi: ASUS WMI generic driver loaded`) are driver
probe details kept in English on purpose. The serial console and `dmesg` always carry the
original English text.

> **⚠️ AI-Assisted Disclaimer**
>
> The code and documentation of this project are **generated with AI assistance**,
> **have not been reviewed line by line by a human**, and **have not been thoroughly
> tested on real hardware** (so far only verified in qemu; on real hardware the test ISO
> has been run on a single laptop).
>
> Kernel-level code can destabilise a system, prevent it from booting, or cause data
> loss. This project is for learning and research only — **do not use it in
> production**. By using it you acknowledge these risks and accept them yourself.
>
> This project contains a large amount of AI-generated code and has not undergone complete
> manual verification. Read [DISCLAIMER.md](DISCLAIMER.md) — the AI risk disclaimer, in
> Chinese and English — for the full risk list and disclaimer terms before use.

## Architecture: three decoupled layers

| Layer | Carrier | Problem it solves |
|---|---|---|
| **CJKTTY display layer** | kernel patches (VT/fbcon) | rendering Chinese on the framebuffer — «can it display Chinese» |
| **KIF translation framework** | printk hook patches + translation table | whether the kernel speaks Chinese — «what language» |
| **User-space integration** | locale / systemd | consistent end-to-end experience (planned) |

### Key points of the KIF translation framework

- **Minimal hook surface**: a single translation function is called on the printk console
  output path (`console_emit_next_record` / nbcon); no call site is modified
- **Template matcher**: the 6.18 ring buffer stores already-formatted text, so at runtime
  the placeholder values are captured against the English template and reassembled from
  the Chinese template (positional `%N$` reordering supported); templates are indexed by
  their first byte into 256 buckets, and each line falls back to English on a miss or when
  capacity is exceeded
- **Built-in table** (`CONFIG_OZHTTY_KIF_BUILTIN`): the core table is compiled into kernel
  read-only data, so with `ozhtty.lang=zh_CN` the very first console line of the boot is
  already Chinese, without waiting for a module to load
- **Safety boundary (forced English)**: panic, Oops, interrupt context, serial console /
  netconsole / extended consoles and the nbcon atomic path always skip translation; output
  is validated as UTF-8 and falls back to English if invalid, so no garbage can reach
  critical logs

### Runtime control

```bash
# Enable through the kernel command line (English by default, opt-in)
ozhtty.lang=zh_CN

# Switch at runtime (1 = Chinese, 0 = English)
cat /proc/sys/kernel/ozhtty_lang
echo 0 > /proc/sys/kernel/ozhtty_lang

# Translation updates without rebuilding the kernel: the loadable module
# ozhtty_i18n.ko takes over from the built-in table once registered and
# falls back automatically when unloaded
```

## Status (2026-12)

- [x] Phase 1: KIF hook + built-in table (100 entries) + qemu end-to-end verification
      (Chinese screen / English serial)
- [x] Runtime switching and LKM load/unload fallback (verified in a qemu initramfs)
- [x] Robustness: forced English on panic/Oops/interrupts + UTF-8 output validation
      (unit tests)
- [x] Translation table at **387 entries**; **81%** of qemu boot-log lines translated
      (the «state-aware first» policy only translates error alerts and system milestones
      and keeps driver probe details in English; there is no entry-count target)
- [x] Batches 3/4, error-focused: touchpad, NVMe, USB, ext4/XFS, i915, SCSI/ATA, md/raid,
      network adapters and other failure alerts
- [x] Bare-metal TTY test ISO (Ventoy-bootable): Chinese logs on real hardware; the
      touchpad / user-namespace drivers missing from defconfig were added to the config
      fragment (tested on **one** ASUS TigerLake-H laptop via Ventoy, BIOS and UEFI;
      no other machines tested)
- [x] Missing-glyph fallback (characters outside the font show a placeholder box)
- [ ] systemd / locale end-to-end verification
- [ ] Real-hardware desktop verification of the deb installation route (touchpad)

## Repository layout

```
build.sh                   one-shot build (patches → kernel → translation module → test ISO)
ozhtty/                    technical document + the whole kernel patch set
├── ozhtty中文TTY汉化技术文档.md        technical specification (Chinese)
├── series/                patch application order for each kernel series
├── cjktty/                CJKTTY display-layer patches and font data (upstream)
└── kif/                   KIF translation-framework patches and sources
source/                    source root (see source/README.md, Chinese)
├── kernel/configs/        kernel config fragment
├── i18n/                  translation module (LKM), PO translation table, generator and unit tests
├── scripts/               patch application, test ISO, deb packaging, qemu smoke test
└── docs/                  terminology glossary
docs/images/               README screenshots
```

The 16x16 / 32x32 bitmap font data is not in a separate directory; it ships inside the
version-independent patch files (`ozhtty/cjktty/common/`). Version-specific
code patches live in `ozhtty/cjktty/<version>/`, with the application order
in `ozhtty/series/<major.minor>`.

## Quick start

Like the cjktty-patches repository, this repo contains only patches and scripts.
**Download the kernel source yourself.**

```bash
git clone https://github.com/oqing-linux/ozhtty.git && cd ozhtty

# Dependencies (Debian/Ubuntu; same package names on other distributions)
sudo apt install build-essential bc libncurses-dev libelf-dev libssl-dev \
    flex bison libudev-dev dwarves zstd cpio kmod rsync patch \
    busybox-static genisoimage mtools grub-pc-bin grub-efi-amd64-bin

# 1. Download vanilla kernel.org kernel yourself, verify and unpack (6.18.71 shown;
#    6.12.x / 7.3.x also supported, their SHA256s are in the build.sh error message)
wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.18.71.tar.xz
echo "d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536  linux-6.18.71.tar.xz" | sha256sum -c
tar xf linux-6.18.71.tar.xz -C source/kernel/tree/

# 2. One command: patch → configure → build kernel → translation module → test ISO
./build.sh
```

The result, `source/kernel/tree/ozhtty-6.18.71-ttytest.iso`, boots on real hardware from a
Ventoy USB stick, touches no disk, and drops you into a busybox test shell with Chinese
kernel logs.

> **About the kernel configuration**: `source/kernel/configs/ozhtty.config` is a
> **minimal test configuration** built on top of x86_64 defconfig with drivers added for
> one test machine (an ASUS TigerLake-H laptop). It is not a general-purpose distribution
> kernel config: on other machines the touchpad, wireless card, sound card and so on are
> likely to be missing. For everyday use on your own machine, start from your
> distribution's kernel config and merge in only the ozhtty-specific options
> (`CONFIG_OZHTTY_KIF`, `CONFIG_OZHTTY_KIF_BUILTIN`, `CONFIG_FONT_CJK_16x16`,
> `CONFIG_FRAMEBUFFER_CONSOLE` and its dependency `CONFIG_DRM_FBDEV_EMULATION`).

Other targets:

| Command | Result |
|---|---|
| `./build.sh test` | translation matcher unit tests (no kernel source needed) |
| `./build.sh deb` | three packages: `linux-image/headers/libc-dev` (own version suffix `-ozhtty`) |
| `./build.sh kernel` | build the kernel only |
| `source/scripts/qemu-iso-test.sh [bios\|uefi]` | boot the ISO headless as a smoke test (needs qemu + socat) |

`./build.sh` never downloads anything for you: if the source tree is not in the default
location it stops with the steps above. Options: `JOBS=N` parallel jobs, `TREE=DIR` source
tree location, `KVER=X.Y.Z` default tree name, `OUT=DIR` output directory. When no tree is
given, the highest-numbered `source/kernel/tree/linux-*` tree is used.

> **Verification scope**: patch application + configuration + full kernel build
> (`bzImage`/`vmlinux` + modules) has been tested on freshly unpacked 6.12.122 and 7.3.11
> trees (the 6.18.71 main tree was verified earlier); the whole fresh-tree chain through
> the translation module / ISO / debs has not been tested end to end yet.

## What you should see after boot

Copy the ISO onto a Ventoy USB stick and boot it. The normal flow is:

1. A GRUB menu with two entries, «中文TTY测试» (Chinese TTY test) and «英文对照» (English
   reference); the first is selected automatically after 5 seconds.
2. **Chinese** kernel log scrolls by, ending at a Chinese banner and a `#` prompt in a
   busybox shell.
3. The failure / error / timeout lines after the banner are **injected demos** used to
   verify translations — your hardware is not actually failing.
4. Nothing on disk is touched (it runs from a RAM disk); `reboot` / `poweroff` work
   directly.

If something looks wrong:

| Symptom | Most likely |
|---|---|
| Everything in English | the kernel command line lacks `ozhtty.lang=zh_CN` (if you edited the GRUB command line by hand, note it is `=`, not `+`) |
| Boxes for the first few lines, then fine | see «Known limitations», item 1 |
| Boxes or garbage all the way | the framebuffer never took over; pick the English entry in GRUB to confirm it is unrelated to translation |
| Black screen | same as above to rule out translation; if still black, the display driver for this machine is not covered |

### Known limitations

1. **Chinese shows as boxes for the first seconds of a Legacy BIOS boot.** Under Legacy
   BIOS the graphics card starts in VGA text mode (80×25), where 16×16 bitmap glyphs cannot
   be rendered; it becomes normal once the framebuffer console takes over. A UEFI boot is
   on a framebuffer from the start and does not show this.

   ![VGA text-mode stage](docs/images/vga-text-mode.png)

2. Only kernel.org vanilla 6.12.x / 6.18.x / 7.3.x on x86_64 are supported (primary
   anchor 6.18.71); there are no patches for other versions or architectures.
3. Translation covers error alerts and system milestones only (387 entries); driver probe
   details stay in English.
4. Rare characters outside the Basic Multilingual Plane (such as `𰻝`) show as placeholder
   boxes; they are not in the bitmap font.

## For developers

```bash
# build.sh drives the whole flow; the step-by-step equivalent is:
./build.sh patch    # 1. apply the full patch set
./build.sh config   # 2. defconfig + config fragment

# 3. Translation table workflow (after editing source/i18n/po/ozhtty-zh_CN.po)
make -C source/i18n/src table   # placeholder validation + regenerate the built-in table
make -C source/i18n/src test    # matcher unit tests

# 4. qemu verification: console=tty0 shows Chinese on screen, console=ttyS0 shows the English log
```

See [source/README.md](source/README.md) (Chinese) for build dependencies and the details
of deb packaging for real hardware.

## Installing on real hardware (experimental)

> **⚠️ This route has not been fully verified on real hardware.** The debs build and boot in
> qemu, but whether the touchpad and the desktop work on a real machine is unconfirmed
> (the touchpad driver gap found earlier has been added to the config, not yet re-tested).
> To see the effect, use the Ventoy test ISO above.

```bash
sudo dpkg -i linux-image-6.18.71-ozhtty_*.deb   # own version name, does not replace the distro kernel
# In GRUB choose 6.18.71-ozhtty and append to the linux line: ozhtty.lang=zh_CN
```

- The test kernel has its own name (`-ozhtty`); the original kernel remains as a GRUB fallback
- `dmesg` over serial / SSH stays in English; the log ring buffer is never polluted by translation
- The proprietary NVIDIA driver does not work for now (nouveau / simpledrm provide basic display)

## Acknowledgements

The Chinese display layer is based on [CJKTTY](https://github.com/gentoo-zh/cjktty-patches)
(upstream repository gentoo-zh/cjktty-patches). The 16x16 Unifont and 32x32 font data
patches in `ozhtty/cjktty/common/` are applied as-is; the VT/fbcon rendering
code patch in `cjktty/6.18/` comes from upstream (`cjktty-code-6.18.63.patch`), and the 6.12
and 7.3 variants are adapted to their respective kernels; ozhtty adds small patches on top
(font-header comment clean-up and UTF-8 decoding in `vt_console_print`), listed in
[source/README.md](source/README.md) (Chinese). The kernel-log translation framework (KIF)
and the translation table are ozhtty's own work.

## License

- Full license text: [LICENSE](LICENSE)
- Kernel patches follow the kernel: **GPL-2.0**
- The 32x32 font data carries a GPL-2.0 header; the 16x16 font is based on GNU Unifont
  (GPL-2.0+ / SIL OFL 1.1 dual licence)
- AI risk disclaimer (separate from the licence; it does not change the rights and
  obligations the licence grants): [DISCLAIMER.md](DISCLAIMER.md), Chinese and English,
  the document itself released under CC0-1.0
