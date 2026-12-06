#!/bin/sh
# Run on OpenWrt 25.12 with ucode and apk. No network or flash writes.
set -eu
here=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
export PATH="$tmp:$PATH"
realapk=$(command -v apk)
export realapk
printf 'DISTRIB_RELEASE=25.12.5\nDISTRIB_TARGET=x86/64\n' >release
sed -e 's|^\. /etc/openwrt_release|. ./release|' -e 's|/var/lock/|./|' \
    -e 's|stage=/tmp/weekly-upgrade|stage=./stage|' -e 's|/proc/meminfo|./mem|' "$here/weekly-upgrade" >run
echo 'MemAvailable: 100000 kB' >mem
mkdir -p etc/config
touch etc/config/network
cat >date <<'EOF'
#!/bin/sh
echo "${MINUTE:-00} ${HOUR:-03} 05 12 1"
EOF
cat >uci <<'EOF'
#!/bin/sh
case "$3" in
*.weekly) echo "${WEEKLY:-0}" ;;
*.security_enabled) echo "${SEC:-0}" ;;
*.packages_enabled) echo "${PKGS:-0}" ;;
*.security_cron) echo "${CRON:-0 */4 * * *}" ;;
*.url) echo "${SERVER:-https://sysupgrade.openwrt.org}" ;;
*) exit 1 ;;
esac
EOF
cat >uclient-fetch <<'EOF'
#!/bin/sh
case "$6" in
*/.versions.json) cp versions "$5" ;;
*/security-advisories*) [ "$CASE" != offline ] && cp advisory "$5" ;;
*) exit 1 ;;
esac
EOF
cat >apk <<'EOF'
#!/bin/sh
case "$1" in
version) exec "$realapk" "$@" ;;
query) echo '[{"name":"sample","version":"1.0-r1"},{"name":"libfoo1","version":"1-r1","provides":["libfoo"]}]' ;;
*) exit 1 ;;
esac
EOF
cat >sysupgrade <<'EOF'
#!/bin/sh
[ "$1" = -b ] || { touch forbidden; exit 1; }
[ "$CASE" != backup ] && tar czf "$2" etc/config/network
EOF
cat >owut <<'EOF'
#!/bin/sh
echo "$*" >>calls
case "$1" in
check)
    echo 'Profile generic'
    echo 'Package version changes:'
    echo '  sample 1.0-r1 1.0-r2'
    case "$CASE" in
        unchanged) echo 'There are no changes, upgrade not necessary' ;;
        unknown) echo 'Checks reveal package downgrades' ;;
        *) echo 'It is safe to proceed with an upgrade' ;;
    esac ;;
download)
    [ "$CASE" != download ] || exit 1
    echo img >stage/image.bin
    sha256sum stage/image.bin >stage/image.sha256sums
    hash=$(cut -d' ' -f1 stage/image.sha256sums)
    pkg=sample; v=1.0-r2; profile=generic
    case "$CASE" in
        missing) pkg=other ;;
        downgrade) v=1.0-r0 ;;
        wrong) profile=other ;;
        hash) hash=bad ;;
    esac
    echo "{\"request\":{\"version\":\"$3\",\"target\":\"x86/64\",\"profile\":\"generic\"},\"target\":\"x86/64\",\"id\":\"$profile\",\"version_number\":\"$3\",\"images\":[{\"sha256\":\"$hash\"}],\"manifest\":{\"$pkg\":\"$v\",\"libfoo\":\"1-r1\"}}" >stage/image-manifest.json ;;
verify) [ "$CASE" != verify ] ;;
*) touch forbidden; exit 1 ;;
esac
EOF
chmod +x uci date uclient-fetch owut apk sysupgrade
echo '{"versions_list":["26.01.0","25.12.7-rc1","25.12.6","25.12.10"]}' >versions
echo '[]' >advisory
export CASE=ok
sh run --version
sh run scheduled
HOUR=08 SEC=1 CRON='*/0 * * * *' sh run scheduled
test ! -e calls
HOUR=09 MINUTE=17 SEC=1 CRON='17,42 8-12/1 * 12 1-5' sh run scheduled
test "$(wc -l <calls)" -eq 1
grep -qx 'check -V 25.12.10 -v' calls
WEEKLY=1 SEC=1 CRON='0 * * * *' sh run scheduled
grep -q '^download -V 25.12.10 ' calls
test "$(cat stage/ready)" = 25.12.10
sh run prepare
test "$(grep -c ^download calls)" -eq 1
rm -r stage
sh run packages
test "$(cat stage/ready)" = 25.12.5
rm -r stage
for CASE in unknown missing downgrade wrong hash download verify backup; do
    if sh run prepare; then echo "Unexpected success: $CASE"; exit 1; fi
    test ! -e stage
done
CASE=unchanged sh run prepare
test ! -e stage
if CASE=offline sh run security; then exit 1; fi
if SERVER=https://example.invalid sh run check; then exit 1; fi
CASE=ok
for type in ambiguous withdrawn exact firmware; do
    name=sample; fixed=1.0-r2; range=1.0-r1; withdrawn=null
    case "$type" in
        ambiguous) fixed=deadbeef ;;
        withdrawn) withdrawn='"2026-01-01"' ;;
        firmware) name=OpenWrt; fixed=25.12.6; range='< 25.12.6' ;;
    esac
    echo "[{\"state\":\"published\",\"withdrawn_at\":$withdrawn,\"ghsa_id\":\"GHSA-aaaa-bbbb-cccc\",\"vulnerabilities\":[{\"package\":{\"name\":\"$name\"},\"patched_versions\":\"$fixed\",\"vulnerable_version_range\":\"$range\"}]}]" >advisory
    sh run security-preview
    test ! -e stage
    sh run security
    case "$type" in
        exact|firmware) test -s stage/ready; rm -r stage ;;
        *) test ! -e stage ;;
    esac
done
echo 'MemAvailable: 1234 kB' >mem
if sh run prepare; then exit 1; fi
echo '{"versions_list":["25.12.4"]}' >versions
if sh run check; then exit 1; fi
if sh run upgrade; then exit 1; fi
test ! -e forbidden
test ! -e stage
echo PASS
