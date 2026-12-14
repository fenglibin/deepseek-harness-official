#!/bin/sh
# Local `dsh web` launcher —— **官方 dsh 专用实例**。
#
# 本机同时跑两套 dsh，靠 HOME 与端口两条线隔离，缺一条就会互相抢配置或抢端口：
#   官方版（本仓库）          : DSH_HOME=~/.dsh-official   端口 13080
#   改造版（../deepseek-harness）: DSH_HOME=~/.dsh          端口 3080（缺省值）
#
# 为什么用 DSH_HOME 而不是改 profile：dsh 的所有可变状态（profiles、sessions、logs、
# credentials、storages、用户层 cordis 配置）都从 resolveDshHome() 派生
# （见 packages/util/home-paths/src/index.ts），换 home 即彻底分家，两套互不可见。
#
# 为什么端口用命令行参数：packages/boot/cmdline/src/index.ts 的
# `ctx.webStartup.port ?? 3080` —— 命令行 --port 覆盖配置值，所以隔离端口不需要动
# 任何配置文件（也就不需要在两边同步配置）。
#
# The heap ceiling is explicit so `session-controller heap watermark` has a
# ceiling to report against; the default 4 GB is a Node default, not a policy.
#
# Do NOT add `--heapsnapshot-near-heap-limit` here. V8 builds the snapshot graph
# synchronously on the main thread before it streams anything, so at a
# multi-gigabyte heap the process stops answering HTTP for as long as the graph
# takes to build — and the graph itself costs multiples of the heap. A near-limit
# capture therefore turns a crash that leaves a FATAL ERROR and a watermark curve
# into an unbounded stall that leaves neither. Capture a snapshot deliberately
# (from a live inspector session, or with a small heap in a reproduction).
cd ..

# 证书参数：默认不带证书启动。需要把本地会话投影到远程 DSH 时，加 `--with-remote-ca`
# 设置 NODE_EXTRA_CA_CERTS，让本地 bridge 信任远程 proxy 的自签 wss 证书（证书文件在
# ~/.dsh-official/certs-remote-ca.pem）；否则 bridge 的 TLS 握手会失败，远程端显示「本地未连接」。
WITH_REMOTE_CA=0
for arg in "$@"; do
  case "$arg" in
    --with-remote-ca) WITH_REMOTE_CA=1 ;;
    *) echo "未知参数: $arg（仅支持 --with-remote-ca）" >&2; exit 2 ;;
  esac
done

if [ "$WITH_REMOTE_CA" -eq 1 ]; then
  CA_FILE="$HOME/.dsh-official/certs-remote-ca.pem"
  if [ ! -f "$CA_FILE" ]; then
    echo "找不到 CA 文件: $CA_FILE" >&2
    exit 1
  fi
  export NODE_EXTRA_CA_CERTS="$CA_FILE"
fi

# 本机 macOS 的 sandbox-exec 无法 sandbox_apply（Operation not permitted），
# 默认 workspace-write 会让每个新会话开局的 bash 直接 fail-closed 抛
# SANDBOX_UNAVAILABLE。base bundle 用这个环境变量同时决定 sandbox-policy.mode
# 与 approval.policy，故在此设部署默认；外部仍可用
# `DSH_PERMISSION_MODE=workspace-write ./run.sh` 覆盖回受限模式。
DSH_HOME="$HOME/.dsh-official" \
  DSH_PERMISSION_MODE="${DSH_PERMISSION_MODE:-danger-full-access}" \
  NODE_OPTIONS="--max-old-space-size=12288" \
  pnpm run dsh --profile web --port 13080
