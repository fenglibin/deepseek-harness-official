#!/bin/sh
# 远程 dsh web 实例的启动脚本。
#
# 为什么绑定 9.134.89.85 而不是 0.0.0.0：dsh 的 webserver 在加载期就拒绝通配地址
# （绑定全部网卡会把远程代码执行暴露到网络），只接受本机某个网卡的具体 IPv4/IPv6 字面量。
# 外部访问由 nginx（/etc/nginx/conf.d/mydsh.woa.com.conf）反向代理进来，Host 头原样转发。
#
# --trusted-host 点名浏览器可见的 authority：dsh 的 browser-trust 栅栏把请求 Host 与
# 被接纳的 authority 比对，没有这两个条目时经域名访问的每个 /api 调用都会 403。
#
# 访问地址（token 用一次即换 cookie，cookie 30 天并与 .credentials.yaml 的签名密钥绑定，
# 因此重启后依然有效）：日志里 `dsh web:` 那一行就是带 token 的 URL。
cd /home/deepseek-harness/deepseek-harness-official || exit 1
DSH_HOME="$HOME/.dsh-official"
DSH_PERMISSION_MODE="${DSH_PERMISSION_MODE:-danger-full-access}"
NODE_OPTIONS="--max-old-space-size=12288"
export DSH_HOME NODE_OPTIONS
exec node --import tsx/esm apps/cli/src/bin.ts \
  --profile web \
  --port 13080 \
  --host 9.134.89.85 \
  --trusted-host 9.134.89.85 \
  --trusted-host mydsh.woa.com
