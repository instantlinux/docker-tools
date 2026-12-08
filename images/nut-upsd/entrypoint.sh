#! /bin/sh -e

function graceful_stop() {
    echo "Graceful stop, received SIGTERM"
    trap - SIGTERM
    kill -SIGTERM "$@" 2>/dev/null || true
    wait "$@" 2>/dev/null || true
    sleep 1; exit 0
}

if [ -d /run/secrets ] && [ -s /run/secrets/$SECRETNAME ]; then
  API_PASSWORD=$(cat /run/secrets/$SECRETNAME)
fi

umask 007
if [ ! -e /etc/nut/.setup ]; then
  if [ -e /etc/nut/local/ups.conf ]; then
    cp /etc/nut/local/ups.conf /etc/nut/ups.conf
  else
    if [ -z "$SERIAL" ] && [ $DRIVER = usbhid-ups ] ; then
      echo "** This container may not work without setting for SERIAL **"
    fi
    cat <<EOF >>/etc/nut/ups.conf
[$NAME]
        driver = $DRIVER
        port = $PORT
        desc = "$DESCRIPTION"
EOF
    if [ ! -z "$SERIAL" ]; then
      echo "        serial = \"$SERIAL\"" >> /etc/nut/ups.conf
    fi
    if [ ! -z "$POLLINTERVAL" ]; then
      echo "        pollinterval = $POLLINTERVAL" >> /etc/nut/ups.conf
    fi
    if [ ! -z "$POLLONLY" ]; then
      echo "        pollonly" >> /etc/nut/ups.conf
    fi
    if [ ! -z "$VENDORID" ]; then
      echo "        vendorid = $VENDORID" >> /etc/nut/ups.conf
    fi
    if [ ! -z "$SDORDER" ]; then
      echo "        sdorder = $SDORDER" >> /etc/nut/ups.conf
    fi
  fi
  if [ "$MAXAGE" -ne 15 ]; then
      sed -i -e "s/^[# ]*MAXAGE [0-9]\+/MAXAGE $MAXAGE/" /etc/nut/upsd.conf
  fi
  if [ -e /etc/nut/local/upsd.conf ]; then
    cp /etc/nut/local/upsd.conf /etc/nut/upsd.conf
  else
    cat <<EOF >>/etc/nut/upsd.conf
LISTEN 0.0.0.0
EOF
  fi
  if [ -e /etc/nut/local/upsd.users ]; then
    cp /etc/nut/local/upsd.users /etc/nut/upsd.users
  else
    cat <<EOF >>/etc/nut/upsd.users
[$API_USER]
        password = $API_PASSWORD
        upsmon $SERVER
EOF
    for ACTION in ${ACTIONS//,/ }; do
      echo "        actions = $ACTION" >> /etc/nut/upsd.users
    done
    for CMD in ${INSTCMDS//,/ }; do
      echo "        instcmds = $CMD" >> /etc/nut/upsd.users
    done
  fi
  if [ -e /etc/nut/local/upsmon.conf ]; then
    cp /etc/nut/local/upsmon.conf /etc/nut/upsmon.conf
  else
    cat <<EOF >>/etc/nut/upsmon.conf
MINSUPPLIES ${MINSUPPLIES:-1}
MONITOR $NAME@localhost ${MONITOR_POWERVALUE:-1} $API_USER $API_PASSWORD $SERVER
RUN_AS_USER $USER
EOF
    [ -z "$NOTIFYCMD" ] || echo "NOTIFYCMD \"$NOTIFYCMD\"" >> /etc/nut/upsmon.conf
  fi
  touch /etc/nut/.setup
fi

mkdir -p -m 2770 /dev/shm/nut
[ -e /run/nut ] || ln -s /dev/shm/nut /run/
# Issue #15 - change pid warning message from "No such file" to "Ignoring"
echo 0 > /run/nut/upsd.pid
echo 0 > /run/upsmon.pid
if [ $(id -u) = 0 ]; then
  chgrp $GROUP /dev/shm/nut /run/nut/upsd.pid
  CTL_USER=root
else
  CTL_USER=$USER
fi

ulimit -n $ULIMIT
/usr/sbin/upsdrvctl -u $CTL_USER start
/usr/sbin/upsd -u $USER
/usr/sbin/upsmon -F &
PID=$!

trap "graceful_stop $(cat /run/upsmon.pid /run/nut/*.pid) $PID" SIGTERM
wait
sleep 5 && exit 1
