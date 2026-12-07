# record-style-guide

녹음 전사로 남기는 대화 기록(진료·계약·행정·상담)의 **형식과 스타일**을 여러 프로젝트에서 같이 쓰려고 모아 둔 저장소예요.

> 이 저장소는 공개예요. 실제 기록, 이름, 연락처, 주소, 계좌, 의료 정보, API 키는 넣지 않아요. 예시는 모두 지어낸 값이에요.

## 구성

| 경로 | 내용 |
|---|---|
| `skills/record-transcript/SKILL.md` | 전사본을 기록 한 건으로 정리하는 절차 |
| `rules/kinds.md` | 분류, 이름 규칙 |
| `rules/metrics.md` | 수치 표기, 수치 칩과 막대그래프 창 |
| `design/` | 색 토큰, 모양, 글꼴, `theme.css`, 글꼴 파일과 라이선스 |
| `template/records.html` | 공유 기록 페이지 템플릿 (Claude 아티팩트, `db` capability) |

## 새 프로젝트에서 쓰기

1. 프로젝트에 이 저장소를 연결해요.
2. Claude에게 "record-style-guide로 기록 페이지 만들어줘"라고 해요.
3. Claude가 `template/records.html`을 복사해서 페이지 이름, `WHO`(기록하는 사람), `METRICS`(모을 수치)를 프로젝트에 맞게 바꿔요.
4. 글꼴은 `design/fonts/`의 woff2를 페이지 옆 `fonts/`로 함께 게시해요.
5. 기록 데이터는 각 페이지 안(`records` 컬렉션)에만 있어요. 이 저장소로 돌아오지 않아요.

## 스타일을 바꿀 때

`design/theme.css`와 `template/records.html`의 `/* THEME` 블록을 같이 바꿔요. 각 프로젝트 페이지는 다음에 다시 게시할 때 반영돼요.

## 공개 배포 전 검사

- `scripts/check-public.sh`: 이메일, 전화번호, 주민번호, 계좌, API 키, 비공개 링크, 상세 주소 형태를 찾아요. `DENYLIST_FILE=저장소 밖 파일`을 주면 개인 금지어도 검사해요.
- `.claude/agents/public-guard.md`: Claude가 푸시 전에 실행하는 검토 에이전트예요. 스크립트를 돌리고 바뀐 내용을 직접 읽어 `PASS`/`BLOCK`을 판정해요.
- `.github/workflows/check-public.yml`: PR과 main 푸시마다 스크립트를 자동으로 돌려요.

## 라이선스

- 글꼴: IBM Plex Mono, Pretendard — SIL Open Font License 1.1 (`design/fonts/LICENSE-*`)
