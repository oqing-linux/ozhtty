# souce —— ozhtty 源码根

## 目录职责

| 目录 | 职责 |
|------|------|
| `kernel/patches/cjktty/<版本>/` | CJKTTY 显示层补丁（帧缓冲中文渲染） |
| `kernel/patches/kif/<版本>/` | KIF 翻译框架：printk 控制台输出路径挂钩点补丁 |
| `kernel/tree/<版本>/` | 解包的内核源码树（git-ignored，构建/打补丁用） |
| `kernel/configs/` | 内核 config 片段（`CONFIG_FONT_CJK_*` 等） |
| `kernel/debian/` | `oqing-amd64` flavour 定义（defines.toml、config 片段） |
| `i18n/src/` | `ozhtty-i18n` 翻译模块（LKM）源码 |
| `i18n/po/` | 翻译表（PO/JSON，英文原串 → 中文） |
| `i18n/tools/` | 翻译表占位符静态校验脚本（构建时强制） |
| `fonts/cjktty/` | 16x16/32x32 点阵字库（含许可证说明） |
| `fonts/fallback/` | Plan B：层峦同音归并 PSF2 字体 |
| `scripts/` | 构建/打包/校验脚本 |
| `docs/` | 开发文档（kernel-changes、术语表等） |

## 版本锚定（2026-12-25 定）

| 版本 | 角色 | 说明 |
|------|------|------|
| 6.18.15 | **主锚点** | Debian trixie-backports `linux_6.18.15-1~bpo13+1`；cjktty 补丁现成；LTS 至 2028-12 |
| 7.3 | 预留跟踪 | 2026 LTS（至 2028-10）；cjktty 7.x 补丁尚新、无 Debian 打包，待成熟后迁移 |
| 6.12 | 历史基线 | 老素材仍归档于 `WORK/BUILD/kernel-cjktty-archive/`，只读参考 |

## 待办（下一步单独确认）

- [ ] 内核源码树解包到 `kernel/tree/linux-6.18.15/`——来源待定（Debian 官方源下载 vs WORK 归档复制）
- [ ] cjktty/KIF 补丁素材迁移（当前决定：暂不迁移）
