#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=luci-app-weekly-upgrade
version=2.0.0-r2
out=apk/25.12
: "${SIGN_KEY:?Set SIGN_KEY to the APK signing key path}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
stage=$tmp/root
mkdir -p "$stage/www" "$stage/usr/share/$app" "$out"
cp -R "$app/htdocs/." "$stage/www/"
cp -R "$app/root/." "$stage/"
cp weekly-upgrade install.sh "$stage/usr/share/$app/"
find "$stage" -type f -exec chmod 644 {} +
find "$stage" -type d -exec chmod 755 {} +
cat >"$tmp/pre" <<'EOF'
#!/bin/sh
. /etc/openwrt_release
case "$DISTRIB_RELEASE" in 25.12.*) exit 0 ;; *) echo "Requires OpenWrt 25.12.x"; exit 1 ;; esac
EOF
cat >"$tmp/post" <<'EOF'
#!/bin/sh
set -e
sh /usr/share/luci-app-weekly-upgrade/install.sh
for f in /www/luci-static/resources/view/system/weeklyupgrade.js /usr/share/luci/menu.d/luci-app-weekly-upgrade.json /usr/share/rpcd/acl.d/luci-app-weekly-upgrade.json /etc/apk/repositories.d/weekly-upgrade.list /etc/apk/keys/weekly-upgrade.pem.pub /etc/apk/keys/blisc.pem.pub; do
    grep -Fxq "$f" /etc/sysupgrade.conf || echo "$f" >>/etc/sysupgrade.conf
done
rm -f /tmp/luci-indexcache*
/etc/init.d/rpcd reload
EOF
cat >"$tmp/del" <<'EOF'
#!/bin/sh
sed -i '\| /etc/weekly-upgrade/run scheduled |d' /etc/crontabs/root
rm -f /etc/weekly-upgrade/run /tmp/luci-indexcache*
/etc/init.d/cron restart
/etc/init.d/rpcd reload
EOF
apk mkpkg --sign "$SIGN_KEY" -I name:$app -I version:$version -I arch:noarch \
    -I "depends:luci-base owut jsonfilter busybox flock ca-bundle uclient-fetch ucode-mod-fs" -I "description:Prepare OpenWrt images for manual review" \
    -s pre-install:"$tmp/pre" -s post-install:"$tmp/post" -s post-upgrade:"$tmp/post" -s post-deinstall:"$tmp/del" \
    -F "$stage" -o "$out/$app-$version.apk"
cp "$SIGN_KEY.pub" "$out/weekly-upgrade.pem.pub"
cp "$SIGN_KEY.pub" "$out/blisc.pem.pub"
cd "$out"
apk --keys-dir "$PWD" mkndx --sign "$SIGN_KEY" -o packages.adb "$app-$version.apk"
sha256sum blisc.pem.pub weekly-upgrade.pem.pub packages.adb "$app-$version.apk" > SHA256SUMS
