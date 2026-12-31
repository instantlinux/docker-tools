#! /bin/sh
# find_latest.sh
#
#   created 2-oct-2026 by richb@instantlinux.net
#
# This script generates a JSON blob detailing upstream dependencies by
# files in the entire monorepo, spelling out the newest-available
# version or tag.

# The companion script current_versions.sh generates a JSON blob
# with similar structure, spelling out what versions of artifacts were
# previously published from this repo. It adds the path of at least one file
# within this repo that makes explicit reference to that version, so
# as to automate detection and response as newer versions are released
# by upstream publishers.
#
#   TODO - pythonize

[ -z "$ALPINE_VERSION" ] && ALPINE_VERSION=3.25
[ -z "$UBUNTU_VERSION" ] && UBUNTU_VERSION=resolute
[ -z "$REPO_PATH" ]      && REPO_PATH=~/docker

# github allows 60 API calls per hour
NOW=$(date +%s)
curl -sS -D - -o /dev/null https://api.github.com/ | \
  grep -E "limit-(remaining|reset)" | awk '{ print $2; }' | {
    read -r REMAIN 
    read -r RESET
    REMAIN=$(echo $REMAIN | tr -d '\r\n')
    RESET=$(echo $RESET | tr -d '\r\n')
    WAIT=$(expr $RESET - $NOW + 2)
    if [ "$REMAIN" -lt 20 ]; then
      echo Hold on, GitHub API limit resets in $WAIT seconds >&2
      sleep $WAIT
    fi
}

echo "{"

sudo docker run --rm -i alpine:$ALPINE_VERSION sh <<'EOF'
echo " " \"alpine-packages\": {
for IMG in data-sync ddclient dhcpd-dns-pxe dovecot ez-ipupdate git-dump \
    git-pull haproxy-keepalived mysqldump nagios nut-upsd openldap postfix \
    postfix-python proftpd restic rest-server rsyslogd samba samba-dc \
    udp-nginx-proxy vsftpd; do
  case $IMG in
    data-sync)       PKG=unison;;
    dhcpd-dns-pxe)   PKG=kea;;
    git-dump)        PKG=git;;
    git-pull)        PKG=git;;
    haproxy-keepalived) PKG=haproxy;;
    mysqldump)       PKG=mariadb-client;;
    nut-upsd)        PKG=nut;;
    postfix-python)  PKG=postfix;;
    rsyslogd)        PKG=rsyslog;;
    udp-nginx-proxy) PKG=nginx;;
    *)               PKG=$IMG;;
  esac
  [ $IMG = data-sync ] || echo ,
  echo -n "   " \"$IMG\": {\"package\": \"$PKG\", \"version\": \"$( \
    apk policy $PKG|grep policy: -A1|tail -n1|grep -E -o [0-9a-z\.-]+)\"}
done
echo -e "\n  },"
EOF

sudo docker run --rm -i ubuntu:$UBUNTU_VERSION sh <<'EOF'
echo " " \"ubuntu-packages\": {
apt-get update -qq >/dev/null
for IMG in blacklist spamassassin; do
  case $IMG in
    blacklist) PKG=rbldnsd;;
    *) PKG=$IMG;;
  esac
  VERSION=$(apt-cache madison $PKG | awk -F '|' '{print $2; }' | xargs)
  [ $IMG = blacklist ] && PKG=$(echo ${PKG%build1})
  [ $IMG = blacklist ] || echo ,
  echo -n "   " \"$IMG\": {\"package\": \"$PKG\", \"version\": \"$VERSION\"}
done
EOF
IMG=mythtv-backend
PKG=mythtv
REL=36
VERSION=$(curl -s "https://launchpad.net/~mythbuntu/+archive/ubuntu/${REL}?ws.op=getPublishedSources&source_name=mythtv&exact_match=true" |\
  grep ubuntu26.04|grep -Eo "${REL}\.[0-9]?\+fixes\.[0-9a-f.]+" | tr + -)
echo ,
echo -n "   " \"$IMG\": {\"package\": \"$PKG\", \"version\": \"$VERSION\"}
echo "\n  },"

