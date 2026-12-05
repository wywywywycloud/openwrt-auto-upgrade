# OpenWrt Weekly Upgrade

Автоматическое обновление стабильной прошивки OpenWrt 25.12.x через штатный owut. По понедельникам в 03:00 по часам роутера cron проверяет [список релизов OpenWrt](https://downloads.openwrt.org/.versions.json). Для последней стабильной версии той же ветки owut запрашивает образ у Attended Sysupgrade, проверяет его и запускает установку с перезагрузкой. Даже при той же версии прошивки выполняется `owut check`. Если он подтверждает возможность обновления, `owut upgrade` повторно проверяет изменения и собирает образ с обновлёнными пакетами. Это включает исправления безопасности и обычные обновления. Без изменений, при ошибке или неизвестном результате проверки установка пропускается. Скрипт распознаёт английские сообщения owut 2026.08.30. Принудительная прошивка отключена.

## Why scheduled updates matter

[Five Eyes cyber security agencies](https://www.ncsc.gov.uk/sites/default/files/2026-06/Five-Eyes-cyber-security-agencies-statement-ai-shift.pdf) warn that AI is shortening the time between vulnerability discovery and exploitation. A router can stay online for months without anyone opening its admin page. A weekly check gives owners a predictable maintenance window to apply available fixes, including package fixes released between firmware updates.

Installation can reboot the router and interrupt connectivity. Keep an off-device backup and a recovery plan. For an actively exploited vulnerability, check for a fix immediately rather than waiting for Monday.

## Зачем обновлять по расписанию

По оценке служб кибербезопасности Five Eyes, ИИ помогает злоумышленникам быстрее переходить от обнаружения уязвимости к её эксплуатации. Роутер может работать месяцами, пока владелец ни разу не зайдёт в панель управления. Еженедельная проверка помогает вовремя установить доступные исправления, в том числе обновления пакетов между выпусками прошивки.

Если уязвимость уже используют в атаках, проверьте наличие исправления сразу, не дожидаясь понедельника.

## Установка

Требуются OpenWrt 25.12.x, apk, owut, flock, jsonfilter, wget с доверенными сертификатами, cron, рабочий интернет и точное системное время. Сначала сохраните резервную копию конфигурации на другом устройстве. Проверьте часовой пояс командой `date`. Установщик его не меняет.

Скачайте файлы и просмотрите перед запуском от root.

```sh
mkdir -p /tmp/weekly-upgrade
cd /tmp/weekly-upgrade
base=https://raw.githubusercontent.com/wywywywycloud/openwrt-auto-upgrade/main
wget -O weekly-upgrade "$base/weekly-upgrade" && wget -O install.sh "$base/install.sh" && sh install.sh
```

Повторная установка обновляет скрипт без дублирования заданий. Установщик перезапускает cron. Проверка без прошивки и просмотр журналов

```sh
/etc/weekly-upgrade/run check
crontab -l
logread -e weekly-upgrade
```

Команда `/etc/weekly-upgrade/run upgrade` при наличии новой версии запускает настоящую прошивку. Во время установки не отключайте питание. Для отключения удалите обе строки с `/etc/weekly-upgrade/run` через `crontab -e` и перезапустите cron.

## Сторонние пакеты

Если установлен v2rayBLISC, официальный сборщик не включает его в образ. Скрипт проверяет доступность пакетов, запрашивает их зависимости в образе и сохраняет конфигурацию, базу, ключ и адрес фида через sysupgrade.conf. После загрузки целевой прошивки отдельное задание каждые пять минут пытается установить приложение и LuCI из подключённого подписанного фида до успеха. При активной таблице v2raya_guard обновление откладывается. Отсутствующие в официальном репозитории другие пакеты могут помешать сборке.

До восстановления VPN возможен прямой выход клиентов в интернет. Если сеть или фид недоступны, приложение останется недоступным. Автоматического отката прошивки нет. Сервис сборки получает модель, версию и список пакетов.

## Проверки

На Netis NX31 с 25.12.6 проверены повторная установка, cron, состав резервной копии и выбор версии. Запуск `sh test.sh` из каталога исходников на OpenWrt подменяет скачивание и запуск owut для проверки сценариев. Реальная прошивка и восстановление после перезагрузки не тестировались.
