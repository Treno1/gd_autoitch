#!/usr/bin/env bash
set -euo pipefail

REPO_URL="${REPO_URL:?REPO_URL is required}"
BRANCH="${BRANCH:-main}"
POLL_INTERVAL_SECONDS="${POLL_INTERVAL_SECONDS:-300}"
WORKDIR="${WORKDIR:-/work}" 
EXPORT_PRESET="${EXPORT_PRESET:-Web}"
EXPORT_PATH="${EXPORT_PATH:-/work/build/$ITCH_GAME/web/index.html}"

ITCH_USER="${ITCH_USER:?ITCH_USER is required}"
ITCH_GAME="${ITCH_GAME:?ITCH_GAME is required}"
ITCH_CHANNEL="${ITCH_CHANNEL:?ITCH_CHANNEL is required}"
BUTLER_API_KEY="${BUTLER_API_KEY:?BUTLER_API_KEY is required}"

log() {
  echo "[$(date -u +'%Y-%m-%dT%H:%M:%SZ')] $*"
}

ensure_repo() {
  if [ ! -d "$WORKDIR/$ITCH_GAME/.git" ]; then
    log "Cloning repo into $WORKDIR/$ITCH_GAME"
    git clone --branch "$BRANCH" --single-branch "$REPO_URL" "$WORKDIR/$ITCH_GAME"
  fi
}

fetch_remote() {
  git -C "$WORKDIR/$ITCH_GAME" fetch origin "$BRANCH"
}

local_sha() {
  git -C "$WORKDIR/$ITCH_GAME" rev-parse HEAD
}

remote_sha() {
  git -C "$WORKDIR/$ITCH_GAME" rev-parse "origin/$BRANCH"
}

update_repo() {
  log "Updating repo to origin/$BRANCH"
  git -C "$WORKDIR/$ITCH_GAME" checkout "$BRANCH"
  git -C "$WORKDIR/$ITCH_GAME" reset --hard "origin/$BRANCH"
}

build_web() {
  log "Building Godot web export"
  rm -rf "$(dirname "$EXPORT_PATH")"
  mkdir -p "$(dirname "$EXPORT_PATH")"

  # Godot expects to be run from the project directory
  (cd "$WORKDIR/$ITCH_GAME" && \
    godot --headless --quiet --export-release "$EXPORT_PRESET" "$EXPORT_PATH")
}

deploy_itch() {
  local target="$ITCH_USER/$ITCH_GAME:$ITCH_CHANNEL"
  log "Deploying to itch.io: $target"
  butler push "$(dirname "$EXPORT_PATH")" "$target" --userversion "$(local_sha)"
}

main() {
  export BUTLER_API_KEY

  ensure_repo

  while true; do
    fetch_remote

    local current_sha
    local latest_sha
    current_sha="$(local_sha)"
    latest_sha="$(remote_sha)"

    if [ "$current_sha" != "$latest_sha" ]; then
      log "New commit detected: $latest_sha"
      update_repo
      build_web
      deploy_itch
      log "Done"
    else
      log "No new commits"
    fi

    sleep "$POLL_INTERVAL_SECONDS"
  done
}

main "$@"
