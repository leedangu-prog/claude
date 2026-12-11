# 텍사스 홀덤

브라우저에서 컴퓨터 6명과 하는 텍사스 홀덤 게임이에요.

## 실행 방법

`index.html` 파일을 브라우저로 열면 바로 플레이할 수 있어요. 설치할 건 없어요.

## 규칙 요약

- 시작 칩 5000개, 블라인드 50/100
- 폴드 / 체크·콜 / 벳·레이즈 / 올인
- 칩이 0이 되면 탈락, 컴퓨터를 모두 탈락시키면 우승
- 사이드 팟과 무승부(팟 나누기)도 처리돼요

## 카드 그림

카드 그림은 David Bellot의 [SVG-cards](https://github.com/htdebeer/SVG-cards)를 사용했어요 (LGPL-2.1, `LICENSE-cards.txt` 참고). 파일 하나로 열어도 보이도록 `index.html` 안에 그림을 넣어 두었어요.

## Claude Code 설정 (.claude 폴더)

`.claude/` 폴더에는 오픈소스 [everything-claude-code](https://github.com/affaan-m/everything-claude-code) (MIT 라이선스, `.claude/ECC-LICENSE` 참고)에서 가져온 Claude Code 설정이 들어 있어요. 이 저장소를 Claude Code에서 열면 자동으로 인식돼요.

- `agents/` 에이전트 72개
- `skills/` 스킬 328개
- `commands/` 슬래시 명령어 99개
- `rules/` 규칙 (공통 + 언어별, 언어별 규칙은 해당 파일을 다룰 때만 적용)

훅(hooks)과 MCP 설정은 별도 스크립트 설치가 필요해서 옮기지 않았어요.

## 글자 폭파 타자 연습 (typing 폴더)

`typing/index.html`을 브라우저로 열면 바로 할 수 있는 타자 연습 게임이에요.

- 위에서 떨어지는 글자(낱말)를 치면 터지고 점수가 올라가요
- 키보드까지 내려오면 20점이 깎이고 경고음이 나요
- 화면 아래 키보드는 누른 키가 눌리듯 움직이고, 다음에 칠 키를 파랗게 알려줘요
- 모드: 한글 자리, 영어 자리, 한글 낱말, 영어 낱말 / 시간: 1분, 2분, 무제한
- 한글은 게임이 직접 조합하므로 한/영 상태와 상관없이 칠 수 있어요
