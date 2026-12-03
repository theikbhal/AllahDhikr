# Allah Dhikr 🌙 (macOS, SwiftUI)

## Run
    mkdir -p ~/workspace && unzip -o ~/Downloads/AllahDhikr.zip -d ~/workspace
    cd ~/workspace/AllahDhikr && bash scripts/build.sh
(Or open in Xcode: `open Package.swift`, press ⌘R.)

## GitHub
    bash scripts/github.sh

## Themes
Blue (default), Dark, Light, Pink, Pink Dark, Green, Yellow, Minimal (flat, no pattern). Menu: 🎨 Theme.

## Social video (Instagram / YT Shorts / X)
Studio tab → choose format → style the Day text → "Clean mode" → ⌘⇧5 → Record Selected Portion.

## AI prompts
- "Add a menu-bar icon showing today's count."
- "Add a daily reminder notification."
- "Add sound effects every 100 counts."
- "Export the Studio canvas as a looping MP4."

## About
Why, who, how and for whom: see [ABOUT.md](ABOUT.md) and the About tab in the app.
Created by Ikbhal Basha Shaik (Iqbal) · theikbhal@gmail.com · WhatsApp +91 9901014560.
Built with Claude: https://claude.ai/chat/691eb0f2-a64f-4c1b-ad30-34213a4ce54c
License: MIT

## Update an existing install
    bash ~/workspace/AllahDhikr/scripts/update.sh            # uses newest ~/Downloads/AllahDhikr*.zip
    bash ~/workspace/AllahDhikr/scripts/update.sh --push     # also git push
Your old code is backed up (git commit + `.backup/`). To see what changed: `git diff HEAD~1 HEAD`.
Versions: AllahDhikr-v1.zip, v2, v3, v4 … (see VERSION).

## Post tab (public mode) + built-in video
Studio → "Make video" renders an MP4 (~/Movies/AllahDhikr). Post tab → posting ladder
(Instagram Reel → Shorts → X video → local video → X photo → X text → Substack → local blog → Vercel blog → rest)
and a timeline of day / date / count / done / shared.
