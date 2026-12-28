#!/bin/bash
# 设置订阅: 使用 reF1nd 内核 providers 原生订阅, 无需后端转换
# 用法: bash set_subscription.sh [订阅链接]
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m'

CONFIG="/etc/sing-box/config.json"
TEMPLATE_URL="https://raw.githubusercontent.com/xxcccccccdswvbna/sbshell/refs/heads/main/config_template/config_ref1nd_tproxy.json"

SUB_URL="$1"
if [ -z "$SUB_URL" ]; then
    read -rp "请输入订阅链接: " SUB_URL
fi
if [ -z "$SUB_URL" ]; then
    echo -e "${RED}订阅链接为空, 已取消${NC}"
    exit 1
fi

mkdir -p /etc/sing-box
# 已有配置且含 providers: 只替换订阅链接; 否则下载模板生成
if [ -f "$CONFIG" ] && grep -q '"providers"' "$CONFIG"; then
    cp "$CONFIG" "$CONFIG.bak"
    # 只替换 providers 段内的 url, 避免误伤 urltest/rule_set 等其他 url 行
    awk -v url="$SUB_URL" '
        BEGIN { gsub(/&/, "\\\\&", url) }
        /"providers"/ { inprov=1 }
        inprov && !done && /"url": "http/ { sub(/"url": "http[^"]*"/, "\"url\": \"" url "\""); done=1 }
        { print }
    ' "$CONFIG" > "$CONFIG.tmp" && mv "$CONFIG.tmp" "$CONFIG"
    echo -e "${CYAN}已更新订阅链接 (旧配置备份为 config.json.bak)${NC}"
else
    [ -f "$CONFIG" ] && cp "$CONFIG" "$CONFIG.bak"
    echo "下载 reF1nd 订阅模板配置..."
    curl -fsSL -o "$CONFIG" "$TEMPLATE_URL" || curl -fsSL -o "$CONFIG" "https://gh-proxy.com/$TEMPLATE_URL"
    ESCAPED=$(printf '%s' "$SUB_URL" | sed 's/[&|]/\\&/g')
    sed -i "s|__SUBSCRIPTION_URL__|$ESCAPED|" "$CONFIG"
    echo -e "${CYAN}已生成带订阅的配置 (旧配置备份为 config.json.bak)${NC}"
fi

# 校验并重启
if command -v sing-box >/dev/null 2>&1; then
    if sing-box check -c "$CONFIG"; then
        echo -e "${CYAN}配置校验通过${NC}"
    else
        echo -e "${RED}配置校验未通过, 请检查订阅链接或模板${NC}"
        exit 1
    fi
fi
if [ -x /etc/init.d/sing-box ]; then
    /etc/init.d/sing-box restart
    echo -e "${CYAN}sing-box 已重启, 订阅每12小时自动更新${NC}"
elif command -v systemctl >/dev/null 2>&1; then
    sudo systemctl restart sing-box 2>/dev/null || systemctl restart sing-box
    echo -e "${CYAN}sing-box 已重启, 订阅每12小时自动更新${NC}"
fi
