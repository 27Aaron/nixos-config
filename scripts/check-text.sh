#!/usr/bin/env bash
# 檢查 nixfmt 管不到的文字檔:換行、行尾空白、tab 與檔尾換行。
set -euo pipefail

cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"

list=$(mktemp)
trap 'rm -f "$list"' EXIT

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  # flake.lock 由 Nix 產生,不套用這裡的格式。未追蹤的新檔也要檢查。
  git ls-files --cached --others --exclude-standard | grep -vx flake.lock >"$list"
else
  find . -type f -not -path './.git/*' -not -name flake.lock -not -path './result*' |
    sed 's|^\./||' >"$list"
fi

fail=0
while IFS= read -r file; do
  case "$file" in
    *.md | *.nix | *.json | *.yaml | *.yml | *.sh | *.toml | .githooks/* | Justfile | .envrc | .gitignore) ;;
    *) continue ;;
  esac
  [ -f "$file" ] || continue

  if grep -nI '[[:blank:]]$' "$file"; then
    echo "$file: trailing whitespace" >&2
    fail=1
  fi

  if grep -nIF "$(printf '\t')" "$file"; then
    echo "$file: tab character" >&2
    fail=1
  fi

  if grep -qF "$(printf '\r')" "$file"; then
    echo "$file: CRLF line ending" >&2
    fail=1
  fi

  if [ -s "$file" ] && [ "$(tail -c 1 "$file" | wc -l | tr -d ' ')" -ne 1 ]; then
    echo "$file: missing final newline" >&2
    fail=1
  fi
done <"$list"

exit "$fail"
