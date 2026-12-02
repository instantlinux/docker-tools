FROM alpine:3.24
ARG BUILD_DATE
ARG VCS_REF
LABEL org.opencontainers.image.authors="Rich Braun docker@instantlinux.net" \
    org.opencontainers.image.source=https://github.com/instantlinux/docker-tools \
    org.label-schema.build-date=$BUILD_DATE \
    org.label-schema.license=Apache-2.0 \
    org.label-schema.name=restic \
    org.label-schema.vcs-ref=$VCS_REF \
    org.label-schema.vcs-url=https://github.com/instantlinux/docker-tools

ARG RESTIC_VERSION=0.18.1-r9
ARG UID=2006
ENV TZ=UTC

RUN apk add --update restic=$RESTIC_VERSION ca-certificates libcap \
      supercronic tzdata && \
    apk upgrade && \
    setcap 'cap_dac_read_search=+ep' /usr/bin/restic && \
    adduser -D -u $UID -g "Restic client" restic-bkp && \
    mkdir -m 2750 /home/restic-bkp/.cache /home/restic-bkp/.restic && \
    chown -R $UID:$UID /home/restic-bkp /var/log && \
    echo "[ -s ~/.profile ] && . ~/.profile" >/etc/profile.d/99-cust.sh && \
    apk del libcap

VOLUME ["/var/log", "/home/restic-bkp/.resticrc", "/home/restic-bkp/crontab", \
        "/home/restic-bkp/.restic/excludes.txt"]
COPY entrypoint.sh /usr/local/bin/
USER $UID
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
