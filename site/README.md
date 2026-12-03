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

The hero is `docs/multiplayer.png` with the HUD cropped off and the aiming cross painted out.

## Deploying

### GitHub Pages (set up)

`.github/workflows/site.yml` publishes `site/` to GitHub Pages on every push to `main` that touches it, and can be run by hand from the Actions tab (*Site*, "Run workflow").

Once, before the first run: **Settings → Pages → Build and deployment → Source: GitHub Actions**. The site is then at https://chiku524.github.io/survival-game/. For your own domain, add it under Settings → Pages → Custom domain and point a CNAME record at `chiku524.github.io`.

### Vercel

`vercel.json` at the repository root tells Vercel to serve `site/` as it is, with no install or build, and to skip deploying commits that don't touch `site/`. To set it up once: [vercel.com/new](https://vercel.com/new) → Import Git Repository → `chiku524/survival-game` → leave every setting as it is (it reads `vercel.json`) → Deploy. Every push to `main` then goes live, and every pull request gets its own preview link. Your own domain goes under the project's Settings → Domains.

### Cloudflare Pages, or anywhere else

It is plain files, so any static host works. On Cloudflare Pages: Workers & Pages → Create → Pages → Connect to Git → this repository, production branch `main`, no build command, output directory `site`. There, `_headers` gives the screenshots a long cache and `downloads.json` a short one (GitHub Pages ignores that file). Use one host, or turn off the *Site* workflow, so the two don't drift apart.
