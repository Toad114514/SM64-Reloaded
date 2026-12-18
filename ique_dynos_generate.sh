#!/usr/bin/env bash
#
# ique_dynos_generate.sh
#
# 从 SM64-Reloaded 的高清素材生成 iQue 中文的 DynOS 高清覆盖纹理包
# （textures/sm64iquedx/），默认同时生成两部分：
#   - 1072 个中文字模：glyph_XXXX.ia8.png（48x48 RGBA，取自 Letters/iQue）
#   - 116 个 HUD 字格：hud_XX.rgba16.png（48x48 RGBA，取自 HUD/Font/iQue）
#
# 原理：
#   1. 字体对照表（ique_font_map.txt）：每行 <码位> <左半字CRC32> <右半字CRC32>；
#      Letters/iQue 的半字 PNG 文件名形如 SUPER MARIO 64#<CRC>#3#0_all.png，
#      按 CRC 把左右半字对回各码位，顺时针旋转 90 度并上下翻转后拼成 48x48 整字。
#   2. HUD 对照表（ique_hud_map.txt）：每行 <码位> <8位CRC32>；
#      HUD/Font/iQue 下递归按文件名 SUPER MARIO 64#<CRC>#0#2_all.png 查找源图，
#      校验 48x48 后原样复制。
#   两张对照表均由神游 iQue 数据整理而来，本脚本不读取 ROM；
#   仅字体部分需要 Pillow，HUD 部分只用 Python 3 标准库。
#
# 用法：
#   ./ique_dynos_generate.sh [选项]
#
# 选项：
#   --font-map PATH  字体码位对照表
#                    默认: <脚本目录>/ique_font_map.txt
#   --hud-map PATH   HUD 码位对照表
#                    默认: <脚本目录>/ique_hud_map.txt
#   --letters DIR    字体源目录（Reloaded 的 Letters/iQue）
#                    默认: <脚本目录>/SUPER MARIO 64/Letters/iQue
#   --hud-dir DIR    HUD 源目录（Reloaded 的 HUD/Font/iQue）
#                    默认: <脚本目录>/SUPER MARIO 64/HUD/Font/iQue
#   --out DIR        输出 DynOS 包目录（写入其下 textures/sm64iquedx/）
#                    默认: <脚本目录>/_build/dynos/SM64 HD CN HUD
#   --font-only      只生成字体部分
#   --hud-only       只生成 HUD 部分
#   --python PATH    指定 Python 3 解释器（默认自动寻找）
#   -h, --help       显示本帮助
#
# 环境变量：
#   IQUE_FONT_MAP    同 --font-map
#   IQUE_HUD_MAP     同 --hud-map
#   PYTHON           同 --python

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
    sed -n '3,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

FONT_MAP="${IQUE_FONT_MAP:-${SCRIPT_DIR}/ique_font_map.txt}"
HUD_MAP="${IQUE_HUD_MAP:-${SCRIPT_DIR}/ique_hud_map.txt}"
LETTERS_DIR="${SCRIPT_DIR}/SUPER MARIO 64/Letters/iQue"
HUD_DIR="${SCRIPT_DIR}/SUPER MARIO 64/HUD/Font/iQue"
OUT_DIR="${SCRIPT_DIR}/_build/dynos/SM64 HD CN HUD"
PYTHON_OPT="${PYTHON:-}"
ONLY_FONT=0
ONLY_HUD=0

