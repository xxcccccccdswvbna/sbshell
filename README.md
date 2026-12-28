# Sbshell (重启维护版)

sing-box 辅助运行脚本, 支持 Debian/Ubuntu/Armbian 与 OpenWrt,
TUN / TProxy 双模, 菜单命令 `sb`。

> 本仓库由 qljsyph/sbshell fork 重启维护: 上游停更后, 脚本下载源
> 改回本仓库, 内核改用 **reF1nd 增强分支** (支持 `providers`
> 原生订阅, 不用后端转换)。请遵守属地法律法规。

## 一键安装

```bash
bash <(curl -sL https://ghfast.top/https://raw.githubusercontent.com/xxcccccccdswvbna/sbshell/refs/heads/main/sbshall.sh)
```

初始化结束后输入 `sb` 进入菜单。防火墙仅支持 nftables。

## 内核 (reF1nd 增强分支)

安装脚本自动从 reF1nd/sing-box-releases 下载最新稳定版内核
(OpenWrt 用 musl 包, Debian 用 glibc 包, aarch64 自动选 arm64),
直连失败自动走 gh-proxy 镜像。手动下载示例 (aarch64 OpenWrt):

```bash
curl -fsSL -o /tmp/sb.tar.gz https://github.com/reF1nd/sing-box-releases/releases/download/v1.14.11-reF1nd/sing-box-1.14.11-reF1nd-linux-arm64-musl.tar.gz
tar -xzf /tmp/sb.tar.gz -C /tmp && cp /tmp/sing-box-*/sing-box /usr/bin/sing-box
```

## 设置订阅

装好后一条命令填订阅 (providers 原生订阅, 每12小时自动更新):

```bash
bash /etc/sing-box/scripts/set_subscription.sh '你的订阅链接'
```

不带参数运行会提示输入。已有带 providers 的配置只换链接;
没有则下载模板 `config_template/config_ref1nd_tproxy.json`
生成配置, 旧配置自动备份为 `config.json.bak`, 校验通过后自动重启。
原来的后端转换方式 (菜单里的手动输入) 保留可用。

## 启动 / 停止 / 更新

- 菜单: `sb`
- OpenWrt: `/etc/init.d/sing-box start|stop|restart`
- Debian: `systemctl start|stop|restart sing-box`
- 更新脚本: 菜单里选"更新脚本"; 更新内核: 重跑安装脚本或菜单内核选项

## 卸载 / 清理失败安装

菜单里选"卸载/清理", 或直接跑 (GitHub 直连):

```bash
# OpenWrt
curl -sL -o /tmp/uninstall.sh https://raw.githubusercontent.com/xxcccccccdswvbna/sbshell/refs/heads/main/openwrt/uninstall.sh && bash /tmp/uninstall.sh
# Debian/Armbian
curl -sL -o /tmp/uninstall.sh https://raw.githubusercontent.com/xxcccccccdswvbna/sbshell/refs/heads/main/debian/uninstall.sh && bash /tmp/uninstall.sh
```

会停服务、清 nft 规则与策略路由、删 /etc/sing-box、cron、sb 命令和内核;
加 `-y` 跳过确认, 加 `--keep-kernel` 保留 sing-box 内核。
