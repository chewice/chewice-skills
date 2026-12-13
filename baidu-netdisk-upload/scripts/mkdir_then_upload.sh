#!/usr/bin/env bash
# 目录上传。先建齐直接父目录，再验证原文件，最后批量续传。
set -euo pipefail
umask 077

usage() {
  cat <<'EOF'
Usage: mkdir_then_upload.sh --src DIR --remote-parent PAN_DIR [options]
  --src DIR              本地源目录
  --remote-parent DIR    网盘父目录，保留源目录名
  --log-dir DIR          每次在此新建私有日志子目录（默认 <src>/../logs）
  --session NAME         tmux 会话名（默认 baidu-netdisk-upload）
  --retry N              失败重试次数（默认 5）
  --load N               同时上传文件数（默认 4）
  --mkdir-only           只建远端目录，不上传
  --no-tmux              前台运行
  -h, --help             显示帮助
EOF
}

SRC=""
REMOTE_PARENT=""
LOG_DIR=""
SESSION="baidu-netdisk-upload"
RETRY=5
LOAD=4
MKDIR_ONLY=0
NO_TMUX=0

while (( $# )); do
  case "$1" in
    --src) SRC="$2"; shift 2 ;;
    --remote-parent) REMOTE_PARENT="$2"; shift 2 ;;
    --log-dir) LOG_DIR="$2"; shift 2 ;;
    --session) SESSION="$2"; shift 2 ;;
    --retry) RETRY="$2"; shift 2 ;;
    --load) LOAD="$2"; shift 2 ;;
    --mkdir-only) MKDIR_ONLY=1; shift ;;
    --no-tmux) NO_TMUX=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

