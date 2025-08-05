#!/bin/bash

# 多跳代理启动脚本
# 使用方法: ./start-all.sh [start|stop|restart]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SINGBOX_PATH="$SCRIPT_DIR/../../../sing-box"

# 检查 sing-box 是否存在
if [ ! -f "$SINGBOX_PATH" ]; then
    echo "错误: 找不到 sing-box 可执行文件"
    echo "请确保在项目根目录下运行: make build"
    exit 1
fi

# 检查证书是否存在
if [ ! -f "$SCRIPT_DIR/cert/cert.pem" ]; then
    echo "错误: 找不到证书文件"
    echo "请先生成证书: cd $SCRIPT_DIR && openssl genrsa -out cert/key.pem 2048 && openssl req -new -key cert/key.pem -out cert/cert.csr -subj '/C=CN/ST=Beijing/L=Beijing/O=Local/OU=Local/CN=ln.local.com' && openssl x509 -req -days 365 -in cert/cert.csr -signkey cert/key.pem -out cert/cert.pem && rm cert/cert.csr"
    exit 1
fi

# 创建日志目录
mkdir -p "$SCRIPT_DIR/logs"

# 启动函数
start_nodes() {
    echo "启动多跳代理节点..."
    
    # 启动 A 节点
    echo "启动 A 节点 (入口节点)..."
    cd "$SCRIPT_DIR" && nohup "$SINGBOX_PATH" run -c "node-A.json" > "logs/node-A.log" 2>&1 &
    echo $! > "$SCRIPT_DIR/logs/node-A.pid"
    
    # 启动 B 节点
    echo "启动 B 节点 (中转节点)..."
    cd "$SCRIPT_DIR" && nohup "$SINGBOX_PATH" run -c "node-B.json" > "logs/node-B.log" 2>&1 &
    echo $! > "$SCRIPT_DIR/logs/node-B.pid"
    
    # 启动 D-Paris 节点
    echo "启动 D-Paris 节点 (巴黎出口)..."
    cd "$SCRIPT_DIR" && nohup "$SINGBOX_PATH" run -c "node-D-paris.json" > "logs/node-D-paris.log" 2>&1 &
    echo $! > "$SCRIPT_DIR/logs/node-D-paris.pid"
    
    # 启动 D-Tokyo 节点
    echo "启动 D-Tokyo 节点 (东京出口)..."
    cd "$SCRIPT_DIR" && nohup "$SINGBOX_PATH" run -c "node-D-tokyo.json" > "logs/node-D-tokyo.log" 2>&1 &
    echo $! > "$SCRIPT_DIR/logs/node-D-tokyo.pid"
    
    echo "所有节点已启动"
    echo "日志文件位置: $SCRIPT_DIR/logs/"
    echo ""
    echo "节点状态:"
    sleep 2
    check_status
}

# 停止函数
stop_nodes() {
    echo "停止多跳代理节点..."
    
    # 首先尝试优雅停止
    for pid_file in "$SCRIPT_DIR/logs"/*.pid; do
        if [ -f "$pid_file" ]; then
            pid=$(cat "$pid_file")
            if kill -0 "$pid" 2>/dev/null; then
                echo "停止进程 $pid"
                kill "$pid"
            fi
        fi
    done
    
    # 等待进程退出
    sleep 3
    
    # 强制停止仍在运行的进程
    for pid_file in "$SCRIPT_DIR/logs"/*.pid; do
        if [ -f "$pid_file" ]; then
            pid=$(cat "$pid_file")
            if kill -0 "$pid" 2>/dev/null; then
                echo "强制停止进程 $pid"
                kill -9 "$pid"
            fi
            rm "$pid_file"
        fi
    done
    
    # 清理可能残留的 sing-box 进程
    echo "清理残留进程..."
    pkill -f "sing-box.*node-.*\.json" 2>/dev/null || true
    
    # 等待端口释放
    sleep 2
    
    echo "所有节点已停止"
}

# 清理函数
cleanup_nodes() {
    echo "彻底清理所有节点..."
    
    # 停止所有节点
    stop_nodes
    
    # 强制清理所有 sing-box 进程
    echo "强制清理 sing-box 进程..."
    pkill -f sing-box 2>/dev/null || true
    
    # 等待进程完全退出
    sleep 3
    
    # 检查端口是否释放
    echo "检查端口状态:"
    for port in 8443 8444 8445 1080; do
        if lsof -i :$port >/dev/null 2>&1; then
            echo "⚠️  端口 $port 仍被占用:"
            lsof -i :$port
        else
            echo "✅ 端口 $port 已释放"
        fi
    done
    
    echo "清理完成"
}

# 检查状态函数
check_status() {
    echo "节点状态检查:"
    echo "=================="
    
    for pid_file in "$SCRIPT_DIR/logs"/*.pid; do
        if [ -f "$pid_file" ]; then
            node_name=$(basename "$pid_file" .pid)
            pid=$(cat "$pid_file")
            if kill -0 "$pid" 2>/dev/null; then
                echo "✅ $node_name: 运行中 (PID: $pid)"
            else
                echo "❌ $node_name: 已停止"
            fi
        fi
    done
    
    echo ""
    echo "端口检查:"
    echo "=================="
    echo "A 节点 (8443): $(lsof -i :8443 2>/dev/null | grep UDP || echo '未监听')"
    echo "B 节点 (1080): $(lsof -i :1080 2>/dev/null | grep LISTEN || echo '未监听')"
    echo "D-Paris (8444): $(lsof -i :8444 2>/dev/null | grep UDP || echo '未监听')"
    echo "D-Tokyo (8445): $(lsof -i :8445 2>/dev/null | grep UDP || echo '未监听')"
}

# 查看日志函数
show_logs() {
    echo "查看日志 (按 Ctrl+C 退出):"
    echo "=================="
    tail -f "$SCRIPT_DIR/logs"/*.log
}

# 主函数
case "$1" in
    start)
        start_nodes
        ;;
    stop)
        stop_nodes
        ;;
    cleanup)
        cleanup_nodes
        ;;
    restart)
        stop_nodes
        sleep 2
        start_nodes
        ;;
    status)
        check_status
        ;;
    logs)
        show_logs
        ;;
    *)
        echo "使用方法: $0 {start|stop|cleanup|restart|status|logs}"
        echo ""
        echo "命令说明:"
        echo "  start   - 启动所有节点"
        echo "  stop    - 停止所有节点"
        echo "  cleanup - 彻底清理所有节点和进程"
        echo "  restart - 重启所有节点"
        echo "  status  - 检查节点状态"
        echo "  logs    - 查看实时日志"
        echo ""
        echo "节点说明:"
        echo "  A 节点: 入口节点 (127.0.0.1:8443)"
        echo "  B 节点: 中转节点 (127.0.0.1:1080)"
        echo "  D-Paris: 巴黎出口节点 (127.0.0.1:8444)"
        echo "  D-Tokyo: 东京出口节点 (127.0.0.1:8445)"
        exit 1
        ;;
esac 