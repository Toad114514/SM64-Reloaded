#!/usr/bin/env bash
#
# ique_font_generate.sh
#
# 从 SM64-Reloaded 的 Letters/iQue 半字 PNG 合成 iQue 中文 1072 个字模的
# DynOS 高清覆盖纹理（textures/sm64iquedx/glyph_XXXX.ia8.png）。
#
# 原理：
#   1. 读取同目录的 ique_font_map.txt：每行 <码位> <左半字CRC32> <右半字CRC32>，
#   2. Letters/iQue 的半字 PNG 文件名里的 8 位十六进制就是 GLideN64 的
#      RiceCRC32（如 SUPER MARIO 64#20B5A5B8#3#0_all.png），按哈希把 PNG
#      对回各码位的左右半字；
#   3. 把左右两张 48x24 半字图分别顺时针旋转 90 度并上下翻转后拼成
#      48x48 的整字，写入 DynOS 包目录。
#
# 默认生成的 DynOS Pack 结构是 textures/sm64iquedx
# 打了 sm64iquedx 补丁的 coopdx 可以识别这些
#
# 用法：
#   ./ique_font_generate.sh [选项]
#
# 选项：
#   --map PATH       对应的 CRC 对照表
#   --letters DIR    SM64-Reloaded 下的高清神游字体目录
#   --out DIR       输出位置
#   --python PATH   指定带 Pillow 的 Python 3 解释器（默认自动寻找）
#   -h, --help      显示本帮助然后退出
#
# 环境变量：
#   IQUE_FONT_MAP   同 --map
#   PYTHON          同 --python

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
    sed -n '3,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

MAP_FILE="${IQUE_FONT_MAP:-${SCRIPT_DIR}/ique_font_map.txt}"
LETTERS_DIR="${SCRIPT_DIR}/SUPER MARIO 64/Letters/iQue"
OUT_DIR="${SCRIPT_DIR}/_build/dynos/SM64 HD CN Font"
PYTHON_OPT="${PYTHON:-}"

while [ "$#" -gt 0 ]; do
    case "$1" in
        --map)
            [ "$#" -ge 2 ] || { echo "错误：--map 需要一个参数" >&2; exit 2; }
            MAP_FILE="$2"
            shift 2
            ;;
        --map=*)
            MAP_FILE="${1#*=}"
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
        --out)
            [ "$#" -ge 2 ] || { echo "错误：--out 需要一个参数" >&2; exit 2; }
            OUT_DIR="$2"
            shift 2
            ;;
        --out=*)
            OUT_DIR="${1#*=}"
            shift
            ;;
        --python)
            [ "$#" -ge 2 ] || { echo "错误：--python 需要一个参数" >&2; exit 2; }
            PYTHON_BIN="$2"
            shift 2
            ;;
        --python=*)
            PYTHON_BIN="${1#*=}"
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

if [ ! -f "${MAP_FILE}" ]; then
    echo "错误：找不到码位对照表：${MAP_FILE}（用 --map 指定）" >&2
    exit 2
fi

if [ ! -d "${LETTERS_DIR}" ]; then
    echo "错误：找不到 Letters/iQue 目录：${LETTERS_DIR}" >&2
    exit 2
fi

PYTHON_BIN=""
for cand in "${PYTHON_OPT}" python3 /usr/bin/python3; do
    [ -n "${cand}" ] || continue
    if command -v "${cand}" >/dev/null 2>&1 && \
       "${cand}" -c 'import sys, PIL; assert sys.version_info >= (3, 8)' >/dev/null 2>&1; then
        PYTHON_BIN="${cand}"
        break
    fi
done

if [ -z "${PYTHON_BIN}" ]; then
    echo "错误：找不到带 Pillow 的 Python 3（>= 3.8）。可安装 Pillow 或用 --python 指定解释器。" >&2
    exit 2
fi

echo "对照表:   ${MAP_FILE}"
echo "Letters:  ${LETTERS_DIR}"
echo "输出:     ${OUT_DIR}"
echo "Python:   ${PYTHON_BIN}"

