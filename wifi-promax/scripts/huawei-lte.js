// Huawei HiLink LTE router helper. Inject into the router's admin page (same origin,
// user already signed in) via the browser JavaScript tool, then call e.g.:
//   JSON.stringify(await HT.sample(8))
//   await HT.netMode()            -> save the original LTEBand before changing anything
//   await HT.tryBand('4')         -> switch to Band 3 (hex mask, see reference/routers.md), wait for LTE,
//                                    and put the earlier band back automatically if it never connects
//   await HT.setBand(original)    -> restore the original at the end of the test (or lock the winner)
//   await HT.setBand / HT.waitUp  -> the two separate steps tryBand is built from
// Every function only talks to the router itself. Nothing is sent elsewhere.
window.HT = {
  tag: (x, t) => (x.match(new RegExp('<' + t + '>([^<]*)')) || [])[1],
  tok: async () => {
    const metas = [...document.querySelectorAll('meta[name=csrf_token]')].map(m => m.content);
    const x = await (await fetch('/api/webserver/token')).text();
    const t = (x.match(/<token>([^<]+)/) || [])[1];
    return t ? t.slice(-32) : (metas[0] || '');
  },
  get: async p => (await fetch(p, { headers: { '__RequestVerificationToken': await HT.tok() } })).text(),
  post: async (p, body, ms = 15000) => {
    try {
      return await Promise.race([
        fetch(p, { method: 'POST', headers: { '__RequestVerificationToken': await HT.tok() }, body }).then(r => r.text()),
        new Promise(r => setTimeout(() => r('(timeout)'), ms))
      ]);
    } catch (e) { return 'ERR ' + e; }
  },
  loggedIn: async () => HT.tag(await HT.get('/api/user/state-login'), 'State') === '0' && !(await HT.get('/api/device/signal')).includes('<error>'),
  sig: async () => {
    const x = await HT.get('/api/device/signal'), s = await HT.get('/api/monitoring/status');
    return { band: HT.tag(x, 'band'), pci: HT.tag(x, 'pci'), cell: HT.tag(x, 'cell_id'), rsrp: parseFloat(HT.tag(x, 'rsrp')), rsrq: parseFloat(HT.tag(x, 'rsrq')), sinr: parseFloat(HT.tag(x, 'sinr')), bw: HT.tag(x, 'dlbandwidth'), conn: HT.tag(s, 'ConnectionStatus'), net: HT.tag(s, 'CurrentNetworkTypeEx') };
  },
  sample: async (n = 8) => {
    const a = [];
    for (let i = 0; i < n; i++) { a.push(await HT.sig()); await new Promise(r => setTimeout(r, 2000)); }
    const v = k => a.map(o => o[k]).filter(x => !isNaN(x));
    const avg = k => { const q = v(k); return q.length ? +(q.reduce((x, y) => x + y, 0) / q.length).toFixed(1) : null; };
    const last = a[a.length - 1];
    return { band: last.band, pci: last.pci, bw: last.bw, conn: last.conn, rsrp: avg('rsrp'), rsrq: avg('rsrq'), sinr: avg('sinr'), sinr_min: Math.min(...v('sinr')), sinr_max: Math.max(...v('sinr')) };
  },
  netMode: async () => {
    const x = await HT.get('/api/net/net-mode');
    return { NetworkMode: HT.tag(x, 'NetworkMode'), NetworkBand: HT.tag(x, 'NetworkBand'), LTEBand: HT.tag(x, 'LTEBand') };
  },
  features: async () => (await HT.get('/api/net/net-feature-switch')).replace(/\s+/g, ' '),
  // Changes ONLY the LTE band mask. Keeps the current NetworkMode/NetworkBand (keep mode 00 = auto for 3G fallback).
  setBand: async (lteHex) => {
    const cur = await HT.netMode();
    const body = `<?xml version="1.0" encoding="UTF-8"?><request><NetworkMode>${cur.NetworkMode}</NetworkMode><NetworkBand>${cur.NetworkBand}</NetworkBand><LTEBand>${lteHex}</LTEBand></request>`;
    return (await HT.post('/api/net/net-mode', body)).replace(/\s+/g, '');
  },
  waitUp: async (max = 90) => {
    const t0 = Date.now(); await new Promise(r => setTimeout(r, 8000));
    while ((Date.now() - t0) / 1000 < max) {
      try { const s = await HT.sig(); if (s.conn === '901' && (s.net === '101' || s.net === '1011') && !isNaN(s.sinr)) return { ok: true, secs: Math.round((Date.now() - t0) / 1000), ...s }; } catch (e) {}
      await new Promise(r => setTimeout(r, 3000));
    }
    return { ok: false, secs: max };
  },
  // Safer band switch. Remembers the band mask in use, switches, and if LTE does not come back
  // within `max` seconds it puts the earlier mask back by itself (no second command needed).
  // The revert keeps running inside the page even if the tool call that started it times out.
  tryBand: async (lteHex, max = 90) => {
    const previous = (await HT.netMode()).LTEBand;
    if (!previous) return { ok: false, changed: false, error: 'could not read the current band setting, nothing was changed' };
    const reply = await HT.setBand(lteHex);
    const up = await HT.waitUp(max);
    if (up.ok) return { ...up, reply, previous };
    const revertReply = await HT.setBand(previous);
    const again = await HT.waitUp(max);
    return { ok: false, reverted: again.ok, reply, revertReply, previous };
  },
  wifi: async () => (await HT.get('/api/wlan/basic-settings')).replace(/<WifiWpapsk\w*>[^<]*/g, '').replace(/\s+/g, ' '),
  supportedBands: (hex) => { const b = BigInt('0x' + hex), out = []; for (let i = 0n; i < 64n; i++) if (b & (1n << i)) out.push(Number(i) + 1); return out; },
  maskFor: (bands) => bands.reduce((m, n) => m | (1n << BigInt(n - 1)), 0n).toString(16).toUpperCase()
};
'HT ready';
