#!/bin/sh
set -eu
cd "$(dirname "$0")"
test -d /www/luci-static/resources
sh ./install.sh
app=luci-app-weekly-upgrade
for file in /www/luci-static/resources/view/system/weeklyupgrade.js /usr/share/luci/menu.d/$app.json /usr/share/rpcd/acl.d/$app.json; do
    case "$file" in /www/*) src=$app/htdocs/${file#/www/} ;; *) src=$app/root$file ;; esac
    mkdir -p "$(dirname "$file")"
    cp "$src" "$file"
    grep -Fxq "$file" /etc/sysupgrade.conf || echo "$file" >> /etc/sysupgrade.conf
done
rm -f /tmp/luci-indexcache*
/etc/init.d/rpcd reload
