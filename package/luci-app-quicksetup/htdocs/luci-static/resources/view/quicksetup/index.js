'use strict';
'require view';
'require form';
'require uci';
'require rpc';
'require ui';
'require dom';

const callFreqList = rpc.declare({
	object: 'iwinfo', method: 'freqlist', params: [ 'device' ], expect: { results: [] }
});
const callTxPowerList = rpc.declare({
	object: 'iwinfo', method: 'txpowerlist', params: [ 'device' ], expect: { results: [] }
});
const callAddVlan = rpc.declare({
	object: 'luci.quicksetup', method: 'add_vlan', params: [ 'vid', 'apply', 'checked' ]
});
const callConfirm = rpc.declare({ object: 'luci.quicksetup', method: 'confirm' });

function findRadio(band) {
	return uci.sections('wireless', 'wifi-device').find(s => s.band == band);
}

function findIface(radio) {
	const list = uci.sections('wireless', 'wifi-iface').filter(s => s.device == radio);
	return list.find(s => s['.name'] == 'default_' + radio) || list[0];
}

function comboBar(click) {
	return new ui.ComboButton('0', {
		0: [ _('Save & Apply') ],
		1: [ _('Apply unchecked') ]
	}, {
		classes: {
			0: 'btn cbi-button cbi-button-apply important',
			1: 'btn cbi-button cbi-button-negative important'
		},
		click: click
	}).render();
}

function actionBar(view, onApply, onSave, onReset) {
	return E('div', { 'class': 'cbi-page-actions' }, [
		comboBar(ui.createHandlerFn(view, onApply)), ' ',
		E('button', { 'class': 'cbi-button cbi-button-save', 'click': ui.createHandlerFn(view, onSave) }, [ _('Save') ]), ' ',
		E('button', { 'class': 'cbi-button cbi-button-reset', 'click': ui.createHandlerFn(view, onReset) }, [ _('Reset') ])
	]);
}

function wirelessSection(map, title, radio, widths, freqs, powers) {
	const iface = radio ? findIface(radio['.name']) : null;

	if (!radio || !iface) {
		const s = map.section(form.TypedSection, '_missing_' + title, title,
			_('This radio or its wireless network was not found.'));
		s.cfgsections = () => [];
		return;
	}

	const rname = radio['.name'], iname = iface['.name'];
	const s = map.section(form.NamedSection, rname, 'wifi-device', title);
	let o;

	o = s.option(form.ListValue, '_mode', _('Mode'));
	o.value('ap', _('Access Point'));
	o.value('ap-wds', _('Access Point (WDS)'));
	o.value('sta', _('Client'));
	o.value('sta-wds', _('Client (WDS)'));
	o.description = _('Client modes join an open network with this ESSID. Plain Client cannot be bridged to the LAN ports; use Client (WDS) for that.');
	o.cfgvalue = () => (uci.get('wireless', iname, 'mode') || 'ap') +
		(uci.get('wireless', iname, 'wds') == '1' ? '-wds' : '');
	o.write = (sid, value) => {
		const parts = value.split('-');
		uci.set('wireless', iname, 'mode', parts[0]);
		uci.set('wireless', iname, 'wds', parts[1] ? '1' : null);
	};
	o.remove = () => {};

	o = s.option(form.Value, '_ssid', _('ESSID'));
	o.datatype = 'maxlength(32)';
	o.rmempty = false;
	o.cfgvalue = () => uci.get('wireless', iname, 'ssid');
	o.write = (sid, value) => uci.set('wireless', iname, 'ssid', value);

	o = s.option(form.ListValue, 'channel', _('Channel'));
	o.value('auto', _('Auto'));
	freqs.filter(f => !f.restricted).forEach(f =>
		o.value(String(f.channel), '%d (%d MHz)'.format(f.channel, f.mhz)));
	const current = uci.get('wireless', rname, 'channel');
	if (current && current != 'auto' && !freqs.some(f => String(f.channel) == current && !f.restricted))
		o.value(current);

	const prefix = radio.band == '5g' ? 'VHT' : 'HT';
	o = s.option(form.ListValue, 'htmode', _('Width'));
	widths.forEach(w => o.value(prefix + w, w + 'MHz'));

	o = s.option(form.ListValue, 'txpower', _('Maximum transmit power'));
	o.value('', _('Maximum (driver default)'));
	powers.forEach(p => o.value(String(p.dbm), '%d dBm (%d mW)'.format(p.dbm, p.mw)));
}

