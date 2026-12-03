#!/bin/bash
# Push updates, make repo public (open source) and enable GitHub Pages from /docs
cd "$(dirname "$0")/.."
git add . && git commit -m "Add About pages, docs site, license" || true
git push -u origin main
gh repo edit theikbhal/AllahDhikr --visibility public --accept-visibility-change-consequences || true
gh api -X POST repos/theikbhal/AllahDhikr/pages -f "source[branch]=main" -f "source[path]=/docs" || true
echo "Site: https://theikbhal.github.io/AllahDhikr/"
