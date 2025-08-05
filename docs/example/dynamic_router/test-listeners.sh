#!/bin/bash

# 测试基于 listeners 的路由功能
# 使用方法: ./test-listeners.sh

echo "=== 测试基于 Listeners 的路由功能 ==="
echo ""

# 检查 dsproxy 是否运行
if ! lsof -i :7890 > /dev/null 2>&1; then
    echo "❌ dsproxy 未运行，请先启动 dsproxy:"
    echo "   dsproxy -f clash-client.yaml"
    exit 1
fi

echo "✅ dsproxy 正在运行"
echo ""

# 测试巴黎账户 (mixed 端口 8001)
echo "=== 测试巴黎账户 (端口 8001) ==="
echo "使用 mixed 端口 8001 进行测试..."
curl -x http://127.0.0.1:8001 http://httpbin.org/ip
echo ""
echo ""

# 测试东京账户 (socks 端口 8002)
echo "=== 测试东京账户 (端口 8002) ==="
echo "使用 socks 端口 8002 进行测试..."
curl -x socks5://127.0.0.1:8002 http://httpbin.org/ip
echo ""
echo ""

# 测试标准端口 (7890/7891)
echo "=== 测试标准端口 ==="
echo "使用 HTTP 代理端口 7890..."
curl -x http://127.0.0.1:7890 http://httpbin.org/ip
echo ""
echo "使用 SOCKS5 代理端口 7891..."
curl -x socks5://127.0.0.1:7891 http://httpbin.org/ip
echo ""
echo ""

echo "=== 路由说明 ==="
echo "📋 Listeners 配置:"
echo "  - paris_account: mixed 端口 8001 → 路由到 A-Node-Paris (用户名: paris)"
echo "  - tokyo_account: socks 端口 8002 → 路由到 A-Node-Tokyo (用户名: tokyo)"
echo ""
echo "🔄 多跳路径:"
echo "  Clash Listeners → A 节点 (8443) → B 节点 (1080) → D 节点 (8444/8445)"
echo ""
echo "📊 测试方法:"
echo "  - 使用端口 8001: 自动路由到巴黎节点"
echo "  - 使用端口 8002: 自动路由到东京节点"
echo "  - 使用端口 7890/7891: 使用 Proxy 组选择"
echo ""
echo "✅ 测试完成！" 