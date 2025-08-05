# 多跳代理示例配置

## 概述

这是一个基于 sing-box 的多跳代理示例，实现了 `Clash → A → B → D` 的代理链路。

### 拓扑结构

```
Clash  ──hy2/UDP──►  A (sing-box)
                      └─ socks5/TCP* ─►  B-pool (sing-box urltest)
                                            ├─ hy2/UDP ─►  D-paris (sing-box)
                                            └─ hy2/UDP ─►  D-tokyo …
```

## 节点说明

### A 节点 (入口节点)
- **IP**: 127.0.0.1
- **端口**: 8443
- **协议**: Hysteria2
- **功能**: 接收 Clash 连接，转发到 B 节点

### B 节点 (中转节点)
- **IP**: 127.0.0.1
- **端口**: 1080
- **协议**: SOCKS5
- **功能**: 根据用户名路由到不同的 D 节点

### D 节点 (出口节点)
- **D-Paris**: 127.0.0.1:8444
- **D-Tokyo**: 127.0.0.1:8445
- **协议**: Hysteria2
- **功能**: 最终出口节点

## 快速开始

### 1. 准备工作

```bash
# 进入项目根目录
cd /path/to/sing-box

# 构建 sing-box
make build

# 生成证书
cd docs/example/hysteria2
./generate-cert.sh
```

### 2. 启动所有节点

```bash
# 进入多跳代理目录
cd docs/example/dynamic_router

# 给启动脚本执行权限
chmod +x start-all.sh

# 启动所有节点
./start-all.sh start
```

### 3. 启动 Clash 客户端

```bash
# 使用提供的 Clash 配置
clash -f docs/example/dynamic_router/clash-client.yaml
```

### 4. 检查状态

```bash
# 检查节点状态
./start-all.sh status

# 查看日志
./start-all.sh logs
```

### 5. 测试连接

#### 方法一：使用 Listeners 路由（推荐）
```bash
# 测试巴黎路由 (使用 mixed 端口 8001)
curl -x http://127.0.0.1:8001 http://httpbin.org/ip

# 测试东京路由 (使用 socks 端口 8002)
curl -x socks5://127.0.0.1:8002 http://httpbin.org/ip
```

#### 方法二：使用标准端口
```bash
# 测试巴黎路由
curl -x socks5://127.0.0.1:7891 -U paris:123456 http://httpbin.org/ip

# 测试东京路由
curl -x socks5://127.0.0.1:7891 -U tokyo:123456 http://httpbin.org/ip
```

#### 方法三：使用测试脚本
```bash
./test-listeners.sh
```

## 配置详解

### A 节点配置 (node-A.json)

```json
{
  "inbounds": [
    {
      "type": "hysteria2",
      "listen_port": 8443,
      "users": [
        {
          "name": "user_local",
          "password": "123456"
        }
      ]
    }
  ],
  "outbounds": [
    {
      "type": "urltest",
      "tag": "b-pool",
      "outbounds": ["b-node-1", "b-node-2"]
    },
    {
      "type": "socks",
      "tag": "b-node-1",
      "server": "192.168.98.68",
      "server_port": 1080,
      "username": "$AUTH_USER",
      "password": "$AUTH_PASS"
    }
  ]
}
```

**特点：**
- 使用 `urltest` 实现 B 节点池的自动容灾
- 透传认证信息到 B 节点
- 支持多 B 节点负载均衡

### B 节点配置 (node-B.json)

```json
{
  "inbounds": [
    {
      "type": "socks",
      "listen_port": 1080
    }
  ],
  "outbounds": [
    {
      "type": "hysteria2",
      "tag": "d-paris",
      "server": "192.168.98.70",
      "server_port": 8443
    },
    {
      "type": "hysteria2",
      "tag": "d-tokyo",
      "server": "192.168.98.71",
      "server_port": 8443
    }
  ],
  "route": {
    "rules": [
      {
        "auth_user": "paris",
        "outbound": "d-paris"
      },
      {
        "auth_user": "tokyo",
        "outbound": "d-tokyo"
      }
    ]
  }
}
```

**特点：**
- 根据用户名进行路由
- 支持动态路由（无需路由表）
- 易于扩展新的 D 节点

### D 节点配置

**D-Paris (node-D-paris.json):**
```json
{
  "inbounds": [
    {
      "type": "hysteria2",
      "listen_port": 8443,
      "users": [
        {
          "name": "paris_user",
          "password": "paris-password"
        }
      ]
    }
  ]
}
```

