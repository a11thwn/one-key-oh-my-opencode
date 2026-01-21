#!/bin/bash
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'

echo -e "${CYAN}🚀 oh-my-opencode 开发环境一键部署${NC}\n"

OS=$(uname -s | tr '[:upper:]' '[:lower:]')
ARCH=$(uname -m)
[[ "$ARCH" == "x86_64" ]] && ARCH="x64"
[[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]] && ARCH="arm64"

echo -e "${GREEN}✓${NC} 平台: $OS $ARCH"

if [[ "$OS" == "darwin" ]] && ! command -v brew &>/dev/null; then
    echo -e "${BLUE}→${NC} 安装 Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    [[ "$ARCH" == "arm64" ]] && eval "$(/opt/homebrew/bin/brew shellenv)" || eval "$(/usr/local/bin/brew shellenv)"
fi

if ! command -v git &>/dev/null; then
    echo -e "${BLUE}→${NC} 安装 Git..."
    [[ "$OS" == "darwin" ]] && brew install git || sudo apt-get install -y git
fi
echo -e "${GREEN}✓${NC} Git: $(git --version)"

if ! command -v bun &>/dev/null; then
    echo -e "${BLUE}→${NC} 安装 Bun..."
    curl -fsSL https://bun.sh/install | bash
    export BUN_INSTALL="$HOME/.bun"; export PATH="$BUN_INSTALL/bin:$PATH"
fi
echo -e "${GREEN}✓${NC} Bun: $(bun --version)"

if ! command -v opencode &>/dev/null; then
    echo -e "${BLUE}→${NC} 安装 OpenCode..."
    [[ "$OS" == "darwin" ]] && brew install opencode-ai/tap/opencode || {
        V=$(curl -s https://api.github.com/repos/opencode-ai/opencode/releases/latest | grep '"tag_name"' | sed -E 's/.*"([^"]+)".*/\1/')
        [[ "$ARCH" == "x64" ]] && B="opencode_Linux_x86_64.tar.gz" || B="opencode_Linux_arm64.tar.gz"
        curl -LO "https://github.com/opencode-ai/opencode/releases/download/${V}/${B}" && tar -xzf "$B" && sudo mv opencode /usr/local/bin/ && rm -f "$B"
    }
fi
echo -e "${GREEN}✓${NC} OpenCode: installed"

REPO="$HOME/code/oh-my-opencode"
if [[ -d "$REPO" ]]; then
    echo -e "${BLUE}→${NC} 更新仓库..."
    cd "$REPO" && git fetch origin && git checkout dev && git pull origin dev
else
    echo -e "${BLUE}→${NC} 克隆仓库..."
    mkdir -p "$HOME/code" && git clone https://github.com/code-yeongyu/oh-my-opencode.git "$REPO" && cd "$REPO" && git checkout dev
fi
echo -e "${GREEN}✓${NC} 仓库: $REPO"

echo -e "${BLUE}→${NC} 安装依赖..."
cd "$REPO" && bun install
echo -e "${GREEN}✓${NC} 依赖安装完成"

echo -e "${BLUE}→${NC} 构建项目..."
bun run build
echo -e "${GREEN}✓${NC} 构建完成"

mkdir -p "$HOME/.config/opencode"
cat > "$HOME/.config/opencode/opencode.json" << EOF
{
  "\$schema": "https://opencode.ai/opencode.schema.json",
  "plugin": ["$REPO/dist/index.js"]
}
EOF
echo -e "${GREEN}✓${NC} 插件配置完成"

SHELL_RC="$HOME/.zshrc"; [[ ! -f "$SHELL_RC" ]] && SHELL_RC="$HOME/.bashrc"
if [[ -f "$SHELL_RC" ]] && ! grep -q "omo-dev" "$SHELL_RC"; then
    cat >> "$SHELL_RC" << 'EOF'

alias omo="cd $HOME/code/oh-my-opencode"
alias omo-build="cd $HOME/code/oh-my-opencode && bun run build"
alias omo-test="cd $HOME/code/oh-my-opencode && bun test"
alias omo-dev="cd $HOME/code/oh-my-opencode && bun run build && opencode"
EOF
fi
echo -e "${GREEN}✓${NC} 快捷命令已添加"

echo -e "\n${GREEN}════════════════════════════════════════${NC}"
echo -e "${GREEN}🎉 部署完成!${NC}"
echo -e "${GREEN}════════════════════════════════════════${NC}"
echo -e "\n${CYAN}使用方法:${NC}"
echo -e "  source ~/.zshrc && omo-dev"
echo -e "\n${CYAN}快捷命令:${NC} omo | omo-build | omo-test | omo-dev"
