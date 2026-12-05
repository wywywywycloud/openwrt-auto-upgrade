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
        const m = new form.Map('weeklyupgrade', _('Automatic OpenWrt updates'),
            _('Router local time. Both schedules can reboot this router. Full upgrades take priority when schedules overlap.') +
            ' <a href="https://github.com/wywywywycloud/openwrt-auto-upgrade" target="_blank" rel="noopener noreferrer">' +
            _('Source code on GitHub') + '</a>');
        const s = m.section(form.NamedSection, 'main', 'schedule');
        function schedule(flag, key, title, preset) {
            const toggle = s.option(form.Flag, flag, title);
            toggle.default = '1';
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
        schedule('security_enabled', 'security_cron', _('Install matching security fixes'), '0 */4 * * *');
        schedule('weekly', 'release_cron', _('Install firmware and package updates'), '0 3 * * 1');
        return m.render();
    }
});
