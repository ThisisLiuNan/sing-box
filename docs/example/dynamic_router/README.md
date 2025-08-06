# 多跳代理示例配置

## 概述

这是一个基于 sing-box 的多跳代理示例，实现了 `Clash → A → B → D` 的代理链路，通过不同的密码认证实现动态路由。

### 拓扑结构

```
Clash  ──hy2/UDP──►  A (sing-box) ──socks5/TCP──►  B (sing-box) ──hy2/UDP──►  D (sing-box)
                      │                                │                              │
                      ├─ paris-password ──────────────►├─ paris ─────────────────────►├─ D-Paris
                      └─ tokyo-password ──────────────►└─ tokyo ─────────────────────►└─ D-Tokyo
```

## 节点说明

### A 节点 (入口节点)
- **IP**: 127.0.0.1
- **端口**: 8443
- **协议**: Hysteria2
- **功能**: 接收 Clash 连接，根据密码认证路由到 B 节点

### B 节点 (中转节点)
- **IP**: 127.0.0.1
- **端口**: 1080
- **协议**: SOCKS5
- **功能**: 根据 SOCKS 用户名路由到不同的 D 节点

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
/Volumes/OUT_1T/IdeaProjects/github/clash-rev/bin/dsproxy -f docs/example/dynamic_router/clash-client.yaml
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

