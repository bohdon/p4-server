# Docker P4 Server

## Setup

1. Create `.env` to configure the server

```shell
P4PORT=1666
# Used to create the initial superuser on a brand-new server.
# After setup, this can be changed to a dedicated service/trigger user.
P4USER=p4admin

SERVER_ID=main
# hostname reported by `p4 info`, change this to the server's DNS name
# SERVER_HOSTNAME=perforce
CASE_INSENSITIVE=1
# optionally enable unicode mode (1 = enabled, 0 = disabled)
# UNICODE=0

# optionally override the p4 server version (defaults to 2026.2)
# P4D_VERSION=2026.2

# optionally set the user and group id for `perforce` user
# UID=1000
# GID=1000

# optionally override host mount paths for depots/checkpoints
# DEPOTS_DIR=./depots
# CHECKPOINTS_DIR=./checkpoints

# automatic nightly checkpoints (cron expression; set empty "" to disable)
# CHECKPOINT_SCHEDULE="0 4 * * *"
# delete rotated checkpoints/journals older than N days (0 to keep forever)
# CHECKPOINT_RETENTION_DAYS=30
# timezone for cron schedule and logs (e.g. America/New_York)
# TZ=UTC
```

2. Start the server

```shell
docker compose up -d
```

- On first launch, a strong random password is generated for `P4USER` and printed once in `docker compose logs` (can also run `P4_INIT_PASSWD=... docker compose up -d` on first launch to choose one).
- `P4PORT` configures both the Docker port mapping and the `p4d` listen port.
- Metadata (`root/`, `journals/`, `logs/`, `etc/`) is stored in `./data`, while `./depots` and `./checkpoints` are mounted separately so they can live on other drives.
- Nightly checkpoints run automatically via in-container `cron` (skipped if the journal is empty since the last checkpoint) and log to `data/logs/checkpoint.log`. To run one manually: `docker exec p4-<SERVER_ID> p4-checkpoint.sh [--force]`.

## Replacing the Initial Superuser

`P4USER` is used to create the initial superuser on first launch. Once the server is running:

1. Log in as `P4USER` on some client, create your own admin/superuser account(s), and add them as `super` in `p4 protect`.
2. *(Optional)* To support triggers or container-side `p4` commands running as a lower-privilege service user:
   - Create a dedicated service/trigger user with minimal permissions in `p4 protect`, and put it in a group with a long/unlimited `Timeout` for tickets.
   - Update `P4USER` in `.env` and recreate the container (`docker compose up -d`). The entrypoint automatically syncs `P4USER` and `P4TICKETS` into `p4dctl`'s config.
   - Run `docker exec -it -u perforce p4-<SERVER_ID> p4 login` to save a ticket in `/data/.p4tickets` (prompts for the new `P4USER`'s password).

## Upgrading `p4d`

When bumping `P4D_VERSION` to a newer release:

1. Take a checkpoint before upgrading:
   ```shell
   docker exec p4-<SERVER_ID> p4-checkpoint.sh --force
   ```
2. Stop the server and rebuild the image with the new `P4D_VERSION`:
   ```shell
   docker compose down
   docker compose build
   ```
3. Run the database schema upgrade (`-xu`) before starting the server *(include `-C1` when `CASE_INSENSITIVE=1`)*:
   ```shell
   docker compose run --rm --entrypoint "" -u perforce p4 p4d -r /data/root -C1 -xu
   ```
4. Start the upgraded server:
   ```shell
   docker compose up -d
   ```
