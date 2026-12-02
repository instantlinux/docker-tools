#!/bin/sh -e

HOME=/home/$(id -n -u)

echo "if [ -r $HOME/.resticrc ]; then . $HOME/.resticrc; fi" >$HOME/.profile
mkdir -p /var/log/week
touch /var/log/restic.log
tail -f -n 0 /var/log/restic.log &
. /etc/profile
exec supercronic $HOME/crontab
