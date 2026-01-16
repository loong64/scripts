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

SOURCE_REPO="ccache/ccache"
TARGET_REPO="loong64/ccache"
ASSET_NAME="linux-loongarch64.tar.xz"

if ! command -v gh >/dev/null 2>&1; then
    log "ERROR: gh CLI not found"
    exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
    log "ERROR: gh not authenticated"
    exit 1
fi

log "Fetching latest release from ${SOURCE_REPO}"

if ! VERSION=$(gh api "repos/${SOURCE_REPO}/releases/latest" --jq '.tag_name'); then
    log "ERROR: Failed to fetch version"
    exit 1
fi

if [[ -z "${VERSION}" ]]; then
    log "ERROR: Empty version string"
    exit 1
fi

log "Latest version: ${VERSION}"

log "Checking asset in target repo: ${TARGET_REPO}"

if ! gh release view "${VERSION}" -R "${TARGET_REPO}" \
    --json assets --jq '.assets[].name' 2>/dev/null | grep -q "${ASSET_NAME}"; then
    
    log "Asset not found. Create tag triggering"
    if [ ! -d "/opt/github/loong64/ccache" ]; then
        mkdir -p /opt/github/loong64
        git clone --depth=1 https://github.com/loong64/ccache /opt/github/loong64/ccache
    fi
    cd /opt/github/loong64/ccache || exit 1
    git reset --hard
    git clean -df
    git pull --rebase
    git tag ${VERSION} || {
        git tag -d ${VERSION}
        git tag ${VERSION}
    }
    git push origin ${VERSION} --force

else
    log "Asset already exists. Skipping."
fi

log "========== Script finished =========="
