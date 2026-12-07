#!/usr/bin/env bash
# 공개 저장소에 올리기 전 검사.
# 사용: scripts/check-public.sh [기준 브랜치, 기본 origin/main]
# 개인 금지어 목록은 저장소 밖 파일로만 넘겨요: DENYLIST_FILE=/비공개/경로/denylist.txt
#   (한 줄에 하나, # 으로 시작하면 주석. 이 파일은 절대 커밋하지 않아요.)
set -u
BASE="${1:-origin/main}"
fail=0
say(){ printf '%s\n' "$*"; }

# 검사 대상: 기준 브랜치 이후 바뀐 파일(없으면 전체) + 이번 커밋 메시지와 작성자
if git rev-parse --verify -q "$BASE" >/dev/null; then
  files=$(git diff --name-only --diff-filter=ACMR "$BASE"...HEAD)
else
  say "· 기준 $BASE 를 못 찾아서 모든 파일을 검사해요"; files=$(git ls-files)
fi
# 아직 커밋하지 않은 변경·새 파일도 함께 봐요
files=$(printf '%s\n%s\n%s\n' "$files" "$(git diff --name-only HEAD 2>/dev/null)" "$(git ls-files --others --exclude-standard)" | sed '/^$/d' | sort -u)
files=$(printf '%s\n' "$files" | while IFS= read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done)
files=$(printf '%s\n' "$files" | grep -vE '\.(woff2?|ttf|otf|png|jpe?g|gif|ico)$' | grep -vE '^design/fonts/LICENSE' || true)

check(){ # 이름 정규식
  local name="$1" re="$2" hits
  [ -z "$files" ] && return
  hits=$(printf '%s\n' "$files" | xargs -r -d '\n' grep -nIP -- "$re" 2>/dev/null || true)
  if [ -n "$hits" ]; then say "✗ $name"; printf '%s\n' "$hits" | sed 's/^/    /' | head -20; fail=1; fi
}

check "이메일 주소"        '[A-Za-z0-9._%+-]+@(?!anthropic\.com)[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
check "전화번호"           '(?<!\d)0(1[016789]|2|[3-6][1-5]|70)[-. ]?\d{3,4}[-. ]?\d{4}(?!\d)'
check "주민·외국인등록번호" '(?<!\d)\d{6}[- ]?[1-8]\d{6}(?!\d)'
check "계좌번호 형태"       '(?<!\d)\d{3,6}-\d{2,6}-\d{4,8}(?!\d)'
check "API 키·토큰"         '(sk-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AIza[0-9A-Za-z_-]{30,}|xox[abp]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY)'
check "비밀값 대입"         '(?i)(api[_-]?key|secret|password|passwd|token)\s*[:=]\s*["'\''][^"'\'']{6,}'
check "Claude 아티팩트·프로젝트 링크" 'claude\.ai/(artifact|code/artifact|code/project)|chan_[A-Za-z0-9]{10,}|cmsg_[A-Za-z0-9]{10,}'
check "노션·드라이브 링크"   '(notion\.so|app\.notion\.com|docs\.google\.com|drive\.google\.com)/'
check "상세 주소"           '[가-힣]+(시|군|구)\s+[가-힣0-9]+(동|읍|면|로|길)\s*\d'

# 개인 금지어 (저장소 밖 목록)
if [ -n "${DENYLIST_FILE:-}" ] && [ -f "$DENYLIST_FILE" ]; then
  while IFS= read -r w; do
    w="${w%%#*}"; w="$(printf '%s' "$w" | sed 's/[[:space:]]*$//')"; [ -z "$w" ] && continue
    # 단어 경계: 앞에 한글·영숫자가 붙으면 다른 단어(예: 타임스탬프)로 봐요.
    # 한 글자 단어는 뒤에도 조사만 허용해요.
    q=$(printf '%s' "$w" | sed 's/[][\.*^$?+(){}|/]/\\&/g')
    if [ "${#w}" -le 1 ]; then
      re="(?<![가-힣A-Za-z0-9])${q}(?![가-힣A-Za-z0-9])|(?<![가-힣A-Za-z0-9])${q}(이랑|랑|이|가|은|는|을|를|과|와|도|의|에게|님)(?![가-힣])"
    else
      re="(?<![가-힣A-Za-z0-9])${q}"
    fi
    hitfiles=$( [ -n "$files" ] && printf '%s\n' "$files" | xargs -r -d '\n' grep -lIP -- "$re" 2>/dev/null || true)
    log=""
    if git rev-parse --verify -q "$BASE" >/dev/null; then
      log=$(git log --format='%an %ae %B' "$BASE"..HEAD 2>/dev/null | grep -P -- "$re" || true)
    fi
    if [ -n "$hitfiles$log" ]; then
      say "✗ 개인 금지어가 들어 있어요 (어떤 단어인지는 출력하지 않아요)"
      [ -n "$hitfiles" ] && printf '%s\n' "$hitfiles" | sed 's/^/    파일: /'
      [ -n "$log" ] && say "    커밋 메시지·작성자"
      fail=1
    fi
  done < "$DENYLIST_FILE"
else
  say "· 개인 금지어 목록 없이 검사했어요 (DENYLIST_FILE 미지정)"
fi

# 커밋 작성자 이메일
authors=$(git log --format='%ae%n%ce' "$BASE"..HEAD 2>/dev/null | sort -u | grep -vE '(noreply@anthropic\.com|noreply@github\.com|users\.noreply\.github\.com)$' || true)
if [ -n "$authors" ]; then say "✗ 커밋 작성자 이메일이 공개돼요:"; printf '    %s\n' $authors; fail=1; fi

if [ $fail -eq 0 ]; then say "✓ 공개해도 되는지 검사 통과"; else say "→ 위 항목을 지우거나 지어낸 값으로 바꾼 뒤 다시 검사하세요."; fi
exit $fail
