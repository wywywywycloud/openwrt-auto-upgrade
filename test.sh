#!/bin/sh
# Run from the source directory on OpenWrt. Exercise decisions without flashing.
set -eu
tmp=$(mktemp -d)
cd "$tmp"
echo 'DISTRIB_RELEASE=25.12.6' >release
sed -e 's|^\. /etc/openwrt_release|. ./release|' \
    -e 's|/var/lock/|./|' \
    -e 's|^    if ! wget .*|if ! cp response "$tmp"; then|' "$OLDPWD/weekly-upgrade" >run
cat >owut <<'EOF'
#!/bin/sh
echo "$@" >>calls
case "$1" in
check) cat verdict; exit 0 ;;
upgrade) exit 0 ;;
esac
EOF
chmod +x owut
export PATH="$PWD:$PATH"
echo "It is safe to proceed with an upgrade" >verdict
cat >date <<'EOF'
#!/bin/sh
echo "${MINUTE:-00} $HOUR 05 12 1"
EOF
printf '#!/bin/sh\n[ "$1" = info ] && [ "$3" = luci-app-weekly-upgrade ]\n' >apk
cat >uci <<'EOF'
#!/bin/sh
case "$3" in *.security_cron) echo "${CRON:-0 */4 * * *}";; *.security_enabled) echo "${ENABLED:-1}";; *.weekly) echo "${WEEKLY:-1}";; *) exit 1;; esac
EOF
chmod +x date apk uci
HOUR=08 sh run scheduled
grep -qx 'check -V 25.12.6 -r luci-app-weekly-upgrade/if-installed -v' calls
HOUR=09 sh run scheduled
HOUR=03 WEEKLY=0 sh run scheduled
HOUR=12 ENABLED=0 sh run scheduled
test "$(wc -l <calls)" -eq 1
HOUR=09 MINUTE=17 CRON='17,42 8-12/1 * 12 1-5' sh run scheduled
HOUR=09 MINUTE=18 CRON='17,42 8-12/1 * 12 1-5' sh run scheduled
HOUR=09 MINUTE=17 CRON='*/0 * * * *' sh run scheduled
test "$(wc -l <calls)" -eq 2
rm calls
echo '{"versions_list":["25.12.7"]}' >response
HOUR=03 CRON='0 * * * *' sh run scheduled
test "$(wc -l <calls)" -eq 2
grep -q '^upgrade -V 25.12.7 ' calls
rm calls date uci
cat >apk <<'EOF'
#!/bin/sh
case "$1" in
query) printf 'Version: 2.93-r1\nOrigin: feeds/base/network/services/dnsmasq\n' ;;
version) if [ "$3" = "$4" ]; then echo '='; elif [ "$3" = 2.93-r4 ]; then echo '>'; else echo '<'; fi ;;
*) exit 1 ;;
esac
EOF
cat >wget <<'EOF'
#!/bin/sh
case "$6" in
https://api.github.com/*)
    [ "$CASE" != offline ] || exit 1
    echo '[{"sha":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","commit":{"message":"dnsmasq: fix CVE-2026-12345"}}]' >"$5" ;;
*) printf 'PKG_VERSION:=2.93\nPKG_RELEASE:=4\n' >"$5" ;;
esac
EOF
chmod +x wget apk
for CASE in offline ordinary preview install; do
    export CASE
    rev=4
    [ "$CASE" != ordinary ] || rev=2
    printf 'Package version changes:\n  dnsmasq 2.93-r1 2.93-r%s\n\nIt is safe to proceed with an upgrade\n' "$rev" >verdict
    mode=security
    [ "$CASE" != preview ] || mode=security-preview
    sh run "$mode"
    if [ "$CASE" = install ]; then
        grep -q '^upgrade -V 25.12.6 ' calls
    else
        test "$(wc -l <calls)" -eq 1
    fi
    rm calls
done
rm wget
echo "There are no changes, upgrade not necessary" >verdict
echo '{"versions_list":["26.01.0","25.12.7-rc1","25.12.6","25.12.5"]}' >response
sh run upgrade
grep -qx 'check -V 25.12.6' calls
test "$(wc -l <calls)" -eq 1
echo "It is safe to proceed with an upgrade" >verdict
sh run upgrade
grep -qx 'upgrade -V 25.12.6' calls
rm calls
echo "Checks reveal package downgrades" >verdict
if sh run upgrade; then exit 1; fi
rm calls
echo "It is safe to proceed with an upgrade" >verdict
echo '{"versions_list":["26.01.0","25.12.7","25.12.10"]}' >response
sh run check
test "$(wc -l <calls)" -eq 1
sh run upgrade
grep -qx 'upgrade -V 25.12.10' calls
rm calls
echo '{}' >response
if sh run upgrade; then exit 1; fi
test ! -f calls
rm apk owut verdict run response release weekly-upgrade.lock
cd /
rmdir "$tmp"
echo PASS
