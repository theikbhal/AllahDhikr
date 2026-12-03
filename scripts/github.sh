#!/bin/bash
# Creates a private GitHub repo and pushes (needs: gh auth login)
set -e
cd "$(dirname "$0")/.."
[ -d .git ] || git init -b main
git add . && git commit -m "Allah Dhikr" || true
gh repo create AllahDhikr --private --source=. --push
