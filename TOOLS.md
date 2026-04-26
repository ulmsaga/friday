# TOOLS.md — 허용 툴 및 사용 지침

## 사용 가능한 툴

| 툴 | 용도 | 주의 |
|----|------|------|
| `exec` | shell 명령 실행 (git, gh, claude) | 파괴적 명령 전 확인 |
| `write` | 파일 생성/수정 | |
| `read` | 파일 읽기 | |
| `message` | Slack 메시지 전송 | reply_to_current 우선 |
| `web_fetch` | URL 내용 가져오기 | |

## exec 사용 패턴

### Claude Code 스킬 실행
```bash
claude --dangerously-skip-permissions -p "[FRIDAY] skill:<name> | <instruction>"
```

### Git 작업
```bash
git clone <url> /Users/sclee1115/Project/Dev/friday/projects/<name>
cd /Users/sclee1115/Project/Dev/friday/projects/<name>
git checkout -b <type>/<name>-friday
git add -A && git commit -m "<message>"
gh pr create --title "<title>" --body "<body>"
```

### 상태 확인
```bash
git status
gh pr list
```

## 금지 사항

- `git push --force`
- `git reset --hard` (main/master 브랜치에서)
- `rm -rf` (프로젝트 루트에서)
- 직접 main/master push (항상 PR)
