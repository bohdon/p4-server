FROM ubuntu:noble

RUN sed -i 's|archive.ubuntu.com|mirrors.arcuslayer.com/ubuntu|g' /etc/apt/sources.list.d/ubuntu.sources && \
    sed -i 's|security.ubuntu.com|mirrors.arcuslayer.com/ubuntu|g' /etc/apt/sources.list.d/ubuntu.sources

RUN apt-get update && \
    apt-get install -y wget gnupg2 sudo nano python3 python-is-python3 cron && \
    wget -qO - http://package.perforce.com/perforce.pubkey | apt-key add - && \
    echo "deb http://package.perforce.com/apt/ubuntu noble release" > /etc/apt/sources.list.d/perforce.list && \
    apt-get update

# the user/group id to use for `perforce`,
# which should match the user accessing data volumes of the host
ARG UID=1000
ARG GID=1000

# create perforce user and group, must be run
# before installing p4-server, since it would also create that user
RUN userdel ubuntu && \
    groupadd --gid ${GID} perforce && \
    useradd -d "/opt/perforce" --uid ${UID} -g perforce -s /bin/bash perforce && \
    passwd -d perforce

ARG P4D_VERSION=2026.2

# install perforce, explicit list since helix-p4d doesn't pin p4-server version
RUN apt-get install -y \
        p4-server=${P4D_VERSION}-* \
        p4-server-base=${P4D_VERSION}-* \
        p4-server-control=${P4D_VERSION}-* \
        p4-cli=${P4D_VERSION}-* \
        p4-cli-base=${P4D_VERSION}-* && \
    chown -R perforce:perforce /etc/perforce /opt/perforce && \
    rm -f /etc/cron.d/p4-server && \
    rm -rf /var/lib/apt/lists/*


ENV P4PORT=1666 \
    P4USER=p4admin \
    P4EDITOR=nano

ENV SERVER_ID=main \
    CASE_INSENSITIVE=1 \
    UNICODE=0

ENV P4ROOT=/data/root \
    P4LOG=/data/logs/log \
    P4JOURNAL=/data/journals/journal \
    P4TICKETS=/data/.p4tickets

ENV SETUP_ROOT=/data \
    DEPOT_ROOT=/depots \
    CHECKPOINTS_ROOT=/checkpoints

ENV CHECKPOINT_SCHEDULE="0 4 * * *" \
    CHECKPOINT_RETENTION_DAYS=30


HEALTHCHECK --interval=1m --timeout=5s --start-period=30s \
    CMD p4 info -s

COPY docker-entrypoint.sh p4-checkpoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh /usr/local/bin/p4-checkpoint.sh

ENTRYPOINT ["docker-entrypoint.sh"]