echo " " \"python-packages\": {
for PKG in ansible GitPython pip PyGithub PyYAML weewx yadopt; do
  [ $PKG = ansible ] || echo ,
  echo -n "   " \"$PKG\": {\"version\": \"$( \
    curl -s https://pypi.org/pypi/$PKG/json | jq -r .info.version)\"}
done
echo "\n  },"

echo " " \"images\": {
cd $REPO_PATH
for IMG in alpine docker dxflrs/garage genebit/garage-webui \
    guacamole/guacd guacamole/guacamole instantlinux/haproxy-keepalived \
    ghcr.io/tale/headplane quay.io/keycloak/keycloak mariadb instantlinux/nagios \
    instantlinux/nagiosql nginx prom/alertmanager prom/prometheus \
    ghcr.io/immich-app/immich-machine-learning \
    awesometechnologies/synapse-admin vectorim/element-web aquasec/trivy \
    valkey/valkey; do
  case $IMG in
    alpine|docker|mariadb|nginx) REPO=library/$IMG;;
    *) REPO=$IMG
  esac
  if [ "$(echo $IMG | cut -d / -f 1)" = "ghcr.io" ]; then
    TAGS=$(sudo docker run --rm regclient/regctl tag ls --limit 100 ${IMG})
  elif [ "$(echo $IMG | cut -d / -f 1)" = "quay.io" ]; then
    REPO=$(echo $IMG | cut -d / -f 2-)
    TAGS=$(curl -sL https://quay.io/api/v1/repository/$REPO/tag/ | \
      jq -r '.tags[].name')
  elif [ "$(echo $IMG | cut -d / -f 1)" = "registry.k8s.io" ]; then
    REPO=$(echo $IMG | cut -d / -f 2-)
    TAGS=$(curl -sL https://registry.k8s.io/v2/$REPO/tags/list | \
      jq -r '.manifest[].tag[]|select(endswith("amd64"))' | \
      cut -d - -f 1)
  else
    TAGS=$(curl -s https://hub.docker.com/v2/repositories/${REPO}/tags/?page_size=100 | \
      jq -r '.results[].name')
  fi
  TAG=$(echo $TAGS |tr " " "\n"| \
    grep -E '^[v]*[0-9]+\.[0-9]+(\.[0-9]+)?(\-([0-9]+(\.[0-9]+)))?$' | \
    sort -V | tail -n 1)
  [ $IMG = valkey/valkey ] && TAG=$TAG-alpine
  [ $IMG = alpine ] || echo ,
  echo -n "   " \"$IMG\": {\"version\": \"$TAG\"}
done
echo "\n  },"

echo " " \"charts\": {
for CHART in alpine apache etcd gitea garage grafana guacamole headscale \
    immich jira nexus owntone radicale snappymail splunk synapse \
    vaultwarden wordpress wx-nginx; do
  SUFFIX=
  EXTRA=
  case $CHART in
    alpine)    IMG=library/alpine;;
    apache)    IMG=library/httpd;;
    etcd)      IMG=registry.k8s.io/etcd;;
    garage)    IMG=dxflrs/garage;;
    gitea)     IMG=$CHART/$CHART ; SUFFIX="-rootless";;
    grafana)   IMG=grafana/grafana-enterprise;;
    headscale) IMG=$CHART/$CHART ; EXTRA="&name=0.";;
    immich)    IMG=ghcr.io/immich-app/immich-server;;
    jira)      IMG=atlassian/jira-core;;  
    nexus)     IMG=sonatype/nexus3;;
    radicale)  IMG=ghcr.io/kozea/radicale;;
    snappymail) IMG=djmaze/snappymail;;
    synapse)   IMG=matrixdotorg/synapse;;
    vaultwarden) IMG=vaultwarden/server ; SUFFIX="-alpine";;
    wordpress) IMG=library/wordpress;;
    wx-nginx)  IMG=library/nginx ; SUFFIX="-alpine";;
    *)         IMG=$CHART/$CHART;;
  esac
  if [ "$(echo $IMG | cut -d / -f 1)" = "ghcr.io" ]; then
    TAGS=$(sudo docker run --rm regclient/regctl tag ls --limit 100 ${IMG})
  elif [ "$(echo $IMG | cut -d / -f 1)" = "registry.k8s.io" ]; then
    REPO=$(echo $IMG | cut -d / -f 2)
    TAGS=$(curl -sL https://registry.k8s.io/v2/$REPO/tags/list | \
      jq -r '.manifest[].tag[]|select(endswith("amd64"))' | \
      cut -d - -f 1)
  else
    TAGS=$(curl -s "https://hub.docker.com/v2/repositories/${IMG}/tags/?page_size=100${EXTRA}" | \
      jq -r '.results[].name')
  fi
  TAG=$(echo $TAGS |tr " " "\n"| grep -E '^[v]*[0-9]+\.[0-9]+(\.[0-9]+)?$' | sort -V | tail -n 1)
  [ $CHART = alpine ] || echo ,
  echo -n "   " \"$CHART\": {\"repository\": \"$IMG\", \"version\": \"$TAG$SUFFIX\"}
