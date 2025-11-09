#!/usr/bin/env bash
# 4K H.265(HEVC) エンコード: VideoToolbox (Apple Silicon 向け)
# 使い方:
#   ./encode_hevc_vt.sh *.MP4
#   ./encode_hevc_vt.sh -o out/ clip1.MP4 foo/bar.MOV
# 環境変数:
#   BITRATE  : 既定 18M
#   MAXRATE  : 既定 未指定なら BITRATE の約 1.33x
#   BUFSIZE  : 既定 未指定なら BITRATE の 2x
#   AUDIO_BR : 既定 192k
#   OVERWRITE: 1 にすると既存出力を上書き（既定 0）
#   SUFFIX   : 出力名の末尾（既定 h265_vt_${BITRATE}）
# 機能:
#   - メタデータ（撮影時刻、位置情報など）を自動的に保持

set -Eeuo pipefail

usage() {
  cat <<'EOF'
Usage: encode_hevc_vt.sh [-o OUT_DIR] [--] FILE...
  -o, --out-dir   出力先ディレクトリ（無指定なら入力と同じディレクトリ）
  -h, --help      このヘルプ
例:
  encode_hevc_vt.sh *.MP4
  encode_hevc_vt.sh -o out/ clip1.MP4 foo/bar.MOV
環境変数:
  BITRATE(18M), MAXRATE(~1.33x), BUFSIZE(2x), AUDIO_BR(192k), OVERWRITE(0/1), SUFFIX(h265_vt_${BITRATE})
EOF
}

command -v ffmpeg >/dev/null 2>&1 || { echo "ffmpeg が見つかりません (brew install ffmpeg 等)"; exit 1; }

BITRATE="${BITRATE:-18M}"
AUDIO_BR="${AUDIO_BR:-192k}"
OVERWRITE="${OVERWRITE:-0}"
SUFFIX="${SUFFIX:-h265_vt_${BITRATE}}"
OUT_DIR=""

# オプション解析
INPUTS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    -o|--out-dir)
      [[ $# -ge 2 ]] || { echo "Error: $1 には引数が必要です"; exit 2; }
      OUT_DIR="$2"; shift 2;;
    -h|--help)
      usage; exit 0;;
    --)
      shift; while [[ $# -gt 0 ]]; do INPUTS+=("$1"); shift; done; break;;
    -*)
      echo "未知のオプション: $1"; usage; exit 2;;
    *)
      INPUTS+=("$1"); shift;;
  esac
done

if [[ ${#INPUTS[@]} -eq 0 ]]; then
  echo "入力ファイルを指定してください。例: $0 -o out *.MP4"; exit 1
fi

# MAXRATE / BUFSIZE 自動算出 (BITRATE が 18M 形式のとき)
num_only="${BITRATE%M}"
if [[ -z "${MAXRATE:-}" ]]; then
  if [[ "${BITRATE}" == *M && "${num_only}" =~ ^[0-9]+$ ]]; then
    MAXRATE="$(( num_only * 4 / 3 ))M"
  else
    MAXRATE="${BITRATE}"
  fi
fi
if [[ -z "${BUFSIZE:-}" ]]; then
  if [[ "${BITRATE}" == *M && "${num_only}" =~ ^[0-9]+$ ]]; then
    BUFSIZE="$(( num_only * 2 ))M"
  else
    BUFSIZE="${BITRATE}"
  fi
fi

# 出力先ディレクトリ
if [[ -n "$OUT_DIR" ]]; then
  mkdir -p "$OUT_DIR"
fi

for inpath in "${INPUTS[@]}"; do
  if [[ ! -f "$inpath" ]]; then
    echo "スキップ: 見つからない/展開されていない -> $inpath"
    continue
  fi

  base="$(basename "$inpath")"
  name="${base%.*}"
  target_dir="${OUT_DIR:-$(dirname "$inpath")}"
  outpath="${target_dir}/${name}_${SUFFIX}.mp4"

  if [[ "${OVERWRITE}" != "1" && -e "$outpath" ]]; then
    echo "既存の出力をスキップ: $outpath"
    continue
  fi

  echo "=== エンコード開始 ==="
  echo "入力 : $inpath"
  echo "出力 : $outpath"
  echo "映像: BITRATE=${BITRATE} MAXRATE=${MAXRATE} BUFSIZE=${BUFSIZE} / 音声: ${AUDIO_BR}"

  tmppath="${outpath}.partial"

  ffmpeg -hide_banner -y \
    -i "$inpath" \
    -map_metadata 0 \
    -map 0:v:0 -map 0:a:0? -map -0:d \
    -c:v hevc_videotoolbox -pix_fmt yuv420p10le -profile:v main10 -tag:v hvc1 \
    -b:v "${BITRATE}" -maxrate "${MAXRATE}" -bufsize "${BUFSIZE}" -g 240 -bf 2 \
    -color_primaries bt709 -color_trc iec61966-2-4 -colorspace bt709 \
    -c:a aac -b:a "${AUDIO_BR}" \
    -f mp4 -movflags +faststart \
    "$tmppath"

  mv -f "$tmppath" "$outpath"
  echo "完了: $outpath"
done

echo "=== すべての処理が完了しました ==="
