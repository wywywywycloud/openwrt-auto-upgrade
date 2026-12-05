#!/bin/sh
# Run from the source directory on OpenWrt. Exercise decisions without flashing.
set -eu
tmp=$(mktemp -d)
cd "$tmp"
echo 'DISTRIB_RELEASE=25.12.6' >release
sed -e 's|^\. /etc/openwrt_release|. ./release|' -e 's|^state=.*|state=.|' \
    -e 's|^owut .*|echo "$@" >called|' -e 's|/var/lock/|./|' \
    -e 's|^    apk --update-cache .*|    :|' -e 's|^if apk info .*|if true; then|' \
    -e 's|^    if nft .*|    if false; then|' -e '/^    \[ -s \/etc\/apk/d' \
    -e 's|^if ! wget .*|if ! cp response "$tmp"; then|' "$OLDPWD/weekly-upgrade" >run
echo '{"versions_list":["26.01.0","25.12.7-rc1","25.12.6","25.12.5"]}' >response
sh run upgrade
test ! -f called
echo '{"versions_list":["26.01.0","25.12.7","25.12.10"]}' >response
sh run check
test ! -f called
sh run upgrade
grep -q '^upgrade -V 25.12.10 -r v2rayblisc' called
test "$(cat target)" = 25.12.10
rm called
echo '{}' >response
if sh run upgrade; then exit 1; fi
test ! -f called
rm run response target release weekly-upgrade.lock
cd /
rmdir "$tmp"
echo PASS
