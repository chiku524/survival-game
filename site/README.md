# Marketing site

A static page for the game: `index.html`, `styles.css`, `main.js`, and screenshots in `img/`. There is no build step. The folder has a `.gdignore` so Godot leaves its images alone.

## Look at it locally

```
cd site
python3 -m http.server 8080
```

Then open http://localhost:8080. (Opening `index.html` straight from disk works too, except that the download buttons keep their "Coming soon" fallback, because browsers don't let a page on disk fetch `downloads.json`.)

## Download links

The download section is filled from `downloads.json`. Each entry is one card, and every link points at the newest GitHub release:

```json
{ "platform": "windows", "label": "Windows", "note": "Installer", "version": "", "size": "", "url": "https://github.com/chiku524/survival-game/releases/latest/download/SurvivalGame-Windows-Setup.exe" }
```

- **`"released": false`** at the top keeps every card on "Coming soon", because `releases/latest/download/...` is a 404 until the first release exists. Once v0.1.0 is published with its four files, set it to `true` (or delete the line) and the buttons go live, along with a link to every release. Nothing else needs to change for later releases.
- An entry with an empty `url` also shows "Coming soon".
- `platform` is `windows`, `macos`, or `linux` (anything else, such as `windows-zip`, is shown but never highlighted). The card that matches the visitor's computer is outlined and its button says "Download for your PC".
- `note`, `version`, and `size` are optional and shown under the name.
- The `note` at the top replaces the line under the cards.

## Screenshots

Every picture is a real screenshot from the game, from `docs/` and the start-menu work, saved as WebP at 1600 and 800 pixels wide. To add one:

```
python3 -c "
from PIL import Image; import sys
src, name = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB')
for w in (1600, 800):
    im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(f'site/img/{name}-{w}.webp', quality=80, method=6)
" docs/house.png house
```

The pictures are the self-tests' own (`tools\test.ps1 -Keep` leaves them in the temp folder) or taken with `--screenshot` plus `--look=KIND`, `--region=N` and `--time=HOUR`. The hero is `--region=3 --time=10` with the HUD cropped off and the aiming cross painted out, and `og.jpg` is the hero cut to 1200 by 628. The Esc menu was taken by `--test-settings` against a real testnet sidecar (`--boing=... --boing-token=...`), so it shows a real game wallet.

## Deploying

The site is hosted on **Vercel**. `vercel.json` at the repository root tells Vercel to serve `site/` as it is, with no install or build, to skip deploying commits that don't touch `site/`, and to give the screenshots a long cache and `downloads.json` a short one.

To set it up once: [vercel.com/new](https://vercel.com/new) → Import Git Repository → `chiku524/survival-game` → leave every setting as it is (it reads `vercel.json`) → Deploy. Every push to `main` then goes live, and every pull request gets its own preview link. Your own domain goes under the project's Settings → Domains.

The share preview (`og:image` and `og:url` in `index.html`) points at `https://survival-game-ten-kappa.vercel.app/`, the address Vercel gave the project. If you add your own domain, change those two lines to match.

It is plain files, so any other static host works too: serve the `site/` folder.
