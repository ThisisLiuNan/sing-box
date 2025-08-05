#!/bin/bash

# 创建证书目录
mkdir -p cert

# 生成私钥
openssl genrsa -out cert/key.pem 2048

# 生成证书签名请求 (CSR)
openssl req -new -key cert/key.pem -out cert/cert.csr -subj "/C=CN/ST=Beijing/L=Beijing/O=Local/OU=Local/CN=ln.local.com"

# 生成自签名证书
openssl x509 -req -days 365 -in cert/cert.csr -signkey cert/key.pem -out cert/cert.pem

# 清理临时文件
rm cert/cert.csr

# 设置权限
chmod 600 cert/key.pem
chmod 644 cert/cert.pem

echo "自签名证书已生成："
echo "- 私钥: cert/key.pem"
echo "- 证书: cert/cert.pem"
echo "- 域名: ln.local.com"
echo "- 有效期: 365天" 