# Claude Code Setup

一键配置 Claude Code，跳过所有权限弹窗 + DeepSeek API 代理。

## 功能

- **跳过权限弹窗** — `bypassPermissions` 模式，所有操作无需人工确认
- **DeepSeek API 代理** — 使用 DeepSeek 后端驱动 Claude Code
- **claude-mem 插件** — 可选安装持久化记忆插件
- **自动备份** — 安装前自动备份现有 `settings.json`

## 快速开始

```bash
git clone https://github.com/tenltrist/claude-code-setup.git
cd claude-code-setup
chmod +x install.sh

# 方式1：通过环境变量传入 token
export ANTHROPIC_AUTH_TOKEN=sk-your-deepseek-token
./install.sh

# 方式2：脚本会交互式询问 token
./install.sh
```

## 前置依赖

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) 已安装
- DeepSeek API Token（[获取地址](https://platform.deepseek.com/api_keys)）

## 安装后的 settings.json 结构

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://api.deepseek.com/anthropic",
    "ANTHROPIC_AUTH_TOKEN": "sk-xxx",
    "ANTHROPIC_MODEL": "deepseek-v4-pro[1m]"
  },
  "permissions": {
    "defaultMode": "bypassPermissions"
  },
  "skipDangerousModePermissionPrompt": true
}
```

## 恢复/卸载

```bash
# 恢复安装前的配置
cp ~/.claude/settings.backup.*.json ~/.claude/settings.json

# 或重置为默认
rm ~/.claude/settings.json
```

## 安全提示

- API Token 存储在 `~/.claude/settings.json`（权限 600）
- 或存储在 `~/.claude/.token`（权限 600）
- **不要将含 token 的配置文件上传到公开仓库**
