#!/bin/bash

# Cysic ZK Verifier 自动安装和运行脚本
# 支持 macOS 和 Linux 系统
# 具有报错自动重启功能

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 日志文件
LOG_FILE="cysic_verifier.log"

# 初始化日志文件
echo "$(date) - Cysic Verifier 脚本启动" > "$LOG_FILE"

# 检查操作系统
detect_os() {
    echo -e "${YELLOW}检测操作系统...${NC}"
    if [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        INSTALL_SCRIPT_URL="https://github.com/cysic-labs/cysic-mainnet-scripts/releases/download/v1.0.0/setup_mac.sh"
        INSTALL_SCRIPT_NAME="setup_mac.sh"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="linux"
        INSTALL_SCRIPT_URL="https://github.com/cysic-labs/cysic-mainnet-scripts/releases/download/v1.0.0/setup_linux.sh"
        INSTALL_SCRIPT_NAME="setup_linux.sh"
    else
        echo -e "${RED}不支持的操作系统${NC}"
        echo "$(date) - 错误：不支持的操作系统" >> "$LOG_FILE"
        exit 1
    fi
    echo -e "${GREEN}检测到操作系统: $OS${NC}"
    echo "$(date) - 检测到操作系统: $OS" >> "$LOG_FILE"
}

# 获取用户钱包地址
get_wallet_address() {
    # 检查环境变量中是否已有钱包地址
    if [[ -n "$CYSIC_WALLET_ADDRESS" ]]; then
        WALLET_ADDRESS="$CYSIC_WALLET_ADDRESS"
        echo -e "${GREEN}从环境变量中获取钱包地址: $WALLET_ADDRESS${NC}"
        echo "$(date) - 从环境变量中获取钱包地址: $WALLET_ADDRESS" >> "$LOG_FILE"
        return
    fi
    
    # 检查是否已保存到配置文件
    CONFIG_FILE="$HOME/.cysic_wallet"
    if [[ -f "$CONFIG_FILE" ]]; then
        WALLET_ADDRESS=$(cat "$CONFIG_FILE")
        if [[ -n "$WALLET_ADDRESS" ]]; then
            echo -e "${GREEN}从配置文件中获取钱包地址: $WALLET_ADDRESS${NC}"
            echo "$(date) - 从配置文件中获取钱包地址: $WALLET_ADDRESS" >> "$LOG_FILE"
            # 设置环境变量
            export CYSIC_WALLET_ADDRESS="$WALLET_ADDRESS"
            return
        fi
    fi
    
    # 提示用户输入钱包地址
    read -p "请输入您的钱包地址: " WALLET_ADDRESS
    while [[ -z "$WALLET_ADDRESS" ]]; do
        echo -e "${RED}钱包地址不能为空，请重新输入${NC}"
        read -p "请输入您的钱包地址: " WALLET_ADDRESS
    done
    
    echo -e "${GREEN}钱包地址已设置: $WALLET_ADDRESS${NC}"
    echo "$(date) - 钱包地址已设置: $WALLET_ADDRESS" >> "$LOG_FILE"
    
    # 保存到环境变量
    export CYSIC_WALLET_ADDRESS="$WALLET_ADDRESS"
    
    # 保存到配置文件，以便下次使用
    echo "$WALLET_ADDRESS" > "$CONFIG_FILE"
    
    # 尝试添加到shell配置文件，以便持久化
    if [[ -f "$HOME/.zshrc" ]]; then
        if ! grep -q "CYSIC_WALLET_ADDRESS" "$HOME/.zshrc"; then
            echo "export CYSIC_WALLET_ADDRESS=\"$WALLET_ADDRESS\"" >> "$HOME/.zshrc"
        fi
    elif [[ -f "$HOME/.bash_profile" ]]; then
        if ! grep -q "CYSIC_WALLET_ADDRESS" "$HOME/.bash_profile"; then
            echo "export CYSIC_WALLET_ADDRESS=\"$WALLET_ADDRESS\"" >> "$HOME/.bash_profile"
        fi
    elif [[ -f "$HOME/.bashrc" ]]; then
        if ! grep -q "CYSIC_WALLET_ADDRESS" "$HOME/.bashrc"; then
            echo "export CYSIC_WALLET_ADDRESS=\"$WALLET_ADDRESS\"" >> "$HOME/.bashrc"
        fi
    fi
}

# 下载官方安装脚本
download_official_script() {
    echo -e "${YELLOW}正在下载官方安装脚本...${NC}"
    echo "$(date) - 正在下载官方安装脚本: $INSTALL_SCRIPT_URL" >> "$LOG_FILE"
    
    curl -L "$INSTALL_SCRIPT_URL" > "$INSTALL_SCRIPT_NAME"
    DOWNLOAD_EXIT_CODE=$?
    
    if [[ $DOWNLOAD_EXIT_CODE -ne 0 ]]; then
        echo -e "${RED}下载官方安装脚本失败，退出码: $DOWNLOAD_EXIT_CODE${NC}"
        echo "$(date) - 下载官方安装脚本失败，退出码: $DOWNLOAD_EXIT_CODE" >> "$LOG_FILE"
        exit 1
    fi
    
    chmod +x "$INSTALL_SCRIPT_NAME"
    echo -e "${GREEN}官方安装脚本下载完成${NC}"
    echo "$(date) - 官方安装脚本下载完成" >> "$LOG_FILE"
}

# 运行官方安装脚本
run_official_script() {
    echo -e "${YELLOW}正在执行官方安装脚本...${NC}"
    echo "$(date) - 正在执行官方安装脚本，钱包地址: $WALLET_ADDRESS" >> "$LOG_FILE"
    
    # 执行官方安装脚本，传入钱包地址
    ./"$INSTALL_SCRIPT_NAME" "$WALLET_ADDRESS" >> "$LOG_FILE" 2>&1
    INSTALL_EXIT_CODE=$?
    
    if [[ $INSTALL_EXIT_CODE -ne 0 ]]; then
        echo -e "${RED}官方安装脚本执行失败，退出码: $INSTALL_EXIT_CODE${NC}"
        echo "$(date) - 官方安装脚本执行失败，退出码: $INSTALL_EXIT_CODE" >> "$LOG_FILE"
        echo -e "${YELLOW}请查看日志文件了解详细错误信息${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}官方安装脚本执行完成${NC}"
    echo "$(date) - 官方安装脚本执行完成" >> "$LOG_FILE"
    
    # 清理安装脚本
    rm -f "$INSTALL_SCRIPT_NAME"
}

# 检查 cysic-verifier 目录是否存在
check_verifier_directory() {
    if [[ ! -d "$HOME/cysic-verifier" ]]; then
        echo -e "${RED}错误：$HOME/cysic-verifier 目录不存在${NC}"
        echo "$(date) - 错误：$HOME/cysic-verifier 目录不存在" >> "$LOG_FILE"
        echo -e "${YELLOW}请检查官方安装脚本是否成功执行${NC}"
        exit 1
    fi
    
    if [[ ! -f "$HOME/cysic-verifier/start.sh" ]]; then
        echo -e "${RED}错误：$HOME/cysic-verifier/start.sh 脚本不存在${NC}"
        echo "$(date) - 错误：$HOME/cysic-verifier/start.sh 脚本不存在" >> "$LOG_FILE"
        echo -e "${YELLOW}请检查官方安装脚本是否成功执行${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}cysic-verifier 目录和 start.sh 脚本存在${NC}"
    echo "$(date) - cysic-verifier 目录和 start.sh 脚本存在" >> "$LOG_FILE"
}

# 检查 Verifier 是否正在运行
is_verifier_running() {
    # 检查 verifier_mac 或 verifier_linux 进程是否存在
    pgrep -f "verifier_mac" > /dev/null || pgrep -f "verifier_linux" > /dev/null
}

# 启动 Verifier
start_verifier() {
    echo -e "${YELLOW}正在启动 Cysic Verifier...${NC}"
    echo "$(date) - 启动 Cysic Verifier" >> "$LOG_FILE"
    
    # 检查 cysic-verifier 目录是否存在
    if [[ ! -d "$HOME/cysic-verifier" ]]; then
        echo -e "${RED}错误：$HOME/cysic-verifier 目录不存在${NC}"
        echo "$(date) - 错误：$HOME/cysic-verifier 目录不存在" >> "$LOG_FILE"
        return 1
    fi
    
    # 检查 start.sh 脚本是否存在
    if [[ ! -f "$HOME/cysic-verifier/start.sh" ]]; then
        echo -e "${RED}错误：$HOME/cysic-verifier/start.sh 脚本不存在${NC}"
        echo "$(date) - 错误：$HOME/cysic-verifier/start.sh 脚本不存在" >> "$LOG_FILE"
        return 1
    fi
    
    # 进入 cysic-verifier 目录并执行 start.sh
    cd "$HOME/cysic-verifier" || return 1
    
    # 直接运行 start.sh，不使用后台运行，因为 start.sh 会自己后台运行 verifier
    bash start.sh
    
    # 等待几秒钟，检查是否成功启动
    sleep 5
    if is_verifier_running; then
        echo -e "${GREEN}Cysic Verifier 启动成功${NC}"
        echo "$(date) - Cysic Verifier 启动成功" >> "$LOG_FILE"
        return 0
    else
        echo -e "${RED}Cysic Verifier 启动失败${NC}"
        echo "$(date) - Cysic Verifier 启动失败" >> "$LOG_FILE"
        # 尝试直接启动 verifier_mac/verifier_linux
        if [[ "$OS" == "macos" ]]; then
            ./verifier_mac > /dev/null 2>&1 &
        else
            ./verifier_linux > /dev/null 2>&1 &
        fi
        sleep 3
        if is_verifier_running; then
            echo -e "${GREEN}Cysic Verifier 直接启动成功${NC}"
            echo "$(date) - Cysic Verifier 直接启动成功" >> "$LOG_FILE"
            return 0
        fi
        return 1
    fi
}

# 停止 Verifier
stop_verifier() {
    echo -e "${YELLOW}正在停止 Cysic Verifier...${NC}"
    echo "$(date) - 停止 Cysic Verifier" >> "$LOG_FILE"
    
    # 停止 verifier_mac 或 verifier_linux 进程
    pkill -f "verifier_mac" > /dev/null 2>&1
    pkill -f "verifier_linux" > /dev/null 2>&1
    pkill -f "bash start.sh" > /dev/null 2>&1
    
    sleep 2
    if ! is_verifier_running; then
        echo -e "${GREEN}Cysic Verifier 已停止${NC}"
        echo "$(date) - Cysic Verifier 已停止" >> "$LOG_FILE"
        return 0
    else
        echo -e "${RED}Cysic Verifier 停止失败，正在强制终止...${NC}"
        pkill -9 -f "verifier_mac" > /dev/null 2>&1
        pkill -9 -f "verifier_linux" > /dev/null 2>&1
        pkill -9 -f "bash start.sh" > /dev/null 2>&1
        echo "$(date) - Cysic Verifier 已强制终止" >> "$LOG_FILE"
        return 0
    fi
}

# 监控 Verifier 运行状态并自动重启
monitor_verifier() {
    echo -e "${YELLOW}开始监控 Cysic Verifier 运行状态...${NC}"
    echo "$(date) - 开始监控 Cysic Verifier 运行状态" >> "$LOG_FILE"
    
    while true; do
        if ! is_verifier_running; then
            echo -e "${RED}Cysic Verifier 已停止，正在重启...${NC}"
            echo "$(date) - Cysic Verifier 已停止，正在重启..." >> "$LOG_FILE"
            
            # 先停止可能残留的进程
            stop_verifier
            # 然后重新启动
            start_verifier
        fi
        sleep 30
    done
}

# 主函数
main() {
    echo -e "${GREEN}====================${NC}"
    echo -e "${GREEN}Cysic ZK Verifier 安装脚本${NC}"
    echo -e "${GREEN}====================${NC}"
    
    detect_os
    get_wallet_address
    download_official_script
    run_official_script
    check_verifier_directory
    start_verifier
    monitor_verifier
}

# 执行主函数
main