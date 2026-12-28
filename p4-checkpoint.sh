#!/bin/bash
set -euo pipefail

LOG_FILE="${P4LOG%/*}/checkpoint.log"
FORCE=0
if [ "${1:-}" = "--force" ]; then
    FORCE=1
fi

log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S %Z')] $*"
    echo "$msg" | tee -a "$LOG_FILE"
}

has_journal_changes() {
    [ -s "$P4JOURNAL" ] || return 1
    awk '/^@(pv|rv|dv|vv)@ / && !/@db\.counters@ @(journal|lastCheckpointAction)@/ { found=1; exit 0 } END { exit !found }' "$P4JOURNAL"
}

if [ "$FORCE" -eq 0 ] && ! has_journal_changes && compgen -G "${CHECKPOINTS_ROOT}/${SERVER_ID}.ckp.*" > /dev/null; then
    log "No journal changes since last checkpoint; skipping."
    exit 0
fi

log "Starting checkpoint for '${SERVER_ID}'..."
su -s /bin/bash perforce -c "p4d -r '${P4ROOT}' -C'${CASE_INSENSITIVE:-1}' -jc -z" 2>&1 | tee -a "$LOG_FILE"
log "Checkpoint complete."

if [ "${CHECKPOINT_RETENTION_DAYS:-0}" -gt 0 ]; then
    deleted=$(find "$CHECKPOINTS_ROOT" -maxdepth 1 -type f \
        \( -name "${SERVER_ID}.ckp.*" -o -name "${SERVER_ID}.jnl.*" \) \
        -mtime "+${CHECKPOINT_RETENTION_DAYS}" -print -delete)
    if [ -n "$deleted" ]; then
        log "Pruned old checkpoint/journal files (>${CHECKPOINT_RETENTION_DAYS}d):"
        echo "$deleted" | tee -a "$LOG_FILE"
    fi
fi
