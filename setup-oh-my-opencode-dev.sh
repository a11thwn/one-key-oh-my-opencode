#!/bin/bash
# ============================================================
# oh-my-opencode 开发环境一键部署脚本
# 
# 用法: 
#   curl -fsSL https://raw.githubusercontent.com/YOUR_REPO/setup.sh | bash
#   或
#   ./setup-oh-my-opencode-dev.sh
#
# 支持: macOS (arm64/x64), Linux (x64/arm64)
# ============================================================

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 图标
CHECK="✓"
CROSS="✗"
ARROW="→"
ROCKET="🚀"

print_header() {
    echo ""
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${NC}     ${ROCKET} ${GREEN}oh-my-opencode 开发环境一键部署${NC}                       ${CYAN}║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

print_step() {
    echo -e "${BLUE}${ARROW}${NC} $1"
}

print_success() {
    echo -e "${GREEN}${CHECK}${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}!${NC} $1"
}

print_error() {
    echo -e "${RED}${CROSS}${NC} $1"
}

# 检测操作系统和架构
detect_platform() {
    OS=$(uname -s | tr '[:upper:]' '[:lower:]')
    ARCH=$(uname -m)
    
    case "$ARCH" in
        x86_64) ARCH="x64" ;;
        aarch64|arm64) ARCH="arm64" ;;
        *) print_error "不支持的架构: $ARCH"; exit 1 ;;
    esac
    
    case "$OS" in
        darwin) PLATFORM="macOS" ;;
        linux) PLATFORM="Linux" ;;
        *) print_error "不支持的操作系统: $OS"; exit 1 ;;
    esac
    
    print_success "检测到平台: ${PLATFORM} ${ARCH}"
}

# 检查并安装 Homebrew (macOS)
install_homebrew() {
    if [[ "$OS" == "darwin" ]]; then
        if ! command -v brew &> /dev/null; then
            print_step "安装 Homebrew..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
            
            # 添加到 PATH
            if [[ "$ARCH" == "arm64" ]]; then
                echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
                eval "$(/opt/homebrew/bin/brew shellenv)"
            else
                echo 'eval "$(/usr/local/bin/brew shellenv)"' >> ~/.zprofile
                eval "$(/usr/local/bin/brew shellenv)"
            fi
            print_success "Homebrew 安装完成"
        else
            print_success "Homebrew 已安装"
        fi
    fi
}

# 检查并安装 Git
install_git() {
    if ! command -v git &> /dev/null; then
        print_step "安装 Git..."
        if [[ "$OS" == "darwin" ]]; then
            brew install git
        else
            sudo apt-get update && sudo apt-get install -y git || \
            sudo yum install -y git || \
            sudo pacman -S --noconfirm git
        fi
        print_success "Git 安装完成"
    else
        print_success "Git 已安装: $(git --version)"
    fi
}

# 检查并安装 Bun
install_bun() {
    if ! command -v bun &> /dev/null; then
        print_step "安装 Bun..."
        curl -fsSL https://bun.sh/install | bash
        
        # 添加到当前 shell
        export BUN_INSTALL="$HOME/.bun"
        export PATH="$BUN_INSTALL/bin:$PATH"
        
        # 添加到 shell 配置
        SHELL_CONFIG=""
        if [[ -f "$HOME/.zshrc" ]]; then
            SHELL_CONFIG="$HOME/.zshrc"
        elif [[ -f "$HOME/.bashrc" ]]; then
            SHELL_CONFIG="$HOME/.bashrc"
        fi
        
        if [[ -n "$SHELL_CONFIG" ]]; then
            if ! grep -q "BUN_INSTALL" "$SHELL_CONFIG"; then
                echo '' >> "$SHELL_CONFIG"
                echo '# Bun' >> "$SHELL_CONFIG"
                echo 'export BUN_INSTALL="$HOME/.bun"' >> "$SHELL_CONFIG"
                echo 'export PATH="$BUN_INSTALL/bin:$PATH"' >> "$SHELL_CONFIG"
            fi
        fi
        
        print_success "Bun 安装完成: $(bun --version)"
    else
        print_success "Bun 已安装: $(bun --version)"
    fi
}