done
echo "\n  },"

echo " " \"ansible-applied\": {
for ITEM in cni coredns docker-ce kubernetes pause; do
  case $ITEM in
    cni)         ROLE=kubernetes; VERSION=$(apt-cache madison kubernetes-$ITEM | \
       awk -F '|' '{print $2; }' | xargs);;
    coredns) ROLE=kubernetes; VERSION=$(curl -sL \
      https://registry.k8s.io/v2/$ITEM/$ITEM/tags/list | \
      jq -r '.manifest[].tag[]'| grep -E '^[v]*[0-9]+\.[0-9]+(\.[0-9]+)?' | \
      sort -V | tail -n 1);;
    docker-ce)   ROLE=container_node; VERSION=$(apt-cache madison $ITEM | \
       grep -Ev "\-(rc|alpha)" | head -1 | awk -F '|' '{print $2; }' | xargs);;
    kubernetes)  ROLE=kubernetes; VERSION=$(curl -s \
      https://api.github.com/repos/kubernetes/$ITEM/releases | \
      jq -r '.[].tag_name' | grep -E '^v[0-9]+\.[0-9]+(\.[0-9]+)?$' | sort -V | tail -n 1);;
    pause) ROLE=kubernetes; VERSION=$(curl -sL \
      https://registry.k8s.io/v2/$ITEM/tags/list | \
      jq -r '.manifest[].tag[]'| grep -E '^[v]*[0-9]+\.[0-9]+(\.[0-9]+)?' | \
      sort -V | tail -n 1);;
  esac
  [ $ITEM = cni ] || echo ,
  echo -n "   " \"$ITEM\": {\"role\": \"$ROLE\", \"version\": \"$VERSION\"}
done
echo "\n  },"

echo " " \"github-imports\": {
for SOURCE in cert-manager/cert-manager Mirantis/cri-dockerd docker/buildx \
    flannel-io/flannel envoyproxy/gateway squat/generic-device-plugin \
    helm/helm kubernetes/node-local-dns kubernetes/kube-state-metrics \
    getsops/sops chaunceygardiner/weewx-airlink; do
  case $SOURCE in
    kubernetes/node-local-dns) REPO=kubernetes/kubernetes;;
    *) REPO=$SOURCE;;
  esac
  VERSION=$(curl -s https://api.github.com/repos/$REPO/releases | \
      jq -r '.[].tag_name' | grep -Ev "\-(rc|alpha|beta)" | sort -V | tail -n 1)
  [ $SOURCE = cert-manager/cert-manager ] || echo ,
  echo -n "   " \"$SOURCE\": {\"version\": \"$VERSION\"}
done
echo "\n  },"

echo " " \"manual-checks\": {
echo "   " \"mariadb-galera\": {\"image\": \"mariadb\", \"url\": \"https://hub.docker.com/_/mariadb/tags\"},
echo "   " \"nagiosql\": {\"download\": \"nagiosql\", \"url\": \"https://sourceforge.net/projects/nagiosql/files/\"}
echo "  }"
echo "}"
