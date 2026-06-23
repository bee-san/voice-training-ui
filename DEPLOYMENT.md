# Voice Garden deployment

## What the production image does

- Builds the React dashboard in `dashboard-react/` with Vite.
- Serves only the generated static `dashboard-react/dist/` output from nginx.
- Keeps the Vite dev server, Node toolchain, and Python analyzer out of the runtime image.
- Leaves private recordings out of the image. The web image creates a placeholder `recordings.json` so the app opens cleanly even with no takes mounted yet.
- Includes the public reference corpus (`reference.json` and `reference-audio/`) because those assets are part of the shipped dashboard.

## Build the web image

```bash
docker build -t voice-garden-web:local .
```

Or with Compose:

```bash
docker-compose -f compose.yml up --build web
```

If you have the newer Docker Compose v2 plugin installed, `docker compose -f compose.yml up --build web` is equivalent.

## Run it locally

```bash
docker run --rm -p 8080:80 voice-garden-web:local
```

Open http://localhost:8080/

## Smoke test the running container

```bash
curl -fsS http://localhost:8080/ >/tmp/voice-garden-index.html
curl -fsS http://localhost:8080/recordings.json
curl -fsS http://localhost:8080/reference.json
python3 - <<'PY'
from pathlib import Path
import re
html = Path('/tmp/voice-garden-index.html').read_text()
match = re.search(r'src="(\./assets/[^"]+\.js)"', html)
print(match.group(1) if match else 'bundle-not-found')
PY
```

If you want explicit status codes in one shot:

```bash
for path in / /recordings.json /reference.json; do
  code=$(curl -o /dev/null -s -w '%{http_code}' "http://localhost:8080${path}")
  printf '%s -> %s\n' "$path" "$code"
done
```

## Keeping private voice data out of the image

The repo's source-of-truth data and any generated takes should stay outside the published web image.
If you need to serve your own private `recordings.json`, `audio/`, or `analysis/` files, mount them at runtime over the placeholder paths instead of copying them into the image:

```bash
docker run --rm -p 8080:80 \
  -v "$PWD/recordings.json:/usr/share/nginx/html/recordings.json:ro" \
  -v "$PWD/dashboard-react/public/audio:/usr/share/nginx/html/audio:ro" \
  -v "$PWD/dashboard-react/public/analysis:/usr/share/nginx/html/analysis:ro" \
  voice-garden-web:local
```

## Analyzer workflow

Use the host-side Python workflow from `CLAUDE.md` when you need to generate or update takes:

```bash
uv sync
uv run analyze.py /path/to/recording.mp3 --label "what they were practicing"
```

If you later decide to package the analyzer into a container image, remember that `praat-parselmouth` and Praat are GPLv3. Keep that analyzer image private or relicence the combined artifact accordingly.

## npm audit

If npm is available, run the production audit from the dashboard package directory:

```bash
cd dashboard-react && npm audit --omit=dev
```

Dev-only Vite/esbuild findings are not production blockers for this static image, but they should still be documented.
