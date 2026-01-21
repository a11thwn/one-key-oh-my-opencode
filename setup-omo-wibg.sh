#!/bin/bash
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'

echo -e "${CYAN}🚀 oh-my-opencode + WIBG 一键部署${NC}\n"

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

command -v git &>/dev/null || { [[ "$OS" == "darwin" ]] && brew install git || sudo apt-get install -y git; }
echo -e "${GREEN}✓${NC} Git: $(git --version)"

if ! command -v bun &>/dev/null; then
    curl -fsSL https://bun.sh/install | bash
    export BUN_INSTALL="$HOME/.bun"; export PATH="$BUN_INSTALL/bin:$PATH"
fi
echo -e "${GREEN}✓${NC} Bun: $(bun --version)"

if ! command -v opencode &>/dev/null; then
    [[ "$OS" == "darwin" ]] && brew install opencode-ai/tap/opencode || {
        V=$(curl -s https://api.github.com/repos/opencode-ai/opencode/releases/latest | grep '"tag_name"' | sed -E 's/.*"([^"]+)".*/\1/')
        [[ "$ARCH" == "x64" ]] && B="opencode_Linux_x86_64.tar.gz" || B="opencode_Linux_arm64.tar.gz"
        curl -LO "https://github.com/opencode-ai/opencode/releases/download/${V}/${B}" && tar -xzf "$B" && sudo mv opencode /usr/local/bin/ && rm -f "$B"
    }
fi
echo -e "${GREEN}✓${NC} OpenCode: installed"

REPO="$HOME/code/oh-my-opencode"
[[ -d "$REPO" ]] && { cd "$REPO" && git fetch origin && git checkout dev && git pull origin dev; } || \
    { mkdir -p "$HOME/code" && git clone https://github.com/code-yeongyu/oh-my-opencode.git "$REPO" && cd "$REPO" && git checkout dev; }
echo -e "${GREEN}✓${NC} 仓库: $REPO"

echo -e "${BLUE}→${NC} 应用 WIBG 补丁..."
cd "$REPO"

if ! grep -q "getWibgMessage" "src/hooks/keyword-detector/constants.ts" 2>/dev/null; then

mkdir -p patches

cat > patches/wibg.patch << 'PATCH_EOF'
--- a/src/hooks/keyword-detector/constants.ts
+++ b/src/hooks/keyword-detector/constants.ts
@@ -1,5 +1,52 @@
 export const CODE_BLOCK_PATTERN = /```[\s\S]*?```/g
 export const INLINE_CODE_PATTERN = /`[^`]+`/g

+function getWibgMessage(): string {
+  return `<wibg-mode>
+## WORK IN BACKGROUND MODE ACTIVATED
+
+**YOU ARE NOW A BACKGROUND ORCHESTRATOR.**
+
+Your job: Delegate the user's task to a background agent and return immediately.
+
+### MANDATORY WORKFLOW
+
+1. **ANALYZE** the task to determine the best agent:
+   | Task Type | Agent |
+   |-----------|-------|
+   | Codebase exploration | \`explore\` |
+   | External docs, library research | \`librarian\` |
+   | Architecture decisions | \`oracle\` |
+   | General multi-step tasks | \`general\` |
+
+2. **LAUNCH** background task:
+   \`\`\`
+   background_task(
+     agent="<agent>",
+     description="<summary>",
+     prompt="<detailed prompt with full context>"
+   )
+   \`\`\`
+
+3. **RETURN** immediately with task ID
+
+### RESPONSE FORMAT
+
+🚀 Background task launched!
+
+**Task ID:** \\\`<task_id>\\\`
+**Agent:** <agent_name>  
+**Working on:** <brief description>
+
+You'll be notified when complete.
+
+### CRITICAL RULES
+- NEVER execute yourself - ALWAYS delegate
+- NEVER wait - return immediately  
+- Include FULL context in prompt
+- FIRE MULTIPLE if task has independent sub-parts
+
+</wibg-mode>
+
+---
+
+`
+}
+
 const ULTRAWORK_PLANNER_SECTION = `## CRITICAL: YOU ARE A PLANNER, NOT AN IMPLEMENTER
PATCH_EOF

cat > patches/wibg-detector.patch << 'PATCH_EOF'
--- a/src/hooks/keyword-detector/constants.ts
+++ b/src/hooks/keyword-detector/constants.ts
@@ -1,6 +1,11 @@
 export const KEYWORD_DETECTORS: Array<{ pattern: RegExp; message: string | ((agentName?: string) => string) }> = [
   {
     pattern: /\b(ultrawork|ulw)\b/i,
     message: getUltraworkMessage,
   },
+  {
+    pattern: /\b(-wibg|wibg|work\s*in\s*background|后台执行|后台任务)\b/i,
+    message: getWibgMessage,
+  },
   // SEARCH: EN/KO/JP/CN/VN
PATCH_EOF

CONSTANTS_FILE="src/hooks/keyword-detector/constants.ts"
DETECTOR_FILE="src/hooks/keyword-detector/detector.ts"
INDEX_FILE="src/hooks/keyword-detector/index.ts"

WIBG_FUNC='function getWibgMessage(): string {
  return `<wibg-mode>
## WORK IN BACKGROUND MODE ACTIVATED

**YOU ARE NOW A BACKGROUND ORCHESTRATOR.**

Your job: Delegate the user'"'"'s task to a background agent and return immediately.

### MANDATORY WORKFLOW

