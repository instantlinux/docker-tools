FROM alpine:3.24
ARG BUILD_DATE
ARG VCS_REF
LABEL org.opencontainers.image.authors="Rich Braun docker@instantlinux.net" \
    org.opencontainers.image.source=https://github.com/instantlinux/docker-tools \
    org.label-schema.license=GPL-2.0 \
    org.label-schema.name=nagios \
    org.label-schema.vcs-ref=$VCS_REF \
    org.label-schema.vcs-url=https://github.com/instantlinux/docker-tools

ARG NAGIOS_VERSION=4.5.14-r0
ARG NAGIOS_GID=1000
ARG NAGIOS_UID=999
ARG PLUGINS_VERSION=2.5-r0
ARG WWW_UID=33
ENV AUTHORIZED_USERS=nagiosadmin \
    CONFIG_CHECK=yes \
    HTPASSWD_SECRETNAME=nagios-htpasswd \
    MAIL_RELAY_HOST=smtp:25 \
    MAIL_RELAY_SECRETNAME=nagios-mail-secret \
    MAIL_RELAY_USER= \
    MAIL_USE_TLS=yes \
    NAGIOS_FQDN=nagios.docker \
    NGINX_PORT=80 \
    PERF_ENABLE=yes \
    TZ=UTC

RUN addgroup -g $NAGIOS_GID nagios && \
    adduser -g www-data -u $WWW_UID -DSH -h /var/www www-data && \
    adduser -G nagios -g "Nagios Server" -DSH -h /var/nagios -u $NAGIOS_UID \
      nagios && \
    echo "@edge https://dl-cdn.alpinelinux.org/alpine/edge/main" \
      >> /etc/apk/repositories && \
    apk add -u --no-cache nagios@edge=$NAGIOS_VERSION nagios-web \
      nagios-plugins-all=$PLUGINS_VERSION \
      nagios-plugins-mysql=$PLUGINS_VERSION \
      nrpe-plugin bash curl fcgiwrap file mariadb-client nginx openssl \
      perl-crypt-x509 perl-libwww perl-text-glob perl-timedate \
      php83 php83-fpm py3-pip py3-pymysql python3 ssmtp tzdata \
      samba-client@edge && \
    apk upgrade && \
    addgroup nginx nagios && \
    chmod u+s /usr/lib/nagios/plugins/check_ping && \
    sed -i -e s/use_syslog=.*/use_syslog=0/ \
           -e s/^cfg_file/#cfg_file/ /etc/nagios/nagios.cfg && \
    echo '$USER2$=/opt/nagios/plugins' >> /etc/nagios/resource.cfg && \
    mv /etc/nagios/nagios.cfg /etc/nagios/nagios.cfg.proto && \
    chgrp nagios /etc/nagios /etc/ssmtp && \
    chmod g+ws /etc/nagios /etc/ssmtp && \
    ln -fns /usr/local/bin/mail.sh /usr/sbin/sendmail && \
    ln -s /usr/local/bin/mail.sh /usr/bin/mail && \
    rm /etc/nginx/http.d/default.conf

EXPOSE 80
VOLUME /etc/nagios /opt/nagios/plugins /var/nagios

COPY nginx.conf /etc/nginx/http.d/nagios.conf
COPY php-fpm-www.conf /etc/php83/php-fpm.d/www.conf
COPY entrypoint.sh mail.sh /usr/local/bin/
ENTRYPOINT [ "/usr/local/bin/entrypoint.sh" ]
