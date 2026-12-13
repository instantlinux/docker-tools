#!/bin/sh -e

cd /etc/postfix/postfix.d
if [ -s postfix.cf ]; then
  while read item; do
    echo "$item" | grep -qE "^#.*" && continue
    postconf -e "$item"
  done < postfix.cf
fi
for item in *.map; do
  [ -e $item ] || continue
  cp $item ../`basename $item .map`
  postmap ../`basename $item .map`
done
[ -f master.cf ] && cp master.cf ..
[ -f aliases ] && cp aliases ..
[ -x users.sh ] && ./users.sh
newaliases
cd ..
if [ -s /run/secrets/$SASL_SECRETNAME ]; then
  cp /run/secrets/$SASL_SECRETNAME sasl_passwd
  postmap sasl_passwd
  chmod 600 sasl_passwd*
fi
if [ -x /usr/local/bin/postfix-extras.sh ]; then
  . /usr/local/bin/postfix-extras.sh
fi

/usr/sbin/postfix set-permissions upgrade-configuration
exec /usr/sbin/postfix start-fg