while [ "$#" -gt 0 ]; do
    case "$1" in
        --font-map)
            [ "$#" -ge 2 ] || { echo "错误：--font-map 需要一个参数" >&2; exit 2; }
            FONT_MAP="$2"
            shift 2
            ;;
        --font-map=*)
            FONT_MAP="${1#*=}"
            shift
            ;;
        --hud-map)
            [ "$#" -ge 2 ] || { echo "错误：--hud-map 需要一个参数" >&2; exit 2; }
            HUD_MAP="$2"
            shift 2
            ;;
        --hud-map=*)
            HUD_MAP="${1#*=}"
            shift
            ;;
        --letters)
            [ "$#" -ge 2 ] || { echo "错误：--letters 需要一个参数" >&2; exit 2; }
            LETTERS_DIR="$2"
            shift 2
            ;;
        --letters=*)
            LETTERS_DIR="${1#*=}"
            shift
            ;;
        --hud-dir)
            [ "$#" -ge 2 ] || { echo "错误：--hud-dir 需要一个参数" >&2; exit 2; }
            HUD_DIR="$2"
            shift 2
            ;;
        --hud-dir=*)
            HUD_DIR="${1#*=}"
            shift
            ;;
        --out)
            [ "$#" -ge 2 ] || { echo "错误：--out 需要一个参数" >&2; exit 2; }
            OUT_DIR="$2"
            shift 2
            ;;
        --out=*)
            OUT_DIR="${1#*=}"
            shift
            ;;
        --font-only)
            ONLY_FONT=1
            shift
            ;;
        --hud-only)
            ONLY_HUD=1
            shift
            ;;
        --python)
            [ "$#" -ge 2 ] || { echo "错误：--python 需要一个参数" >&2; exit 2; }
            PYTHON_OPT="$2"
            shift 2
            ;;
        --python=*)
            PYTHON_OPT="${1#*=}"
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

if [ "${ONLY_FONT}" = 1 ] && [ "${ONLY_HUD}" = 1 ]; then
    echo "错误：--font-only 与 --hud-only 不能同时使用" >&2
    exit 2
fi

DO_FONT=1
DO_HUD=1
[ "${ONLY_HUD}" = 1 ] && DO_FONT=0
[ "${ONLY_FONT}" = 1 ] && DO_HUD=0

if [ "${DO_FONT}" = 1 ]; then
    if [ ! -f "${FONT_MAP}" ]; then
        echo "错误：找不到字体码位对照表：${FONT_MAP}（用 --font-map 指定）" >&2
        exit 2
    fi
    if [ ! -d "${LETTERS_DIR}" ]; then
        echo "错误：找不到 Letters/iQue 目录：${LETTERS_DIR}" >&2
        exit 2
    fi
fi

if [ "${DO_HUD}" = 1 ]; then
    if [ ! -f "${HUD_MAP}" ]; then
        echo "错误：找不到 HUD 码位对照表：${HUD_MAP}（用 --hud-map 指定）" >&2
        exit 2
    fi
    if [ ! -d "${HUD_DIR}" ]; then
        echo "错误：找不到 HUD/Font/iQue 目录：${HUD_DIR}" >&2
        exit 2
    fi
fi

PYTHON_BIN=""
for cand in "${PYTHON_OPT}" python3 /usr/bin/python3; do
    [ -n "${cand}" ] || continue
    if [ "${DO_FONT}" = 1 ]; then
        probe='import sys, PIL; assert sys.version_info >= (3, 8)'
    else
        probe='import sys; assert sys.version_info >= (3, 8)'
    fi
    if command -v "${cand}" >/dev/null 2>&1 && \
       "${cand}" -c "${probe}" >/dev/null 2>&1; then
        PYTHON_BIN="${cand}"
        break
    fi
done

if [ -z "${PYTHON_BIN}" ]; then
    if [ "${DO_FONT}" = 1 ]; then
        echo "错误：找不到带 Pillow 的 Python 3（>= 3.8）。可安装 Pillow 或用 --python 指定解释器。" >&2
    else
        echo "错误：找不到 Python 3（>= 3.8）。可用 --python 指定解释器。" >&2
    fi
    exit 2
fi

echo "字体对照表: ${FONT_MAP}"
echo "HUD 对照表: ${HUD_MAP}"
echo "字体源目录: ${LETTERS_DIR}"
echo "HUD 源目录: ${HUD_DIR}"
echo "输出:       ${OUT_DIR}"
echo "Python:     ${PYTHON_BIN}"

"${PYTHON_BIN}" - \
    "${FONT_MAP}" "${HUD_MAP}" \
    "${LETTERS_DIR}" "${HUD_DIR}" \
    "${OUT_DIR}" "${DO_FONT}" "${DO_HUD}" <<'PYEOF'
import os
import re
import shutil
import struct
import sys