# 检查并安装 Node.js (用于某些依赖)
install_node() {
    if ! command -v node &> /dev/null; then
        print_step "安装 Node.js..."
        if [[ "$OS" == "darwin" ]]; then
            brew install node
        else
            # 使用 NodeSource
            curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash - || true
            sudo apt-get install -y nodejs || \
            sudo yum install -y nodejs || \
            brew install node
        fi
        print_success "Node.js 安装完成: $(node --version)"
    else
        print_success "Node.js 已安装: $(node --version)"
    fi
}

# 检查并安装 OpenCode CLI
install_opencode() {
    if ! command -v opencode &> /dev/null; then
        print_step "安装 OpenCode CLI..."
        
        if [[ "$OS" == "darwin" ]]; then
            brew install opencode-ai/tap/opencode
        else
            # Linux: 从 GitHub releases 下载
            OPENCODE_VERSION=$(curl -s https://api.github.com/repos/opencode-ai/opencode/releases/latest | grep '"tag_name"' | sed -E 's/.*"([^"]+)".*/\1/')
            
            if [[ "$ARCH" == "x64" ]]; then
                OPENCODE_BINARY="opencode_Linux_x86_64.tar.gz"
            else
                OPENCODE_BINARY="opencode_Linux_arm64.tar.gz"
            fi
            
            curl -LO "https://github.com/opencode-ai/opencode/releases/download/${OPENCODE_VERSION}/${OPENCODE_BINARY}"
            tar -xzf "$OPENCODE_BINARY"
            sudo mv opencode /usr/local/bin/
            rm -f "$OPENCODE_BINARY"
        fi
        
        print_success "OpenCode CLI 安装完成"
    else
        print_success "OpenCode CLI 已安装: $(opencode --version 2>/dev/null || echo 'installed')"
    fi
}

# 克隆 oh-my-opencode 仓库
clone_repo() {
    REPO_DIR="$HOME/code/oh-my-opencode"
    
    if [[ -d "$REPO_DIR" ]]; then
        print_warning "仓库已存在: $REPO_DIR"
        print_step "更新仓库..."
        cd "$REPO_DIR"
        git fetch origin
        git checkout dev
        git pull origin dev
    else
        print_step "克隆 oh-my-opencode 仓库..."
        mkdir -p "$HOME/code"
        git clone https://github.com/code-yeongyu/oh-my-opencode.git "$REPO_DIR"
        cd "$REPO_DIR"
        git checkout dev
    fi
    
    print_success "仓库就绪: $REPO_DIR"
}

# 安装项目依赖
install_dependencies() {
    REPO_DIR="$HOME/code/oh-my-opencode"
    cd "$REPO_DIR"
    
    print_step "安装项目依赖..."
    bun install
    
    print_success "依赖安装完成"
}

# 构建项目
build_project() {
    REPO_DIR="$HOME/code/oh-my-opencode"
    cd "$REPO_DIR"
    
    print_step "构建项目..."
    bun run build
    
    print_success "项目构建完成"
}

# 运行测试
run_tests() {
    REPO_DIR="$HOME/code/oh-my-opencode"
    cd "$REPO_DIR"
    
    print_step "运行测试..."
    bun test || print_warning "部分测试失败，请检查"
    
    print_success "测试完成"
}

# 配置 oh-my-opencode 作为 OpenCode 插件
configure_plugin() {
    REPO_DIR="$HOME/code/oh-my-opencode"
    CONFIG_DIR="$HOME/.config/opencode"
    CONFIG_FILE="$CONFIG_DIR/opencode.json"
    
    print_step "配置 oh-my-opencode 插件..."
    
    mkdir -p "$CONFIG_DIR"
    
    # 检查配置文件是否存在
    if [[ -f "$CONFIG_FILE" ]]; then
        # 备份现有配置
        cp "$CONFIG_FILE" "$CONFIG_FILE.backup.$(date +%Y%m%d_%H%M%S)"
        print_warning "已备份现有配置"
        
        # 检查是否已配置
        if grep -q "oh-my-opencode" "$CONFIG_FILE"; then
            print_success "oh-my-opencode 已在配置中"
            return
        fi
    fi
    
    # 创建或更新配置 (使用本地开发版本)
    cat > "$CONFIG_FILE" << EOF
{
  "\$schema": "https://opencode.ai/opencode.schema.json",
  "plugin": [
    "$REPO_DIR/dist/index.js"
  ]
}
EOF
    
    print_success "插件配置完成"
}

# 创建开发用快捷命令
create_dev_aliases() {
    SHELL_CONFIG=""
    if [[ -f "$HOME/.zshrc" ]]; then
        SHELL_CONFIG="$HOME/.zshrc"
    elif [[ -f "$HOME/.bashrc" ]]; then
        SHELL_CONFIG="$HOME/.bashrc"
    fi
    
    if [[ -n "$SHELL_CONFIG" ]]; then
        if ! grep -q "oh-my-opencode aliases" "$SHELL_CONFIG"; then
            print_step "添加开发快捷命令..."
            
            cat >> "$SHELL_CONFIG" << 'EOF'

# oh-my-opencode 开发快捷命令
alias omo="cd $HOME/code/oh-my-opencode"
alias omo-build="cd $HOME/code/oh-my-opencode && bun run build"
alias omo-test="cd $HOME/code/oh-my-opencode && bun test"
alias omo-dev="cd $HOME/code/oh-my-opencode && bun run build && opencode"
alias omo-watch="cd $HOME/code/oh-my-opencode && bun run build --watch"

EOF
            print_success "快捷命令已添加"
        else
            print_success "快捷命令已存在"
        fi
    fi
}

# 显示完成信息
print_completion() {
    echo ""
    echo -e "${GREEN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║${NC}     ${ROCKET} ${GREEN}部署完成!${NC}                                              ${GREEN}║${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${CYAN}项目目录:${NC} $HOME/code/oh-my-opencode"
    echo ""
    echo -e "${CYAN}快捷命令:${NC}"
    echo -e "  ${YELLOW}omo${NC}        - 进入项目目录"
    echo -e "  ${YELLOW}omo-build${NC}  - 构建项目"
    echo -e "  ${YELLOW}omo-test${NC}   - 运行测试"
    echo -e "  ${YELLOW}omo-dev${NC}    - 构建并启动 OpenCode"
    echo -e "  ${YELLOW}omo-watch${NC}  - 监视模式构建"
    echo ""
    echo -e "${CYAN}开始开发:${NC}"
    echo -e "  1. ${YELLOW}source ~/.zshrc${NC}  (或重新打开终端)"
    echo -e "  2. ${YELLOW}omo${NC}"
    echo -e "  3. ${YELLOW}code .${NC}  (用 VS Code 打开)"
    echo -e "  4. 修改代码后运行 ${YELLOW}omo-dev${NC} 测试"
    echo ""
    echo -e "${CYAN}添加 -wibg 功能:${NC}"
    echo -e "  编辑 ${YELLOW}src/hooks/keyword-detector/constants.ts${NC}"
    echo -e "  参考上面的实现方案添加代码"
    echo ""
}

# 主函数
main() {
    print_header
    
    # 检测平台
    detect_platform
    
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}                    安装依赖工具${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    
    # 安装依赖工具
    install_homebrew
    install_git
    install_bun
    install_node
    install_opencode
    
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}                    设置项目${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    
    # 设置项目
    clone_repo
    install_dependencies
    build_project
    
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}                    配置环境${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    
    # 配置环境
    configure_plugin
    create_dev_aliases
    
    # 可选: 运行测试
    read -p "是否运行测试? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        run_tests
    fi
    
    # 完成
    print_completion
}

# 运行主函数
main "$@"
