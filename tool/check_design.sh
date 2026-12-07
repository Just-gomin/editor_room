#!/usr/bin/env bash
# 디자인 규칙 검사(grep 기반). 뷰 코드에 hex 색, 숫자 글자 크기, 홀수 선 굵기가 들어가면 실패해요.
# RoomTokens.swift(생성됨)와 DEBUG 샘플은 빼요.
set -euo pipefail
cd "$(dirname "$0")/.."

files=$(find EditoRoom -name '*.swift' ! -name 'RoomTokens.swift' ! -name 'DebugSamples.swift')
fail=0

report() {
  local title=$1 pattern=$2
  # 주석 줄은 빼요.
  local hits
  hits=$(grep -nE "$pattern" $files | grep -vE '^[^:]+:[0-9]+:[[:space:]]*//' || true)
  if [[ -n "$hits" ]]; then
    echo "✗ $title"
    echo "$hits" | sed 's/^/    /'
    fail=1
  fi
}

report "hex 색은 RoomColor로 바꿔요" '(Color\((red|hex)|UIColor\(red|#[0-9A-Fa-f]{6}\b|0x[0-9A-Fa-f]{6}\b)'
report "글자 크기는 RoomTextStyle로 바꿔요" '\.font\(\.(system|custom)\([^)]*size: *[0-9]'
report "글자 크기는 짝수 정수여야 해요" 'size: *[0-9]*[13579](\.[0-9]+)?[,)]'
report "선 굵기는 짝수 정수여야 해요" 'lineWidth: *[0-9]*([13579]|\.[0-9]+)\b'
report "아이콘 굵기는 .medium 이하로 맞춰요" 'Image\(systemName:.*(fontWeight|weight: *)\(?\.(semibold|bold|heavy|black)'

if [[ $fail -eq 0 ]]; then
  echo "✓ 디자인 규칙 통과"
fi
exit $fail
