FROM alpine:3.24
ARG BUILD_DATE
ARG VCS_REF
LABEL org.opencontainers.image.authors="Rich Braun docker@instantlinux.net" \
    org.opencontainers.image.source=https://github.com/instantlinux/docker-tools \
    org.label-schema.license=Apache-2.0 \
    org.label-schema.name=mysqldump \
    org.label-schema.vcs-ref=$VCS_REF \
    org.label-schema.vcs-url=https://github.com/instantlinux/docker-tools

ENV HOUR=3 MINUTE=30 \
    KEEP_DAYS=31 \
    COMPRESS=zstd \
    COMPRESSLEVEL=5 \
    COMPRESSOPTS="--rm -fq" \
    DB_CREDS_SECRETNAME=mysql-backup-creds \
    LOCK_FOR_BACKUP= \
    SERVERS=dbhost \
    SKEW_SECONDS=15 \
    SKIP_SSL=true \
    USERNAME=mysqldump \
    TZ=UTC
ARG UID=2033
ARG BACKUP_GID=34
ARG CLIENT_VERSION=11.8.10-r0

COPY *.sh /usr/local/bin/
RUN RMGROUP=$(grep :$BACKUP_GID: /etc/group | cut -d: -f 1) && \
    [ -z "$RMGROUP" ] || delgroup $RMGROUP && \
    addgroup -g $BACKUP_GID backup && \
    adduser -u $UID -G backup -s /bin/sh -g "MariaDB" -D $USERNAME && \
    apk add -u --no-cache \
     supercronic zstd mariadb-client=$CLIENT_VERSION tzdata && \
    chmod g+rx,o+rx /usr/local/bin/*.sh && \
    chown $USERNAME /var/log && \
    rm -fr /var/log/*

VOLUME /var/backup /var/log
USER $UID:$BACKUP_GID
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
