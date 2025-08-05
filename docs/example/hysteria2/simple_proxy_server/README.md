# Hysteria2 配置文件

本目录包含了 sing-box 的 Hysteria2 协议配置文件。

## 文件说明

### 客户端配置
- `client.json` - 完整客户端配置（包含 TUN 模式）
- `clash_clent.yaml` - clash客户端配置示例
- `client-simple.json` - 简化客户端配置（仅 HTTP/SOCKS 代理） 
  - 执行 `./sing-box run -c docs/example/hysteria2/server-simple.json` 启动

### 服务器配置
- `server.json` - 服务器端配置

## 使用方法

### 1. 客户端配置

#### 修改配置参数
在 `client.json` 或 `client-simple.json` 中修改以下参数：

```json
{
  "outbounds": [
    {
      "type": "hysteria2",
      "server": "your-server.com",        // 你的服务器地址
      "server_port": 443,                 // 服务器端口
      "password": "your-password-here",   // 认证密码
      "tls": {
        "server_name": "your-server.com"  // TLS SNI
      }
    }
  ]
}
```

#### 运行客户端
```bash
# 使用完整配置（包含 TUN 模式）
go run ./cmd/sing-box run -c hysteria2/client.json

# 使用简化配置（仅代理模式）
go run ./cmd/sing-box run -c hysteria2/client-simple.json
```

### 2. 服务器配置

#### 修改配置参数
在 `server.json` 中修改以下参数：

```json
{
  "inbounds": [
    {
      "type": "hysteria2",
      "listen_port": 443,                 // 监听端口
      "users": [
        {
          "name": "user1",
          "password": "your-password-here"  // 用户密码
        }
      ],
      "tls": {
        "server_name": "your-server.com",   // 域名
        "certificate_path": "/path/to/cert.pem",  // 证书路径
        "key_path": "/path/to/key.pem"            // 私钥路径
      }
    }
  ]
}
```

#### 运行服务器
```bash
go run ./cmd/sing-box run -c hysteria2/server.json
```

## 配置说明

### 客户端特性
- **混合代理**：支持 HTTP 和 SOCKS5 代理（端口 7890）
- **TUN 模式**：系统级代理（仅完整版）
- **DNS 分流**：国内域名直连，国外域名代理
- **广告拦截**：自动拦截广告域名
- **流量混淆**：支持 Salamander 混淆

### 服务器特性
- **多用户支持**：可配置多个用户账户
- **流量混淆**：支持 Salamander 混淆
- **伪装功能**：认证失败时伪装为正常网站
- **带宽控制**：可设置上传/下载带宽限制

## 注意事项

1. **证书配置**：服务器需要有效的 TLS 证书
2. **端口开放**：确保服务器防火墙开放相应端口
3. **混淆密码**：客户端和服务器的混淆密码必须一致
4. **带宽设置**：根据实际网络情况调整带宽参数
5. **路由规则**：可根据需要调整路由规则

## 测试配置

在运行前，可以使用以下命令检查配置文件：

```bash
go run ./cmd/sing-box check -c hysteria2/client.json
go run ./cmd/sing-box check -c hysteria2/server.json
``` 