GLYPH_FIRST = 0x0100
GLYPH_COUNT = 1072
GLYPH_PNG_RE = re.compile(r"#([0-9A-Fa-f]{8})#3#0_all\.png$")

HUD_FIRST = 0x3A
HUD_LAST = 0xB5
HUD_COUNT = 116
HUD_PNG_RE = re.compile(r"#([0-9A-Fa-f]{8})#0#2_all\.png$")

EXPECTED_HUD_SIZE = (48, 48)
PNG_SIG = b"\x89PNG\r\n\x1a\n"

if len(sys.argv) != 8:
    sys.exit("internal error: bad arguments")
font_map_path, hud_map_path = sys.argv[1:3]
letters_dir, hud_dir = sys.argv[3:5]
out_dir = sys.argv[5]
do_font = sys.argv[6] == "1"
do_hud = sys.argv[7] == "1"


def fail(msg):
    print("错误：" + msg, file=sys.stderr)
    sys.exit(1)


def read_png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    if len(head) < 24 or head[:8] != PNG_SIG or head[12:16] != b"IHDR":
        fail("%s 不是有效的 PNG 文件" % path)
    return struct.unpack(">II", head[16:24])


def load_font_map(path):
    entries = {}
    with open(path, "r", encoding="utf-8") as f:
        for lineno, line in enumerate(f, 1):
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split()
            if len(parts) != 3:
                fail("%s 第 %d 行格式不对（应为 3 个字段）" % (path, lineno))
            try:
                code = int(parts[0], 16)
                left = int(parts[1], 16)
                right = int(parts[2], 16)
            except ValueError:
                fail("%s 第 %d 行不是十六进制数" % (path, lineno))
            if not (0 <= code <= 0xFFFF and 0 <= left <= 0xFFFFFFFF and 0 <= right <= 0xFFFFFFFF):
                fail("%s 第 %d 行数值越界" % (path, lineno))
            if code in entries:
                fail("%s 第 %d 行码位 0x%04X 重复" % (path, lineno, code))
            entries[code] = (left, right)
    for idx in range(GLYPH_COUNT):
        code = GLYPH_FIRST + idx
        if code not in entries:
            fail("%s 缺少码位 0x%04X（应完整覆盖 0x%04X..0x%04X）" %
                 (path, code, GLYPH_FIRST, GLYPH_FIRST + GLYPH_COUNT - 1))
    return entries


def load_hud_map(path):
    entries = {}
    with open(path, "r", encoding="utf-8") as f:
        for lineno, line in enumerate(f, 1):
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split()
            if len(parts) != 2:
                fail("%s 第 %d 行格式不对（应为 2 个字段）" % (path, lineno))
            try:
                code = int(parts[0], 16)
                crc = int(parts[1], 16)
            except ValueError:
                fail("%s 第 %d 行不是十六进制数" % (path, lineno))
            if not (0 <= code <= 0xFF and 0 <= crc <= 0xFFFFFFFF):
                fail("%s 第 %d 行数值越界" % (path, lineno))
            if code < HUD_FIRST or code > HUD_LAST:
                fail("%s 第 %d 行码位 0x%02X 超出 HUD 范围 0x%02X..0x%02X" %
                     (path, lineno, code, HUD_FIRST, HUD_LAST))
            if code in entries:
                fail("%s 第 %d 行码位 0x%02X 重复" % (path, lineno, code))
            entries[code] = crc
    if len(entries) != HUD_COUNT:
        fail("%s 有 %d 个码位，预期 %d 个" % (path, len(entries), HUD_COUNT))
    return entries


tex_dir = os.path.join(out_dir, "textures", "sm64iquedx")
os.makedirs(tex_dir, exist_ok=True)
summary = []