"${PYTHON_BIN}" - "${MAP_FILE}" "${LETTERS_DIR}" "${OUT_DIR}" <<'PYEOF'
import os
import re
import sys

from PIL import Image

GLYPH_FIRST = 0x0100
GLYPH_COUNT = 1072
PNG_RE = re.compile(r"#([0-9A-Fa-f]{8})#3#0_all\.png$")

if len(sys.argv) != 4:
    sys.exit("internal error: bad arguments")
map_path, letters_dir, out_dir = sys.argv[1:4]


def fail(msg):
    print("错误：" + msg, file=sys.stderr)
    sys.exit(1)


# 1. 读取码位 -> 左右半字 CRC 对照表
entries = {}
with open(map_path, "r", encoding="utf-8") as f:
    for lineno, line in enumerate(f, 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) != 3:
            fail("%s 第 %d 行格式不对（应为 3 个字段）" % (map_path, lineno))
        try:
            code = int(parts[0], 16)
            left = int(parts[1], 16)
            right = int(parts[2], 16)
        except ValueError:
            fail("%s 第 %d 行不是十六进制数" % (map_path, lineno))
        if not (0 <= code <= 0xFFFF and 0 <= left <= 0xFFFFFFFF and 0 <= right <= 0xFFFFFFFF):
            fail("%s 第 %d 行数值越界" % (map_path, lineno))
        if code in entries:
            fail("%s 第 %d 行码位 0x%04X 重复" % (map_path, lineno, code))
        entries[code] = (left, right)
for idx in range(GLYPH_COUNT):
    code = GLYPH_FIRST + idx
    if code not in entries:
        fail("%s 缺少码位 0x%04X（应完整覆盖 0x%04X..0x%04X）" %
             (map_path, code, GLYPH_FIRST, GLYPH_FIRST + GLYPH_COUNT - 1))
print("已读取对照表：%d 个码位" % len(entries))

# 2. 建立 CRC -> PNG 路径映射
crc2path = {}
for name in sorted(os.listdir(letters_dir)):
    m = PNG_RE.search(name)
    if not m:
        continue
    crc = int(m.group(1), 16)
    path = os.path.join(letters_dir, name)
    if crc in crc2path and crc2path[crc] != path:
        fail("Letters/iQue 中出现重复 CRC 文件名：%s 与 %s" % (crc2path[crc], path))
    crc2path[crc] = path
if not crc2path:
    fail("在 %s 中没有找到形如 *#<8位HEX>#3#0_all.png 的文件" % letters_dir)

# 3. 加载并变换半字 PNG（48x24 -> 旋转/翻转成 24x48）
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


# 4. 合成 1072 个整字
tex_dir = os.path.join(out_dir, "textures", "sm64iquedx")
os.makedirs(tex_dir, exist_ok=True)

for idx in range(GLYPH_COUNT):
    code = GLYPH_FIRST + idx
    left, right = entries[code]

    canvas = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    canvas.paste(get_half(left, code, 0), (0, 0))
    canvas.paste(get_half(right, code, 1), (24, 0))

    out_path = os.path.join(tex_dir, "glyph_%04X.ia8.png" % code)
    canvas.save(out_path, optimize=True)

    if (idx + 1) % 256 == 0 or idx + 1 == GLYPH_COUNT:
        print("  已生成 %d/%d" % (idx + 1, GLYPH_COUNT), flush=True)

unused = len(crc2path) - len(used)
print("完成：%d 张字形 -> %s" % (GLYPH_COUNT, tex_dir))
print("使用的半字 CRC：%d / 目录中 %d（未使用 %d）" % (len(used), len(crc2path), unused))
if unused:
    print("提示：Letters/iQue 中存在未被任何字模引用的 PNG。", file=sys.stderr)
PYEOF

echo "DynOS 包目录：${OUT_DIR}"
echo "把该目录放到 sm64coopdx (需sm64iquedx支持) 的 dynos/packs/ 下并在游戏内启用即可。"
