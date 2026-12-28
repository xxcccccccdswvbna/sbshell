#!/bin/bash

# 定义颜色
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m' # 无颜色

if command -v sing-box &> /dev/null; then
    echo -e "${CYAN}sing-box 已安装，跳过安装步骤${NC}"
else
    echo "正在安装 sing-box reF1nd 增强分支内核,请稍候..."
    opkg update >/dev/null 2>&1
    opkg install kmod-nft-tproxy >/dev/null 2>&1
    # 内核: reF1nd 增强分支 (支持 providers 订阅), 取最新稳定版, 失败回退固定版
    case "$(uname -m)" in
        aarch64|arm64) ARCH=arm64 ;;
        x86_64) ARCH=amd64 ;;
        armv7l) ARCH=armv7 ;;
        *) ARCH="" ;;
    esac
    TAG=$(curl -fsSL https://api.github.com/repos/reF1nd/sing-box-releases/releases/latest 2>/dev/null | grep -oE '"tag_name": *"[^"]+"' | head -1 | cut -d'"' -f4)
    [ -z "$TAG" ] && TAG="v1.14.11-reF1nd"
    VER="${TAG#v}"
    URL="https://github.com/reF1nd/sing-box-releases/releases/download/$TAG/sing-box-$VER-linux-$ARCH-musl.tar.gz"
    echo "下载内核: $URL"
    if [ -n "$ARCH" ] && curl -fsSL -o /tmp/sing-box.tar.gz "$URL" \
        || curl -fsSL -o /tmp/sing-box.tar.gz "https://gh-proxy.com/$URL"; then
        tar -xzf /tmp/sing-box.tar.gz -C /tmp
        cp /tmp/sing-box-*/sing-box /usr/bin/sing-box
        chmod +x /usr/bin/sing-box
        rm -rf /tmp/sing-box.tar.gz /tmp/sing-box-*/
    fi

    if command -v sing-box &> /dev/null; then
        echo -e "${CYAN}sing-box 安装成功${NC}"
    else
        echo -e "${RED}sing-box 安装失败，请检查日志或网络配置${NC}"
        exit 1
    fi
fi

# 没有服务脚本时先建一个最小 procd 脚本
if [ ! -f /etc/init.d/sing-box ]; then
    cat > /etc/init.d/sing-box << 'INITEOF'
#!/bin/sh /etc/rc.common
USE_PROCD=1
START=99
NAME=sing-box
INITEOF
    chmod +x /etc/init.d/sing-box
fi

# 添加启动和停止命令到现有服务脚本
if [ -f /etc/init.d/sing-box ]; then
    sed -i '/start_service()/,/}/d' /etc/init.d/sing-box
    sed -i '/stop_service()/,/}/d' /etc/init.d/sing-box
fi

cat << 'EOF' >> /etc/init.d/sing-box

start_service() {
    procd_open_instance
    procd_set_param command /usr/bin/sing-box run -c /etc/sing-box/config.json
    procd_set_param respawn
    procd_set_param stderr 1
    procd_set_param stdout 1
    procd_close_instance
    
    # 等待服务完全启动
    sleep 3
    
    # 读取模式并应用防火墙规则
    MODE=$(grep -oE '^MODE=.*' /etc/sing-box/mode.conf | cut -d'=' -f2)
    if [ "$MODE" = "TProxy" ]; then
        /etc/sing-box/scripts/configure_tproxy.sh
    elif [ "$MODE" = "TUN" ]; then
        /etc/sing-box/scripts/configure_tun.sh
    fi
}

stop_service() {
    procd_kill "$NAME" 2>/dev/null
}
EOF

chmod +x /etc/init.d/sing-box

/etc/init.d/sing-box enable
/etc/init.d/sing-box start

echo -e "${CYAN}sing-box 服务已启用并启动${NC}"
