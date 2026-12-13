FROM alpine:3.25
ARG BUILD_DATE
ARG VCS_REF
LABEL org.opencontainers.image.authors="Rich Braun docker@instantlinux.net" \
    org.opencontainers.image.source=https://github.com/instantlinux/docker-tools \
    org.label-schema.build-date=$BUILD_DATE \
    org.label-schema.license=IPL-1.0 \
    org.label-schema.name=postfix \
    org.label-schema.vcs-ref=$VCS_REF \
    org.label-schema.vcs-url=https://github.com/instantlinux/docker-tools
ARG POSTFIX_VERSION=3.11.8-r0
ARG UID=2030
ARG UID_VMAIL=2040
ARG GID_POSTDROP=487
ENV SASL_SECRETNAME=postfix-sasl-passwd \
    TZ=UTC

RUN addgroup -g $GID_POSTDROP postdrop && \
    adduser -DH -u $UID -g postfix -h /var/spool/postfix \
      -s /sbin/nologin postfix && \
    adduser -DH -u $UID_VMAIL -g vmail -h /var/vmail \
      -s /sbin/nologin vmail && \
    adduser postfix postdrop && \
    apk add -u --no-cache postfix=$POSTFIX_VERSION postfix-doc \
      cyrus-sasl-login spamassassin-client tzdata && \
    postconf -e "maillog_file = /dev/stdout" && \
    mkdir -p -m 700 /run/postfix && chown postfix /run/postfix

EXPOSE 25 3525
VOLUME [ "/etc/postfix/postfix.d", "/var/spool/postfix", "/var/vmail" ]
COPY entrypoint.sh /usr/local/bin
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