# ---------------- 字体部分 ----------------
if do_font:
    from PIL import Image

    entries = load_font_map(font_map_path)
    print("已读取字体对照表：%d 个码位" % len(entries))

    crc2path = {}
    for name in sorted(os.listdir(letters_dir)):
        m = GLYPH_PNG_RE.search(name)
        if not m:
            continue
        crc = int(m.group(1), 16)
        path = os.path.join(letters_dir, name)
        if crc in crc2path and crc2path[crc] != path:
            fail("Letters/iQue 中出现重复 CRC 文件名：%s 与 %s" % (crc2path[crc], path))
        crc2path[crc] = path
    if not crc2path:
        fail("在 %s 中没有找到形如 *#<8位HEX>#3#0_all.png 的文件" % letters_dir)

    ROT270 = getattr(Image, "Transpose", Image).ROTATE_270
    FLIP_TB = getattr(Image, "Transpose", Image).FLIP_TOP_BOTTOM
    half_cache = {}
    used = set()

    def get_half(crc, code, half):
        if crc in half_cache:
            return half_cache[crc]
        path = crc2path.get(crc)
        if path is None:
            fail("字模 0x%04X 的%s半字找不到对应 PNG（CRC 0x%08X）" %
                 (code, "左" if half == 0 else "右", crc))
        with Image.open(path) as src:
            if src.size != (48, 24):
                fail("%s 尺寸为 %s，预期 48x24" % (path, src.size))
            im = src.convert("RGBA")
        im = im.transpose(ROT270).transpose(FLIP_TB)
        if im.size != (24, 48):
            fail("内部错误：半字变换后尺寸异常 %s" % (im.size,))
        half_cache[crc] = im
        used.add(crc)
        return im

    for idx in range(GLYPH_COUNT):
        code = GLYPH_FIRST + idx
        left, right = entries[code]
        canvas = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
        canvas.paste(get_half(left, code, 0), (0, 0))
        canvas.paste(get_half(right, code, 1), (24, 0))
        canvas.save(os.path.join(tex_dir, "glyph_%04X.ia8.png" % code), optimize=True)
        if (idx + 1) % 256 == 0 or idx + 1 == GLYPH_COUNT:
            print("  字体：已生成 %d/%d" % (idx + 1, GLYPH_COUNT), flush=True)

    unused = len(crc2path) - len(used)
    summary.append("字体 %d 张（半字 CRC %d/%d，未使用 %d）" %
                   (GLYPH_COUNT, len(used), len(crc2path), unused))
    if unused:
        print("提示：Letters/iQue 中存在未被任何字模引用的 PNG。", file=sys.stderr)

# ---------------- HUD 部分 ----------------
if do_hud:
    entries = load_hud_map(hud_map_path)
    print("已读取 HUD 对照表：%d 个码位" % len(entries))

    crc2path = {}
    for root, dirs, files in os.walk(hud_dir):
        for name in sorted(files):
            m = HUD_PNG_RE.search(name)
            if not m:
                continue
            crc = int(m.group(1), 16)
            path = os.path.join(root, name)
            if crc in crc2path and crc2path[crc] != path:
                fail("HUD 源目录中出现重复 CRC 文件名：%s 与 %s" % (crc2path[crc], path))
            crc2path[crc] = path
    if not crc2path:
        fail("在 %s 中没有找到形如 *#<8位HEX>#0#2_all.png 的文件" % hud_dir)

    used = set()
    for code in sorted(entries):
        crc = entries[code]
        src = crc2path.get(crc)
        if src is None:
            fail("HUD 码位 0x%02X 找不到对应源 PNG（CRC 0x%08X）" % (code, crc))
        size = read_png_size(src)
        if size != EXPECTED_HUD_SIZE:
            fail("%s 尺寸为 %dx%d，预期 %dx%d" %
                 (src, size[0], size[1], EXPECTED_HUD_SIZE[0], EXPECTED_HUD_SIZE[1]))
        shutil.copyfile(src, os.path.join(tex_dir, "hud_%02X.rgba16.png" % code))
        used.add(crc)

    unused = len(crc2path) - len(used)
    summary.append("HUD %d 张（源纹理 CRC %d/%d，未使用 %d）" %
                   (HUD_COUNT, len(used), len(crc2path), unused))
    if unused:
        print("提示：HUD/Font/iQue 中存在未被对照表引用的 PNG。", file=sys.stderr)

print("完成：%s -> %s" % ("；".join(summary), tex_dir))
PYEOF

echo "DynOS 包目录：${OUT_DIR}"
echo "把该目录放到 sm64coopdx 的 dynos/packs/ 下并在游戏内启用即可。"
