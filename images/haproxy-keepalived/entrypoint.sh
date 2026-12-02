#!/bin/sh -e

function graceful_stop() {
    echo "Graceful stop, received SIGTERM"
    trap - SIGTERM
    kill -SIGTERM "$@" 2>/dev/null || true
    wait "$@" 2>/dev/null || true
    sleep 1; exit 0
}

if [ -s /run/secrets/$STATS_SECRETNAME ]; then
  STATS_PASSWORD=$(cat /run/secrets/$STATS_SECRETNAME)
else
  STATS_PASSWORD=changeme
fi
HAPROXY_PATH=/usr/local/etc/haproxy
if [ ! -e $HAPROXY_PATH/haproxy.cfg ]; then
  cat <<EOF >$HAPROXY_PATH/haproxy.cfg
global
	log             stdout format raw local0 notice
	maxconn		4096

defaults
	log		global
	option		dontlognull
	option		dontlog-normal
	retries		3
	option		redispatch
	maxconn		2000
	timeout connect	5000
	timeout	client	$TIMEOUT
	timeout server	$TIMEOUT
EOF
  if [ $STATS_ENABLE == yes ]; then
    cat <<EOF >>$HAPROXY_PATH/haproxy.cfg
listen stats
       bind		*:$PORT_HAPROXY_STATS
       mode		http
       stats		enable
       stats		hide-version
       stats auth	$STATS_USER:$STATS_PASSWORD
       stats realm	HAProxy\ Statistics
       stats uri	$STATS_URI
EOF
  fi
fi

if [ -d /usr/local/etc/haproxy.d ] && [ "$(ls -A /usr/local/etc/haproxy.d)" ]; then
  CMD_OPTS="-- /usr/local/etc/haproxy.d/*"
fi

keepalived -n -i $KEEPALIVE_CONFIG_ID --log-console &
sleep 0.5
if ! kill -USR1 `cat /run/keepalived/vrrp.pid`; then
  echo keepalived did not start, needs working /etc/keepalived/keepalived.conf
  exit 1
fi

sleep 10
haproxy -f $HAPROXY_PATH/haproxy.cfg $CMD_OPTS &
PID_HAPROXY=$!

trap "graceful_stop `cat /run/keepalived/*` $PID_HAPROXY" SIGTERM
wait
sleep 5 && exit 1