#### 方法二：使用测试脚本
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
          "name": "paris",
          "password": "paris-password"
        },
        {
          "name": "tokyo",
          "password": "tokyo-password"
        }
      ]
    }
  ],
  "outbounds": [
    {
      "type": "socks",
      "tag": "b-node-paris",
      "server": "127.0.0.1",
      "server_port": 1080,
      "username": "paris",
      "password": "paris-pass"
    },
    {
      "type": "socks",
      "tag": "b-node-tokyo",
      "server": "127.0.0.1",
      "server_port": 1080,
      "username": "tokyo",
      "password": "tokyo-pass"
    }
  ],
  "route": {
    "rules": [
      {
        "auth_user": "paris",
        "outbound": "b-node-paris"
      },
      {
        "auth_user": "tokyo",
        "outbound": "b-node-tokyo"
      }
    ]
  }
}
```

**特点：**
- 使用不同的密码区分用户身份
- 基于 `auth_user` 规则进行路由
- 硬编码 SOCKS 出站的用户名和密码

### B 节点配置 (node-B.json)

```json
{
  "inbounds": [
    {
      "type": "socks",
      "listen_port": 1080,
      "users": [
        {
          "username": "paris",
          "password": "paris-pass"
        },
        {
          "username": "tokyo",
          "password": "tokyo-pass"
        }
      ]
    }
  ],
  "outbounds": [
    {
      "type": "hysteria2",
      "tag": "d-paris",
      "server": "127.0.0.1",
      "server_port": 8444
    },
    {
      "type": "hysteria2",
      "tag": "d-tokyo",
      "server": "127.0.0.1",
      "server_port": 8445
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
- 根据 SOCKS 用户名进行路由
- 支持动态路由（无需路由表）
- 易于扩展新的 D 节点

### D 节点配置

**D-Paris (node-D-paris.json):**
```json
{
  "inbounds": [
    {
      "type": "hysteria2",
      "listen_port": 8444,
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
      "listen_port": 8445,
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
# 多账号 inbound 配置
listeners:
  - name: paris_account
    type: mixed
    port: 8001
    listen: 127.0.0.1
    
  - name: tokyo_account
    type: socks
    port: 8002
    listen: 127.0.0.1

proxies:
- name: A-Node-Paris
  type: hysteria2
  server: 127.0.0.1
  port: 8443
  password: paris-password
  alpn:
  - h3
  sni: www.bing.com
  skip-cert-verify: true

- name: A-Node-Tokyo
  type: hysteria2
  server: 127.0.0.1
  port: 8443
  password: tokyo-password
  alpn:
  - h3
  sni: www.bing.com
  skip-cert-verify: true

proxy-groups:
- name: Paris-Proxy
  type: select
  proxies:
  - A-Node-Paris
  - DIRECT

- name: Tokyo-Proxy
  type: select
  proxies:
  - A-Node-Tokyo
  - DIRECT

# 基于 inbound 名称的路由规则
rules:
- IN-NAME,paris_account,Paris-Proxy
- IN-NAME,tokyo_account,Tokyo-Proxy
- MATCH,Proxy
```

## 工作原理

### 1. 路由机制

#### 巴黎路由链：
1. **Clash (端口 8001)** → **A 节点** → `paris-password` 认证 → `[paris]` 用户
2. **A 节点** → `auth_user: "paris"` → `b-node-paris` → **B 节点** → `paris` 用户认证
3. **B 节点** → `auth_user: "paris"` → `d-paris` → **D-Paris 节点** → 直接出站

#### 东京路由链：
1. **Clash (端口 8002)** → **A 节点** → `tokyo-password` 认证 → `[tokyo]` 用户
2. **A 节点** → `auth_user: "tokyo"` → `b-node-tokyo` → **B 节点** → `tokyo` 用户认证
3. **B 节点** → `auth_user: "tokyo"` → `d-tokyo` → **D-Tokyo 节点** → 直接出站

### 2. 认证机制

- **Hysteria2 认证**：使用不同的密码区分用户身份
- **SOCKS5 认证**：使用用户名和密码进行认证
- **路由规则**：基于 `auth_user` 进行动态路由

### 3. 扩展性

- **添加新的路由**：只需在 A 节点添加新的用户和出站配置
- **添加新的 D 节点**：只需在 B 节点添加新的 outbound 和路由规则
- **无需重启**：支持热更新配置

## 测试验证

### 1. 连接测试

```bash
# 测试巴黎路由
curl -x http://127.0.0.1:8001 http://httpbin.org/ip

# 测试东京路由
curl -x socks5://127.0.0.1:8002 http://httpbin.org/ip
```

### 2. 日志验证

```bash
# 查看 A 节点日志
tail -f logs/node-A.log

# 查看 B 节点日志
tail -f logs/node-B.log
```

**预期日志输出：**
```
# A 节点日志
[paris] inbound connection to ...
outbound/socks[b-node-paris]: outbound connection to ...

[tokyo] inbound connection to ...
outbound/socks[b-node-tokyo]: outbound connection to ...

# B 节点日志
[paris] inbound connection to ...
outbound/hysteria2[d-paris]: outbound connection to ...

[tokyo] inbound connection to ...
outbound/hysteria2[d-tokyo]: outbound connection to ...
```

## 故障排除

### 1. 常见问题

**问题：节点启动失败**
```bash
# 检查证书
ls -la ../hysteria2/cert/

# 检查端口占用
lsof -i :8443
lsof -i :1080
```

**问题：路由不生效**
```bash
# 检查 A 节点日志
tail -f logs/node-A.log

# 检查 B 节点日志
tail -f logs/node-B.log

# 检查用户认证是否正确
grep "auth_user" logs/node-A.log
grep "auth_user" logs/node-B.log
```

**问题：连接超时**
```bash
# 检查网络连通性
ping 127.0.0.1

# 检查 Clash 是否正常运行
lsof -i :8001
lsof -i :8002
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

- **调整缓冲区大小**：根据网络带宽调整
- **优化 TLS 配置**：使用更高效的加密套件
- **监控连接数**：避免连接数过多

## 扩展配置

### 添加新的路由

1. **更新 A 节点配置**
```json
{
  "inbounds": [
    {
      "type": "hysteria2",
      "users": [
        {
          "name": "new",
          "password": "new-password"
        }
      ]
    }
  ],
  "outbounds": [
    {
      "type": "socks",
      "tag": "b-node-new",
      "username": "new",
      "password": "new-pass"
    }
  ],
  "route": {
    "rules": [
      {
        "auth_user": "new",
        "outbound": "b-node-new"
      }
    ]
  }
}
```

2. **更新 B 节点配置**
```json
{
  "inbounds": [
    {
      "type": "socks",
      "users": [
        {
          "username": "new",
          "password": "new-pass"
        }
      ]
    }
  ],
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
listeners:
  - name: new_account
    type: mixed
    port: 8003
    listen: 127.0.0.1

proxies:
- name: A-Node-New
  type: hysteria2
  server: 127.0.0.1
  port: 8443
  password: new-password

proxy-groups:
- name: New-Proxy
  type: select
  proxies:
  - A-Node-New
  - DIRECT

rules:
- IN-NAME,new_account,New-Proxy
```

## 安全建议

1. **强密码**：使用复杂的认证密码
2. **证书管理**：定期更新 TLS 证书
3. **网络隔离**：使用防火墙限制访问
4. **监控告警**：设置节点监控和告警
5. **日志审计**：定期检查访问日志

## 总结

这个多跳代理示例展示了：

- ✅ **基于密码的路由**：通过不同的 Hysteria2 密码实现用户识别
- ✅ **动态路由**：基于 `auth_user` 的零配置路由
- ✅ **Listeners 机制**：Clash 的 Listeners 实现端口级路由
- ✅ **易于扩展**：支持热插拔新路由
- ✅ **强安全性**：TLS 加密 + 多层用户认证

通过这个示例，你可以快速搭建一个生产级别的多跳代理系统！ 