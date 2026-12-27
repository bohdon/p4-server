#!/bin/bash
set -e

# installing p4 will create defaults in /etc/perforce,
# copy them to /data/etc if it's empty, then move and symlink
symlink_config() {
    if [ ! -d "/data/etc" ]; then
        echo "Copying config files from /etc/perforce to /data/etc and relinking"
        cp -a /etc/perforce /data/etc
    fi

    # move config files, use the ones from the bind volume
    if [ ! -L "/etc/perforce" ]; then
        mv /etc/perforce /etc/perforce.orig
        ln -s /data/etc /etc/perforce
    fi
}

# configure p4dctl on first run
init_config() {
    if ! p4dctl list 2>/dev/null | grep -qw "$SERVER_ID"; then
        local unicode_flag=""
        if [ "${UNICODE:-0}" = "1" ]; then
            unicode_flag="--unicode"
        fi

        local init_passwd="${P4_INIT_PASSWD:-}"
        if [ -z "$init_passwd" ]; then
            init_passwd="$(python3 -c 'import secrets, string; chars = string.ascii_letters + string.digits; print("A1" + "".join(secrets.choice(chars) for _ in range(18)))')"
            echo "Generated initial password for $P4USER: $init_passwd"
        fi

        /opt/perforce/sbin/configure-p4d.sh "$SERVER_ID" -n \
            -p "$P4PORT" -r "$SETUP_ROOT" \
            -u "$P4USER" -P "$init_passwd" \
            --case "$CASE_INSENSITIVE" $unicode_flag

        p4 configure set "$SERVER_ID#server.depot.root=$DEPOT_ROOT"
        p4 configure set "$SERVER_ID#journalPrefix=$CHECKPOINTS_ROOT/$SERVER_ID"

        # stop so p4d starts cleanly below with synced env and permissions
        p4dctl stop "$SERVER_ID"
    fi
}

# keep p4dctl's P4USER and P4TICKETS in sync with container env
sync_p4dctl_env() {
    local conf="/data/etc/p4dctl.conf.d/${SERVER_ID}.conf"
    [ -f "$conf" ] || return 0

    if grep -qE '^\s*P4USER\s*=' "$conf"; then
        sed -i -E "s|^(\s*P4USER\s*=\s*).*|\1$P4USER|" "$conf"
    fi

    if grep -qE '^\s*P4TICKETS\s*=' "$conf"; then
        sed -i -E "s|^(\s*P4TICKETS\s*=\s*).*|\1$P4TICKETS|" "$conf"
    else
        sed -i -E "s|^(\s*P4USER\s*=.*)|\1\n        P4TICKETS = $P4TICKETS|" "$conf"
    fi
}

set_permissions() {
    chown perforce:perforce /data /data/* "$DEPOT_ROOT" "$CHECKPOINTS_ROOT"
    chown perforce:perforce -R /data/etc
    [ -f "$P4TICKETS" ] && chown perforce:perforce "$P4TICKETS" || true
}

setup_timezone() {
    if [ -n "${TZ:-}" ] && [ -f "/usr/share/zoneinfo/$TZ" ]; then
        ln -snf "/usr/share/zoneinfo/$TZ" /etc/localtime
        echo "$TZ" > /etc/timezone
    fi
}

setup_cron() {
    rm -f /etc/cron.d/p4-checkpoint
    if [ -n "${CHECKPOINT_SCHEDULE:-}" ]; then
        cat > /etc/cron.d/p4-checkpoint <<EOF
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin:/opt/perforce/bin:/opt/perforce/sbin
SERVER_ID=${SERVER_ID}
P4ROOT=${P4ROOT}
P4LOG=${P4LOG}
P4JOURNAL=${P4JOURNAL}
CASE_INSENSITIVE=${CASE_INSENSITIVE}
CHECKPOINTS_ROOT=${CHECKPOINTS_ROOT}
CHECKPOINT_RETENTION_DAYS=${CHECKPOINT_RETENTION_DAYS}
TZ=${TZ:-UTC}
${CHECKPOINT_SCHEDULE} root /usr/local/bin/p4-checkpoint.sh
EOF
        chmod 0644 /etc/cron.d/p4-checkpoint
        cron
    fi
}

# ensure required dirs exist
mkdir -p "$DEPOT_ROOT" "$CHECKPOINTS_ROOT" "$(dirname "$P4LOG")"

setup_timezone
symlink_config
init_config
sync_p4dctl_env
set_permissions
setup_cron

shutdown() {
    echo "Stopping p4d ($SERVER_ID)..."
    p4dctl stop "$SERVER_ID"
    exit 0
}
trap shutdown SIGTERM SIGINT

p4dctl start "$SERVER_ID"

tail -f "$P4LOG" &
wait $!
