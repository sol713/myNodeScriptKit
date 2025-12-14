#!/bin/bash

### === 脚本描述 === ###
# 名称: ssh_key_helper.sh
# 功能: 交互式生成 SSH 密钥并展示/复制公钥
# 作者: NodeSeek 社区
# 创建日期: 2025-05-13
# 许可证: MIT

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

info() { printf "${GREEN}%b${NC}\n" "$1"; }
warn() { printf "${YELLOW}%b${NC}\n" "$1"; }
error() { printf "${RED}%b${NC}\n" "$1"; }

require_binary() {
    local bin="$1"
    if ! command -v "$bin" &>/dev/null; then
        error "未找到依赖: $bin，请先安装后再试。"
        exit 1
    fi
}

prompt_default() {
    local prompt="$1"
    local default="$2"
    local value
    read -r -p "${prompt} [默认: ${default}]: " value
    echo "${value:-$default}"
}

print_summary() {
    local private_key="$1"
    local public_key="$2"
    echo
    info "密钥已生成！"
    echo "私钥路径: $private_key"
    echo "公钥路径: $public_key"
    echo "公钥内容如下，可复制到目标服务器的 authorized_keys:"
    echo "---------------------------------------------"
    cat "$public_key"
    echo "\n---------------------------------------------"
}

main() {
    require_binary "ssh-keygen"

    local default_type="ed25519"
    local key_type
    key_type=$(prompt_default "选择密钥类型 (ed25519/rsa)" "$default_type")
    if [[ "$key_type" != "ed25519" && "$key_type" != "rsa" ]]; then
        warn "不支持的类型，已切换为 ${default_type}。"
        key_type="$default_type"
    fi

    local default_path="$HOME/.ssh/id_${key_type}"
    local key_path
    key_path=$(prompt_default "输入密钥保存路径" "$default_path")
    local comment
    comment=$(prompt_default "为密钥添加备注 (如邮箱)" "nsk@local")

    mkdir -p "$(dirname "$key_path")"
    chmod 700 "$(dirname "$key_path")"

    local passphrase
    read -r -s -p "设置密钥密码(可留空): " passphrase
    echo

    if [[ -f "$key_path" ]]; then
        warn "检测到已存在的密钥文件: $key_path"
        read -r -p "是否覆盖？(y/N): " choice
        if [[ ! "$choice" =~ ^[Yy]$ ]]; then
            info "已取消操作。"
            exit 0
        fi
    fi

    if [[ -n "$passphrase" ]]; then
        ssh-keygen -t "$key_type" -f "$key_path" -C "$comment" -N "$passphrase"
    else
        ssh-keygen -t "$key_type" -f "$key_path" -C "$comment" -N ""
    fi

    chmod 600 "$key_path"
    chmod 644 "${key_path}.pub"

    print_summary "$key_path" "${key_path}.pub"
}

main "$@"
