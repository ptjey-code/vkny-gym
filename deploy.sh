#!/usr/bin/env bash
# 비키니짐 홈페이지 → GitHub Pages 배포 (repo가 이미 존재할 때 실행)
# 사용: bash work/vkny_homepage_repo/deploy.sh [owner/repo]
set -uo pipefail
REPO="${1:-ptjey-code/vkny-gym}"
OWNER="${REPO%%/*}"
NAME="${REPO##*/}"
DIR="$(cd "$(dirname "$0")" && pwd)"

echo "== 1. repo 확인: $REPO"
if ! gh api "repos/$REPO" --jq '.full_name' 2>/dev/null; then
  echo "!! $REPO 를 볼 수 없습니다. (없거나, Pickle GitHub 앱에 저장소가 공유되지 않음)"
  exit 10
fi

echo "== 2. 푸시"
cd "$DIR" || exit 1
git remote remove origin 2>/dev/null
git remote add origin "https://github.com/$REPO.git"
git branch -M main
if git push -u origin main 2>&1 | tail -5; then :; else
  echo "!! 푸시 실패"; exit 11
fi

echo "== 3. GitHub Pages 활성화 (main / root)"
if gh api "repos/$REPO/pages" >/dev/null 2>&1; then
  echo "   이미 활성화됨"
else
  gh api -X POST "repos/$REPO/pages" \
    -f "source[branch]=main" -f "source[path]=/" 2>&1 | head -5
fi
gh api "repos/$REPO/pages" --jq '{status:.status,url:.html_url,source:.source.branch}' 2>&1

echo "== 4. 접속 확인 (최대 5분 대기)"
URL="https://${OWNER}.github.io/${NAME}/"
if [ "$NAME" = "${OWNER}.github.io" ]; then URL="https://${OWNER}.github.io/"; fi
for i in $(seq 1 30); do
  CODE=$(curl -s -o /dev/null -w '%{http_code}' -L "$URL")
  echo "   [$i] $URL -> HTTP $CODE"
  [ "$CODE" = "200" ] && break
  sleep 10
done
echo "URL: $URL"
