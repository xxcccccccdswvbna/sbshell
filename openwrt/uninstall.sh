#!/bin/bash
# sbshell 卸载/清理 (OpenWrt): 清理失败安装或完整卸载
# 用法: bash uninstall.sh [-y] [--keep-kernel]
set -u
ASSUME_YES=0; KEEP_KERNEL=0
for a in "$@"; do
  case "$a" in
    -y|--yes) ASSUME_YES=1 ;;
    --keep-kernel) KEEP_KERNEL=1 ;;
  esac
done

echo "将清理以下内容:"
echo "  - 停止并禁用 sing-box 服务 (/etc/init.d/sing-box)"
echo "  - 删除 nft 表 inet sing-box 与策略路由 (fwmark 1 / 表 100)"
echo "  - 删除 /etc/sing-box (配置/订阅/脚本/UI)"
echo "  - 删除 cron 中 /etc/sing-box 相关定时任务"
echo "  - 删除 sb 快捷命令与 ~/.bashrc 里的 sb 别名"
[ "$KEEP_KERNEL" -eq 0 ] && echo "  - 删除内核 /usr/bin/sing-box (加 --keep-kernel 可保留)"
if [ "$ASSUME_YES" -ne 1 ]; then
  read -rp "确认清理? (y/n): " ans
  case "$ans" in y|Y|yes|YES) ;; *) echo "已取消"; exit 0 ;; esac
fi

# 1. 停服务
if [ -x /etc/init.d/sing-box ]; then
  /etc/init.d/sing-box stop 2>/dev/null
  /etc/init.d/sing-box disable 2>/dev/null
  rm -f /etc/init.d/sing-box
fi
killall sing-box 2>/dev/null

# 2. 清 nft 与策略路由 (只删本项目建的, 不动其他规则)
command -v nft >/dev/null 2>&1 && nft list table inet sing-box >/dev/null 2>&1 && nft delete table inet sing-box
ip rule del fwmark 1 lookup 100 2>/dev/null
ip route flush table 100 2>/dev/null

# 3. 清 cron
if crontab -l 2>/dev/null | grep -q '/etc/sing-box/'; then
  crontab -l 2>/dev/null | grep -v '/etc/sing-box/' | crontab -
  /etc/init.d/cron restart 2>/dev/null
fi

# 4. 删文件与快捷方式
rm -rf /etc/sing-box
if [ -f /usr/bin/sb ] && grep -q 'sing-box/scripts/menu.sh' /usr/bin/sb; then rm -f /usr/bin/sb; fi
[ -f ~/.bashrc ] && sed -i "/alias sb=/d" ~/.bashrc
[ "$KEEP_KERNEL" -eq 0 ] && rm -f /usr/bin/sing-box

echo "清理完成。sing-box 与 sbshell 已卸载, 网络规则已恢复。"
