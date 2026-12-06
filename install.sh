#!/bin/sh
set -eu
cd "$(dirname "$0")"
. /etc/openwrt_release
case "$DISTRIB_RELEASE" in 25.12.*) ;; *) exit 1;; esac
for cmd in owut apk jsonfilter flock uclient-fetch ucode sysupgrade; do command -v "$cmd" >/dev/null; done
dir=/etc/weekly-upgrade
mkdir -p "$dir" /etc/crontabs
cp weekly-upgrade "$dir/run"
chmod 700 "$dir/run"
add() { grep -Fxq "$1" "$2" || printf '\n%s\n' "$1" >> "$2"; }
touch /etc/sysupgrade.conf /etc/crontabs/root
for path in "$dir/" /etc/sysupgrade.conf /etc/crontabs/root; do
    add "$path" /etc/sysupgrade.conf
done
mkdir -p /etc/config
if [ ! -e /etc/config/weeklyupgrade ]; then
    printf "config schedule 'main'\n\toption security_enabled '0'\n\toption weekly '0'\n\toption packages_enabled '0'\n\toption day '1'\n\toption hour '3'\n" >/etc/config/weeklyupgrade
fi
add /etc/config/weeklyupgrade /etc/sysupgrade.conf
sed -i '\|^0 3 \* \* 1 /etc/weekly-upgrade/run upgrade 2>&1 |d' /etc/crontabs/root
if ! uci -q get weeklyupgrade.main.security_cron >/dev/null; then
    interval=$(uci -q get weeklyupgrade.main.interval || echo 4)
    enabled=$(uci -q get weeklyupgrade.main.security_enabled || echo 0)
    case "$interval" in 0) enabled=0; interval=4 ;; 1|2|3|4|6|8|12|24) ;; *) interval=4 ;; esac
    uci set weeklyupgrade.main.security_enabled="$enabled"
    uci set weeklyupgrade.main.security_cron="0 */$interval * * *"
fi
if ! uci -q get weeklyupgrade.main.release_cron >/dev/null; then
    hour=$(uci -q get weeklyupgrade.main.hour || echo 3)
    day=$(uci -q get weeklyupgrade.main.day || echo 1)
    uci set weeklyupgrade.main.release_cron="0 $hour * * $day"
fi
uci -q get weeklyupgrade.main.packages_cron >/dev/null || uci set weeklyupgrade.main.packages_cron='0 3 * * 4'
uci commit weeklyupgrade
sed -i '\|^0 \* \* \* \* /etc/weekly-upgrade/run scheduled |d' /etc/crontabs/root
add '* * * * * /etc/weekly-upgrade/run scheduled 2>&1 | logger -t weekly-upgrade' /etc/crontabs/root
sed -i '\| /etc/weekly-upgrade/run restore |d' /etc/crontabs/root
/etc/init.d/cron enable
/etc/init.d/cron restart
