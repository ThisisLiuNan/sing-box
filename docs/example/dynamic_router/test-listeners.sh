#!/bin/bash

# 多跳代理测试脚本
# 测试基于 Listeners 的路由功能

echo "=== 多跳代理路由测试 ==="
echo

# 检查 Clash 是否运行
echo "1. 检查 Clash 状态..."
if lsof -i :8001 > /dev/null 2>&1 && lsof -i :8002 > /dev/null 2>&1; then
    echo "✅ Clash 正在运行 (端口 8001, 8002)"
else
    echo "❌ Clash 未运行，请先启动 Clash"
    exit 1
fi

# 检查 sing-box 节点状态
echo
echo "2. 检查 sing-box 节点状态..."
if pgrep -f "sing-box.*node-A.json" > /dev/null; then
    echo "✅ A 节点正在运行"
else
    echo "❌ A 节点未运行"
fi

if pgrep -f "sing-box.*node-B.json" > /dev/null; then
    echo "✅ B 节点正在运行"
else
    echo "❌ B 节点未运行"
fi

if pgrep -f "sing-box.*node-D-paris.json" > /dev/null; then
    echo "✅ D-Paris 节点正在运行"
else
    echo "❌ D-Paris 节点未运行"
fi

if pgrep -f "sing-box.*node-D-tokyo.json" > /dev/null; then
    echo "✅ D-Tokyo 节点正在运行"
else
    echo "❌ D-Tokyo 节点未运行"
fi

echo
echo "3. 测试路由功能..."

# 测试巴黎路由
echo "测试巴黎路由 (端口 8001)..."
PARIS_RESPONSE=$(curl -s -x http://127.0.0.1:8001 http://httpbin.org/ip 2>/dev/null)
if [ $? -eq 0 ]; then
    echo "✅ 巴黎路由正常"
    echo "   响应: $PARIS_RESPONSE"
else
    echo "❌ 巴黎路由失败"
fi

# 测试东京路由
echo
echo "测试东京路由 (端口 8002)..."
TOKYO_RESPONSE=$(curl -s -x socks5://127.0.0.1:8002 http://httpbin.org/ip 2>/dev/null)
if [ $? -eq 0 ]; then
    echo "✅ 东京路由正常"
    echo "   响应: $TOKYO_RESPONSE"
else
    echo "❌ 东京路由失败"
fi

echo
echo "4. 检查日志验证路由..."

# 检查 A 节点日志
echo "A 节点最近日志:"
tail -5 logs/node-A.log 2>/dev/null | grep -E "(paris|tokyo)" || echo "   无相关日志"

# 检查 B 节点日志
echo
echo "B 节点最近日志:"
tail -5 logs/node-B.log 2>/dev/null | grep -E "(paris|tokyo)" || echo "   无相关日志"

echo
echo "=== 测试完成 ==="
echo
echo "路由说明:"
echo "- 端口 8001 (HTTP) → 巴黎路由链"
echo "- 端口 8002 (SOCKS5) → 东京路由链"
echo
echo "预期日志:"
echo "- A 节点: [paris] 或 [tokyo] inbound connection"
echo "- B 节点: [paris] 或 [tokyo] inbound connection"
echo "- 出站: b-node-paris/b-node-tokyo → d-paris/d-tokyo" 