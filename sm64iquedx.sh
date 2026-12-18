#!/usr/bin/env bash
#
# sm64iquedx.sh
#
# 生成 sm64coopdx (+ sm64iquedx 补丁) 用的 SM64 Reloaded 高清纹理包：
#   1. 先调用 ique_dynos_generate.sh 生成 iQue 中文 1072 字模 + 116 HUD 字格
#      （textures/sm64iquedx/glyph_*.ia8.png、hud_*.rgba16.png）；
#   2. 再运行 SUPER MARIO 64/sm64ex.sh 完成剩余的 sm64ex 移植流程
#      （产出 SUPER MARIO 64/_build/SM64 Reloaded (sm64ex)/gfx/...）；
#   3. 把 sm64ex 输出去掉 gfx/ 前缀，与 iQue 纹理合并为一个 sm64coopdx
#      DynOS 包（actors/、levels/、textures/，其中含 textures/sm64iquedx/）。
#
# sm64ex.sh 会交互式询问纹理格式；本脚本用 --dds 选择 .dds，默认 PNG。
#
# 用法：
#   ./sm64iquedx.sh [选项]
#
# 选项：
#   --out DIR   输出包目录（会先被清空）
#               默认: <脚本目录>/_build/dynos/SM64 Reloaded
#   --dds       使用 .dds 纹理（需要提前准备好 .dds 源文件）
#   --png       使用 .png 纹理（默认）
#   -h, --help  显示本帮助
#
# 要求：bash 4+（sm64ex.sh 用到 globstar）、带 Pillow 的 Python 3。

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SM64_DIR="${SCRIPT_DIR}/SUPER MARIO 64"
OUT_DIR="${SCRIPT_DIR}/_build/dynos/SM64 Reloaded"
EXT_VALUE=""

show_help() {
    sed -n '3,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --out)
            [ "$#" -ge 2 ] || { echo "错误：--out 需要一个参数" >&2; exit 2; }
            OUT_DIR="$2"
            shift 2
            ;;
        --out=*)
            OUT_DIR="${1#*=}"
            shift
            ;;
        --dds)
            EXT_VALUE="dds"
            shift
            ;;
        --png)
            EXT_VALUE=""
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo "错误：未知选项 ${1}（用 --help 查看用法）" >&2
            exit 2
            ;;
    esac
done

# sm64ex.sh 使用 bash 4 的 globstar（**）
if [ -z "${BASH_VERSINFO:-}" ] || [ "${BASH_VERSINFO[0]}" -lt 4 ]; then
    echo "错误：需要 bash 4+（当前 ${BASH_VERSION:-未知}）。macOS 自带 bash 3.2，请安装新版 bash 或用 WSL2/MSYS2。" >&2
    exit 2
fi

case "${OUT_DIR}" in
    ""|"/")
        echo "错误：--out 不能为空或 /" >&2
        exit 2
        ;;
esac
OUT_ABS="$(mkdir -p -- "$(dirname -- "${OUT_DIR}")" && cd -- "$(dirname -- "${OUT_DIR}")" && pwd)/$(basename -- "${OUT_DIR}")"
if [ "${OUT_ABS}" = "${SCRIPT_DIR}" ] || [ "${OUT_ABS}" = "${SM64_DIR}" ] || [ "${OUT_ABS}" = "${SCRIPT_DIR}/SUPER MARIO 64/_build" ]; then
    echo "错误：--out 不能指向脚本目录、SUPER MARIO 64 或其 _build 目录本身" >&2
    exit 2
fi
OUT_DIR="${OUT_ABS}"

if [ ! -f "${SCRIPT_DIR}/ique_dynos_generate.sh" ]; then
    echo "错误：找不到 ${SCRIPT_DIR}/ique_dynos_generate.sh" >&2
    exit 2
fi
if [ ! -f "${SM64_DIR}/sm64ex.sh" ]; then
    echo "错误：找不到 ${SM64_DIR}/sm64ex.sh" >&2
    exit 2
fi

STAGE="$(mktemp -d "${TMPDIR:-/tmp}/sm64iquedx.XXXXXX")"
cleanup() {
    rm -rf "${STAGE}"
}
trap cleanup EXIT

SM64EX_PORT="${SM64_DIR}/_build/SM64 Reloaded (sm64ex)"
SM64EX_LOG="${STAGE}/sm64ex.log"

echo "==> [1/3] 生成 iQue 字模与 HUD 纹理"
bash "${SCRIPT_DIR}/ique_dynos_generate.sh" --out "${STAGE}/ique"

echo "==> [2/3] 运行 sm64ex.sh 完成剩余移植流程（格式：$([ -n "${EXT_VALUE}" ] && echo dds || echo png)）"
if ! (cd "${SM64_DIR}" && printf '%s\n' "${EXT_VALUE}" | bash ./sm64ex.sh) >"${SM64EX_LOG}" 2>&1; then
    echo "错误：sm64ex.sh 执行失败，日志最后 40 行：" >&2
    tail -n 40 "${SM64EX_LOG}" >&2
    exit 1
fi
if [ ! -d "${SM64EX_PORT}/gfx" ]; then
    echo "错误：sm64ex.sh 未产出 ${SM64EX_PORT}/gfx" >&2
    exit 1
fi

echo "==> [3/3] 合并为 sm64coopdx DynOS 包"
rm -rf "${OUT_DIR}"
mkdir -p "${OUT_DIR}"
cp -R "${SM64EX_PORT}/gfx/." "${OUT_DIR}/"
mkdir -p "${OUT_DIR}/textures"
cp -R "${STAGE}/ique/textures/sm64iquedx" "${OUT_DIR}/textures/sm64iquedx"

# 清掉 sm64ex.sh 的临时产物
rm -rf "${SM64EX_PORT}" "${SM64_DIR}/_temp"
rmdir "${SM64_DIR}/_build" 2>/dev/null || true

echo "完成：${OUT_DIR}"
echo "  把该目录放到 sm64coopdx 的 dynos/packs/ 下（例如 dynos/packs/SM64 Reloaded）并在游戏内启用。"
