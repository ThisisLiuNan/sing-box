# Clash 配置更新说明

## 修改内容

已将 `clash_client.yaml` 配置文件更新为匹配当前的 sing-box 服务配置。

### 主要修改

#### 1. 代理配置更新

**修改前：**
```yaml
proxies:
- name: Hysteria2-Office
  type: hysteria2
  server: 192.168.98.28
  port: 8443
  password: my-office-token
  alpn:
  - h3
  sni: www.bing.com
  skip-cert-verify: true
```

**修改后：**
```yaml
proxies:
- name: Hysteria2-Local
  type: hysteria2
  server: 192.168.98.67
  port: 8443
  password: 123456
  alpn:
  - h3
  sni: www.bing.com
  skip-cert-verify: true
```

#### 2. 代理组更新

**修改前：**
```yaml
proxy-groups:
- name: Proxy
  type: select
  proxies:
  - Hysteria2-Office
  - DIRECT
```

**修改后：**
```yaml
proxy-groups:
- name: Proxy
  type: select
  proxies:
  - Hysteria2-Local
  - DIRECT
```

### 配置对比

| 配置项 | 原配置 | 新配置 | 说明 |
|--------|--------|--------|------|
| 代理名称 | `Hysteria2-Office` | `Hysteria2-Local` | 更改为本地配置标识 |
| 服务器地址 | `192.168.98.28` | `192.168.98.67` | 匹配 sing-box 服务器 |
| 端口 | `8443` | `8443` | 保持不变 |
| 密码 | `my-office-token` | `123456` | 匹配 sing-box 用户密码 |
| SNI | `www.bing.com` | `www.bing.com` | 保持不变 |
| 跳过证书验证 | `true` | `true` | 保持不变 |

## 使用方法

### 1. 启动 sing-box 服务器

```bash
# 在 sing-box 项目根目录
./sing-box run -c docs/example/hysteria2/server-simple.json
```

### 2. 启动 Clash 客户端

```bash
# 使用修改后的配置文件
clash -f docs/example/hysteria2/clash_client.yaml
```

### 3. 验证连接

- 检查 Clash 日志确认连接成功
- 测试网络连接是否正常
- 验证代理是否生效

## 配置说明

### 服务器端配置 (sing-box)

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
        "certificate_path": "docs/example/hysteria2/cert/cert.pem",
        "key_path": "docs/example/hysteria2/cert/key.pem"
      }
    }
  ]
}
```

### 客户端配置 (Clash)

```yaml
proxies:
- name: Hysteria2-Local
  type: hysteria2
  server: 192.168.98.67
  port: 8443
  password: 123456
  alpn:
  - h3
  sni: www.bing.com
  skip-cert-verify: true
```

## 注意事项

### 1. 证书验证
- Clash 配置中设置了 `skip-cert-verify: true`
- 这是因为使用了自签名证书
- 生产环境建议使用受信任的证书

### 2. 网络配置
- 确保服务器 IP `192.168.98.67` 可访问
- 确保端口 `8443` 已开放
- 检查防火墙设置

### 3. 多账号支持
- 当前配置支持多账号 inbound
- 可以通过不同的端口访问不同的代理配置
- 端口 7997 (HTTP/SOCKS) 和 7998 (SOCKS)

## 故障排除

### 1. 连接失败
```bash
# 检查服务器是否运行
netstat -tlnp | grep 8443

# 检查防火墙
sudo ufw status
```

### 2. 证书错误
- 确认 `skip-cert-verify: true` 已设置
- 检查服务器证书是否正确生成

### 3. 配置验证
```bash
# 验证 Clash 配置
clash -t -f clash_client.yaml
```

## 扩展配置

### 添加更多代理
```yaml
proxies:
- name: Hysteria2-Local
  type: hysteria2
  server: 192.168.98.67
  port: 8443
  password: 123456
  alpn: [h3]
  sni: www.bing.com
  skip-cert-verify: true

- name: Hysteria2-Backup
  type: hysteria2
  server: 192.168.98.68
  port: 8443
  password: 654321
  alpn: [h3]
  sni: www.google.com
  skip-cert-verify: true
```

### 配置代理组
```yaml
proxy-groups:
- name: Proxy
  type: select
  proxies:
  - Hysteria2-Local
  - Hysteria2-Backup
  - DIRECT

- name: Auto
  type: url-test
  proxies:
  - Hysteria2-Local
  - Hysteria2-Backup
  url: http://www.gstatic.com/generate_204
  interval: 300
``` 