**D-Tokyo (node-D-tokyo.json):**
```json
{
  "inbounds": [
    {
      "type": "hysteria2",
      "listen_port": 8443,
      "users": [
        {
          "name": "tokyo_user",
          "password": "tokyo-password"
        }
      ]
    }
  ]
}
```

### Clash 客户端配置

```yaml
proxies:
- name: A-Node-Paris
  type: hysteria2
  server: 192.168.98.67
  port: 8443
  password: 123456
  username: paris  # 路由到巴黎节点

- name: A-Node-Tokyo
  type: hysteria2
  server: 192.168.98.67
  port: 8443
  password: 123456
  username: tokyo  # 路由到东京节点
```

## 工作原理

### 1. 路由机制

1. **Clash 客户端** 连接到 A 节点，在用户名中指定目标
2. **A 节点** 接收连接，透传用户名到 B 节点
3. **B 节点** 根据用户名路由到对应的 D 节点
4. **D 节点** 作为最终出口访问目标网站

### 2. 容灾机制

- **A 节点** 使用 `urltest` 自动检测 B 节点健康状态
- **自动切换**：当某个 B 节点不可用时，自动切换到其他 B 节点
- **负载均衡**：选择延迟最低的 B 节点

### 3. 扩展性

- **添加 D 节点**：只需在 B 节点添加新的 outbound 和路由规则
- **添加 B 节点**：只需在 A 节点的 urltest 中添加新的 outbound
- **无需重启**：支持热更新配置

## 测试验证

### 1. 连接测试

```bash
# 测试 A 节点连接
curl -x socks5://127.0.0.1:7891 http://httpbin.org/ip

# 测试 B 节点连接
curl -x socks5://127.0.0.1:1080 http://httpbin.org/ip

# 测试 D 节点连接
curl -x socks5://127.0.0.1:8444 http://httpbin.org/ip
```

### 2. 路由测试

```bash
# 测试巴黎路由
curl -x socks5://127.0.0.1:7891 -U paris:123456 http://httpbin.org/ip

# 测试东京路由
curl -x socks5://127.0.0.1:7891 -U tokyo:123456 http://httpbin.org/ip
```

### 3. 容灾测试

```bash
# 停止某个 B 节点
./start-all.sh stop

# 检查自动切换
./start-all.sh status
```

## 故障排除

### 1. 常见问题

**问题：节点启动失败**
```bash
# 检查证书
ls -la ../hysteria2/cert/

# 检查端口占用
netstat -tlnp | grep :8443
```

**问题：路由不生效**
```bash
# 检查 B 节点日志
tail -f logs/node-B.log

# 检查用户名是否正确
grep "auth_user" logs/node-B.log
```

**问题：连接超时**
```bash
# 检查网络连通性
ping 127.0.0.1
```

### 2. 日志分析

```bash
# 查看所有日志
./start-all.sh logs

# 查看特定节点日志
tail -f logs/node-A.log
tail -f logs/node-B.log
```

### 3. 性能优化

- **调整 urltest 间隔**：根据网络情况调整检测间隔
- **优化 TLS 配置**：使用更高效的加密套件
- **调整缓冲区大小**：根据网络带宽调整

## 扩展配置

### 添加新的 D 节点

1. **创建 D 节点配置**
```json
{
  "inbounds": [
    {
      "type": "hysteria2",
      "listen_port": 8443,
      "users": [
        {
          "name": "new_user",
          "password": "new-password"
        }
      ]
    }
  ]
}
```

2. **更新 B 节点配置**
```json
{
  "outbounds": [
    {
      "type": "hysteria2",
      "tag": "d-new",
      "server": "127.0.0.1",
      "server_port": 8446
    }
  ],
  "route": {
    "rules": [
      {
        "auth_user": "new",
        "outbound": "d-new"
      }
    ]
  }
}
```

3. **更新 Clash 配置**
```yaml
proxies:
- name: A-Node-New
  type: hysteria2
  server: 127.0.0.1
  port: 8443
  password: 123456
  username: new
```

## 安全建议

1. **强密码**：使用复杂的认证密码
2. **证书管理**：定期更新 TLS 证书
3. **网络隔离**：使用防火墙限制访问
4. **监控告警**：设置节点监控和告警
5. **日志审计**：定期检查访问日志

## 总结

这个多跳代理示例展示了：

- ✅ **单核心架构**：所有节点都使用 sing-box
- ✅ **动态路由**：基于用户名的零配置路由
- ✅ **自动容灾**：urltest 实现的故障转移
- ✅ **易于扩展**：支持热插拔新节点
- ✅ **强安全性**：TLS 加密 + 用户认证

通过这个示例，你可以快速搭建一个生产级别的多跳代理系统！ 