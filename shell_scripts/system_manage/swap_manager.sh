#!/bin/bash

### === 脚本描述 === ###
# 名称: swap_manager.sh
# 功能: 交互式查看、创建或删除 Swap 文件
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

require_root() {
    if [[ $EUID -ne 0 ]]; then
        error "请以 root 权限运行本脚本。"
        exit 1
    fi
}

show_status() {
    echo "当前 Swap 状态："
    swapon --show --bytes
    echo
}

add_fstab_entry() {
    local swapfile="$1"
    if ! grep -qE "^${swapfile}[[:space:]]+none[[:space:]]+swap" /etc/fstab; then
        echo -e "${swapfile}\tnone\tswap\tdefaults\t0\t0" >>/etc/fstab
        info "已写入 /etc/fstab 以支持开机自动挂载。"
    else
        warn "fstab 已包含该 Swap 记录，未重复写入。"
    fi
}

create_swap() {
    local swapfile size
    read -r -p "输入 Swap 文件路径 [默认 /swapfile]: " swapfile
    swapfile=${swapfile:-/swapfile}

    read -r -p "输入 Swap 大小 (例如 1G / 512M) [默认 1G]: " size
    size=${size:-1G}

    if [[ -e "$swapfile" ]]; then
        warn "已存在同名文件: $swapfile"
        read -r -p "是否覆盖并重新创建？(y/N): " choice
        [[ ! "$choice" =~ ^[Yy]$ ]] && { info "已取消操作。"; return; }
        swapoff "$swapfile" 2>/dev/null || true
        rm -f "$swapfile"
    fi

    fallocate -l "$size" "$swapfile"
    chmod 600 "$swapfile"
    mkswap "$swapfile"
    swapon "$swapfile"

    read -r -p "是否写入 /etc/fstab 以便重启后生效？(Y/n): " persist
    if [[ "$persist" =~ ^[Nn]$ ]]; then
        warn "已跳过 /etc/fstab 写入，重启后需手动启用。"
    else
        add_fstab_entry "$swapfile"
    fi

    info "Swap 创建并启用了！"
    show_status
}

remove_swap() {
    local swapfile
    read -r -p "输入需要删除的 Swap 文件路径 [默认 /swapfile]: " swapfile
    swapfile=${swapfile:-/swapfile}

    if ! grep -q "^${swapfile} " /proc/swaps && [[ ! -f "$swapfile" ]]; then
        error "未找到目标 Swap 文件: $swapfile"
        return
    fi

    swapoff "$swapfile" 2>/dev/null || warn "该 Swap 可能未启用或已关闭。"
    sed -i "\\#^${swapfile}[[:space:]]\+none[[:space:]]\+swap#d" /etc/fstab
    rm -f "$swapfile"
    info "Swap 已关闭并删除。"
    show_status
}

main() {
    require_root
    show_status

    cat <<'MENU'
请选择操作:
1) 创建/更新 Swap
2) 删除 Swap
q) 退出
MENU
    read -r -p "输入选项: " choice
    case "$choice" in
        1) create_swap ;;
        2) remove_swap ;;
        q|Q) info "已退出。" ;;
        *) warn "无效选项，已退出。" ;;
    esac
}

main "$@"
