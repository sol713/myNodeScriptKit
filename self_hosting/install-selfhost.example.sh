#!/usr/bin/env bash
set -euo pipefail

SELFHOST_NAME="${SELFHOST_NAME:-my-nsk}"
INSTALL_DIR="${INSTALL_DIR:-/opt/${SELFHOST_NAME}}"
BIN_NAME="${BIN_NAME:-${SELFHOST_NAME}}"
ARCHIVE_URL="${ARCHIVE_URL:-https://example.com/downloads/${SELFHOST_NAME}.tar.gz}"
CONFIG_DIR="${CONFIG_DIR:-/etc/nsk}"

info() { printf "\033[1;34m[INFO]\033[0m %s\n" "$*"; }
success() { printf "\033[1;32m[DONE]\033[0m %s\n" "$*"; }
error() { printf "\033[1;31m[ERR ]\033[0m %s\n" "$*" >&2; }

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    error "缺少依赖: $1。请先安装后重试。"
    exit 1
  fi
}

main() {
  require_cmd curl
  require_cmd tar

  local sudo_cmd=""
  if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    sudo_cmd="sudo"
  fi

  info "下载自建发行包: ${ARCHIVE_URL}"
  local tmpfile
  tmpfile="$(mktemp)"
  curl -fsSL "${ARCHIVE_URL}" -o "${tmpfile}"

  info "准备安装目录: ${INSTALL_DIR}"
  ${sudo_cmd} rm -rf "${INSTALL_DIR}"
  ${sudo_cmd} mkdir -p "${INSTALL_DIR}"

  info "解压文件"
  ${sudo_cmd} tar -xzf "${tmpfile}" -C "${INSTALL_DIR}" --strip-components=1
  rm -f "${tmpfile}"

  info "校验主入口脚本"
  if [ ! -x "${INSTALL_DIR}/nsk.sh" ]; then
    ${sudo_cmd} chmod +x "${INSTALL_DIR}/nsk.sh"
  fi

  info "创建全局命令 /usr/local/bin/${BIN_NAME}"
  ${sudo_cmd} ln -sf "${INSTALL_DIR}/nsk.sh" "/usr/local/bin/${BIN_NAME}"

  info "确保配置目录存在: ${CONFIG_DIR}"
  ${sudo_cmd} mkdir -p "${CONFIG_DIR}/modules.d/default"
  ${sudo_cmd} mkdir -p "${CONFIG_DIR}/modules.d/extend"
  ${sudo_cmd} mkdir -p "${CONFIG_DIR}/backup"

  success "安装完成。现在可以运行: ${BIN_NAME}"
  cat <<PROMPT
如果需要切换到你自建的模块配置，请将自建的 menu.toml 和 modules.d 内容
按需放入 ${CONFIG_DIR}，或在 ${CONFIG_DIR}/config.toml 中声明自建的订阅/本地模块路径。
PROMPT
}

main "$@"
