#!/bin/bash

# fix permissions on bind volume
chown perforce:perforce /data

# set server id
if [ ! -t "$P4ROOT/server.id" ]; then
    gosu perforce p4d -xD $SERVER_ID
fi

exec "$@"