if [[ ! -d "$SRC" || "$REMOTE_PARENT" != /* || ! "$LOAD" =~ ^[1-9][0-9]*$ || ! "$RETRY" =~ ^[0-9]+$ ]]; then
  usage >&2
  exit 2
fi
PCS=$(type -P BaiduPCS-Go) || { echo "BaiduPCS-Go not found" >&2; exit 127; }
SRC=$(readlink -f -- "$SRC")
REMOTE_ROOT="${REMOTE_PARENT%/}/${SRC##*/}"
LOG_DIR=$(readlink -m -- "${LOG_DIR:-$(dirname "$SRC")/logs}")
if [[ "$SRC" == / || "$LOG_DIR/" == "$SRC/"* ]]; then
  echo "Use a non-root source and keep logs outside the upload tree" >&2
  exit 2
fi

# 检查会话名发生在写日志、建目录和探针之前。后台仅接管批量上传。
if (( ! MKDIR_ONLY && ! NO_TMUX )); then
  command -v tmux >/dev/null || { echo "tmux not found; use --no-tmux" >&2; exit 127; }
  [[ "$SESSION" =~ ^[a-zA-Z0-9_-]+$ ]] || { echo "invalid session name" >&2; exit 2; }
  if tmux has-session -t "=$SESSION" 2>/dev/null; then
    echo "tmux session already exists: $SESSION" >&2
    exit 1
  fi
fi

mkdir -p -- "$LOG_DIR"
RUN=$(mktemp -d -- "$LOG_DIR/baidupcs.XXXXXXXX")
echo "logs: $RUN"
MKLOG="$RUN/baidupcs_mkdir.log"
UPLOG="$RUN/baidupcs_upload.log"
DIRLIST="$RUN/baidupcs_dirlist.txt"

mkdir_one() {
  local remote="$1" out rc attempt
  for attempt in 1 2; do
    rc=0
    out=$("$PCS" mkdir "$remote" 2>&1) || rc=$?
    if [[ "$out" == *31061* || "$out" == *文件已存在* ]]; then
      echo "EXISTS $remote"
      return 0
    fi
    if (( rc == 0 )) && [[ "$out" == *创建目录成功* ]]; then
      echo "OK $remote"
      return 0
    fi
    if (( attempt == 1 )); then sleep 1; fi
  done
  echo "FAIL mkdir $remote (exit $rc)"
  return 1
}

# 不允许目录枚举失败时继续上传。NUL 分隔保留文件名中的空格及换行。
find "$SRC" -type f -printf '%h\0' | sort -zu > "$RUN/dirs.nul"
[[ -s "$RUN/dirs.nul" ]] || { echo "no files under $SRC" >&2; exit 1; }
mkdir_one "$REMOTE_PARENT" | tee -a "$MKLOG"
mkdir_one "$REMOTE_ROOT" | tee -a "$MKLOG"
while IFS= read -r -d '' dir; do
  printf '%s\n' "$dir" >> "$DIRLIST"
  [[ "$dir" == "$SRC" ]] && continue
  mkdir_one "$REMOTE_ROOT/${dir#"$SRC"/}" | tee -a "$MKLOG"
done < "$RUN/dirs.nul"
if (( MKDIR_ONLY )); then exit 0; fi

# 对探针和批量统一检查进程状态和客户端报告的失败数。敏感行不输出。
run_upload() {
  local log="$1"
  shift
  set -o pipefail
  stdbuf -oL -eL "$@" 2>&1 |
    sed -uE '/(BDUSS|STOKEN|cookie|authorization|access_token|refresh_token)/Id' |
    tee "$log" || return $?
  if grep -Eq '代码[[:space:]]*[:：][[:space:]]*-9([^0-9]|$)|上传失败文件数[[:space:]]*[:：][[:space:]]*[1-9]' "$log"; then
    return 1
  fi
}

finish_upload() {
  local log="$1" rc=0
  run_upload "$@" || rc=$?
  if (( rc == 0 )) && ! grep -Eq '上传文件成功|秒传成功|上传成功文件数[[:space:]]*[:：][[:space:]]*[1-9]|跳过|上传失败文件数[[:space:]]*[:：][[:space:]]*0([^0-9]|$)' "$log"; then
    echo "upload result unknown" >&2
    rc=1
  fi
  echo "UPLOAD EXIT $rc" | tee -a "$log" || return 1
  return "$rc"
}

# 续传遇到同名跳过时按大小换用下一个原文件，避免把跳过当成写入成功。
find "$SRC" -type f -printf '%s\t%p\0' | sort -zn > "$RUN/files.nul"
PROBE="$RUN/baidupcs_probe.log"
verified=0
while IFS= read -r -d '' entry; do
  file=${entry#*$'\t'}
  parent=${file%/*}
  run_upload "$PROBE" "$PCS" upload --retry "$RETRY" -l 1 --policy skip "$file" "$REMOTE_ROOT${parent#"$SRC"}"
  if grep -Eq '上传文件成功|秒传成功|上传成功文件数[[:space:]]*[:：][[:space:]]*[1-9]' "$PROBE"; then
    verified=1
    break
  fi
  grep -q '跳过' "$PROBE" || { echo "probe result unknown" >&2; exit 1; }
  echo "SKIPPED $file" >> "$RUN/skipped.log"
done < "$RUN/files.nul"
if (( ! verified )); then
  echo "No confirmed write. Check skipped files against remote; no batch started." >&2
  exit 1
fi

batch=("$UPLOG" "$PCS" upload --retry "$RETRY" -l "$LOAD" --policy skip "$SRC" "$REMOTE_PARENT")
if (( NO_TMUX )); then
  finish_upload "${batch[@]}"
else
  # 直接传递参数，避免 send-keys 重新解释路径。启动状态与最终退出码分开报告。
  tmux new-session -d -s "$SESSION" -c "$PWD" bash -c \
    "$(declare -f run_upload finish_upload)"$'\n''finish_upload "$@"' bash "${batch[@]}"
  echo "started tmux session $SESSION; check UPLOAD EXIT in $UPLOG"
fi