return view.extend({
	handleSaveApply: null,
	handleSave: null,
	handleReset: null,

	load: function() {
		return Promise.all([ uci.load('network'), uci.load('wireless') ]).then(() => {
			const query = (fn, radio) => radio ? L.resolveDefault(fn(radio['.name']), []) : Promise.resolve([]);
			const r2 = findRadio('2g'), r5 = findRadio('5g');

			return Promise.all([
				query(callFreqList, r2), query(callTxPowerList, r2),
				query(callFreqList, r5), query(callTxPowerList, r5)
			]);
		});
	},

	saveForms: function() {
		return this.netMap.save().then(() => this.wifiMap.save());
	},

	onApply: function(ev, mode) {
		return this.saveForms().then(() => ui.changes.apply(mode == '0')).catch(() => {});
	},

	onSave: function() {
		return this.saveForms().catch(() => {});
	},

	onReset: function() {
		return this.netMap.reset().then(() => this.wifiMap.reset());
	},

	submitVlan: function(apply, checked) {
		const vid = this.vlanInput.getValue();

		this.vlanInput.triggerValidation();
		if (!vid || !this.vlanInput.isValid()) {
			ui.addNotification(null, E('p', _('Enter a VLAN ID from 1 to 4094.')), 'warning');
			return Promise.resolve();
		}

		if (Object.keys(ui.changes.changes || {}).length) {
			ui.addNotification(null, E('p', _('There are unapplied changes. Apply or revert them first.')), 'warning');
			return Promise.resolve();
		}

		return callAddVlan(vid, apply, checked).then(res => {
			if (!res || !res.ok) {
				ui.addNotification(null, E('p', (res && res.message) || _('The request failed.')), 'danger');
				return;
			}

			if (!apply) {
				ui.addNotification(null, E('p', res.message), 'info');
				return;
			}

			ui.showModal(_('Applying VLAN'), [ E('p', { 'class': 'spinning' }, _('Reloading network and Wi-Fi…')) ]);

			return new Promise(resolve => window.setTimeout(resolve, 15000)).then(() => {
				if (!checked)
					return window.location.reload();

				let tries = 0;
				const attempt = () => callConfirm().then(r => {
					if (!r || !r.ok)
						throw new Error();
					window.location.reload();
				}).catch(() => {
					if (++tries < 12)
						window.setTimeout(attempt, 5000);
					else
						ui.showModal(_('Not confirmed'), [
							E('p', _('The router could not be reached, so the previous settings are restored after 90 seconds. Reconnect and reload this page.'))
						]);
				});
				attempt();
			});
		});
	},

	render: function(data) {
		let m, s, o;

		m = this.netMap = new form.Map('network');
		s = m.section(form.NamedSection, 'lan', 'interface', _('Network'));
		o = s.option(form.Value, 'ipaddr', _('IPv4 Address'));
		o.datatype = 'ip4addr("nomask")';
		o.default = '192.168.1.20';
		o.rmempty = false;

		m = this.wifiMap = new form.Map('wireless');
		wirelessSection(m, _('2.4GHz Wireless'), findRadio('2g'), [ '20', '40' ], data[0], data[1]);
		wirelessSection(m, _('5GHz Wireless'), findRadio('5g'), [ '20', '40', '80' ], data[2], data[3]);

		this.vlanInput = new ui.Textfield('', {
			datatype: 'and(uinteger,range(1,4094))',
			placeholder: '1-4094',
			optional: true
		});

		const vlanBody = E('div', { 'style': 'display:none' }, [
			E('div', { 'class': 'cbi-value' }, [
				E('label', { 'class': 'cbi-value-title' }, _('VLAN ID')),
				E('div', { 'class': 'cbi-value-field' }, [ this.vlanInput.render() ])
			]),
			actionBar(this,
				function(ev, mode) { return this.submitVlan(true, mode == '0'); },
				function() { return this.submitVlan(false, false); },
				function() { this.vlanInput.setValue(''); })
		]);

		return Promise.all([ this.netMap.render(), this.wifiMap.render() ]).then(nodes => E([], [
			E('h2', _('Quick Setup')),
			nodes[0],
			nodes[1],
			actionBar(this, this.onApply, this.onSave, this.onReset),
			E('div', { 'class': 'cbi-section' }, [
				E('button', {
					'class': 'btn cbi-button cbi-button-add',
					'click': () => { vlanBody.style.display = vlanBody.style.display ? '' : 'none'; }
				}, [ _('Add VLAN') ]),
				vlanBody
			])
		]));
	}
});
