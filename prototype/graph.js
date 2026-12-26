// Motor do grafo: física, relevo gerado pelas notas, desenho dos nodes e gestos.
(() => {
  const TAU = Math.PI * 2, clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const imgs = {};
  const image = (src, cb) => { let i = imgs[src]; if (!i) { i = imgs[src] = new Image(); i.cbs = []; i.onload = () => { i.ok = true; i.cbs.splice(0).forEach(f => f()); }; i.src = src; } if (!i.ok && cb && !i.cbs.includes(cb)) i.cbs.push(cb); return i.ok ? i : null; };
  const tone = c => c === '#C9CBD0' && document.documentElement.dataset.app === 'light' ? '#5E646D' : c;
  const iconSrc = ic => {
    const [set, box] = ic.k === 'em' ? ['em', 32] : [ic.k === 'ui' ? 'fill' : 'duo', 256];
    const body = (window.IC[set][ic.n] || '').replace(/currentColor/g, tone(ic.c || '#C9CBD0'));
    return 'data:image/svg+xml,' + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 ${box} ${box}">${body}</svg>`);
  };
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
  const rgba = (h, a) => `rgba(${hex(h).join(',')},${a})`;

  const theme = () => document.documentElement.dataset.app === 'light'
    ? { light: true, bg: '#E9EBEE', ink: '#17191C', sub: '#4E535B', edge: 'rgba(23,25,28,.28)', disc: ['#FFFFFF', '#DfE2E6'], hair: 'rgba(0,0,0,.18)', halo: 'rgba(233,235,238,.9)' }
    : { light: false, bg: '#15171A', ink: '#F1F2F4', sub: '#B4B8BF', edge: 'rgba(222,228,236,.42)', disc: ['#3A3E45', '#212429'], hair: 'rgba(0,0,0,.55)', halo: 'rgba(16,18,20,.85)' };

  class Graph {
    constructor(canvas, o) {
      Object.assign(this, { cv: canvas, cx: canvas.getContext('2d'), nodes: [], edges: [], rails: [], cam: { x: 0, y: 0, s: 1 }, goal: null, alpha: 1, sel: null, focus: null, dim: 0, pad: { t: 0, b: 0, l: 0, r: 0 }, style: 'retrato', relief: 'relevo', layout: 'force', labels: true, still: false }, o);
      this.sprites = {}; this.ptr = new Map(); this.frame = 0;
      this.ro = new ResizeObserver(() => this.resize()); this.ro.observe(canvas);
      if (!this.still) this.bind();
      this.tick = this.tick.bind(this); this.resize(); this.wake();
    }
    destroy() { this.dead = true; this.ro.disconnect(); cancelAnimationFrame(this.raf); }
    resize() {
      const r = this.cv.getBoundingClientRect(); const w = this.cv.clientWidth, h = this.cv.clientHeight; if (!w || !h) return;
      const first = !this.w; this.w = w; this.h = h; this.dpr = Math.min(3, window.devicePixelRatio || 1);
      this.cv.width = w * this.dpr; this.cv.height = h * this.dpr;
      if (first || this.auto) this.fit(false); this.wake();
    }
    set(data, keep) {
      const old = Object.fromEntries(this.nodes.map(n => [n.id, n]));
      this.nodes = data.nodes.map((n, i) => { const p = keep && old[n.id], a = i * 2.399, d = 46 * Math.sqrt(i + .6); return { vx: 0, vy: 0, x: p ? p.x : (n.cx || 0) + Math.cos(a) * d, y: p ? p.y : (n.cy || 0) + Math.sin(a) * d, ...n }; });
      const ix = this.ix = Object.fromEntries(this.nodes.map(n => [n.id, n]));
      this.edges = data.edges.filter(e => ix[e.a] && ix[e.b]).map(e => ({ ...e, a: ix[e.a], b: ix[e.b] }));
      this.rails = (data.rails || []).map(r => ({ ...r, nodes: r.nodes.map(i => ix[i]).filter(Boolean).filter((n, i, a) => n !== a[i - 1]) }));
      this.nodes.forEach(n => { n.deg = 0; n.rings = this.rails.filter(r => r.nodes.includes(n)).map(r => r.color); });
      this.edges.forEach(e => { e.a.deg++; e.b.deg++; });
      this.nodes.forEach(n => { n.r = n.dot ? 8 + Math.min(n.deg, 6) * 1.9 : n.kind === 'sub' ? 37 : n.kind === 'static' ? 29 : 21 + Math.min(n.deg, 7) * 2; });
      this.sprites = {}; this.targets(); this.alpha = keep ? .5 : 1;
      if (!keep) { for (let i = 0; i < 260; i++) this.step(); this.alpha = .04; this.auto = true; if (this.w) this.fit(false); }
      this.terrain(); this.wake();
    }
    targets() {
      const L = this.layout, N = this.nodes; N.forEach(n => n.tx = n.ty = null); if (L === 'force' || !N.length) return;
      if (L === 'oval') { N.forEach((n, i) => { const a = (i - 1) / (N.length - 1) * TAU - Math.PI / 2 + (N.length === 3 ? Math.PI / 2 : .35); n.tx = i ? Math.cos(a) * 205 : 0; n.ty = i ? Math.sin(a) * 112 : 0; n.x = n.tx; n.y = n.ty; }); return; }
      const root = [...N].sort((a, b) => b.deg - a.deg)[0], lv = new Map([[root, 0]]), kids = new Map(), q = [root];
      const adj = n => this.edges.filter(e => e.a === n || e.b === n).map(e => e.a === n ? e.b : e.a);
      while (q.length) { const n = q.shift(); kids.set(n, []); for (const m of adj(n)) if (!lv.has(m)) { lv.set(m, lv.get(n) + 1); kids.get(n).push(m); q.push(m); } }
      N.filter(n => !lv.has(n)).forEach(n => { lv.set(n, 1); kids.set(n, []); kids.get(root).push(n); });
      let k = 0; const place = n => { const c = kids.get(n) || []; if (!c.length) { n.sl = k++; return; } c.forEach(place); n.sl = (c[0].sl + c[c.length - 1].sl) / 2; }; place(root);
      N.forEach(n => { const l = lv.get(n); if (L === 'tree') { n.tx = l * 170; n.ty = (n.sl - root.sl) * 92; } else { const a = n.sl / k * TAU; n.tx = Math.cos(a) * l * 150; n.ty = Math.sin(a) * l * 150; } });
    }
    step() {
      const N = this.nodes, a = this.alpha;
      for (let i = 0; i < N.length; i++) {
        const p = N[i];
        if (p.tx != null) { p.vx += (p.tx - p.x) * .12 * a * 2; p.vy += (p.ty - p.y) * .12 * a * 2; }
        else { const g = p.dot ? .06 : .026; p.vx += ((p.cx || 0) - p.x) * g * a; p.vy += ((p.cy || 0) - p.y) * (p.dot ? g : g * .68) * a; }
        for (let j = i + 1; j < N.length; j++) {
          const q = N[j]; if (p.dot && p.group !== q.group) continue;
          let dx = p.x - q.x, dy = p.y - q.y, d2 = dx * dx + dy * dy || 1, d = Math.sqrt(d2);
          const min = p.r + q.r + (p.dot ? 10 : 48 + 34 * Math.abs(dy) / d); let f = p.tx != null ? 0 : (p.dot ? 1500 : 15000) / d2; if (d < min) f += (min - d) * (p.tx != null ? .02 : .09);
          if (!p.dot && p.tx == null && Math.abs(dy) < 38 && Math.abs(dx) < 122) { const k = (122 - Math.abs(dx)) * .06 * a * (dx < 0 ? -1 : 1); p.vx += k; q.vx -= k; }
          f *= a; dx *= f / d; dy *= f / d; p.vx += dx; p.vy += dy; q.vx -= dx; q.vy -= dy;
        }
      }
      if (this.layout === 'force') for (const e of this.edges) { const dx = e.b.x - e.a.x, dy = e.b.y - e.a.y, d = Math.hypot(dx, dy) || 1, L = e.a.dot ? 48 : 104 + (e.a.r + e.b.r) * .6, f = (d - L) / d * .07 * a; e.a.vx += dx * f; e.a.vy += dy * f; e.b.vx -= dx * f; e.b.vy -= dy * f; }
      for (const p of N) { if (p === this.held) { p.vx = p.vy = 0; continue; } p.vx *= .8; p.vy *= .8; p.x += p.vx; p.y += p.vy; }
    }
    // Relevo: cada nota soma uma elevação; curvas de nível e luz lateral saem desse campo.
    terrain() {
      const N = this.nodes; if (!N.length || this.relief !== 'relevo') { this.ter = null; return; }
      let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9; N.forEach(n => { x0 = Math.min(x0, n.x); y0 = Math.min(y0, n.y); x1 = Math.max(x1, n.x); y1 = Math.max(y1, n.y); });
      const P = this.still ? 460 : 620, c = this.still ? 18 : 20; x0 = Math.floor((x0 - P) / c) * c; y0 = Math.floor((y0 - P) / c) * c; const gw = Math.ceil((x1 + P - x0) / c), gh = Math.ceil((y1 + P - y0) / c);
      const F = new Float32Array(gw * gh);
      for (let j = 0; j < gh; j++) for (let i = 0; i < gw; i++) { const x = x0 + i * c, y = y0 + j * c; F[j * gw + i] = .42 + .2 * Math.sin(x * .0062 + 1.3) * Math.cos(y * .0051) + .16 * Math.sin((x + y) * .0089 + 2) + .1 * Math.cos((x - y * 1.4) * .013); }
      for (const n of N) { const s = n.dot ? 58 : 46 + n.r * 1.1, k = 1 / (2 * s * s), h = n.dot ? .3 : .42 + n.deg * .11, R = s * 3, i0 = Math.max(0, Math.floor((n.x - R - x0) / c)), i1 = Math.min(gw - 1, Math.ceil((n.x + R - x0) / c)), j0 = Math.max(0, Math.floor((n.y - R - y0) / c)), j1 = Math.min(gh - 1, Math.ceil((n.y + R - y0) / c)); for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) { const dx = x0 + i * c - n.x, dy = y0 + j * c - n.y; F[j * gw + i] += h * Math.exp(-(dx * dx + dy * dy) * k); } }
      const T = theme(), oc = this.toc || (this.toc = document.createElement('canvas')); oc.width = gw; oc.height = gh; const o = oc.getContext('2d'), im = o.createImageData(gw, gh), ac = hex(this.accent || '#C9CBD0'), base = hex(T.bg);
      for (let j = 0; j < gh; j++) for (let i = 0; i < gw; i++) {
        const f = F[j * gw + i], dx = F[j * gw + Math.min(gw - 1, i + 1)] - F[j * gw + Math.max(0, i - 1)], dy = F[Math.min(gh - 1, j + 1) * gw + i] - F[Math.max(0, j - 1) * gw + i];
        let A2 = ac; if (this.titles) { let bd = 1e12; for (const t of this.titles) { const d = (x0 + i * c - t.cx) ** 2 + (y0 + j * c - t.cy) ** 2; if (d < bd) { bd = d; A2 = t.rgb || (t.rgb = hex(t.color)); } } }
        const lit = clamp((dx + dy) * (T.light ? .9 : .7), T.light ? -.35 : -.13, .4), m = clamp((f - .5) * .15, 0, .24), p = (j * gw + i) * 4;
        for (let q = 0; q < 3; q++) im.data[p + q] = clamp(base[q] + (A2[q] - base[q]) * m * (T.light ? .6 : .85) + 5 * !T.light + lit * (T.light ? 46 : 62), 0, 255); im.data[p + 3] = 255;
      }
      o.putImageData(im, 0, 0);
      const minor = new Path2D(), major = new Path2D(); let top = 0; for (const v of F) if (v > top) top = v;
      const st = .17; let li = 0;
      for (let L = .3; L < top; L += st, li++) { const P2 = li % 4 === 0 ? major : minor;
        for (let j = 0; j < gh - 1; j++) for (let i = 0; i < gw - 1; i++) {
          const a = F[j * gw + i], b = F[j * gw + i + 1], d = F[(j + 1) * gw + i], e = F[(j + 1) * gw + i + 1], k = (a > L) | (b > L) << 1 | (e > L) << 2 | (d > L) << 3; if (!k || k === 15) continue;
          const X = x0 + i * c, Y = y0 + j * c, t = [X + c * (L - a) / (b - a), Y], r = [X + c, Y + c * (L - b) / (e - b)], u = [X + c * (L - d) / (e - d), Y + c], l = [X, Y + c * (L - a) / (d - a)], g = (p, q) => { P2.moveTo(p[0], p[1]); P2.lineTo(q[0], q[1]); };
          if (k === 1 || k === 14) g(l, t); else if (k === 2 || k === 13) g(t, r); else if (k === 3 || k === 12) g(l, r); else if (k === 4 || k === 11) g(r, u); else if (k === 6 || k === 9) g(t, u); else if (k === 7 || k === 8) g(l, u); else if (k === 5) { g(l, t); g(r, u); } else { g(t, r); g(l, u); }
        } }
      this.ter = { x: x0, y: y0, w: gw * c, h: gh * c, minor, major, c };
    }
    wake() { if (!this.raf && !this.dead) this.raf = requestAnimationFrame(this.tick); }
    tick() {
      this.raf = 0; if (this.dead || !this.w) return; let go = false; this.frame++;
      if (this.alpha > .012) { this.step(); this.alpha *= this.held ? 1 : .965; if (this.frame % 3 === 0 || this.alpha <= .013) this.terrain(); go = true; }
      if (this.goal) { const g = this.goal, c = this.cam, k = matchMedia('(prefers-reduced-motion: reduce)').matches ? 1 : .16; c.x += (g.x - c.x) * k; c.y += (g.y - c.y) * k; c.s += (g.s - c.s) * k; if (Math.abs(g.x - c.x) + Math.abs(g.y - c.y) < .5 && Math.abs(g.s - c.s) < .002) { Object.assign(c, g); this.goal = null; const f = this.after; this.after = null; f?.(); } go = true; }
      const want = this.focus ? 1 : 0; if (Math.abs(want - this.dim) > .01) { this.dim += (want - this.dim) * .18; go = true; } else this.dim = want;
      if (this.cord) go = true;
      this.draw(); if (go) this.wake();
    }
    view() { const p = this.pad; return { x: p.l, y: p.t, w: this.w - p.l - p.r, h: this.h - p.t - p.b }; }
    fit(anim = true, ids, all) {
      const N = ids ? this.nodes.filter(n => ids.includes(n.id)) : this.nodes; if (!N.length || !this.w) return;
      let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9; N.forEach(n => { x0 = Math.min(x0, n.x - n.r); y0 = Math.min(y0, n.y - n.r); x1 = Math.max(x1, n.x + n.r); y1 = Math.max(y1, n.y + n.r + (n.dot ? 30 : 26)); });
      const v = this.view(), m = this.still ? 14 : 34, s = clamp(Math.min((v.w - m * 2) / (x1 - x0), (v.h - m * 2) / (y1 - y0)), all || ids || this.still || N[0].dot ? .12 : .74, 1.25);
      const g = { s, x: v.x + v.w / 2 - (x0 + x1) / 2 * s, y: v.y + v.h / 2 - (y0 + y1) / 2 * s };
      if (anim) this.goal = g; else { this.cam = g; this.goal = null; } this.wake();
    }
    center(n, s) { const v = this.view(), k = s || Math.max(this.cam.s, .95); this.auto = false; this.goal = { s: k, x: v.x + v.w / 2 - n.x * k, y: v.y + v.h / 2 - n.y * k }; this.wake(); }
    zoom(f, px = this.w / 2, py = this.h / 2) { const c = this.cam, s = clamp(c.s * f, .15, 3), k = s / c.s; this.goal = null; this.auto = false; c.x = px - (px - c.x) * k; c.y = py - (py - c.y) * k; c.s = s; this.wake(); }

    sprite(n) {
      const T = theme(), key = n.id; if (this.sprites[key]) return this.sprites[key];
      const redo = () => { delete this.sprites[key]; this.wake(); };
      const R = n.r, M = 16, q = 3 * Math.min(2, this.dpr || 1) / 1.5, S = (R + M) * 2, cv = document.createElement('canvas'); cv.width = cv.height = Math.ceil(S * q); const c = cv.getContext('2d'); c.scale(q, q); c.translate(S / 2, S / 2);
      const st = this.style, stat = n.kind === 'static';
      const shape = (r, dx = 0, dy = 0) => { c.beginPath(); if (stat) c.roundRect(dx - r * .92, dy - r * .92, r * 1.84, r * 1.84, r * .42); else c.arc(dx, dy, r, 0, TAU); };
      const steel = r => { const g = c.createLinearGradient(-r, -r, r, r); if (T.light) [[0, '#FFFFFF'], [.3, '#AEB4BC'], [.55, '#F3F5F7'], [.8, '#8C939D'], [1, '#DDE1E5']].forEach(a => g.addColorStop(...a)); else [[0, '#FBFCFD'], [.28, '#8E949D'], [.5, '#D5D9DE'], [.74, '#565B64'], [1, '#A9AEB6']].forEach(a => g.addColorStop(...a)); return g; };
      if (st === 'constelacao') {
        const col = n.color || this.accent, r = n.kind !== 'note' ? R * .5 : R * .34; const g = c.createRadialGradient(0, 0, 0, 0, 0, r * 2.3); g.addColorStop(0, rgba(col, .4)); g.addColorStop(1, rgba(col, 0)); c.fillStyle = g; c.beginPath(); c.arc(0, 0, r * 2.3, 0, TAU); c.fill();
        shape(r); c.fillStyle = T.light ? col : '#fff'; c.fill(); if (n.kind !== 'note') { shape(r + 5); c.strokeStyle = col; c.lineWidth = 1.5; c.stroke(); shape(r * .55); c.fillStyle = T.bg; c.fill(); } return this.sprites[key] = cv;
      }
      c.save(); c.shadowColor = T.light ? 'rgba(20,24,30,.34)' : 'rgba(0,0,0,.7)'; c.shadowBlur = 9 * q; c.shadowOffsetY = 4 * q; shape(R); c.fillStyle = '#222'; c.fill(); c.restore();
      if (stat) [[7, -7, .5], [3.5, -3.5, .8]].forEach(([dx, dy, a]) => { shape(R - 1, dx, dy); c.fillStyle = steel(R); c.globalAlpha = a; c.fill(); c.globalAlpha = 1; c.strokeStyle = T.hair; c.lineWidth = .8; c.stroke(); });
      shape(R); c.fillStyle = steel(R); c.fill();
      const inner = R - (n.kind === 'sub' ? 3.4 : 2.6); c.save(); shape(inner); c.clip();
      const ban = n.banner && st === 'retrato' ? image('img/' + n.banner + '.jpg', redo) : null;
      if (st === 'metal') { const g = c.createConicGradient(.6, 0, 0); const A = T.light ? ['#F7F8F9', '#B9BEC6', '#FFFFFF', '#A6ACB5'] : ['#C9CDD3', '#6B7079', '#DfE2E6', '#5A5F68']; for (let i = 0; i <= 8; i++) g.addColorStop(i / 8, A[i % 4]); c.fillStyle = g; c.fillRect(-R, -R, R * 2, R * 2); }
      else if (ban) { const k = Math.max(inner * 2 / ban.width, inner * 2 / ban.height); c.drawImage(ban, -ban.width * k * (n.fx ?? .5) , -ban.height * k / 2, ban.width * k, ban.height * k); }
      else { const g = c.createLinearGradient(0, -R, 0, R); g.addColorStop(0, T.disc[0]); g.addColorStop(1, T.disc[1]); c.fillStyle = g; c.fillRect(-R, -R, R * 2, R * 2); }
      if (n.kind === 'sub' && n.mini && st !== 'metal') { c.fillStyle = ban ? 'rgba(8,10,14,.42)' : 'rgba(0,0,0,.12)'; c.fillRect(-R, -R, R * 2, R * 2); const m = n.mini, P = m.n.map((_, i) => { const a = i / m.n.length * TAU - 1.2, d = i ? R * .48 : 0; return m.n.length === 1 ? [0, 0] : [Math.cos(a) * R * .46, Math.sin(a) * R * .46]; }); c.strokeStyle = 'rgba(255,255,255,.75)'; c.lineWidth = 1.2; m.e.forEach(([a, b]) => { c.beginPath(); c.moveTo(...P[a]); c.lineTo(...P[b]); c.stroke(); }); c.fillStyle = '#fff'; P.forEach(p => { c.beginPath(); c.arc(p[0], p[1], 4, 0, TAU); c.fill(); }); }
      const ic = st === 'metal' && (!n.icon || n.icon.k === 'em') ? { k: 'tx', n: n.title[0] } : !ban && n.kind !== 'sub' ? n.icon || { k: 'tx', n: n.title[0] } : st === 'metal' ? n.icon : null;
      if (ic) { const z = R * 1.12, eng = st === 'metal'; if (ic.k === 'tx') { c.fillStyle = eng ? '#23262B' : T.ink; c.font = `700 ${R * .86}px ${window.FF || 'Montserrat'}`; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(ic.n.slice(0, 2), 0, R * .05); } else { const im = image(iconSrc(eng && ic.k !== 'em' ? { ...ic, c: '#23262B' } : ic), redo); if (im) c.drawImage(im, -z / 2, -z / 2, z, z); } }
      c.restore(); shape(inner); c.strokeStyle = T.hair; c.lineWidth = 1; c.stroke();
      return this.sprites[key] = cv;
    }
    curve(a, b, k = .08) { const mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2, dx = b.x - a.x, dy = b.y - a.y; return [mx - dy * k, my + dx * k]; }
    draw() {
      const c = this.cx, T = theme(), { x, y, s } = this.cam, D = this.dpr; c.setTransform(D, 0, 0, D, 0, 0); c.fillStyle = T.bg; c.fillRect(0, 0, this.w, this.h);
      const wx = (a, b, k, d) => c.setTransform(D * s, 0, 0, D * s, D * x, D * y);
      if (this.relief === 'relevo' && this.ter) {
        const t = this.ter; wx(); c.imageSmoothingEnabled = true; c.imageSmoothingQuality = 'high'; c.drawImage(this.toc, t.x - t.c / 2, t.y - t.c / 2, t.w, t.h);
        c.lineWidth = 1 / s; c.strokeStyle = T.light ? 'rgba(40,46,54,.13)' : 'rgba(226,232,240,.085)'; c.stroke(t.minor); c.lineWidth = 1.3 / s; c.strokeStyle = T.light ? 'rgba(40,46,54,.24)' : 'rgba(226,232,240,.17)'; c.stroke(t.major);
      } else if (this.relief === 'nevoa') {
        wx(); for (const n of this.nodes) { const r = 150 + n.r * 2.4, g = c.createRadialGradient(n.x, n.y, 0, n.x, n.y, r), col = n.color || this.accent; g.addColorStop(0, rgba(col, T.light ? .17 : .15)); g.addColorStop(1, rgba(col, 0)); c.fillStyle = g; c.fillRect(n.x - r, n.y - r, r * 2, r * 2); }
      } else if (this.relief === 'malha') {
        c.setTransform(D, 0, 0, D, 0, 0); let g = 40 * s; while (g < 26) g *= 2; const g5 = g * 5; for (const [k, a] of [[g, .05], [g5, .11]]) { c.strokeStyle = T.light ? `rgba(20,24,30,${a})` : `rgba(226,232,240,${a})`; c.lineWidth = 1; c.beginPath(); for (let i = ((x % k) + k) % k; i < this.w; i += k) { c.moveTo(i, 0); c.lineTo(i, this.h); } for (let i = ((y % k) + k) % k; i < this.h; i += k) { c.moveTo(0, i); c.lineTo(this.w, i); } c.stroke(); }
      }
      wx(); const F = this.focus && this.rails.find(r => r.id === this.focus), inF = n => !F || F.nodes.includes(n), al = n => this.find ? (this.find.has(n.id) ? 1 : .1) : inF(n) ? 1 : 1 - this.dim * .78; c.lineCap = 'round'; c.lineJoin = 'round';
      const S = this.sel && this.ix[this.sel];
      for (const e of this.edges) {
        const hot = S && (e.a === S || e.b === S), [mx, my] = this.curve(e.a, e.b); c.globalAlpha = Math.min(al(e.a), al(e.b)) * (F ? 1 - this.dim * .3 : 1);
        c.strokeStyle = hot ? (T.light ? '#17191C' : '#FFFFFF') : T.edge; c.lineWidth = (e.a.dot ? 1.6 : hot ? 2.4 : 1.7); c.beginPath(); c.moveTo(e.a.x, e.a.y); c.quadraticCurveTo(mx, my, e.b.x, e.b.y); c.stroke();
      }
      this.rails.forEach((r, i) => { const on = F === r; c.globalAlpha = F && !on ? 1 - this.dim * .86 : 1; const bend = .08 + (i % 3) * .05; const path = () => { c.beginPath(); r.nodes.forEach((n, k) => { if (!k) return c.moveTo(n.x, n.y); const [mx, my] = this.curve(r.nodes[k - 1], n, bend); c.quadraticCurveTo(mx, my, n.x, n.y); }); }; path(); c.strokeStyle = T.halo; c.lineWidth = on ? 10 : 7; c.stroke(); path(); c.strokeStyle = r.color; c.lineWidth = on ? 6 : 3.6; c.stroke(); });
      for (const e of this.edges) { if (!e.label || s < .85 || this.still) continue; const [mx, my] = this.curve(e.a, e.b); if (!(S && (e.a === S || e.b === S))) continue; c.globalAlpha = 1; c.font = `600 12px ${window.FF || 'Montserrat'}`; const w = c.measureText(e.label).width + 12, X = (e.a.x + e.b.x + 2 * mx) / 4, Y = (e.a.y + e.b.y + 2 * my) / 4; c.fillStyle = T.light ? '#fff' : '#2A2D32'; c.beginPath(); c.roundRect(X - w / 2, Y - 9, w, 18, 9); c.fill(); c.fillStyle = T.ink; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(e.label, X, Y + .5); }
      const vis = n => { const X = n.x * s + x, Y = n.y * s + y, m = 80 * s + 40; return X > -m && Y > -m && X < this.w + m && Y < this.h + m; };
      for (const n of this.nodes) { if (!vis(n)) continue; c.globalAlpha = al(n);
        if (n.dot) { c.fillStyle = n.color; c.beginPath(); c.arc(n.x, n.y, n.r, 0, TAU); c.fill(); c.strokeStyle = T.light ? '#fff' : 'rgba(255,255,255,.8)'; c.lineWidth = 1.6; c.stroke(); continue; }
        const lift = n === this.held || n === this.cord?.to ? 1.12 : 1, sp = this.sprite(n), z = (n.r + 16) * 2 * lift; if (this.style !== 'constelacao' || !n.rings.length) { }
        c.drawImage(sp, n.x - z / 2, n.y - z / 2, z, z);
        if (n.rings.length && !stat(n) && this.style !== 'constelacao') { const k = n.rings.length, g = k > 1 ? .22 : 0; n.rings.forEach((col, i) => { c.beginPath(); c.arc(n.x, n.y, n.r * lift + 3.6, -Math.PI / 2 + i * TAU / k + g / 2, -Math.PI / 2 + (i + 1) * TAU / k - g / 2); c.strokeStyle = col; c.lineWidth = 2.8; c.stroke(); }); }
        if (n.ref) { c.beginPath(); c.arc(n.x, n.y, n.r + 5, 0, TAU); c.setLineDash([3, 7]); c.strokeStyle = T.sub; c.lineWidth = 1.8; c.stroke(); c.setLineDash([]); }
        if (n === S || n === this.cord?.to) { c.beginPath(); if (stat(n)) c.roundRect(n.x - n.r - 6, n.y - n.r - 6, n.r * 2 + 12, n.r * 2 + 12, n.r * .5 + 5); else c.arc(n.x, n.y, n.r + 8.5, 0, TAU); c.strokeStyle = T.light ? '#17191C' : '#fff'; c.lineWidth = 2; c.stroke(); }
      }
      function stat(n) { return n.kind === 'static'; }
      if (this.cord) { const { from, x: X, y: Y, to } = this.cord; c.globalAlpha = 1; const ex = to ? to.x : X, ey = to ? to.y : Y; c.strokeStyle = this.accent; c.lineWidth = 4; c.setLineDash(to ? [] : [2, 9]); c.beginPath(); c.moveTo(from.x, from.y); const [mx, my] = this.curve(from, { x: ex, y: ey }, .14); c.quadraticCurveTo(mx, my, ex, ey); c.stroke(); c.setLineDash([]); if (!to) { c.beginPath(); c.arc(ex, ey, 9, 0, TAU); c.fillStyle = this.accent; c.fill(); } c.drawImage(this.sprite(from), from.x - from.r - 16, from.y - from.r - 16, (from.r + 16) * 2, (from.r + 16) * 2); }
      c.setTransform(D, 0, 0, D, 0, 0);
      const put = []; if (this.labels) for (const n of [...this.nodes].sort((a, b) => (b === S) - (a === S) || b.deg - a.deg)) { if (n.dot || !vis(n)) continue; const show = clamp((s - .36) / .1, 0, 1); const a = al(n) * Math.max(show, n === S || (F && inF(n)) || this.find?.has(n.id) ? 1 : 0); if (a < .05) continue; c.globalAlpha = a; this.label(n.title, n.x * s + x, (n.y + n.r + (this.style === 'constelacao' ? -n.r * .4 : 0)) * s + y + 9, T, n.kind !== 'note', put); }
      if (F && this.dim > .4) F.nodes.forEach((n, i) => { const X = (n.x + n.r * .74) * s + x, Y = (n.y - n.r * .74) * s + y; c.globalAlpha = this.dim; c.fillStyle = F.color; c.beginPath(); c.arc(X, Y, 11, 0, TAU); c.fill(); c.strokeStyle = T.bg; c.lineWidth = 2; c.stroke(); c.fillStyle = '#fff'; c.font = `700 12px ${window.FF || 'Montserrat'}`; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(i + 1, X, Y + .5); });
      if (this.titles) for (const t of this.titles) { c.globalAlpha = 1; const N = this.nodes.filter(n => n.group === t.id); if (!N.length) continue; const cy = Math.max(...N.map(n => n.y + n.r)) * s + y + 12, cx = t.cx * s + x; c.textAlign = 'center'; c.textBaseline = 'top'; c.font = `700 20px ${window.FF || 'Montserrat'}`; c.lineWidth = 5; c.strokeStyle = T.halo; c.strokeText(t.title, cx, cy); c.fillStyle = T.ink; c.fillText(t.title, cx, cy); c.font = `500 12px ${window.FF || 'Montserrat'}`; c.strokeText(t.sub, cx, cy + 25); c.fillStyle = T.sub; c.fillText(t.sub, cx, cy + 25); }
      c.globalAlpha = 1;
    }
    label(txt, x, y, T, strong, put) {
      const c = this.cx; c.font = `${strong ? 700 : 600} 12px ${window.FF || 'Montserrat'}`; c.textAlign = 'center'; c.textBaseline = 'top'; let L = [txt];
      if (c.measureText(txt).width > 84 && txt.includes(' ')) { const w = txt.split(' '); let best = 1, d = 1e9; for (let i = 1; i < w.length; i++) { const k = Math.abs(w.slice(0, i).join(' ').length - w.slice(i).join(' ').length); if (k < d) { d = k; best = i; } } L = [w.slice(0, best).join(' '), w.slice(best).join(' ')]; }
      const hw = Math.max(...L.map(l => c.measureText(l).width)) / 2 - 2, B = [x - hw, y, x + hw, y + L.length * 15 - 3]; if (put.some(q => B[0] < q[2] && B[2] > q[0] && B[1] < q[3] && B[3] > q[1])) return; put.push(B);
      c.lineWidth = 4; c.lineJoin = 'round'; c.strokeStyle = T.halo; L.forEach((l, i) => c.strokeText(l, x, y + i * 15)); c.fillStyle = T.ink; L.forEach((l, i) => c.fillText(l, x, y + i * 15));
    }
    hit(px, py) { const X = (px - this.cam.x) / this.cam.s, Y = (py - this.cam.y) / this.cam.s; let b = null, d = 1e9; for (const n of this.nodes) { const k = Math.hypot(n.x - X, n.y - Y) - n.r; if (k < Math.max(8, 14 / this.cam.s) && k < d) { d = k; b = n; } } return b; }
    bind() {
      const el = this.cv; el.style.touchAction = 'none'; const pos = e => { const r = el.getBoundingClientRect(), k = this.w / r.width; return [(e.clientX - r.left) * k, (e.clientY - r.top) * k]; };
      let st = null, timer = 0, lastTap = 0;
      const end = () => { clearTimeout(timer); if (this.held) { this.held = null; this.alpha = Math.max(this.alpha, .25); } };
      el.addEventListener('pointerdown', e => {
        try { el.setPointerCapture(e.pointerId); } catch { } const [x, y] = pos(e); this.ptr.set(e.pointerId, [x, y]); this.goal = null;
        if (this.ptr.size === 2) { const [a, b] = [...this.ptr.values()]; st = { pinch: Math.hypot(a[0] - b[0], a[1] - b[1]), mx: (a[0] + b[0]) / 2, my: (a[1] + b[1]) / 2 }; end(); this.cord = null; return; }
        const n = this.hit(x, y); st = { x, y, lx: x, ly: y, n, moved: false };
        timer = setTimeout(() => { if (!st || st.moved || this.ptr.size > 1) return; st.long = true; navigator.vibrate?.(12); if (n && !n.dot && this.onLink) { this.cord = { from: n, x: n.x, y: n.y, to: null }; this.wake(); } else if (!n) { this.onEmpty?.(); st = null; } }, 380);
      });
      el.addEventListener('pointermove', e => {
        if (!this.ptr.has(e.pointerId) || !st) return; const [x, y] = pos(e); this.ptr.set(e.pointerId, [x, y]);
        if (st.pinch) { const [a, b] = [...this.ptr.values()]; if (!b) return; const d = Math.hypot(a[0] - b[0], a[1] - b[1]), mx = (a[0] + b[0]) / 2, my = (a[1] + b[1]) / 2; this.cam.x += mx - st.mx; this.cam.y += my - st.my; this.zoom(d / st.pinch, mx, my); st.pinch = d; st.mx = mx; st.my = my; return; }
        if (!st.moved && Math.hypot(x - st.x, y - st.y) < 7) return; st.moved = true; clearTimeout(timer); const s = this.cam.s;
        if (this.cord) { this.cord.x = (x - this.cam.x) / s; this.cord.y = (y - this.cam.y) / s; const t = this.hit(x, y); this.cord.to = t && t !== this.cord.from ? t : null; }
        else if (st.n && !st.n.dot) { this.held = st.n; st.n.x = (x - this.cam.x) / s; st.n.y = (y - this.cam.y) / s; this.alpha = Math.max(this.alpha, .3); this.auto = false; }
        else { this.cam.x += x - st.lx; this.cam.y += y - st.ly; this.auto = false; }
        st.lx = x; st.ly = y; this.wake();
      });
      const up = e => {
        this.ptr.delete(e.pointerId); const s = st; clearTimeout(timer); if (s?.pinch) { if (!this.ptr.size) st = null; return; } st = null; end(); if (!s || e.type === 'pointercancel') { this.cord = null; this.wake(); return; }
        if (this.cord) { const { from, to } = this.cord; this.cord = null; this.wake(); if (to) this.onLink(from, to); else if (!s.moved) this.onMenu?.(from); return; }
        if (!s.moved && !s.long) { if (s.n) this.onTap?.(s.n); else { const now = Date.now(); if (now - lastTap < 300) this.zoom(1.6, s.x, s.y); lastTap = now; this.onBlank?.(); } }
      };
      el.addEventListener('pointerup', up); el.addEventListener('pointercancel', up); el.addEventListener('contextmenu', e => e.preventDefault());
      el.addEventListener('wheel', e => { e.preventDefault(); const [x, y] = pos(e); this.zoom(Math.exp(-e.deltaY * .0016), x, y); }, { passive: false });
    }
  }
  window.Graph = Graph;
})();
