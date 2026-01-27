#!/usr/bin/env bash
set -euo pipefail

SCRIPT_NAME="${0##*/}"
LOG_DIR="/var/log/cron"
LOG_FILE="${LOG_DIR}/${SCRIPT_NAME}.log"

mkdir -p "${LOG_DIR}"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

exec >>"${LOG_FILE}" 2>&1

log "========== Script started =========="

LOCKFILE="/tmp/${SCRIPT_NAME}.lock"
exec 200>"${LOCKFILE}"
if ! flock -n 200; then
    log "Script is already running. Exit."
    exit 0
fi

SOURCE_REPO="astral-sh/uv"
TARGET_REPO="loong64/uv"
ASSET_NAME="uv-loongarch64-unknown-linux-gnu.tar.gz"

if ! command -v gh >/dev/null 2>&1; then
    log "ERROR: gh CLI not found"
    exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
    log "ERROR: gh not authenticated"
    exit 1
fi

log "Fetching latest release from ${SOURCE_REPO}"

if ! UV_VERSION=$(gh api "repos/${SOURCE_REPO}/releases/latest" --jq '.tag_name'); then
    log "ERROR: Failed to fetch version"
    exit 1
fi

if [[ -z "${UV_VERSION}" ]]; then
    log "ERROR: Empty version string"
    exit 1
fi

log "Latest version: ${UV_VERSION}"

log "Checking asset in target repo: ${TARGET_REPO}"

if ! gh release view "${UV_VERSION}" -R "${TARGET_REPO}" \
    --json assets --jq '.assets[].name' 2>/dev/null | grep -q "${ASSET_NAME}"; then

    log "Asset not found. Triggering workflow build-binaries.yml"
    gh workflow run build-binaries.yml -R "${TARGET_REPO}" -f version="${UV_VERSION}"

    log "Workflow triggered. Sleeping 15 minutes to avoid cron retrigger."
    sleep 15m
else
    log "Asset already exists. Skipping."
fi

log "========== Script finished =========="
