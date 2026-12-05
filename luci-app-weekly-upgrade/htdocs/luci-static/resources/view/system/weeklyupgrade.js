'use strict';
'require view';
'require form';

return view.extend({
    render: function() {
        const m = new form.Map('weeklyupgrade', _('Automatic OpenWrt updates'),
            _('Schedules use router local time. The weekly job can reboot this router.'));
        const s = m.section(form.NamedSection, 'main', 'schedule');
        let o = s.option(form.ListValue, 'interval', _('Security and package checks'),
            _('Checks the installed release for all package updates, including security fixes. Results go to the system log. No installation or reboot.'));
        o.value('0', _('Disabled'));
        for (const h of [1, 2, 3, 4, 6, 8, 12, 24])
            o.value(String(h), h === 1 ? _('Hourly') : _('Every %s hours').format(h));
        o.default = '4';
        o.rmempty = false;
        o = s.option(form.Flag, 'weekly', _('Install firmware and package updates weekly'));
        o.default = '1';
        o.rmempty = false;
        o = s.option(form.ListValue, 'day', _('Day of week'));
        [_('Monday'), _('Tuesday'), _('Wednesday'), _('Thursday'), _('Friday'), _('Saturday'), _('Sunday')]
            .forEach((day, i) => o.value(String(i + 1), day));
        o.default = '1';
        o.depends('weekly', '1');
        o.retain = true;
        o = s.option(form.ListValue, 'hour', _('Installation time'));
        for (let h = 0; h < 24; h++)
            o.value(String(h), ('0' + h).slice(-2) + ':00');
        o.default = '3';
        o.depends('weekly', '1');
        o.retain = true;
        return m.render();
    }
});
