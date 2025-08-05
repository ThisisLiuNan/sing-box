# Hysteria2 本地配置说明

## 配置概述

这是一个简单的 Hysteria2 配置，使用本地自签名证书，适合内网环境使用。

### 服务器配置
- **域名**: `ln.local.com`
- **端口**: `8443`
- **用户**: `user_local`
- **密码**: `123456`
- **证书**: 自签名证书

### 客户端配置
- **服务器**: `192.168.98.67:8443`
- **密码**: `123456`
- **SNI**: `www.bing.com`
- **跳过证书验证**: `true`

## 快速开始

### 1. 生成证书

```bash
# 进入配置目录
cd docs/example/hysteria2

# 生成自签名证书
chmod +x generate-cert.sh
./generate-cert.sh
```

### 2. 启动服务器

```bash
# 检查配置文件
./sing-box check -c server-simple.json

# 启动服务器
./sing-box run -c server-simple.json
```

### 3. 启动客户端

```bash
# 检查客户端配置
./sing-box check -c client-local.json

# 启动客户端
./sing-box run -c client-local.json
```

## 配置文件说明

### 服务器配置 (server-simple.json)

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
      ],
      "tls": {
        "server_name": "ln.local.com",
        "certificate_path": "./cert/cert.pem",
        "key_path": "./cert/key.pem"
      }
    }
  ]
}
```

**特点：**
- 使用本地自签名证书
- 简单的用户认证
- 无混淆和伪装功能
- 适合内网环境

### 客户端配置 (client-local.json)

```json
{
  "outbounds": [
    {
      "type": "hysteria2",
      "server": "192.168.98.67",
      "server_port": 8443,
      "password": "123456",
      "tls": {
        "server_name": "www.bing.com",
        "insecure": true,
        "alpn": ["h3"]
      }
    }
  ]
}
```

**特点：**
- 匹配 Clash 客户端配置
- 跳过证书验证 (`insecure: true`)
- 使用 HTTP/3 ALPN
- 使用 Bing 作为 SNI

## 与 Clash 配置对比

### Clash 配置
```yaml
proxies:
- name: Hysteria2-Office
  type: hysteria2
  server: 192.168.98.67
  port: 8443
  password: 123456
  alpn:
  - h3
  sni: www.bing.com
  skip-cert-verify: true
```

### sing-box 配置
```json
{
  "type": "hysteria2",
  "server": "192.168.98.67",
  "server_port": 8443,
  "password": "123456",
  "tls": {
    "server_name": "www.bing.com",
    "insecure": true,
    "alpn": ["h3"]
  }
}
```

**对应关系：**
- `server` ↔ `server`
- `port` ↔ `server_port`
- `password` ↔ `password`
- `sni` ↔ `tls.server_name`
- `skip-cert-verify: true` ↔ `tls.insecure: true`
- `alpn: [h3]` ↔ `tls.alpn: ["h3"]`

## 注意事项

### 1. 证书相关
- 自签名证书只在本地有效
- 客户端需要设置 `insecure: true` 跳过证书验证
- 生产环境建议使用受信任的 CA 证书

### 2. 网络配置
- 确保服务器防火墙开放 8443 端口
- 确保客户端能访问服务器 IP
- 内网环境需要配置正确的路由

### 3. 安全考虑
- 自签名证书仅用于测试
- 生产环境请使用正式证书
- 定期更换密码和证书

## 故障排除

### 1. 证书错误
```bash
# 检查证书是否正确生成
ls -la cert/
openssl x509 -in cert/cert.pem -text -noout
```

### 2. 连接失败
```bash
# 检查端口是否开放
netstat -tlnp | grep 8443

# 检查防火墙
sudo ufw status
```

### 3. 配置验证
```bash
# 验证服务器配置
./sing-box check -c server-simple.json

# 验证客户端配置
./sing-box check -c client-local.json
```

## 扩展配置

### 添加更多用户
```json
{
  "users": [
    {
      "name": "user_local",
      "password": "123456"
    },
    {
      "name": "user2",
      "password": "654321"
    }
  ]
}
```

### 启用混淆
```json
{
  "obfs": {
    "type": "salamander",
    "password": "your-obfs-password"
  }
}
```

### 启用伪装
```json
{
  "masquerade": "https://www.google.com"
}
``` 