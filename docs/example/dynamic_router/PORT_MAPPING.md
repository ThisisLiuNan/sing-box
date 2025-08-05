# 本地测试端口映射

## 端口分配

为了在本地测试多跳代理，所有节点都使用 `127.0.0.1`，通过不同端口区分：

### 节点端口分配

| 节点 | 端口 | 协议 | 说明 |
|------|----|----|----|
| A 节点 | 8443 | Hysteria2 | 入口节点，接收 Clash 连接 |
| B 节点 | 1080 | SOCKS5 | 中转节点，接收 A 节点连接 |
| B 节点备用 | 1081 | SOCKS5 | B 节点备用端口（用于 urltest） |
| D-Paris | 8444 | Hysteria2 | 巴黎出口节点 |
| D-Tokyo | 8445 | Hysteria2 | 东京出口节点 |

### 客户端端口

| 服务 | 端口 | 说明 |
|------|----|----|
| Clash HTTP | 7890 | HTTP 代理端口 |
| Clash SOCKS5 | 7891 | SOCKS5 代理端口 |
| Clash 重定向 | 7892 | 重定向端口 |
| Clash 混合 | 7893 | 混合端口 |

### Listeners 端口

| Listener | 端口 | 类型 | 路由目标 |
|----------|----|----|----|
| paris_account | 8001 | mixed | A-Node-Paris (用户名: paris) |
| tokyo_account | 8002 | socks | A-Node-Tokyo (用户名: tokyo) |

## 连接流程

### 标准端口路由
```
Clash (7890/7891) 
    ↓
A 节点 (127.0.0.1:8443)
    ↓
B 节点 (127.0.0.1:1080)
    ↓
D 节点 (127.0.0.1:8444/8445)
    ↓
目标网站
```

### Listeners 路由
```
Clash Listeners (8001/8002)
    ↓ (自动路由)
A 节点 (127.0.0.1:8443)
    ↓
B 节点 (127.0.0.1:1080)
    ↓
D 节点 (127.0.0.1:8444/8445)
    ↓
目标网站
```

## 测试命令

### 1. 测试各节点连接

```bash
# 测试 A 节点
curl -x socks5://127.0.0.1:7891 http://httpbin.org/ip

# 测试 B 节点
curl -x socks5://127.0.0.1:1080 http://httpbin.org/ip

# 测试 D-Paris 节点
curl -x socks5://127.0.0.1:8444 http://httpbin.org/ip

# 测试 D-Tokyo 节点
curl -x socks5://127.0.0.1:8445 http://httpbin.org/ip
```

### 2. 测试路由功能

#### 使用 Listeners 路由（推荐）
```bash
# 测试巴黎路由 (端口 8001)
curl -x http://127.0.0.1:8001 http://httpbin.org/ip

# 测试东京路由 (端口 8002)
curl -x socks5://127.0.0.1:8002 http://httpbin.org/ip
```

#### 使用标准端口
```bash
# 测试巴黎路由
curl -x socks5://127.0.0.1:7891 -U paris:123456 http://httpbin.org/ip

# 测试东京路由
curl -x socks5://127.0.0.1:7891 -U tokyo:123456 http://httpbin.org/ip
```

### 3. 检查端口占用

```bash
# 检查所有相关端口
netstat -tlnp | grep -E ":(8443|8444|8445|1080|1081|7890|7891)"

# 或者使用 lsof
lsof -i :8443
lsof -i :8444
lsof -i :8445
lsof -i :1080
lsof -i :1081
lsof -i :7890
lsof -i :7891
```

## 启动顺序

### 1. 启动 D 节点（出口节点）
```bash
# 启动 D-Paris
./sing-box run -c docs/example/dynamic_router/node-D-paris.json

# 启动 D-Tokyo
./sing-box run -c docs/example/dynamic_router/node-D-tokyo.json
```

### 2. 启动 B 节点（中转节点）
```bash
./sing-box run -c docs/example/dynamic_router/node-B.json
```

### 3. 启动 A 节点（入口节点）
```bash
./sing-box run -c docs/example/dynamic_router/node-A.json
```

### 4. 启动 Clash 客户端
```bash
clash -f docs/example/dynamic_router/clash-client.yaml
```

## 一键启动

使用提供的启动脚本：

```bash
cd docs/example/dynamic_router
./start-all.sh start
```

## 故障排除

### 端口冲突

如果遇到端口冲突，可以修改配置文件中的端口：

1. **修改 A 节点端口**：编辑 `node-A.json` 中的 `listen_port`
2. **修改 B 节点端口**：编辑 `node-B.json` 中的 `listen_port`
3. **修改 D 节点端口**：编辑 `node-D-*.json` 中的 `listen_port`
4. **修改 Clash 端口**：编辑 `clash-client.yaml` 中的端口配置

### 检查节点状态

```bash
# 使用启动脚本检查状态
./start-all.sh status

# 查看日志
./start-all.sh logs
```

## 注意事项

1. **端口唯一性**：确保每个节点使用不同的端口
2. **防火墙设置**：本地测试通常不需要防火墙配置
3. **证书路径**：确保证书文件路径正确
4. **权限问题**：确保有足够权限绑定端口

## 扩展新节点

添加新的 D 节点时，选择未使用的端口：

```bash
# 查看已使用的端口
netstat -tlnp | grep 127.0.0.1

# 选择新端口，例如 8446
```

然后更新相应的配置文件即可。 