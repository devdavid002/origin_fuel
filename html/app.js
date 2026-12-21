(() => {
  const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'origin_fuel';
  const $ = (id) => document.getElementById(id);
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const post = (n, d) => fetch(`https://${RES}/${n}`, { method: 'POST', body: JSON.stringify(d || {}) }).then((r) => r.json()).catch(() => null);
  let C = '$';
  const money = (n) => C + Math.round(n || 0).toLocaleString('hu-HU');
  const money2 = (n) => C + (n || 0).toFixed(2);
  const ICO = {
    drop: '<svg viewBox="0 0 24 24"><path d="M12 3s6 6.6 6 11a6 6 0 0 1-12 0c0-4.4 6-11 6-11z"/></svg>',
    bolt: '<svg viewBox="0 0 24 24"><path d="M13 2 4 14h7l-1 8 9-12h-7z"/></svg>',
    x: '<svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6 6 18"/></svg>',
    cash: '<svg viewBox="0 0 24 24"><path d="M3 6h18v12H3zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6M6 9v.01M18 15v.01"/></svg>',
    card: '<svg viewBox="0 0 24 24"><path d="M3 5h18v14H3zM3 10h18M7 15h4"/></svg>',
    phone: '<svg viewBox="0 0 24 24"><path d="M7 2h10v20H7zM11 18h2"/></svg>',
    warn: '<svg viewBox="0 0 24 24"><path d="M12 3l10 18H2zM12 10v4M12 17.5h.01"/></svg>',
    ok: '<svg viewBox="0 0 24 24"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>',
    can: '<svg viewBox="0 0 24 24"><path d="M6 6h9l4 4v11H6zM9 3h4v3H9zM9 12l6 6M15 12l-6 6"/></svg>',
  };
  const TYPE = { petrol: 'Benzin', diesel: 'Dízel', electric: 'Elektromos' };
  let S = null;

  function rec(fuels, type) {
    if (type === 'electric') return 'electric';
    if (type === 'diesel') return 'diesel';
    return 'petrol95';
  }

  function needFor() {
    const v = S.vehicle;
    if (S.can) return Math.max(0, S.can.liters - S.can.ammo / 4500 * S.can.liters);
    return v ? v.need : 0;
  }

  function calc() {
    const f = S.fuels[S.fuel];
    const base = S.info.prices[S.fuel] || f.price;
    const disc = S.info.member.discount || 0;
    const price = Math.round(base * (1 - disc) * 100) / 100;
    const need = needFor();
    const liters = S.amount === 'full' ? need : Math.min(need || S.amount, S.amount);
    const total = Math.round(liters * price);
    const pts = S.usePoints ? Math.min(S.info.member.points * S.info.member.value, total) : 0;
    return { base, price, liters, total, pts, pay: Math.max(0, total - Math.floor(pts)), disc };
  }

  function render() {
    if (!S) return;
    const m = S.info.member, v = S.vehicle;
    const isEv = v && v.type === 'electric' && !S.can;
    const unit = S.fuel === 'electric' ? 'kWh' : 'L';
    const tierColor = m.tierColor || '#8b93a1';
    let head = `<div class="ph"><div class="logo">${ICO.drop}</div><div class="g"><b>${esc(S.brand)}</b><small>${esc(S.station.name)}</small></div><button class="x" data-a="close">${ICO.x}</button></div>`;
    let h = `<div class="ofp"><div class="t"><i style="--tc:${tierColor}">${esc(m.name)} ${esc(m.tier.toUpperCase())}</i><span>${esc(m.card)}</span></div><div><b>${m.points.toLocaleString('hu-HU')} pont</b><small>${m.discount ? '−' + Math.round(m.discount * 100) + '% literenként' : (m.next ? `${m.next}: ${m.nextLiters} L-nél` : '')}</small></div></div>`;
    if (S.can) {
      h += `<div class="sec">Kanna</div><div class="veh"><div class="vt"><b>Benzineskanna</b></div><div class="vs"><span>Tartalom</span><b>${(S.can.ammo / 4500 * S.can.liters).toFixed(1)} / ${S.can.liters} L</b></div><div class="bar"><i style="width:${S.can.ammo / 45}%;background:#2fbf71"></i></div></div>`;
    } else if (v) {
      const col = v.pct >= 40 ? '#2fbf71' : v.pct >= 15 ? '#f5b13d' : '#ff5d5d';
      h += `<div class="sec">Jármű</div><div class="veh"><div class="vt"><b>${esc(v.name)}</b><span>${esc(v.plate)}</span></div><div class="vs"><span>${TYPE[v.type]} · ${v.tank} ${v.type === 'electric' ? 'kWh' : 'L'}</span><b>${v.pct}%</b></div><div class="bar"><i style="width:${v.pct}%;background:${col}"></i></div><div class="vs"><span>Tele tankig</span><b>${v.need.toFixed(1)} ${v.type === 'electric' ? 'kWh' : 'L'}</b></div></div>`;
      if (v.bad) h += `<div class="warn">${ICO.warn}<span>Ebben a járműben rossz üzemanyag van. Szerelőnél kell leereszteni.</span></div>`;
    } else {
      h += `<div class="warn">${ICO.warn}<span>Nincs jármű a kút mellett. Állj be közelebb, vagy vegyél kannát.</span></div>`;
    }
    const keys = Object.keys(S.fuels).filter((k) => S.can ? S.fuels[k].group === 'petrol' : (isEv ? k === 'electric' : k !== 'electric'));
    h += `<div class="sec">Üzemanyag</div><div class="fuels" style="grid-template-columns:repeat(${Math.max(1, keys.length)},1fr)">${keys.map((k) => { const f = S.fuels[k]; const r = v && !S.can && rec(S.fuels, v.type) === k; const bad = v && !S.can && f.group !== v.type; return `<button class="fu${S.fuel === k ? ' on' : ''}${bad ? ' dim' : ''}" style="--fc:${f.color}" data-a="fuel" data-v="${k}">${r ? '<i class="rec"></i>' : ''}<span class="s">${esc(f.short)}</span><span class="l">${esc(f.label)}</span><span class="p">${money2(S.info.prices[k] || f.price)}<em>/${k === 'electric' ? 'kWh' : 'L'}</em></span></button>`; }).join('')}</div>`;
    if (v && !S.can && S.fuels[S.fuel].group !== v.type) h += `<div class="warn">${ICO.warn}<span>Ez a jármű ${TYPE[v.type].toLowerCase()} üzemű. A rossz üzemanyag károsítja a motort.</span></div>`;
    const need = needFor();
    const c = calc();
    if (!S.can) {
      const opts = [['full', 'Tele'], [10, '10 ' + unit], [20, '20 ' + unit], [40, '40 ' + unit]];
      h += `<div class="sec">Mennyiség</div><div class="amts">${opts.map((o) => `<button class="${S.amount === o[0] ? 'on' : ''}" data-a="amt" data-v="${o[0]}">${o[1]}</button>`).join('')}</div><div class="rng"><input type="range" id="amtR" min="1" max="${Math.max(1, Math.ceil(need || 60))}" step="1" value="${S.amount === 'full' ? Math.ceil(need || 1) : S.amount}"><b>${c.liters.toFixed(1)} ${unit}</b></div>`;
    }
    const pays = [['cash', ICO.cash, 'Készpénz', money(S.info.cash), true], ['card', ICO.card, 'Kártya', money(S.info.bank), true], ['phone', ICO.phone, 'Origin Pay', S.info.phone ? 'Telefonnal' : 'Nincs telefon', S.info.phone]];
    h += `<div class="sec">Fizetés</div><div class="pays">${pays.map((p) => `<button class="pay${S.method === p[0] ? ' on' : ''}${p[4] ? '' : ' off'}" data-a="pay" data-v="${p[0]}">${p[1]}<b>${p[2]}</b><small>${esc(p[3])}</small></button>`).join('')}</div>`;
    if (m.points > 0) h += `<div class="tg${S.usePoints ? ' on' : ''}" data-a="pts"><div><span>${esc(m.name)} pontok beváltása</span><small>${m.points} pont · ${money(m.points * m.value)} értékben</small></div><div class="sw"></div></div>`;
    h += `<div class="sum"><div><span>Egységár</span><b>${money2(c.base)} / ${unit}</b></div>${c.disc ? `<div class="d"><span>${esc(m.name)} ${esc(m.tier)} kedvezmény</span><b>−${Math.round(c.disc * 100)}%</b></div>` : ''}<div><span>Becsült mennyiség</span><b>${c.liters.toFixed(1)} ${unit}</b></div>${c.pts ? `<div class="d"><span>Pontbeváltás</span><b>−${money(c.pts)}</b></div>` : ''}</div>`;
    if (S.err) h += `<div class="err">${esc(S.err)}</div>`;

    const label = S.can ? 'Kanna feltöltése' : (S.fuel === 'electric' ? 'Töltés indítása' : 'Pisztoly felvétele');
    let foot = `<div class="foot"><div class="ftot"><span>Becsült összeg</span><b>${money(c.pay)}</b></div><button class="go" data-a="start" ${(!v && !S.can) || c.liters <= 0 || S.busy ? 'disabled' : ''}>${S.fuel === 'electric' ? ICO.bolt : ICO.drop}${label}</button>`;
    foot += `<div class="sub">${S.info.jerrycan && !S.can ? `<button data-a="buyCan">${'Kanna vásárlása · ' + money(S.info.jerrycan)}</button>` : ''}<button data-a="close">Mégse</button></div></div>`;
    const sc = document.querySelector('#panel .body');
    const top = sc ? sc.scrollTop : 0;
    $('panel').innerHTML = head + `<div class="body">${h}</div>` + foot;
    const nb = document.querySelector('#panel .body'); if (nb) nb.scrollTop = top;
  }

  const A = {
    close: () => { post('close'); },
    fuel: (v) => { S.fuel = v; S.err = ''; render(); },
    amt: (v) => { S.amount = v === 'full' ? 'full' : Number(v); render(); },
    pay: (v) => { S.method = v; S.err = ''; render(); },
    pts: () => { S.usePoints = !S.usePoints; render(); },
    start: async () => {
      const c = calc();
      S.busy = true; render();
      const r = await post('start', { fuel: S.fuel, method: S.method, usePoints: S.usePoints, target: Math.round(c.liters * 100) / 100, can: !!S.can });
      if (!S) return;
      S.busy = false;
      if (!r || !r.ok) { S.err = (r && r.error) || 'Hiba történt.'; render(); }
    },
    buyCan: async () => {
      const r = await post('buyCan', { method: S.method === 'cash' ? 'cash' : 'card' });
      if (!r || !r.ok) { S.err = (r && r.error) || 'Hiba történt.'; render(); return; }
      toast('Kanna megvásárolva.');
      post('close');
    },
  };

  document.addEventListener('click', (e) => { const el = e.target.closest('[data-a]'); if (el && A[el.dataset.a]) A[el.dataset.a](el.dataset.v, el); });
  document.addEventListener('input', (e) => { if (e.target.id === 'amtR' && S) { S.amount = Number(e.target.value); const c = calc(); const b = e.target.parentElement.querySelector('b'); if (b) b.textContent = `${c.liters.toFixed(1)} ${S.fuel === 'electric' ? 'kWh' : 'L'}`; } });
  document.addEventListener('change', (e) => { if (e.target.id === 'amtR') render(); });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && S) post('close'); });

  let toastT = 0, rcT = 0;
  function toast(t) { const el = $('toast'); el.textContent = t; el.classList.add('on'); clearTimeout(toastT); toastT = setTimeout(() => el.classList.remove('on'), 3200); }

  function disp(d) {
    const el = $('display');
    if (!d.show) { el.classList.add('hidden'); return; }
    const fuels = (S && S.fuels) || window.__fuels || {};
    const f = fuels[d.fuel] || { label: 'Üzemanyag', color: '#2fbf71', short: '' };
    const unit = d.fuel === 'electric' ? 'kWh' : 'L';
    el.className = 'disp' + (d.running ? ' run' : '');
    el.style.setProperty('--fc', f.color);
    const title = d.can && d.canLeft != null ? 'Kanna' : (d.fuel === 'electric' ? 'Töltés' : 'Tankolás');
    let h = `<div class="dh"><span>${title}</span><i>${esc(f.label)}</i></div><div class="lcd"><div class="r"><span>${unit}</span><b>${(d.liters || 0).toFixed(2)}</b></div>`;
    if (d.price) h += `<div class="r s"><span>Fizetendő</span><b>${money(d.total)}</b></div><div class="r s"><span>Egységár</span><b>${money2(d.price)}</b></div>`;
    h += `</div>`;
    if (d.pct != null) h += `<div class="vb"><span>${d.fuel === 'electric' ? 'Akkumulátor' : 'Tank'}</span><b>${d.pct}%</b></div><div class="bar"><i style="width:${d.pct}%;background:${f.color}"></i></div>`;
    if (d.canLeft != null) h += `<div class="vb"><span>Maradt a kannában</span><b>${d.canLeft} L</b></div>`;
    const hint = d.running ? (d.fuel === 'electric' ? 'Állj a kúthoz a leállításhoz' : 'Leállítás') : 'Állj a tanknyíláshoz, vagy tedd vissza a pisztolyt';
    h += `<div class="hint">${d.running && d.fuel !== 'electric' ? '<kbd>E</kbd>' : ''}<span>${hint}</span></div>`;
    el.innerHTML = h;
  }

  function receipt(r) {
    const el = $('receipt');
    const fuels = (S && S.fuels) || window.__fuels || {};
    const f = fuels[r.fuel] || { label: '' };
    const meth = { cash: 'Készpénz', card: 'Kártya', phone: 'Origin Pay' }[r.method] || '';
    el.innerHTML = `<div class="rt"><div class="ok">${ICO.ok}</div><div><b>Fizetve ${money(r.total)}</b><small>${(r.liters || 0).toFixed(2)} ${r.fuel === 'electric' ? 'kWh' : 'L'} ${esc(f.label)} · ${meth}</small></div></div><div class="pts"><span>${r.used ? `−${r.used} pont beváltva · ` : ''}${r.earned ? '+' + r.earned + ' pont' : 'Nincs pontjóváírás'}</span><b>${(r.points || 0).toLocaleString('hu-HU')} pont</b></div>`;
    el.classList.add('on');
    clearTimeout(rcT); rcT = setTimeout(() => el.classList.remove('on'), 6500);
  }

  window.addEventListener('message', (ev) => {
    const m = ev.data || {};
    switch (m.type) {
      case 'prompt': {
        const p = $('prompt');
        if (m.text) { $('promptT').textContent = m.text; p.classList.add('on'); } else p.classList.remove('on');
        break;
      }
      case 'panel':
        if (m.close) { S = null; $('panel').classList.add('hidden'); break; }
        C = m.currency || '$';
        window.__fuels = m.fuels;
        S = { station: m.station, info: m.info, fuels: m.fuels, vehicle: m.vehicle, can: m.can, brand: m.brand, method: 'card', usePoints: false, amount: 'full', err: '' };
        S.fuel = m.can ? 'petrol95' : (m.vehicle ? rec(m.fuels, m.vehicle.type) : 'petrol95');
        $('panel').classList.remove('hidden');
        render();
        break;
      case 'display': disp(m); break;
      case 'receipt': receipt(m); break;
      case 'toast': toast(m.text || ''); break;
    }
  });
})();
