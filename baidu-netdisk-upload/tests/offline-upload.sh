#!/usr/bin/env bash
# 离线回归测试。仅调用临时构造的客户端和 tmux，不使用真实账户。
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(pwd -P)
tmp=$(mktemp -d "$root/tests/.upload-test.XXXXXXXX")
trap '[[ "$tmp" == "$root"/tests/.upload-test.* ]] && rm -rf -- "$tmp"' EXIT
export HOME="$tmp" PATH="$tmp/bin:/usr/bin:/bin" TRACE="$tmp/calls"
mkdir -p "$tmp/bin" "$tmp/local data/a b"
printf x > "$tmp/local data/1"
printf xx > "$tmp/local data/a b/2"
cat > "$tmp/bin/BaiduPCS-Go" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "$TRACE"
if [[ $1 == mkdir ]]; then
  if [[ $MODE == mkdir-fail && $2 == /dst ]]; then echo 'BDUSS=SECRET'; exit 9; fi
  if [[ $2 == /dst ]]; then echo '31061'; exit 1; fi
  echo '创建目录成功'
  exit 0
fi
[[ $1 == upload && $6 == --policy && $7 == skip ]] || exit 99
echo 'Cookie: SECRET' >&2
if [[ -f $8 ]]; then
  case $MODE in
    probe-fail) echo '上传文件成功'; exit 7 ;;
    missing) echo '代码: -9'; echo '跳过'; exit 0 ;;
    skipped) echo '已跳过'; exit 0 ;;
    resume) if [[ $8 == */1 ]]; then echo '已跳过'; exit 0; fi ;;
  esac
  echo '秒传成功'
else
  case $MODE in
    batch-fail) echo '上传文件成功'; exit 8 ;;
    partial) echo '上传文件成功'; echo '上传失败文件数: 1' ;;
    unknown) echo 'unknown' ;;
    *) echo '上传失败文件数: 0' ;;
  esac
fi
EOF
cat > "$tmp/bin/tmux" <<'EOF'
#!/usr/bin/env bash
if [[ $1 == has-session ]]; then [[ $MODE == duplicate ]]; exit; fi
[[ $1 == new-session ]] || exit 98
if [[ $MODE == start-fail ]]; then exit 6; fi
shift 6
"$@"
echo "$?" > "$HOME/worker.rc"
EOF
chmod +x "$tmp/bin/BaiduPCS-Go" "$tmp/bin/tmux"
[[ $(type -P BaiduPCS-Go) == "$tmp/bin/BaiduPCS-Go" && $(type -P tmux) == "$tmp/bin/tmux" ]]

check() {
  export MODE=$1
  local expected=$2 rc=0
  shift 2
  : > "$TRACE"
  bash scripts/mkdir_then_upload.sh --src "$tmp/local data" --remote-parent /dst \
    --log-dir "$tmp/logs" "$@" > "$tmp/output" 2>&1 || rc=$?
  if [[ $rc != "$expected" ]]; then
    cat "$tmp/output" >&2
    echo "$MODE expected $expected, got $rc" >&2
    exit 1
  fi
  if grep -Rq 'SECRET' "$tmp/output" "$tmp/logs"; then exit 1; fi
  echo "OK $MODE"
}

mkdir "$tmp/logs"
check duplicate 1
[[ ! -s $TRACE && -z $(ls -A "$tmp/logs") ]]
check mkdir-fail 1 --no-tmux
[[ $(grep -c '^upload ' "$TRACE") == 0 ]]
check mkdir-only 0 --mkdir-only
[[ $(grep -c '^upload ' "$TRACE") == 0 ]]
check missing 1 --no-tmux
check probe-fail 7 --no-tmux
check skipped 1 --no-tmux
[[ $(grep -c '^upload ' "$TRACE") == 2 ]]
check resume 0 --no-tmux
grep -Fq 'mkdir /dst/local data/a b' "$TRACE"
grep -Fq '/a b/2 /dst/local data/a b' "$TRACE"
[[ $(grep -c '^upload ' "$TRACE") == 3 ]]
check partial 1 --no-tmux
check unknown 1 --no-tmux
check batch-fail 8 --no-tmux
check start-fail 6
check batch-fail 0
[[ $(cat "$tmp/worker.rc") == 8 ]]
[[ $(grep -l '^UPLOAD EXIT 8$' "$tmp/logs"/*/baidupcs_upload.log | wc -l) == 2 ]]
check background 0
[[ $(cat "$tmp/worker.rc") == 0 ]]
