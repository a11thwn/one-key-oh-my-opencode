# 🚀 One-Key Oh-My-OpenCode

一键部署 [oh-my-opencode](https://github.com/code-yeongyu/oh-my-opencode) 开发环境，自动应用 **WIBG (Work In Background)** 后台执行功能补丁。

## 快速开始

```bash
# 方式 1: 远程一键执行
curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/one-key-oh-my-opencode/main/setup-omo-wibg.sh | bash

# 方式 2: 克隆后执行
git clone https://github.com/YOUR_USERNAME/one-key-oh-my-opencode.git
cd one-key-oh-my-opencode
./setup-omo-wibg.sh

# 完成后
source ~/.zshrc
omo-dev
```

## 脚本说明

| 脚本 | 说明 |
|------|------|
| `setup-omo-wibg.sh` | **推荐** - 完整版，含 WIBG 补丁和所有插件 |
| `setup-omo-quick.sh` | 精简版，仅安装原版 oh-my-opencode |
| `setup-oh-my-opencode-dev.sh` | 详细版，带交互式提示 |

## 自动安装内容

### 依赖工具

- **Homebrew** (macOS)
- **Git**
- **Bun** (JavaScript 运行时)
- **OpenCode CLI**

### 插件配置

脚本会自动配置以下插件到 `~/.config/opencode/opencode.json`:

```json
{
  "plugin": [
    "~/code/oh-my-opencode/dist/index.js",
    "opencode-antigravity-auth@1.3.0",
    "@thecto/opencode-debug-plugin@latest",
    "opencode-mystatus@1.0.1",
    "opencode-tui-image-clipboard-fix@latest",
    "@franlol/opencode-md-table-formatter@0.0.3"
  ]
}
```

### 快捷命令

安装后可使用以下命令:

| 命令 | 功能 |
|------|------|
| `omo` | 进入 oh-my-opencode 项目目录 |
| `omo-build` | 构建项目 |
| `omo-test` | 运行测试 |
| `omo-dev` | 构建并启动 OpenCode |

## WIBG 功能

WIBG (Work In Background) 是本脚本自动应用的补丁，允许你将任务委托给后台 Agent 执行。

### 使用方法

```
-wibg 帮我搜索所有使用 useState 的组件

后台执行 分析这个项目的架构

wibg 查找所有 API 调用
```

### 触发关键词

| 关键词 | 语言 |
|--------|------|
| `-wibg`, `wibg` | English |
| `work in background` | English |
| `后台执行`, `后台任务` | 中文 |

### 工作原理

1. 检测到关键词后，注入 WIBG 系统提示
2. Agent 将任务委托给合适的后台 Agent (explore/librarian/oracle/general)
3. 立即返回任务 ID，用户可继续其他工作
4. 任务完成后自动通知

## 支持平台

| 平台 | 架构 | 状态 |
|------|------|------|
| macOS | arm64 (M1/M2/M3) | ✅ |
| macOS | x64 (Intel) | ✅ |
| Linux | x64 | ✅ |
| Linux | arm64 | ✅ |

## 目录结构

```
~/code/oh-my-opencode/     # oh-my-opencode 源码
~/.config/opencode/        # OpenCode 配置目录
  └── opencode.json        # 插件配置文件
```

## 更新

```bash
# 更新 oh-my-opencode 并重新应用补丁
cd ~/code/oh-my-opencode
git fetch origin && git checkout dev && git pull origin dev
./path/to/setup-omo-wibg.sh
```

或直接重新运行脚本，会自动拉取最新代码并重新应用补丁。

## 故障排除

### Bun 未找到

```bash
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
```

### 构建失败

```bash
cd ~/code/oh-my-opencode
bun install
bun run build
```

### 补丁冲突

如果上游代码变更导致补丁失败:

```bash
cd ~/code/oh-my-opencode
git checkout -- .  # 恢复原始文件
git pull origin dev
# 重新运行脚本
```

## 相关链接

- [oh-my-opencode](https://github.com/code-yeongyu/oh-my-opencode) - 原项目
- [OpenCode](https://github.com/opencode-ai/opencode) - OpenCode CLI
- [Sisyphus Labs](https://sisyphuslabs.ai) - Sisyphus 商业版

## License

MIT
