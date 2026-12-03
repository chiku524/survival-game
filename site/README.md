# Marketing site

A static page for the game: `index.html`, `styles.css`, `main.js`, and screenshots in `img/`. There is no build step. The folder has a `.gdignore` so Godot leaves its images alone.

## Look at it locally

```
cd site
python3 -m http.server 8080
```

Then open http://localhost:8080. (Opening `index.html` straight from disk works too, except that the download buttons keep their "Coming soon" fallback, because browsers don't let a page on disk fetch `downloads.json`.)

## Download links

The download section is filled from `downloads.json`. Each entry is one card:

```json
{ "platform": "windows", "label": "Windows", "note": "64-bit", "version": "0.1.0", "size": "180 MB", "url": "https://..." }
```

- An entry with an empty `url` shows "Coming soon".
- `platform` is `windows`, `macos`, or `linux` (anything else, such as `windows-zip`, is shown but never highlighted). The card that matches the visitor's computer is outlined and its button says "Download for your PC".
- `note`, `version`, and `size` are optional and shown under the name. `file` is the release asset name, for reference only.
- The `note` at the top replaces the line under the cards.

The repository is private, so files attached to its GitHub releases can't be downloaded by the public. Host the installers somewhere public (Cloudflare R2, a public releases repository, itch.io) and put those links here.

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

### Cloudflare Pages (recommended)

GitHub Pages needs a paid GitHub plan to publish from a private repository, so Cloudflare Pages is the default. Either way works:

**A. Connect the repository in the dashboard (simplest).** Cloudflare dashboard → Workers & Pages → Create → Pages → Connect to Git → pick `chiku524/survival-game`. Production branch `main`, framework preset *None*, build command empty, build output directory `site`. Every push to `main` then publishes, and each pull request gets a preview link.

**B. Publish from GitHub Actions** (`.github/workflows/site.yml`), if you'd rather keep Cloudflare off the repository:

1. Create the project once: `npx wrangler pages project create survival-game --production-branch main`.
2. Make an API token with *Account → Cloudflare Pages → Edit*, and add repository secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`. To use another project name, set the repository variable `CF_PAGES_PROJECT`.
3. Push a change under `site/` to `main`, or run the *Site* workflow from the Actions tab.

Use only one of A and B, or every change is published twice.

The site lands on `survival-game.pages.dev`. For your own domain: the Pages project → Custom domains.

`_headers` gives the screenshots a long cache and `downloads.json` a short one.

### Anywhere else

It is plain files: upload the contents of `site/` to any static host (Netlify, Vercel, S3, an nginx folder).
