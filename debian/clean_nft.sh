#!/bin/bash

# 清理防火墙规则并停止服务
sudo systemctl stop sing-box
nft delete table inet sing-box 2>/dev/null || true

echo "sing-box 服务已停止,防火墙规则已清理."
