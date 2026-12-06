'use strict';
'require view';
'require form';

function validateCron(section, value) {
    const fields = value.trim().split(/\s+/);
    const valid = fields.length === 5 && fields.every((field, i) =>
        field.split(',').every(item => {
            const m = /^(\*|\d{1,2})(?:-(\d{1,2}))?(?:\/(\d{1,2}))?$/.exec(item);
            if (!m || m[3] != null && Number(m[3]) === 0)
                return false;
            if (m[1] === '*')
                return !m[2];
            const a = Number(m[1]), b = Number(m[2] || m[1]);
            return a >= [0, 0, 1, 1, 0][i] && a <= b && b <= [59, 23, 31, 12, 7][i];
        }));
    return valid && !/[\r\n]/.test(value) || _('Enter five numeric cron fields. Example: 30 2 * * 1-5');
}

return view.extend({
    render: function() {
        const m = new form.Map('weeklyupgrade', _('OpenWrt update preparation'),
            _('Prepare images for manual review only. No flashing or reboot. The official OpenWrt build service receives your device profile and package list. Security checks also fetch OpenWrt advisories from GitHub. Times are local.') +
            ' <a href="https://github.com/wywywywycloud/openwrt-auto-upgrade" target="_blank" rel="noopener noreferrer">' +
            _('Source code on GitHub') + '</a>');
        const s = m.section(form.NamedSection, 'main', 'schedule');
        function schedule(flag, key, title, preset) {
            const toggle = s.option(form.Flag, flag, title);
            toggle.default = '0';
            toggle.rmempty = false;
            const input = s.option(form.Value, key, _('Cron expression'),
                _('Minute · Hour · Day of month · Month · Day of week (0 or 7 = Sunday)'));
            input.default = preset;
            input.placeholder = preset;
            input.validate = validateCron;
            input.rmempty = false;
            input.retain = true;
            input.depends(flag, '1');
        }
        schedule('security_enabled', 'security_cron', _('Prepare for explicit security advisories (may include other changes)'), '0 */4 * * *');
        schedule('weekly', 'release_cron', _('Prepare the latest stable patch in this series'), '0 3 * * 1');
        schedule('packages_enabled', 'packages_cron', _('Prepare package updates on the installed release'), '0 3 * * 4');
        return m.render();
    }
});
