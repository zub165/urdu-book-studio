#!/usr/bin/env bash
# Publishes the marketing/legal site at https://zub165.github.io/urdu-book-studio/
# and the paywall-gated Flutter web app at .../urdu-book-studio/app/ via the
# gh-pages branch of this repo.
#   DEPLOY_WEB_APP=0   update site pages only, keep the existing /app/
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
SLUG="urdu-book-studio"
DEPLOY_WEB_APP="${DEPLOY_WEB_APP:-1}"

if [[ "$DEPLOY_WEB_APP" == "1" ]]; then
  flutter build web --release --base-href="/$SLUG/app/"
fi

git worktree prune
git fetch origin gh-pages:gh-pages 2>/dev/null || true
PAGES="$(mktemp -d)"
git worktree add -f "$PAGES" gh-pages >/dev/null
trap 'git worktree remove --force "$PAGES"' EXIT

if [[ "$DEPLOY_WEB_APP" == "1" ]]; then
  find "$PAGES" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  mkdir -p "$PAGES/app"
  cp -R build/web/. "$PAGES/app/"
fi
cp website/index.html website/privacy.html website/delete.html website/support.html \
  website/pay.html website/paypal-config.js website/favicon.png "$PAGES/"
touch "$PAGES/.nojekyll"

cd "$PAGES"
git add -A
if git diff --cached --quiet; then
  echo "No GitHub Pages changes"
  exit 0
fi
git commit -qm "Deploy site + gated web app $(rg -o '^version:\s*(\S+)' -r '$1' "$ROOT/pubspec.yaml")"
git push origin gh-pages
echo "Site:    https://zub165.github.io/$SLUG/"
echo "Paywall: https://zub165.github.io/$SLUG/pay.html"
echo "App:     https://zub165.github.io/$SLUG/app/"
