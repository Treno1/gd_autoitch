# gd_autoitch

Easy local CI that watches a Git repo, builds a Godot Web export, and pushes it to itch.io using Docker.

## What It Does

- Clones your Godot repo into a persistent volume
- Polls for new commits on a branch
- Runs a headless Godot export (Web preset by default)
- Deploys the export to itch.io via `butler`

## Requirements

- Docker and Docker Compose
- A Godot project with a configured Web export preset (to make it work on web, after first build tick "This file will be played in the browser" on project edit page)
- An itch.io `butler` API key (obtain it at https://itch.io/user/settings/api-keys)
- Git access to the repo (token if private, for github take it from https://github.com/settings/personal-access-tokens)

## Quick Start

1. Copy `.env.example` to `.env` and fill in required values.
2. Start the container:

```bash
docker compose up -d --build
```

3. Check logs:

```bash
docker compose logs -f
```

The service will poll the repo and deploy when new commits appear.

## Configuration

All settings are provided via environment variables. See `.env.example` for a template.

Required:

- `REPO_URL`: Repo URL, include token for private repos.
- `ITCH_USER`: itch.io username.
- `ITCH_GAME`: itch.io project slug.
- `ITCH_CHANNEL`: itch.io channel (e.g. `web`).
- `BUTLER_API_KEY`: API key from itch.io.

Optional:

- `BRANCH`: Git branch to watch. Default: `main`.
- `POLL_INTERVAL_SECONDS`: Poll interval. Default: `300`.
- `EXPORT_PRESET`: Godot export preset name. Default: `Web`.
- `EXPORT_PATH`: Output path for export. Default: `/work/build/web/index.html`.

## Data Persistence

The service mounts `./autobuild-data` into `/work` to persist the cloned repo and build outputs across restarts.

## Notes

- The Godot export preset name must match exactly (`Web` by default).
- The build output is pushed with `butler` using the commit SHA as the version.
