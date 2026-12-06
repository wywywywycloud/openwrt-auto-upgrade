# OpenWrt update preparation

Version 2.0 prepares a firmware image for **manual review** on stable OpenWrt 25.12.x (APK). Scheduled jobs never flash, reboot, install packages or change boot slots. There is no autonomous rollback. Earlier releases could flash from cron. Update the scheduler before enabling any jobs.

The standalone [OpenWrt package proposal](https://github.com/openwrt/packages/pull/31582) installs `/usr/sbin/weekly-upgrade`. The signed LuCI package below includes its own copy at `/etc/weekly-upgrade/run`. Choose one distribution.

## Install the signed APK

Run the following as root over SSH. It adds a third-party signing key and package repository. Verify the key fingerprint independently before trusting the feed.

```sh
(
set -e
feed=https://raw.githubusercontent.com/wywywywycloud/openwrt-auto-upgrade/main/apk/25.12
wget -O /tmp/weekly-key "$feed/weekly-upgrade.pem.pub"
echo '5add20097e2f769ba46b97eeee65ad400feb9a3ec34eeeb630504729a519499c  /tmp/weekly-key' | sha256sum -c -
cp /tmp/weekly-key /etc/apk/keys/weekly-upgrade.pem.pub
echo "$feed/packages.adb" > /etc/apk/repositories.d/weekly-upgrade.list
apk update
apk add luci-app-weekly-upgrade
)
```

For an existing feed, run `apk update` and `apk upgrade luci-app-weekly-upgrade`. Check the proposed dependency changes before agreeing. The signing key is unchanged.

## Scheduling

Use **Services → OpenWrt update preparation**. Fresh installs disable every job. Upgrades keep existing schedule settings and remove the old recovery job. All times are local. When jobs overlap the first matching row wins.

| Command | Default cron | Scope |
| --- | --- | --- |
| `prepare` | `0 3 * * 1` | Latest stable patch in the installed series |
| `packages` | `0 3 * * 4` | Rebuild the installed release with updated packages |
| `security` | `0 */4 * * *` | Prepare the latest same-series patch only on an explicit advisory match |

`check` reports changes. `security-preview` checks the advisory trigger without requesting a build. Use `logread -e weekly-upgrade` for scheduled runs. Cron supports five numeric fields, lists, ranges and steps. Sunday is 0 or 7.

Security mode fetches up to 30 recent public advisories per repository from the GitHub API for openwrt/openwrt and openwrt/packages. It accepts published, non-withdrawn entries with a same-series OpenWrt range `< X.Y.Z` and matching fixed version, or an exact installed APK version and matching proposed fixed revision. Coverage is partial. Commit references, free text and ambiguous versions are skipped. A match triggers a full image build that may include unrelated changes. A missed match says nothing about whether the device is vulnerable.

## Review the result

1. Run `/etc/weekly-upgrade/run prepare` or wait for a scheduled run. The official [ASU service](https://sysupgrade.openwrt.org/) receives device and package details. Custom ASU servers and owut overrides are rejected. No private build service is required.
2. Check `cat /tmp/weekly-upgrade/ready` and `cat /tmp/weekly-upgrade/changes`. Review the complete `image-manifest.json` for additional packages. A pending directory blocks a second download. A failed run removes its partial files.
3. Copy `config.tar.gz` to private storage off the router. It contains secrets. All staging files are in RAM and disappear on reboot. After review, verify again with `owut verify -i /tmp/weekly-upgrade/image.bin`. Only install manually if the configuration and packages still match and you have a recovery plan. To discard, remove only the dedicated staging directory when no job is running.

The scheduler requires at least 64 MiB each of available memory and free /tmp space before starting the download. Larger builds can need more. It uses owut checks, SHA-256 from the HTTPS ASU response and the platform sysupgrade test. It checks the returned target, profile, version, image hash, installed package inventory, version changes and a readable configuration backup. These checks cannot guarantee a successful boot or independently authenticate a compromised ASU server.

Official ASU cannot build arbitrary third-party packages. A missing package blocks preparation. The LuCI distribution excludes its own APK explicitly and checks the saved scheduler in the backup. With kept settings, reinstall the LuCI APK after flashing to restore package-manager ownership. Before the standalone package reaches official feeds, ASU may reject that package too.

## Development

Run `sh test.sh` from this directory on OpenWrt 25.12. It mocks the network, owut and backup calls and never installs firmware. Build the signed LuCI APK and index with APK v3 tools and `SIGN_KEY=/path/to/key.pem sh build-luci.sh`. Keep the private key outside the checkout.
