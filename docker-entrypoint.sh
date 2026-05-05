#!/bin/bash

# installing p4 will create defaults in /etc/perforce,
# copy them to /data/etc if it's empty, then move and symlink
symlink_config() {
    if [ ! -d "/data/etc" ]; then
        echo "Copying config files from /etc/perforce to /data/etc and relinking"
        cp -a /etc/perforce /data/etc
    fi

    # move config files, use the ones from the bind volume
    mv /etc/perforce /etc/perforce.orig
    ln -s /data/etc /etc/perforce
}

# configure p4dctl on first run
init_config() {
    if ! p4dctl list 2>/dev/null | grep -q "$NAME"; then
        /opt/perforce/sbin/configure-helix-p4d.sh "$SERVER_ID" -n -p "$P4PORT" -r "$SETUP_ROOT" -u "$P4USER" -P "${P4PASSWD}" --case "$CASE_INSENSITIVE" --unicode
    fi

    p4 configure set $SERVER_ID#server.depot.root=$DEPOT_ROOT
    p4 configure set $SERVER_ID#journalPrefix=$CHECKPOINTS_ROOT/$SERVER_ID
}

set_permissions() {
    chown perforce:perforce /data /data/*
    chown perforce:perforce -R /data/etc
}

# ensure checkpoints dir exists
mkdir -p $CHECKPOINTS_ROOT

symlink_config
init_config
set_permissions

p4dctl start $SERVER_ID

tail -f $P4LOG
