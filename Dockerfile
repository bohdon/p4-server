FROM ubuntu:noble

# add apt sources
ARG P4D_VERSION=2025.1

RUN apt-get update && \
    apt-get install -y wget gnupg2 sudo nano && \
    wget -qO - https://package.perforce.com/perforce.pubkey | apt-key add - && \
    echo "deb http://package.perforce.com/apt/ubuntu noble release" > /etc/apt/sources.list.d/perforce.list && \
    apt-get update

# the user/group id to use for `perforce`,
# which should match the user accessing data volumes of the host
ARG UID=1000
ARG GID=1000

# create perforce user and group, must be run
# before installing helix-p4d, since it would also create that user
RUN userdel ubuntu && \
    groupadd --gid ${GID} perforce && \
    useradd -d "/opt/perforce" --uid ${UID} -g perforce -s /bin/bash perforce && \
    passwd -d perforce

# install perforce
RUN apt-get install -y helix-p4d=${P4D_VERSION}-* && \
    chown -R perforce:perforce /etc/perforce /opt/perforce


ENV P4PORT=1666 \
    P4USER=p4bot \
    P4PASSWD=password123 \
    P4EDITOR=nano

ENV SERVER_ID=main \
    CASE_INSENSITIVE=1

ENV P4ROOT=/data/root \
    P4LOG=/data/logs/log \
    P4JOURNAL=/data/journals/journal \
    P4TICKETS=/data/.p4tickets

ENV SETUP_ROOT=/data \
    DEPOT_ROOT=/data/depots \
    CHECKPOINTS_ROOT=/data/checkpoints


HEALTHCHECK --interval=1m --timeout=5s --start-period=30s \
    CMD p4 info

COPY docker-entrypoint.sh /usr/local/bin
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

ENTRYPOINT ["docker-entrypoint.sh"]