1. **ANALYZE** the task to determine the best agent:
   | Task Type | Agent |
   |-----------|-------|
   | Codebase exploration | \`explore\` |
   | External docs, library research | \`librarian\` |
   | Architecture decisions | \`oracle\` |
   | General multi-step tasks | \`general\` |

2. **LAUNCH** background task:
   \`\`\`
   background_task(
     agent="<agent>",
     description="<summary>",
     prompt="<detailed prompt with full context>"
   )
   \`\`\`

3. **RETURN** immediately with task ID

### RESPONSE FORMAT

🚀 Background task launched!

**Task ID:** \\\`<task_id>\\\`
**Agent:** <agent_name>
**Working on:** <brief description>

You'"'"'ll be notified when complete.

### CRITICAL RULES
- NEVER execute yourself - ALWAYS delegate
- NEVER wait - return immediately
- Include FULL context in prompt
- FIRE MULTIPLE if task has independent sub-parts

</wibg-mode>

---

\`
}

'

FIRST_LINE=$(head -2 "$CONSTANTS_FILE")
TEMP_CONTENT=$(tail -n +3 "$CONSTANTS_FILE")
echo "$FIRST_LINE" > "$CONSTANTS_FILE.new"
echo "" >> "$CONSTANTS_FILE.new"
echo "$WIBG_FUNC" >> "$CONSTANTS_FILE.new"
echo "$TEMP_CONTENT" >> "$CONSTANTS_FILE.new"
mv "$CONSTANTS_FILE.new" "$CONSTANTS_FILE"

WIBG_DETECTOR='  {
    pattern: /\\b(-wibg|wibg|work\\s*in\\s*background|后台执行|后台任务)\\b/i,
    message: getWibgMessage,
  },'

if [[ "$OS" == "darwin" ]]; then
    sed -i '' "/message: getUltraworkMessage,/a\\
\\
$WIBG_DETECTOR
" "$CONSTANTS_FILE"
else
    sed -i "/message: getUltraworkMessage,/a\\
\\
$WIBG_DETECTOR
" "$CONSTANTS_FILE"
fi

if [[ "$OS" == "darwin" ]]; then
    sed -i '' 's/type: "ultrawork" | "search" | "analyze"/type: "ultrawork" | "wibg" | "search" | "analyze"/g' "$DETECTOR_FILE"
    sed -i '' 's/\["ultrawork", "search", "analyze"\]/["ultrawork", "wibg", "search", "analyze"]/g' "$DETECTOR_FILE"
else
    sed -i 's/type: "ultrawork" | "search" | "analyze"/type: "ultrawork" | "wibg" | "search" | "analyze"/g' "$DETECTOR_FILE"
    sed -i 's/\["ultrawork", "search", "analyze"\]/["ultrawork", "wibg", "search", "analyze"]/g' "$DETECTOR_FILE"
fi

WIBG_HANDLER='
      const hasWibg = detectedKeywords.some((k) => k.type === "wibg")
      if (hasWibg) {
        log(`[keyword-detector] WIBG mode activated`, { sessionID: input.sessionID })
        ctx.client.tui
          .showToast({
            body: {
              title: "🚀 Background Mode",
              message: "Task will be delegated to background agent",
              variant: "info" as const,
              duration: 2000,
            },
          })
          .catch(() => {})
      }
'

if [[ "$OS" == "darwin" ]]; then
    sed -i '' "/const hasUltrawork = detectedKeywords.some/a\\
$WIBG_HANDLER
" "$INDEX_FILE"
else
    sed -i "/const hasUltrawork = detectedKeywords.some/a\\
$WIBG_HANDLER
" "$INDEX_FILE"
fi

echo -e "${GREEN}✓${NC} WIBG 补丁已应用"
else
    echo -e "${GREEN}✓${NC} WIBG 补丁已存在"
fi

echo -e "${BLUE}→${NC} 安装依赖..."
bun install
echo -e "${GREEN}✓${NC} 依赖安装完成"

echo -e "${BLUE}→${NC} 构建项目..."
bun run build 2>&1 || { echo -e "${YELLOW}!${NC} 构建有警告，尝试修复..."; bun run build; }
echo -e "${GREEN}✓${NC} 构建完成"

mkdir -p "$HOME/.config/opencode"
cat > "$HOME/.config/opencode/opencode.json" << EOF
{
  "\$schema": "https://opencode.ai/opencode.schema.json",
  "plugin": [
    "$REPO/dist/index.js",
    "opencode-antigravity-auth@1.3.0",
    "@thecto/opencode-debug-plugin@latest",
    "opencode-mystatus@1.0.1",
    "opencode-tui-image-clipboard-fix@latest",
    "@franlol/opencode-md-table-formatter@0.0.3"
  ]
}
EOF
echo -e "${GREEN}✓${NC} 插件配置完成 (含 6 个插件)"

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

echo -e "\n${GREEN}════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}🎉 部署完成! (含 WIBG 后台执行功能)${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════${NC}"
echo -e "\n${CYAN}使用:${NC} source ~/.zshrc && omo-dev"
echo -e "\n${CYAN}WIBG 用法:${NC}"
echo -e "  ${YELLOW}-wibg${NC} 帮我搜索所有使用 useState 的组件"
echo -e "  ${YELLOW}后台执行${NC} 分析项目架构"
echo -e "\n${CYAN}快捷命令:${NC} omo | omo-build | omo-test | omo-dev"
