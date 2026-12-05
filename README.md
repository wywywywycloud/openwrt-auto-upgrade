# OpenWrt Weekly Upgrade

Schedule firmware and package updates on OpenWrt 25.12.x with [owut](https://github.com/efahl/owut). Edit two independent cron expressions in **Services → Automatic OpenWrt updates**.

**The APK in this repository enables both schedules on installation. Either job can reboot the router.** Back up your configuration on another device, check the router clock with `date`, and make sure you can recover the router locally. There is no automatic rollback.

| Job | Default cron | Router local time |
| --- | --- | --- |
| Security fixes on the installed release | `0 */4 * * *` | Every four hours starting at midnight |
| Firmware and package upgrades | `0 3 * * 1` | Monday at 03:00 |

The [OpenWrt packages proposal](https://github.com/openwrt/packages/pull/31582) covers a standalone scheduler. It disables both jobs by default and excludes the LuCI app and third-party package recovery.

## Install the signed APK

Run the following as root over SSH. It adds a third-party signing key and package repository. Verify the key fingerprint independently before trusting the feed.

```sh
(
set -e
feed=https://raw.githubusercontent.com/wywywywycloud/openwrt-auto-upgrade/main/apk/25.12
wget -O /tmp/weekly-key "$feed/blisc.pem.pub"
echo '5add20097e2f769ba46b97eeee65ad400feb9a3ec34eeeb630504729a519499c  /tmp/weekly-key' | sha256sum -c -
cp /tmp/weekly-key /etc/apk/keys/blisc.pem.pub
echo "$feed/packages.adb" > /etc/apk/repositories.d/weekly-upgrade.list
apk update
apk add luci-app-weekly-upgrade
)
```

After a firmware upgrade that preserves settings, the installer uses `/etc/sysupgrade.conf` to retain the scheduler and UI files. If APK no longer lists the package, run `apk add luci-app-weekly-upgrade` again.

## Configure schedules

In LuCI, toggle each job independently and choose **Save & Apply**. Settings are stored in `/etc/config/weeklyupgrade`. Cron runs the dispatcher once a minute. If both schedules match, the full upgrade takes priority.

Enter five fields in order — minute, hour, day of month, month and day of week. Use numbers, lists, ranges and steps. Sunday is 0 or 7. For example, `30 2 * * 1-5` runs at 02:30 on weekdays. The installer leaves the time zone unchanged.

## How upgrades work

The full upgrade checks the [OpenWrt release list](https://downloads.openwrt.org/.versions.json) for the latest stable patch in the installed series. It checks for package updates even when the firmware version is unchanged. The scheduler requires an explicit approval message from `owut check` before calling `owut upgrade`. It recognizes English output from owut 2026.08.30 and never uses `--force`. Attended Sysupgrade receives the device model, version and package list.

The security job checks the installed release only. It examines up to five recent commits for each eligible source directory in the official OpenWrt base and packages repositories via the GitHub API. It looks for security-related commit subjects and compares the package revision with the installed and available versions. A match can trigger a full image rebuild, including unrelated package updates.

Detection is heuristic. [OpenWrt does not issue advisories for every fix](https://github.com/openwrt/openwrt/blob/main/SECURITY.md). Missing metadata, API limits and unsupported version formats can delay fixes until the full upgrade. [Five Eyes cyber security agencies](https://www.ncsc.gov.uk/sites/default/files/2026-06/Five-Eyes-cyber-security-agencies-statement-ai-shift.pdf) warn that AI can shorten the time between discovery and exploitation. Check urgent vulnerabilities manually.

## Preview and logs

These commands do not flash firmware.

```sh
/etc/weekly-upgrade/run security-preview
/etc/weekly-upgrade/run check
crontab -l
logread -e weekly-upgrade
```

Running `/etc/weekly-upgrade/run upgrade` can flash firmware immediately. Keep the router powered throughout installation.

## Third-party packages

If v2rayBLISC is installed, the scheduler checks its signed feed, requests dependencies in the image and preserves the configuration, database, public key and feed address. An active `v2raya_guard` table blocks unattended flashing. After reboot, a recovery job retries installation every five minutes until it succeeds. Other unofficial packages may prevent image generation.

**Clients may connect directly until VPN recovery completes.** If the network or feed is unavailable, the VPN can remain offline.

## Build and test

For source installs, copy the repository to the router, review the scripts and run `sh install-luci.sh` with LuCI or `sh install.sh` for the scheduler alone. Both require owut, apk, jsonfilter, flock, wget, trusted CA certificates and cron. Reinstallation updates the scripts and restarts cron.

To build the signed APK with apk-tools 3, set `SIGN_KEY` to the absolute path of your private key and place the public key alongside it with the suffix `.pub`. Run `sh build-luci.sh`.

Run `sh test.sh` on OpenWrt for simulated upgrade decisions. Testing covered installation, scheduling and backup file selection on a Netis NX31 and cron editing on a Cudy TR3000 v1 running OpenWrt 25.12.6. End-to-end unattended flashing and recovery remain unverified.
