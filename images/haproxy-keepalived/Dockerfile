FROM haproxy:3.4.6-alpine
ARG BUILD_DATE
ARG VCS_REF
LABEL org.opencontainers.image.authors="Rich Braun docker@instantlinux.net" \
    org.opencontainers.image.source=https://github.com/instantlinux/docker-tools \
    org.label-schema.build-date=$BUILD_DATE \
    org.label-schema.license=GPL-2.0 \
    org.label-schema.name=haproxy-keepalived \
    org.label-schema.vcs-ref=$VCS_REF \
    org.label-schema.vcs-url=https://github.com/instantlinux/docker-tools

ARG KEEPALIVED_VERSION=2.3.4-r2
ARG UID=99
ENV KEEPALIVE_CONFIG_ID=main \
    PORT_HAPROXY_STATS=18080 \
    STATS_ENABLE=yes \
    STATS_SECRETNAME=haproxy-stats-password \
    STATS_USER=haproxy \
    STATS_URI=/stats \
    TIMEOUT=50000 \
    TZ=UTC

USER root
RUN apk add --no-cache --update \
      keepalived=$KEEPALIVED_VERSION libcap && \
    apk upgrade && \
    getent passwd haproxy || adduser -S -u $UID haproxy && \
    setcap 'cap_net_bind_service,cap_net_raw=+ep' /usr/local/sbin/haproxy \
      'cap_net_admin,cap_net_raw=+ep' /usr/sbin/keepalived && \
    chown $UID /usr/local/etc/haproxy /run && \
    rm -f /etc/keepalived/keepalived.conf && \
    apk del libcap

EXPOSE 18080
VOLUME /usr/local/etc/haproxy.d /etc/keepalived

COPY entrypoint.sh /usr/local/bin/
USER $UID
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD []
