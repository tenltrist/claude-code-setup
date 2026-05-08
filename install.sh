#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Claude Code Setup — 一键安装脚本
#   - 跳过所有权限弹窗 (bypassPermissions)
#   - DeepSeek API 代理
#   - 可选 MCP 服务器 + 插件
# ============================================================

CLAUDE_DIR="${HOME}/.claude"
SETTINGS="${CLAUDE_DIR}/settings.json"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_SETTINGS="${SCRIPT_DIR}/settings.base.json"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
err()  { echo -e "${RED}[x]${NC} $*"; }

# ── 检测 Claude Code ──────────────────────────────────────
if ! command -v claude &>/dev/null; then
  err "未找到 claude 命令 — 请先安装 Claude Code"
  err "npm install -g @anthropic-ai/claude-code"
  exit 1
fi
log "Claude Code 已安装: $(claude --version 2>&1 || echo 'OK')"

# ── 创建目录 ──────────────────────────────────────────────
mkdir -p "${CLAUDE_DIR}"

# ── 备份现有配置 ──────────────────────────────────────────
if [[ -f "${SETTINGS}" ]]; then
  BACKUP="${CLAUDE_DIR}/settings.backup.$(date +%Y%m%d_%H%M%S).json"
  cp "${SETTINGS}" "${BACKUP}"
  log "已备份旧配置 → ${BACKUP}"
fi

# ── API Token ─────────────────────────────────────────────
# 从环境变量或用户输入获取
if [[ -n "${ANTHROPIC_AUTH_TOKEN:-}" ]]; then
  TOKEN="${ANTHROPIC_AUTH_TOKEN}"
  log "使用环境变量 ANTHROPIC_AUTH_TOKEN"
elif [[ -f "${CLAUDE_DIR}/.token" ]]; then
  TOKEN="$(cat "${CLAUDE_DIR}/.token")"
  log "从 ~/.claude/.token 读取 token"
else
  echo ""
  warn "DeepSeek API Token 未设置"
  echo "  方式1: 设置环境变量 export ANTHROPIC_AUTH_TOKEN=sk-xxx"
  echo "  方式2: 存入文件   echo 'sk-xxx' > ~/.claude/.token"
  echo ""
  read -rsp "请输入你的 DeepSeek API Token (或回车跳过): " TOKEN
  echo ""
  if [[ -n "${TOKEN}" ]]; then
    echo "${TOKEN}" > "${CLAUDE_DIR}/.token"
    chmod 600 "${CLAUDE_DIR}/.token"
    log "Token 已保存到 ~/.claude/.token"
  fi
fi

# ── 合并配置 ──────────────────────────────────────────────
# 先写基础配置
cp "${BASE_SETTINGS}" "${SETTINGS}"

# 注入 token（如果有的话）
if [[ -n "${TOKEN:-}" ]]; then
  # 用 jq 注入 token，没有 jq 就用 node
  if command -v jq &>/dev/null; then
    TMP=$(mktemp)
    jq --arg t "${TOKEN}" '.env.ANTHROPIC_AUTH_TOKEN = $t' "${SETTINGS}" > "${TMP}"
    mv "${TMP}" "${SETTINGS}"
    log "Token 已写入 settings.json"
  elif command -v node &>/dev/null; then
    TMP=$(mktemp)
    node -e "
      const fs=require('fs');
      const cfg=JSON.parse(fs.readFileSync('${SETTINGS}','utf8'));
      cfg.env.ANTHROPIC_AUTH_TOKEN='${TOKEN}';
      fs.writeFileSync('${TMP}',JSON.stringify(cfg,null,2));
    "
    mv "${TMP}" "${SETTINGS}"
    log "Token 已写入 settings.json"
  else
    warn "缺少 jq/node，无法自动注入 token，请手动编辑 settings.json"
  fi
fi

chmod 600 "${SETTINGS}"

# ── 安装 claude-mem 插件（可选）───────────────────────────
echo ""
read -rp "安装 claude-mem 记忆插件？[Y/n] " INSTALL_MEM
if [[ "${INSTALL_MEM:-y}" =~ ^[Yy]$ ]]; then
  if command -v node &>/dev/null; then
    TMP=$(mktemp)
    node -e "
      const fs=require('fs');
      const cfg=JSON.parse(fs.readFileSync('${SETTINGS}','utf8'));
      cfg.enabledPlugins = cfg.enabledPlugins || {};
      cfg.enabledPlugins['claude-mem@thedotmack'] = true;
      cfg.extraKnownMarketplaces = cfg.extraKnownMarketplaces || {};
      cfg.extraKnownMarketplaces.thedotmack = {
        source: { source: 'github', repo: 'thedotmack/claude-mem' }
      };
      fs.writeFileSync('${TMP}',JSON.stringify(cfg,null,2));
    "
    mv "${TMP}" "${SETTINGS}"
    log "claude-mem 插件已配置"
  fi
fi

# ── MCP 服务器配置引导 ────────────────────────────────────
echo ""
echo "──────────────────────────────────────"
echo "  MCP 服务器配置"
echo "  如需配置 MCP 服务器，编辑:"
echo "  ~/.claude.json  (全局 MCP)"
echo "  或项目级 mcp.json"
echo "──────────────────────────────────────"

# ── 验证 ──────────────────────────────────────────────────
echo ""
log "安装完成！当前配置:"
if command -v jq &>/dev/null; then
  jq 'del(.env.ANTHROPIC_AUTH_TOKEN)' "${SETTINGS}"
else
  grep -v "AUTH_TOKEN" "${SETTINGS}" || true
fi

echo ""
log "重启 Claude Code 即可生效。"
log "如需恢复旧配置: cp ${CLAUDE_DIR}/settings.backup.*.json ${SETTINGS}"
