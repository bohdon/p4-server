FROM ubuntu:noble

# add apt sources
ARG P4D_VERSION=2025.1

RUN apt-get update && \
    apt-get install -y wget gnupg2 gosu && \
    wget -qO - https://package.perforce.com/perforce.pubkey | apt-key add - && \
    echo "deb http://package.perforce.com/apt/ubuntu noble release" > /etc/apt/sources.list.d/perforce.list && \
    apt-get update

# the user/group id to use for `perforce`,
# which should match a non-root user of the host
ARG UID=1000
ARG GID=1000

# create perforce user and group, must be run
# before installing helix-p4d, which also creates that user
RUN userdel ubuntu && \
    groupadd --gid ${GID} perforce && \
    useradd -d "/opt/perforce" --uid ${UID} -g perforce -s /bin/bash perforce && \
    passwd -d perforce

# install perforce
RUN apt-get install -y helix-p4d=${P4D_VERSION}-* && \
    chown -R perforce:perforce /etc/perforce /opt/perforce

ENV P4PORT=1666
ENV P4USER=admin
ENV P4PASSWD=p4dpass123
ENV P4ROOT=/data

ENV SERVER_ID=main

HEALTHCHECK --interval=1m --timeout=5s --start-period=30s \
    CMD p4 info

COPY docker-entrypoint.sh /usr/local/bin
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

ENTRYPOINT ["docker-entrypoint.sh"]

CMD ["gosu", "perforce", "p4d"]
