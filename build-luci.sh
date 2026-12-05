#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=luci-app-weekly-upgrade
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/www"
cp -R "$app/htdocs/." "$stage/www/"
cp -R "$app/root/." "$stage/"
find "$stage" -type f -exec chmod 644 {} +
find "$stage" -type d -exec chmod 755 {} +
apk mkpkg -I name:$app -I version:1.0.0-r1 -I arch:noarch -I depends:luci-base \
    -I "description:LuCI schedule editor for weekly-upgrade" -F "$stage" -o "$app-1.0.0-r1.apk"
