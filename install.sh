#!/bin/sh
set -eu
cd "$(dirname "$0")"
. /etc/openwrt_release
case "$DISTRIB_RELEASE" in 25.12.*) ;; *) exit 1;; esac
for cmd in owut apk jsonfilter flock wget; do command -v "$cmd" >/dev/null; done
dir=/etc/weekly-upgrade
mkdir -p "$dir" /etc/crontabs
cp weekly-upgrade "$dir/run"
chmod 700 "$dir/run"
add() { grep -Fxq "$1" "$2" || printf '\n%s\n' "$1" >> "$2"; }
touch /etc/sysupgrade.conf /etc/crontabs/root
for path in "$dir/" /etc/sysupgrade.conf /etc/crontabs/root /etc/v2raya/ /etc/config/v2raya /etc/v2rayblisc-update/enabled /etc/apk/keys/blisc.pem.pub /etc/apk/repositories.d/v2rayblisc.list; do
    add "$path" /etc/sysupgrade.conf
done
mkdir -p /etc/config
if [ ! -e /etc/config/weeklyupgrade ]; then
    printf "config schedule 'main'\n\toption interval '4'\n\toption weekly '1'\n\toption day '1'\n\toption hour '3'\n" >/etc/config/weeklyupgrade
fi
add /etc/config/weeklyupgrade /etc/sysupgrade.conf
sed -i '\|^0 3 \* \* 1 /etc/weekly-upgrade/run upgrade 2>&1 |d' /etc/crontabs/root
add '0 * * * * /etc/weekly-upgrade/run scheduled 2>&1 | logger -t weekly-upgrade' /etc/crontabs/root
add '*/5 * * * * [ -f /etc/weekly-upgrade/target ] && /etc/weekly-upgrade/run restore 2>&1 | logger -t weekly-upgrade' /etc/crontabs/root
/etc/init.d/cron enable
/etc/init.d/cron restart
