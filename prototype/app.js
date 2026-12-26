{
const $ = (q, r = document) => r.querySelector(q), $$ = (q, r = document) => [...r.querySelectorAll(q)], { esc } = MD;
const app = $('#app'), pageEl = $('#page'), PAL = ['#62C3A0', '#46A758', '#3E9BE9', '#7FA8D9', '#C98BB0', '#E5588A', '#E5785A', '#F0A43A', '#E9C46A', '#C9CBD0'];
const IMGS = ['cerejeira', 'outono', 'folhas', 'entardecer', 'serra', 'floresta', 'fuji', 'vale', 'copas', 'pinheiros', 'trigo', 'mar', 'dunas', 'estrada'];
const store = { get: () => { try { return JSON.parse(localStorage.lineable || '{}'); } catch { return {}; } }, set: v => { try { localStorage.lineable = JSON.stringify(v); } catch { } } };
let db = SEED(); db.notes.forEach(n => n.mod = Date.now() - (60 - n.at) * 864e5);
let opts = { home: 'notas', bs: 'peneira', src: 'formatado', em: 'continua', font: 'geist', pp: 'oculta', lc: 'etiqueta', mdoff: [], node: 'retrato', relief: 'relevo', nav: 'botoes', theme: 'dark', banner: 'fundido', open: 'ler', labels: true, layout: 'force', view: 'galeria', nv: 'mosaico', cv: 'capa', detail: false, motion: true, wifi: true, ...store.get() }; if (![3, 4, 5].includes(opts.v)) Object.assign(opts, { nv: 'mosaico', cv: 'capa', home: 'notas' }); if (![4, 5].includes(opts.v)) opts.lc = 'etiqueta'; if (opts.v !== 5) Object.assign(opts, { font: 'geist', v: 5 });
opts.mdoff.forEach(k => MD.off.add(k));
let trial = {}; const O = k => trial[k] ?? opts[k], HM = () => O('home') === 'notas' ? 'grafo' : O('home'), START = () => O('home') === 'notas' ? 'notas' : 'home';
/* A fonte também entra no desenho do grafo, que é canvas. */
const FACE = { montserrat: 'Montserrat', geist: 'Geist', inter: 'Inter', figtree: 'Figtree', jakarta: 'Plus Jakarta Sans', dm: 'DM Sans', instrument: 'Instrument Sans', bricolage: 'Bricolage Grotesque' };
function setFace() { const k = O('font'), d = document.documentElement; if (d.dataset.font === k) return; d.dataset.font = k; window.FF = JSON.stringify(FACE[k]); Promise.all([500, 600, 700].map(w => document.fonts.load(`${w} 16px ${window.FF}`))).then(() => { if (G) { G.sprites = {}; G.wake(); } if (ui.tab === 'notas') render(true); }); }
const ui = { p: 'fluxo', tab: 'home', space: 'asia', last: 'asia', lib: 'tudo', group: '', sel: null, q: '', sub: null, focus: null, exp: new Set(), ph: {} };

/* ---------- ícones ---------- */
const svg = (b, z, v = 256) => `<svg width="${z}" height="${z}" viewBox="0 0 ${v} ${v}" aria-hidden="true">${b || ''}</svg>`;
const I = (n, z = 22) => svg(IC.ui[n], z), F = (n, z = 22) => svg(IC.fill[n] || IC.ui[n], z);
const glyph = (ic, z = 32) => ic.k === 'em' ? svg(IC.em[ic.n], z, 32) : ic.k === 'tx' ? `<span class="big" style="color:${ic.c || 'inherit'}">${esc(ic.n)}</span>` : `<span style="color:${ic.c === '#C9CBD0' ? 'var(--sub)' : ic.c};display:contents">${svg(IC.duo[ic.n], z)}</span>`;
const url = b => `url(img/${b}.jpg)`;
const tile = (x, z = 40) => { const ic = x.icon; if (!ic && x.banner || ic?.k === 'im') return `<span class="tile" style="--z:${z}px;background-image:${url(x.banner || 'copas')}"></span>`; return `<span class="tile" style="--z:${z}px">${ic ? (ic.k === 'tx' ? `<span style="color:${ic.c || 'inherit'}">${esc(ic.n)}</span>` : glyph(ic)) : esc(x.title[0] || '?')}</span>`; };
const cover = (x, extra = '', st = '') => x.banner ? `<span class="im" style="background-image:${url(x.banner)};background-position:50% ${x.fy ?? 50}%;${st}">${extra}</span>` : `<span class="im nb" style="${st}">${glyph(x.icon && x.icon.k !== 'im' ? x.icon : { k: 'tx', n: x.title[0] || '?' })}${extra}</span>`;

/* ---------- modelo ---------- */
const note = id => db.notes.find(n => n.id === id), fold = id => db.folders.find(f => f.id === id), any = id => note(id) || fold(id);
const rootOf = f => { let x = fold(f); while (x?.parent) x = fold(x.parent); return x; };
const accent = f => rootOf(f)?.accent || '#C9CBD0';
const kidsF = id => db.folders.filter(f => f.parent === id), kidsN = id => db.notes.filter(n => n.folder === id);
const deepN = id => [...kidsN(id), ...kidsF(id).flatMap(f => deepN(f.id))];
const outs = n => { const m = new Map(); MD.links(n.md).forEach(k => { const id = ref(k)?.id; if (id && id !== n.id) m.set(id, { id, why: sentence(n.md, k) }); }); n.links.forEach(l => any(l.to) && m.set(l.to, { ...m.get(l.to), id: l.to, label: l.label })); return [...m.values()]; };
const sentence = (md, id) => { const p = md.split(/\n+|(?<=[.!?])\s/).find(x => x.includes('[[' + id)); return p ? MD.plain(p) : ''; };
const ins = n => db.notes.filter(m => m !== n).flatMap(m => outs(m).filter(o => o.id === n.id).map(o => ({ ...o, id: m.id })));
const rep = (f, sp) => { while (f && f.parent !== sp) f = fold(f.parent); return f; };
const inSpace = (id, sp) => { const n = note(id); if (n) { if (n.folder === sp) return n; return rep(fold(n.folder), sp); } const f = fold(id); return f && f.parent === sp ? f : null; };
function graphData(sp) {
  const nodes = [...kidsF(sp), ...kidsN(sp)], refs = new Map(), edges = new Map();
  const E = (a, b, label) => { if (a === b) return; const k = [a, b].sort().join('|'); const o = edges.get(k); edges.set(k, { a, b, label: label || o?.label }); };
  const src = db.notes.filter(n => inSpace(n.id, sp));
  src.forEach(n => outs(n).forEach(o => { const a = inSpace(n.id, sp); let b = inSpace(o.id, sp); if (!b && n.folder === sp && note(o.id)) { b = note(o.id); refs.set(b.id, b); } if (b) E(a.id, b.id, o.label); }));
  const map = x => ({ id: x.id, title: x.title, kind: x.type === 'sub' ? 'sub' : x.type === 'static' ? 'static' : 'note', banner: x.banner, icon: x.icon?.k === 'im' ? null : x.icon, mini: x.type === 'sub' ? mini(x.id) : null, ref: refs.has(x.id) });
  return { nodes: [...nodes, ...refs.values()].map(map), edges: [...edges.values()], rails: db.lines.filter(l => l.nodes.some(i => inSpace(i, sp))).map(l => ({ ...l, nodes: l.nodes.map(i => inSpace(i, sp)?.id).filter(Boolean) })) };
}
const mini = id => { const N = kidsN(id).slice(0, 6), ix = N.map(n => n.id); return { n: ix, e: N.flatMap((n, i) => outs(n).map(o => [i, ix.indexOf(o.id)]).filter(e => e[1] >= 0)) }; };
function universe() {
  const C = [[-150, -240], [150, -110], [-140, 90], [150, 210], [-140, 420], [150, 540]], nodes = [], edges = [], titles = [];
  db.folders.filter(f => f.type === 'space').forEach((s, i) => { const [cx, cy] = C[i % 6], g = graphData(s.id); titles.push({ id: s.id, title: s.title, sub: plural(deepN(s.id).length, 'nota'), cx, cy, color: s.accent }); g.nodes.filter(n => !n.ref).forEach(n => nodes.push({ ...n, id: s.id + ':' + n.id, dot: true, group: s.id, cx, cy, color: s.accent })); g.edges.forEach(e => edges.push({ a: s.id + ':' + e.a, b: s.id + ':' + e.b })); });
  return { nodes, edges, titles };
}
const plural = (n, w) => `${n} ${w}${n === 1 ? '' : 's'}`;
const fdate = d => d ? new Date(d + 'T12:00').toLocaleDateString('pt-BR', { day: 'numeric', month: 'short', year: 'numeric' }).replace(/ de /g, ' ').replace('.', '') : '';
const prop = id => db.props.find(p => p.id === id), PT = { select: ['Seleção', 'circle-half'], multi: ['Várias opções', 'tag'], date: ['Data', 'calendar-blank'], number: ['Número', 'hash'], text: ['Texto', 'text-aa'], check: ['Sim ou não', 'check-square'], rating: ['Avaliação', 'star'], url: ['Endereço', 'link-simple'] };
const used = p => db.notes.filter(n => !pnil(n.props[p]));
const values = p => { const m = new Map(); (prop(p)?.opts || []).forEach(o => m.set(o[0], 0)); used(p).forEach(n => [n.props[p]].flat().forEach(v => m.set(v, (m.get(v) || 0) + 1))); return [...m]; };
const ocol = (p, v) => prop(p)?.opts?.find(o => o[0] === v)?.[1];
const pnil = v => v == null || v === '' || (Array.isArray(v) && !v.length);
const ptxt = (p, v) => { const t = prop(p)?.type; if (t === 'date') return fdate(v); if (t === 'number') return Number(v).toLocaleString('pt-BR'); if (t === 'check') return v ? 'Sim' : 'Não'; if (t === 'rating') return `<span class="stars" aria-label="${v} de 5">${[1, 2, 3, 4, 5].map(i => `<span class="${i <= v ? '' : 'off'}">${F('star', 16)}</span>`).join('')}</span>`; return esc(v); };
/* Todo valor usa a mesma caixa. Só a cor muda: opção tem cor, o resto é neutro. */
const pv = (p, v) => pnil(v) ? '<span class="tag nil">Vazio</span>' : prop(p)?.type === 'select' ? `<span class="tag c" style="--c:${ocol(p, v) || '#8E9AAB'}">${esc(v)}</span>` : prop(p)?.type === 'multi' ? [v].flat().map(x => `<span class="tag">${esc(x)}</span>`).join('') : `<span class="tag">${ptxt(p, v)}</span>`;
const slug = t => { const b = t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'nota'; let s = b, i = 2; while (any(s)) s = b + '-' + i++; return s; };

/* ---------- aviso com desfazer ---------- */
let toastT, undoDb;
function toast(msg, undo, label, fn) { const t = $('#toast'); t.innerHTML = `<span>${esc(msg)}</span>${undo ? '<button data-a="undo">Desfazer</button>' : fn ? `<button id="tfn">${label}</button>` : ''}`; if (fn) $('#tfn').onclick = () => { t.classList.remove('on'); fn(); }; t.classList.add('on'); clearTimeout(toastT); toastT = setTimeout(() => t.classList.remove('on'), 4200); }
function change(msg, fn) { undoDb = JSON.stringify(db); fn(); refresh(); if (msg) toast(msg, true); }

/* ---------- painéis ---------- */
const sheets = []; const wide = () => app.clientWidth >= 720;
class Sheet {
  constructor(kind, html, o = {}) {
    /* Um painel nunca fica sobre outro, nem abre popup. */
    if (kind === 'menu' && !(this instanceof Pop)) closeMenus();
    Object.assign(this, { kind, o, at: 'half', born: Date.now() }); const e = this.el = document.createElement('div'); e.className = 'sheet ' + (kind === 'doc' ? 'doc' : 'menu ' + (o.tall ? 'tall' : '')); e.setAttribute('role', 'dialog'); e.innerHTML = html; $('#sheets').append(e); sheets.push(this); this.drag(); this.restack();
    e.getBoundingClientRect(); this.go(o.at || 'half');
  }
  restack() { sheets.forEach((s, i) => { s.el.style.zIndex = s.kind === 'doc' && wide() ? 12 : 22 + i * 2; }); const top = sheets.filter(s => s.kind !== 'doc').pop(); const sc = $('#scrim'); sc.classList.toggle('on', !!top); sc.classList.toggle('clear', top instanceof Pop); sc.style.zIndex = top ? +top.el.style.zIndex - 1 : 20; }
  y(at = this.at) { return this.kind === 'doc' && !wide() ? at === 'full' ? 0 : Math.round(app.clientHeight * .4) : 0; }
  go(at) { this.at = at; this.el.classList.toggle('full', at === 'full'); this.el.style.transform = this.kind === 'doc' && wide() ? 'none' : `translateY(${this.y()}px)`; if (at === 'half' && !wide()) { const b = $('.sb', this.el); if (b && this.kind === 'doc') b.scrollTop = 0; } this.o.onAt?.(at); chrome(); }
  close(silent) { const i = sheets.indexOf(this); if (i < 0) return; sheets.splice(i, 1); this.el.style.transform = this.kind === 'doc' && wide() ? '' : 'translateY(105%)'; this.el.style.pointerEvents = 'none'; setTimeout(() => this.el.remove(), 350); this.restack(); if (!silent) this.o.onClose?.(); $$('[id]', this.el).forEach(e => e.removeAttribute('id')); /* quem sai não responde pelo nome de quem entra */ chrome(); }
  drag() {
    const e = this.el; let s = null;
    const can = t => { if (this.kind === 'doc' && wide()) return false; if (t.closest('.grab')) return true; if (t.closest('input,textarea,.chips,.shelf,.tb,.fmt')) return false; if (this.kind === 'doc' && this.at === 'half') return true; return $('.sb', e)?.scrollTop <= 0 && !!t.closest('.sb,.sh,.dbar') ? 'down' : !!t.closest('.dbar'); };
    const start = (x, y, t) => { const c = can(t); if (c) s = { x, y, c, on: false, t: Date.now(), dy: 0 }; };
    const move = (x, y, ev) => { if (!s) return; const dy = y - s.y; if (!s.on) { if (Math.abs(dy) < 7) return; if (Math.abs(x - s.x) > Math.abs(dy) || (s.c === 'down' && dy < 0)) { s = null; return; } s.on = true; e.classList.add('drag'); } if (ev.cancelable) ev.preventDefault(); s.dy = dy; e.style.transform = `translateY(${Math.max(this.kind === 'doc' ? 0 : -8, this.y() + dy)}px)`; };
    const end = () => { if (!s) return; const q = s; s = null; if (!q.on) return; e.classList.remove('drag'); this.moved = Date.now(); const v = q.dy / Math.max(40, Date.now() - q.t); if (this.kind === 'doc') { if (this.at === 'half') q.dy < -60 || v < -.5 ? this.go('full') : q.dy > 90 || v > .5 ? this.close() : this.go('half'); else q.dy > app.clientHeight * .55 ? this.close() : q.dy > 80 || v > .5 ? this.go('half') : this.go('full'); } else q.dy > 90 || v > .5 ? this.close() : this.go('half'); };
    e.addEventListener('touchstart', v => v.touches.length === 1 && start(v.touches[0].clientX, v.touches[0].clientY, v.target), { passive: true });
    e.addEventListener('touchmove', v => move(v.touches[0].clientX, v.touches[0].clientY, v), { passive: false }); e.addEventListener('touchend', end); e.addEventListener('touchcancel', end);
    e.addEventListener('mousedown', v => { start(v.clientX, v.clientY, v.target); if (!s) return; const m = a => move(a.clientX, a.clientY, a), u = () => { end(); removeEventListener('mousemove', m); removeEventListener('mouseup', u); }; addEventListener('mousemove', m); addEventListener('mouseup', u); });
    e.addEventListener('click', v => { if (Date.now() - (this.moved || 0) < 60) { v.stopPropagation(); v.preventDefault(); } }, true);
    e.addEventListener('wheel', v => { if (this.kind === 'doc' && this.at === 'half' && !wide() && v.deltaY > 8) this.go('full'); }, { passive: true });
  }
}
/* Popup: nasce ao lado do que foi tocado e deixa a tela visível. Um passo a mais troca o conteúdo ali mesmo, com volta. */
let tapR = null;
class Pop extends Sheet {
  constructor(html, o = {}) { const p = top() instanceof Pop ? top() : null; if (!p) closeMenus(); super('menu', (p ? `<div class="pb"><button class="ib" data-back aria-label="Voltar">${I('caret-left', 20)}</button><span class="t el">${esc(o.title || '')}</span></div>` : '') + html, { ...o, prev: p, key: p ? p.o.key : o.key, rect: p ? p.o.rect : o.rect || tapR }); }
  drag() {}
  go() {
    if (this.on) return this.place(); this.on = 1; const p = this.o.prev, e = this.el; e.className = 'pop ' + (this.o.cls || ''); e.style.transform = '';
    if (p) { e.style.minWidth = p.el.offsetWidth + 'px'; p.el.hidden = true; this.r = p.r; e.classList.add('still'); }
    this.place(); this.rs = () => { this.over = null; this.place(); }; addEventListener('resize', this.rs); e.addEventListener('click', v => { if (v.target.closest('[data-back]')) { v.stopPropagation(); this.close(); } }); chrome();
  }
  place() {
    const e = this.el; if (e.hidden) return; const A0 = app.getBoundingClientRect(), k = A0.width / app.offsetWidth || 1, a = this.o.key ? $$(`[data-a="${CSS.escape(this.o.key)}"]`, app).filter(x => x.closest('.pop') !== e && x.offsetParent).pop() : null, q = a?.getBoundingClientRect() || (this.r ? null : this.o.rect);
    if (q) this.r = { l: (q.left - A0.left) / k, t: (q.top - A0.top) / k, b: (q.bottom - A0.top) / k };
    e.style.maxHeight = 'none'; const H = app.clientHeight, W = e.offsetWidth, h = e.scrollHeight, lo = 32, hi = H - (parseFloat(getComputedStyle(app).getPropertyValue('--nv')) || 0) - 8, R = this.r;
    if (!R) { e.style.left = (app.clientWidth - W) / 2 + 'px'; e.style.top = Math.max(lo, (H - h) / 2) + 'px'; e.style.maxHeight = hi - lo + 'px'; return; }
    const down = hi - R.b, up = R.t - lo, need = this.o.full ? h : Math.min(h, 220), over = this.over ??= need > down && up > down, mx = Math.max(Math.min(over ? up : down, this.o.full ? 999 : 320), 200);
    this.x ??= Math.max(16, Math.min(R.l, app.clientWidth - W - 16)); e.style.left = this.x + 'px'; e.style.maxHeight = mx + 'px'; e.style.top = Math.round(Math.max(lo, over ? R.t - Math.min(h, mx) : Math.min(R.b, hi - Math.min(h, mx)))) + 'px'; e.classList.toggle('up', over);
  }
  close(silent) {
    const i = sheets.indexOf(this), p = this.o.prev; if (i < 0) return; sheets.splice(i, 1); removeEventListener('resize', this.rs);
    if (p && sheets.includes(p) && !Pop.bulk) { this.el.remove(); p.el.hidden = false; p.el.classList.add('still'); p.draw?.(); p.place(); } else { this.el.classList.add('bye'); setTimeout(() => this.el.remove(), 120); }
    this.restack(); if (!silent) this.o.onClose?.(); chrome();
  }
}
const pi = (a, ic, t, o = {}) => `<button class="pi ${o.red ? 'red' : ''}" ${a}>${ic ? I(ic, 20) : ''}<span class="el">${t}</span>${o.s ? `<span class="s">${o.s}</span>` : ''}</button>`;
/* Lista de escolha é popup. Painel só para o que pede imagem ou espaço para digitar. */
const menu = (title, body, o = {}) => !(o.tall || o.foot || o.sheet) ? new Pop(body, { full: 1, ...o, title }) : new Sheet('menu', `<div class="grab"></div><div class="sb">${title ? `<div class="sh"><h2 class="h2">${esc(title)}</h2>${o.act || ''}</div>` : ''}${body}</div>${o.foot ? `<div class="sf">${o.foot}</div>` : ''}`, o);
const top = () => sheets[sheets.length - 1], closeMenus = () => { Pop.bulk = 1; sheets.filter(s => s.kind !== 'doc').reverse().forEach(s => s.close()); Pop.bulk = 0; };
const doc = () => sheets.find(s => s.kind === 'doc');
const reopen = (fn) => { if (top() instanceof Pop) { const t = top(), x = t.x, o = t.over; t.close(true); t.el.remove(); const s = fn(); s.el.classList.add('still'); s.x = x; s.over = o; s.place(); return s; } const t = top(); t.close(true); t.el.remove(); const s = fn(); s.el.style.transition = 'none'; s.go('half'); s.el.getBoundingClientRect(); s.el.style.transition = ''; return s; };
const item = (ic, t, a, o = {}) => `<button class="mi ${o.red ? 'red' : ''}" data-a="${a}">${I(ic)}<span>${esc(t)}</span>${o.s ? `<span class="s">${o.s}</span>` : ''}</button>`;

/* ---------- moldura do app ---------- */
function chrome() {
  app.dataset.nav = opts.nav; app.classList.toggle('dw', !!doc() && wide()); document.documentElement.dataset.app = opts.theme; setFace();
  $('#sbar').innerHTML = '<span>9:41</span><span><i></i></span>'; const d = doc();
  $('#sbar').classList.toggle('over', !!(d && d.at === 'full' && !wide() && !d.el.classList.contains('nob') && !d.el.classList.contains('solid')) || (ui.tab === 'home' && HM() === 'retomar' && !ui.space && !d && opts.theme === 'dark'));
  $('#nbar').innerHTML = `<button data-a="back" aria-label="Voltar">${I('triangle', 16).replace('<svg', '<svg style="transform:rotate(-90deg)"')}</button><button data-a="homekey" aria-label="Início">${I('circle', 16)}</button><button data-a="recent" aria-label="Recentes">${I('square', 16)}</button>`;
  app.style.setProperty('--ac', accent(d?.n?.folder || ui.space || ui.last));
}
function dock() {
  const e = $('#dock');
  if (ui.sel) { const n = ui.sel.size, d = n ? '' : 'disabled'; e.className = 'dock sel'; e.innerHTML = [['squares-four', 'Cartão', 'batchcard'], ['sliders-horizontal', 'Editar', 'batchprop'], ['link', 'Ligar', 'batchlink'], ['path', 'Line', 'batchline'], ['folder', 'Mover', 'batchmove'], ['trash', 'Lixeira', 'batchdel']].map(([i, t, a]) => `<button data-a="${a}" ${d}>${I(i)}${t}</button>`).join(''); return; }
  const H = [['tab:ajustes', 'gear-six', 'Ajustes', 'ajustes'], ['tab:buscar', 'magnifying-glass', 'Buscar', 'buscar'], ['tab:home', 'graph', 'Grafo', 'home'], ['tab:notas', 'notebook', 'Notas', 'notas'], ['create', 'note-pencil', 'Criar']], o = !!ui.fab;
  if (!$('.fab', e)) e.innerHTML = `<div class="fbs">${H.map(([a, i, t], k) => `<button class="fb" data-a="${a}" style="--i:${k}"><span>${t}</span><i>${I(i, 24)}</i></button>`).join('')}</div><button class="fab" data-a="fab"></button>`;
  e.className = 'dock' + (o ? ' open' : ''); $$('.fb', e).forEach((b, k) => b.setAttribute('aria-current', H[k][3] === ui.tab)); const f = $('.fab', e); f.innerHTML = I(o ? 'x' : 'list', 26); f.setAttribute('aria-label', o ? 'Fechar opções' : 'Opções'); f.setAttribute('aria-expanded', o);
}

/* ---------- grafo ---------- */
let G = null, gKey = '', small = [];
const ge = $('#graph');
function graphScreen() {
  const uni = !ui.space, key = uni ? '*' : ui.space, fresh = key !== gKey || !G;
  if (!$('.g', ge)) ge.innerHTML = '<div class="g"></div><div id="gov"></div>';
  const o = { accent: accent(ui.space), style: O('node'), relief: O('relief'), layout: uni ? 'force' : opts.layout, labels: opts.labels };
  if (fresh) { G?.destroy(); $('.g', ge).innerHTML = '<canvas aria-label="Grafo do espaço"></canvas>'; G = new Graph($('canvas', ge), { ...o, onTap: tapNode, onLink: (a, b) => linkNow(a.id, b.id), onMenu: n => nodeMenu(n.id), onEmpty: () => ui.space && A.create(), onBlank: blank }); gKey = key; }
  Object.assign(G, o); G.pad = { t: uni ? 90 : 84, b: 118, l: 0, r: doc() && wide() ? 440 : 0 }; const d = uni ? universe() : graphData(ui.space); G.titles = d.titles; G.focus = ui.focus; G.set(d, !fresh); overlay();
}
function overlay() {
  const e = $('#gov'); if (!e) return; const s = fold(ui.space);
  if (!s) { e.innerHTML = `<div class="gtop"><h1 class="h1" style="padding:8px 12px">Espaços</h1><span class="sp"></span><button class="ib" data-a="newspace" aria-label="Novo espaço">${I('plus')}</button></div>`; return; }
  const up = s.parent || HM() !== 'grafo', L = db.lines.filter(l => l.nodes.some(i => inSpace(i, s.id))), f = L.find(l => l.id === ui.focus);
  e.innerHTML = `<div class="gtop">${up ? `<button class="ib" data-a="up" aria-label="Voltar">${I('caret-left')}</button>` : ''}<button class="sw" data-a="spaces">${tile(s, 34)}<span class="h1 el">${esc(s.title)}</span>${I('caret-down', 16)}</button><span class="sp"></span><button class="ib" data-a="gview" aria-label="Ajustar grafo">${I('sliders-horizontal')}</button></div>
  <button class="ib gfit" data-a="fit" aria-label="Enquadrar tudo">${I('frame-corners')}</button>
  <div class="gbot">${f ? `<div class="foc"><span class="dot" style="background:${f.color};width:14px;height:14px"></span><span style="flex:1"><span class="t el" style="display:block">${esc(f.title)}</span><span class="s">${plural(f.nodes.length, 'nota')}</span></span><button class="chip on" data-a="line:${f.id}">Sequência</button><button class="ib" data-a="focus:" aria-label="Sair do foco">${I('x')}</button></div>`
    : `<div class="chips">${L.map(l => `<button class="chip" data-a="focus:${l.id}"><i class="dot" style="background:${l.color}"></i>${esc(l.title)}</button>`).join('')}<button class="chip" data-a="newline">${I('plus', 16)}Line</button></div>`}</div>`;
}
const blank = () => { if (doc() && !wide()) doc().close(); };
function tapNode(n) { if (n.group) return enter(n.group); G.sel = n.id; G.wake(); fold(n.id) ? openFolder(n.id) : openNote(n.id); }
function enter(id) { if (G && !ui.space && gKey === '*') { const N = G.nodes.filter(n => n.group === id); if (N.length) { const c = { x: N.reduce((a, n) => a + n.x, 0) / N.length, y: N.reduce((a, n) => a + n.y, 0) / N.length }; G.center(c, 2.2); G.after = () => show(id); return; } } show(id); }
function show(id) { doc()?.close(); closeMenus(); ui.tab = 'home'; ui.space = id; if (!fold(id).parent) ui.last = id; ui.focus = null; render(); }
let camB = null;
function focusNode(id) { if (!G || ui.tab !== 'home' || !G.ix[id]) return; if (!camB) camB = { k: gKey, c: { ...G.cam } }; G.sel = id; G.pad.b = wide() ? 120 : app.clientHeight * .6; G.pad.r = wide() ? 440 : 0; G.center(G.ix[id]); }
function unfocus() { if (!G) return; G.sel = null; G.pad.b = 118; G.pad.r = 0; if (camB?.k === gKey && ui.tab === 'home') { G.goal = camB.c; } camB = null; G.wake(); }
const linkNow = (a, b, label) => { const s = note(a) ? a : b, t = s === a ? b : a; if (!note(s)) return toast('Ligue a partir de uma nota.'); if (outs(note(s)).some(o => o.id === t) || (note(t) && outs(note(t)).some(o => o.id === s))) return toast('Essas notas já estão ligadas.'); change(`${any(a).title} ligada a ${any(b).title}`, () => note(s).links.push({ to: t, label })); };

/* ---------- nota ---------- */
let ed = null, LK = null;
const ref = id => any(id) || db.notes.find(n => norm(n.title) === norm(id)) || db.folders.find(f => norm(f.title) === norm(id));
/* ---------- ligações dentro do texto ----------
   Redondo é nó do seu grafo, com o aro na cor do espaço. Quadrado vem de fora, com o ícone do site ou do arquivo. */
const SITE = { 'github.com': ['GitHub', 'github'], 'youtube.com': ['YouTube', 'youtube'], 'youtu.be': ['YouTube', 'youtube'], 'figma.com': ['Figma', 'figma'], 'maps.google.com': ['Google Maps', 'maps'], 'maps.app.goo.gl': ['Google Maps', 'maps'], 'drive.google.com': ['Google Drive', 'drive'], 'docs.google.com': ['Google Docs', 'drive'], 'google.com': ['Google', 'google'], 'notion.so': ['Notion', 'notion'], 'open.spotify.com': ['Spotify', 'spotify'], 'atlassian.net': ['Jira', 'jira'], 'trello.com': ['Trello', 'trello'], 'stackoverflow.com': ['Stack Overflow', 'stack'], 'reddit.com': ['Reddit', 'reddit'], 'wikipedia.org': ['Wikipédia', 'W'], 'flutter.dev': ['Flutter', 'F'] };
const FILE = { pdf: ['file-pdf', '#E5675A'], xls: ['file-xls', '#46A758'], xlsx: ['file-xls', '#46A758'], csv: ['file-xls', '#46A758'], doc: ['file-doc', '#3E9BE9'], docx: ['file-doc', '#3E9BE9'], zip: ['file-zip', '#E6A65C'], png: ['file-image', '#C98BB0'], jpg: ['file-image', '#C98BB0'], jpeg: ['file-image', '#C98BB0'], webp: ['file-image', '#C98BB0'] };
const cap = s => s && s[0].toUpperCase() + s.slice(1);
/* No app, título, descrição e ícone vêm da página. Aqui saem do endereço ou do exemplo em data.js. */
function web(u) {
  if (/^mailto:/i.test(u)) return { u, name: 'E-mail', t: u.slice(7), ic: ['envelope-simple', '#7FA8D9'] }; if (/^tel:/i.test(u)) return { u, name: 'Telefone', t: u.slice(4), ic: ['phone', '#62C3A0'] };
  if (!/^https?:\/\//i.test(u)) { const f = decodeURI(u.split('/').pop()), x = f.split('.').pop().toLowerCase(); return { u, file: 1, name: f.includes('.') ? x.toUpperCase() : 'Arquivo', t: f, ic: FILE[x] || ['file-text', '#8E9AAB'] }; }
  let U; try { U = new URL(u); } catch { return { u, name: u, t: u, ic: ['globe-simple', '#8E9AAB'] }; }
  const h = U.hostname.replace(/^www\./, ''), k = Object.keys(SITE).find(s => h === s || h.endsWith('.' + s)), m = db.web?.[u] || {}, P = U.pathname.split('/').filter(Boolean); let last = P[P.length - 1] || ''; try { last = decodeURIComponent(last); } catch { }
  const name = SITE[k]?.[0] || cap(h.split('.').slice(0, -1).pop() || h || 'Site'), t = m.t || (k === 'github.com' && P[1] ? P.slice(0, 2).join('/') : cap(last.replace(/\.\w+$/, '').replace(/[-_]+/g, ' ')) || name); return { u, h, name, t, d: m.d, logo: SITE[k]?.[1] };
}
const fav = (w, z) => { const b = IC.site[w.logo]; if (w.ic) return `<span class="fv" style="--z:${z}px;background:color-mix(in srgb,${w.ic[1]} 22%,var(--s1));color:${w.ic[1]}">${F(w.ic[0], z * .72)}</span>`; if (b) return `<span class="fv lg" style="--z:${z}px"><svg viewBox="0 0 ${b[0]} ${b[1]}" aria-hidden="true">${b[2]}</svg></span>`; let c = 0; for (const x of w.h) c = (c * 31 + x.charCodeAt(0)) % 360; return `<span class="fv" style="--z:${z}px;${w.logo ? 'background:#F1F2F4;color:#17191C;font-family:Georgia,serif' : `background:hsl(${c} 42% 42%);color:#fff`}">${w.logo || esc(w.name[0])}</span>`; };
const nico = (x, z) => { const im = !x.icon || x.icon.k === 'im', c = accent(x.type === 'space' ? x.id : x.folder || x.parent); return `<span class="no ${x.type ? 'fo' : ''}" style="--z:${z}px;--c:${c};${im && x.banner ? `background-image:${url(x.banner)}` : ''}">${im && x.banner ? '' : im ? esc(x.title[0] || '?') : x.icon.k === 'tx' ? `<b style="color:${x.icon.c || 'inherit'}">${esc(x.icon.n)}</b>` : glyph(x.icon)}</span>`; };
const stag = n => n.props?.status ? `<span class="lst" style="--c:${ocol('status', n.props.status) || '#8E9AAB'}">${esc(n.props.status)}</span>` : '';
const LNK = {
  note(id, t, raw, sec) { const x = ref(id), m = `data-md="${esc(raw)}" contenteditable="false" role="link" tabindex="0"`; if (!x) return `<span class="lc miss" ${m} data-a="mk:${esc(encodeURIComponent(id))}">${I('plus', 16)}<span>${esc(t || id)}</span></span>`; return `<span class="lc nd" ${m} data-a="go:${x.id}:${esc(encodeURIComponent(sec || ''))}">${nico(x, 16)}<span>${esc(t || x.title)}${sec ? `<em>${esc(sec)}</em>` : ''}</span>${stag(x)}</span>`; },
  web(u, t, raw) { const m = `data-md="${esc(raw)}" contenteditable="false"`; if (u[0] === '#') return `<span class="lc" ${m} role="link" tabindex="0" data-a="sec:${esc(encodeURIComponent(u.slice(1)))}">${I('hash', 16)}<span>${esc(t || u.slice(1))}</span></span>`; const w = web(u), safe = /^(https?|mailto|tel):/i.test(u); return `<a class="lc ex" ${m} ${safe ? `href="${esc(u)}" target="_blank" rel="noopener noreferrer"` : 'role="link" tabindex="0" data-a="say:No app, isso abre o arquivo"'}>${fav(w, 16)}<span>${esc(t || w.t)}</span>${t || w.t === w.name || w.file ? '' : `<small>${esc(w.name)}</small>`}</a>`; },
  fn: (id, raw) => `<sup class="fr" contenteditable="false" data-md="${esc(raw)}"><button data-a="fnt:${esc(id)}" aria-label="Nota de rodapé ${esc(id)}">${esc(id)}</button></sup>`,
  tag: (t, raw) => `<span class="ht" contenteditable="false" data-md="${esc(raw)}" data-a="tagq:${esc(t)}" role="link" tabindex="0">${esc(raw)}</span>`,
};
const inl = s => MD.inline(s, LNK);
/* Cartão grande: nota com banner, ou site. */
function bigCard(id, raw) {
  if (/:\/\//.test(id)) { const w = web(id); return `<a class="emb wb" href="${esc(id)}" target="_blank" rel="noopener noreferrer" contenteditable="false">${fav(w, 46)}<span><span class="t c2">${esc(w.t)}</span>${w.d ? `<span class="s c2">${esc(w.d)}</span>` : ''}<span class="ft">${esc(w.h || w.name)}</span></span></a>`; }
  const x = ref(id.split('#')[0]); if (!x) return `<button class="emb wb" data-a="mk:${esc(encodeURIComponent(id))}"><span class="fv" style="--z:46px;background:var(--s2)">${I('plus', 22)}</span><span><span class="t">${esc(id)}</span><span class="s">Ainda não existe. Toque para criar.</span></span></button>`;
  const sp = rootOf(x.type ? x.id : x.folder), k = x.type ? plural(deepN(x.id).length, 'nota') : outs(x).length + ins(x).length ? (c => `${c} ${c === 1 ? 'ligação' : 'ligações'}`)(new Set([...outs(x), ...ins(x)].map(o => o.id)).size) : '';
  return `<button class="emb" data-a="go:${x.id}">${x.banner ? `<span class="im" style="background-image:${url(x.banner)};background-position:50% ${x.fy ?? 50}%"></span>` : ''}<span class="bd ${x.banner ? '' : 'nb'}">${nico(x, 48)}<span class="t c2">${esc(x.title)}</span>${x.desc || x.about ? `<span class="s c2">${esc(x.desc || x.about)}</span>` : ''}<span class="ft">${stag(x)}<span>${esc([sp && sp.id !== x.id ? sp.title : '', k].filter(Boolean).join(', '))}</span></span></span></button>`;
}
const KD = { nota: ['Nota', 'info', '#7FA8D9'], dica: ['Dica', 'lightbulb', '#62C3A0'], atencao: ['Atenção', 'warning', '#E9B44C'], perigo: ['Perigo', 'warning-octagon', '#F07A73'], pergunta: ['Pergunta', 'question', '#C98BB0'], feito: ['Feito', 'check-circle', '#46A758'], exemplo: ['Exemplo', 'flask', '#E6A65C'] };
const TS = { ' ': ['A fazer', ''], '/': ['Fazendo', 'circle-half'], x: ['Feita', 'check'], '!': ['Importante', 'warning'], '-': ['Cancelada', 'minus'] };
const KW = { '': [], dart: 'abstract async await bool class const dynamic double else enum extends false final for if import in int late new null return static String super switch this true var void while with List Map Widget', js: 'async await class const else export extends false for from function if import in let new null of return static switch this true undefined var while', python: 'and as async await class def elif else False for from if import in is lambda None not or pass return True while with', json: 'true false null', bash: 'cd echo export fi for if then sudo done do' };
KW.javascript = KW.typescript = KW.ts = KW.js; KW.py = KW.python; KW.sh = KW.bash;
const code = (x, l) => { const K = new Set(String(KW[(l || '').toLowerCase()] || '').split(' ')), py = /^(py|python|sh|bash|yaml)$/i.test(l || ''); return KW[(l || '').toLowerCase()] ? x.replace(/(\/\/.*|\/\*[\s\S]*?\*\/)|(#.*)|('(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"|`[^`]*`)|\b(\d+(?:\.\d+)?)\b|([A-Za-z_]\w*)|([^])/g, (m, c, h, s, n, w) => c && !py ? `<i class="cc">${esc(c)}</i>` : h && py ? `<i class="cc">${esc(h)}</i>` : s ? `<i class="cs">${esc(s)}</i>` : n ? `<i class="cn">${n}</i>` : w && K.has(w) ? `<i class="ck1">${w}</i>` : esc(m)) : esc(x); };
function block(b, i, k) {
  const c = `class="blk b-${b.t} ${b.t === 'todo' ? { x: 'done', '-': 'cut', '!': 'imp', '/': 'doing' }[b.s] || '' : ''}" data-i="${i}" ${b.lv ? `style="margin-inline-start:${b.lv * 24}px"` : ''}`, tx = (x, el = 'div') => `<${el} class="tx ${x ? '' : 'mt'}">${inl(x)}</${el}>`, e = ed?.mode === 'editar';
  if (/^h\d$/.test(b.t)) return `<${b.t} class="blk b-${b.t} tx ${b.x ? '' : 'mt'}" data-i="${i}">${inl(b.x)}</${b.t}>`;
  switch (b.t) {
    case 'todo': return `<div ${c}><button class="ck" data-a="check:${i}" data-keep role="checkbox" aria-checked="${b.s === 'x' ? 'true' : b.s === '/' ? 'mixed' : 'false'}" aria-label="${(TS[b.s] || TS[' '])[0]}">${TS[b.s]?.[1] ? I(TS[b.s][1], 16) : ''}</button>${tx(b.x)}</div>`;
    case 'ul': return `<div ${c}><i class="bu ${{ '+': 'p', '*': 'o' }[b.m] || ''} l${b.lv || 0}">${b.m === '+' ? I('plus', 16) : ''}</i>${tx(b.x)}</div>`;
    case 'ol': return `<div ${c}><i class="nu">${b.lv === 1 ? String.fromCharCode(96 + ((k - 1) % 26) + 1) : k}</i>${tx(b.x)}</div>`;
    case 'quote': { const L = b.x.split('\n'), a = !(e && ed.act === i) && L.length > 1 && /^(—|--|-) ?\S/.test(L[L.length - 1]) ? L.pop().replace(/^(—|--|-) ?/, '') : ''; return `<div ${c}>${F('quotes', 22)}${tx(L.join('\n'))}${a ? `<div class="qa">${inl(a)}</div>` : ''}</div>`; }
    case 'callout': { const K = KD[MD.kind(b.kind)], L = b.x.split('\n'), on = e && ed.act === i, tt = L.length > 1 || b.f, shut = b.f && !on && !(b.open ?? b.f === '+'); return `<div ${c} style="--c:${K[2]}">${F(K[1], 22)}<div class="cb">${on ? tx(b.x) : tt ? `<${b.f && !e ? `button class="ct" data-a="fold:${i}" aria-expanded="${!shut}"` : 'div class="ct"'}><span class="tx">${inl(L[0] || K[0])}</span>${b.f && !e ? I(shut ? 'caret-down' : 'caret-up', 18) : ''}</${b.f && !e ? 'button' : 'div'}>${shut || L.length < 2 ? '' : tx(L.slice(1).join('\n'))}` : tx(b.x)}</div></div>`; }
    case 'code': return `<div ${c}><div class="cl"><span>${esc(b.lang || 'texto')}</span>${e ? '' : `<button class="ib" data-a="copy:${i}" aria-label="Copiar código">${I('copy', 16)}</button>`}</div><pre>${code(b.x, b.lang)}</pre></div>`;
    case 'hr': return `<div ${c} data-v="${esc(b.v || '---')}"><i></i></div>`;
    case 'img': return `<figure ${c}>${IMGS.includes(b.u) ? `<span class="im" role="img" aria-label="${esc(b.x)}" style="background-image:${url(b.u)}"></span>` : `<span class="im no0">${I('image', 22)}<span class="s">${esc(b.u)}</span></span>`}${b.x || (e && ed.act === i) ? `<figcaption class="tx ${b.x ? '' : 'mt'}">${inl(b.x)}</figcaption>` : ''}</figure>`;
    case 'table': { const T = MD.table(b.x), N = T.al.map((a, j) => a || (T.rows.length > 1 && T.rows.slice(1).every(r => /^[-+]?[\d.,%\s]*$/.test(r[j])) && T.rows.slice(1).some(r => r[j]) ? 'r' : '')), cell = (x, r, j, el) => `<${el} class="tx" data-r="${r}" data-c="${j}" ${N[j] ? `style="text-align:${N[j] === 'r' ? 'end' : 'center'}"` : ''}>${inl(x)}</${el}>`; return `<div ${c}><table><tr>${T.rows[0].map((x, j) => cell(x, 0, j, 'th')).join('')}</tr>${T.rows.slice(1).map((r, y) => `<tr>${r.map((x, j) => cell(x, y + 1, j, 'td')).join('')}</tr>`).join('')}</table></div>`; }
    case 'embed': return `<div ${c}>${bigCard(b.x)}</div>`;
    case 'fn': return `<div ${c} id="fn-${esc(b.id)}"><i>${esc(b.id)}</i>${tx(b.x)}</div>`;
    default: return `<p class="blk b-p tx ${b.x ? '' : 'mt'}" data-i="${i}">${inl(b.x)}</p>`;
  }
}
const blocks = bs => { const N = MD.nums(bs); return bs.map((b, i) => block(b, i, N[i])).join(''); };
const bmode = x => x.banner ? x.bmode || opts.banner : 'nenhum';
/* Propriedades ficam fora da nota. Lista completa no popup; na nota, só se a pessoa pedir, e em linha corrida. */
const who = () => note(sheets.find(s => s.nid)?.nid || ed?.n.id);
const propRows = n => Object.keys(n.props).filter(prop).map(k => `<div class="pr"><button class="pn" data-a="pname:${k}">${I(PT[prop(k).type][1], 16)}<span class="el">${esc(prop(k).name)}</span></button><button class="pw" data-a="prop:${k}">${pv(k, n.props[k])}</button></div>`).join('') + `<button class="more" data-a="addprop">${I('plus', 16)}Adicionar propriedade</button>`;
const pcIn = (k, v) => ['select', 'multi'].includes(prop(k).type) ? pv(k, v) : `<span class="tag"><span class="lb">${esc(prop(k).name)}</span>${pnil(v) ? 'Vazio' : ptxt(k, v)}</span>`;
const propLine = n => Object.keys(n.props).filter(k => prop(k) && !pnil(n.props[k])).map(k => `<button class="pc" data-a="prop:${k}" aria-label="${esc(prop(k).name)}">${pcIn(k, n.props[k])}</button>`).join('');
const propBox = (n, at) => { const L = opts.pp === at ? propLine(n) : ''; return L ? `<div class="props ${at}" id="props">${L}</div>` : ''; };
function propsPop(id) { const s = new Pop('<div class="pp"></div>', { key: doc() ? 'notemenu' : '', full: 1, title: 'Propriedades' }); s.nid = id; s.draw = () => { const n = note(id); if (!n) return s.close(); $('.pp', s.el).innerHTML = propRows(n); s.place(); }; s.el.classList.add('t-pp'); s.x = s.over = null; s.draw(); return s; }
const redraw = () => sheets.forEach(s => s.nid && s.draw());
function noteHTML(n) {
  const e = ed.mode === 'editar', m = bmode(n);
  return `<div class="grab"></div><div class="dbar"><button class="ib" data-a="closedoc" aria-label="Fechar nota">${I('caret-down')}</button><span class="tt el">${esc(n.title)}</span>${e ? `<button class="ib" data-a="mode:ler" aria-label="Concluir">${I('check', 22)}</button>` : O('em') === 'continua' ? '' : `<button class="ib" data-a="mode:editar" aria-label="Editar">${I('pencil-simple', 22)}</button>`}<button class="ib" data-a="notemenu" aria-label="Mais opções">${I('dots-three-vertical')}</button></div>
  <div class="sb"><div class="ban ${m}" style="${n.banner ? `background-image:${url(n.banner)};--fy:${n.fy ?? 50}%` : ''}"></div>
  <div class="dh">${n.icon ? `<button data-a="${e ? 'icon' : 'noop'}" aria-label="Ícone da nota" ${e ? '' : 'tabindex="-1"'}>${tile(n, 52)}</button>` : ''}<h1 class="h1">${e ? `<textarea id="ttl" rows="1" aria-label="Título" placeholder="Título">${esc(n.title)}</textarea>` : esc(n.title)}</h1>${e && (n.desc || ed.dsc) ? `<textarea id="dsc" class="ed dsc" rows="1" aria-label="Descrição" placeholder="Descrição">${esc(n.desc || '')}</textarea>` : n.desc ? `<p class="dsc">${esc(n.desc)}</p>` : ''}</div>
  ${propBox(n, 'topo')}<div class="mdw"><i id="mg"></i><div class="md" id="md"></div></div>${propBox(n, 'fim')}</div>
  ${e ? '<div class="fmt" id="fmt" data-keep hidden></div>' : ''}`;
}
function openNote(id, at) {
  const n = note(id); if (!n) return; n.at = Date.now(); let d = doc(); const was = d?.at; if (d) { d.close(true); d.el.remove(); }
  ed = { n, raw: opts.src === 'tags', mode: opts.open, blocks: MD.parse(n.md), act: -1 }; d = new Sheet('doc', '', { at: at || (was === 'full' ? 'full' : 'half'), onClose: () => { ed = null; unfocus(); if (ui.tab !== 'home') render(); } }); d.n = n; paintNote(); focusNode(id); return d;
}
function paintNote() {
  const d = doc(), n = ed.n, sc = $('.sb', d.el)?.scrollTop || 0; d.el.innerHTML = noteHTML(n); d.el.classList.toggle('edit', ed.mode === 'editar'); d.el.dataset.em = O('em'); d.el.classList.toggle('nob', bmode(n) === 'nenhum' || bmode(n) === 'cartao'); paintMd(); const sb = $('.sb', d.el); sb.scrollTop = sc; const sol = () => { d.el.classList.toggle('solid', sb.scrollTop > (n.banner ? 150 : 30)); chrome(); seat(); }; sb.onscroll = sol; sol();
  const ds = $('#dsc'); if (ds && ds.tagName === 'TEXTAREA') { grow(ds); ds.oninput = () => { n.desc = ds.value.replace(/\n/g, ' '); n.mod = Date.now(); grow(ds); }; ds.onblur = () => refreshBack(); ds.onkeydown = e => { if (e.key === 'Enter') { e.preventDefault(); activate(0); } }; }
  const t = $('#ttl'); if (t) { grow(t); t.oninput = () => { n.title = t.value.replace(/\n/g, ''); n.mod = Date.now(); grow(t); }; t.onblur = () => refreshBack(); t.onkeydown = e => { if (e.key === 'Enter') { e.preventDefault(); activate(0); } }; }
}
const clearSmall = tag => { small = small.filter(g => { if (!tag || g.tag === tag) { g.destroy(); return false; } return true; }); };
const grow = t => { t.style.height = 0; t.style.height = t.scrollHeight + 'px'; };
const save = () => { ed.n.mod = Date.now(); if (!ed.raw) ed.n.md = MD.str(ed.blocks.filter(b => b.x || b.t === 'hr' || b.t === 'img')); };
const CUR = MD.CUR, host = () => { const h = $('#md .blk.act [contenteditable=true],#md .blk.act[contenteditable=true]'); return ed && ed.blocks[ed.act]?.t === 'table' ? $(`#md .act [data-r="${ed.cell?.[0] || 0}"][data-c="${ed.cell?.[1] || 0}"]`) : h; };
const HINT = { p: 'Escreva, ou [[ para ligar', todo: 'Tarefa', quote: 'Citação', callout: 'Destaque', img: 'Legenda', ul: 'Item', ol: 'Item', fn: 'Nota de rodapé' };
function paintMd() {
  const m = $('#md'); if (!m) return; m.classList.remove('has'); m.classList.toggle('src', !!ed.raw && ed.mode === 'editar'); $('#mg').classList.remove('on');
  if (ed.raw && ed.mode === 'editar') { m.innerHTML = `<div class="rw0"><pre aria-hidden="true"></pre><textarea id="raw" spellcheck="false" autocapitalize="sentences" aria-label="Texto com as marcas" placeholder="# Título">${esc(ed.n.md)}</textarea></div>`; const r = $('#raw'), draw = () => { r.previousSibling.innerHTML = MD.hl(r.value) + '\n '; }; draw(); r.oninput = () => { ed.n.mod = Date.now(); ed.n.md = r.value; ed.blocks = MD.parse(r.value); draw(); }; return ctx(); }
  if (ed.mode === 'editar' && !ed.blocks.length) ed.blocks.push({ t: 'p', x: '' });
  m.innerHTML = blocks(ed.blocks) || `<p style="color:var(--faint)">${O('em') === 'continua' ? 'Toque para escrever' : 'Nota vazia'}</p>`;
  if (ed.mode !== 'editar') return; const b = ed.blocks[ed.act], e = b && $(`.blk[data-i="${ed.act}"]`, m); ctx(); if (!e) return; e.classList.add('act'); m.classList.add('has'); seat(); if (['hr', 'embed'].includes(b.t)) return;
  if (b.t === 'code') { const p = $('pre', e); p.outerHTML = `<textarea class="ed" rows="1" spellcheck="false" autocapitalize="off" aria-label="Código">${esc(b.x)}</textarea>`; const t = $('.ed', e); grow(t); t.oninput = () => { b.x = t.value; grow(t); save(); seat(); }; return; }
  (e.matches('.tx') ? [e] : $$('.tx', e)).forEach(h => { h.contentEditable = 'true'; h.classList.add('ed'); h.setAttribute('role', 'textbox'); h.dataset.ph = /^h/.test(b.t) ? 'Título ' + b.t[1] : HINT[b.t] || ''; h.oninput = () => typed(h); h.onkeydown = e => keys(e, h); h.onbeforeinput = e => before(e, h); h.onpaste = e => paste(e, h); if (b.t === 'table') h.onfocus = () => { const c = [+h.dataset.r, +h.dataset.c]; if (String(c) !== String(ed.cell)) { ed.cell = c; ctx(); } }; });
  const cur = $$('.ed', e).concat(e).map(h => { const w = document.createTreeWalker(h, 4); let n; while ((n = w.nextNode())) if (n.nodeValue.includes(CUR)) return n; }).find(Boolean); if (cur) { const o = cur.nodeValue.indexOf(CUR), z = !cur.nodeValue.replace(CUR, ''); cur.nodeValue = cur.nodeValue.replace(CUR, z || (!o && cur.previousSibling) ? '\u200B' : ''); caret(cur, cur.nodeValue[o] === '\u200B' ? o + 1 : o); }
}
const caret = (n, o) => { n.parentElement.closest('[contenteditable=true]')?.focus({ preventScroll: true }); getSelection().collapse(n, o); };
/* at: 'end', 'start', 'cur' (o texto traz a posição) ou [x, y] do toque */
function activate(i, at = 'end') {
  const old = ed.act; if (i !== old) ed.cell = null; ed.act = i; const b = ed.blocks[i];
  if (Array.isArray(at) && b?.t === 'table') { const c = document.elementFromPoint(...at)?.closest('[data-r]'); if (c) ed.cell = [+c.dataset.r, +c.dataset.c]; }
  paintMd(); if (!b) return; if (at === 'cur') { b.x = b.x.split(CUR).join(''); $('#md .act')?.scrollIntoView({ block: 'nearest' }); return; }
  const t = $('#md .act textarea'); if (t) { t.focus({ preventScroll: true }); return; } let h = host(); if (!h) return; h.focus({ preventScroll: true }); const s = getSelection();
  if (Array.isArray(at)) { const r = document.caretRangeFromPoint?.(...at) || (p => p && { startContainer: p.offsetNode, startOffset: p.offset })(document.caretPositionFromPoint?.(...at)); if (r && h.contains(r.startContainer)) { s.collapse(r.startContainer, r.startOffset); return; } }
  s.selectAllChildren(h); at === 'start' ? s.collapseToStart() : s.collapseToEnd(); h.scrollIntoView({ block: 'nearest' });
}
const inside = h => { const s = getSelection(); return h && s.rangeCount && h.contains(s.anchorNode) ? s.getRangeAt(0) : null; };
/* Texto do bloco com CUR no lugar do cursor. */
function mx(h) { const r = inside(h); if (!r) return MD.ser(h) + CUR; const n = document.createTextNode(CUR), q = r.cloneRange(); q.collapse(false); q.insertNode(n); const s = MD.ser(h); n.remove(); return s; }
const part = (h, end) => { const r = inside(h), q = document.createRange(); q.selectNodeContents(h); if (r) end ? q.setStart(r.endContainer, r.endOffset) : q.setEnd(r.startContainer, r.startOffset); else if (end) q.collapse(false); return MD.ser(q.cloneContents()); };
function put(b, x) { if (b.t === 'table') { const T = MD.table(b.x), [r, c] = ed.cell || [0, 0]; T.rows[r][c] = x; b.x = MD.tstr(T); } else b.x = x; }
const redo = (b, x) => { put(b, x); const s = b.x; b.x = s.split(CUR).join(''); save(); b.x = s; activate(ed.act, 'cur'); };
const START0 = [[/^(#{1,6}) $/, m => ({ t: 'h' + m[1].length }), 'titulo'], [/^(?:[-*+] )?\[([ xX/!-]?)\] $/, m => ({ t: 'todo', s: (m[1] || ' ').toLowerCase() }), 'tarefa'], [/^([-*+]) $/, m => ({ t: 'ul', m: m[1] }), 'lista'], [/^(\d+)([.)]) $/, m => ({ t: 'ol', n: +m[1], m: m[2] }), 'numerada'], [/^> $/, () => ({ t: 'quote' }), 'citacao'], [/^\[\^(\S+)\]: $/, m => ({ t: 'fn', id: m[1] }), 'rodape']];
const DONE = [/(?<!\*)\*\*[^*\s](?:[^*]*[^*\s])?\*\*$/, /(?<![*\S])\*[^*\s](?:[^*]*[^*\s])?\*$/, /(?<![\p{L}\d_])__?[^_\s](?:[^_]*[^_\s])?__?$/u, /~~[^~]+~~$/, /==[^=]+==$/, /`[^`]+`$/, /\^[^^\s]+\^$/, /<u>.+<\/u>$/, /<kbd>.+<\/kbd>$/, /\[\[[^\]]+\]\]$/, /\[[^\]]+\]\([^)\s]+\)$/, /https?:\/\/\S+\s$/, /(?:^|\s)#\p{L}[\p{L}\d_-]*\s$/u];
function typed(h) {
  const b = ed.blocks[ed.act]; if (!b) return; const x = MD.ser(h); put(b, x === '\n' ? '' : x); h.classList.toggle('mt', !x.trim()); save(); seat(); const s = getSelection(), tn = s.anchorNode?.nodeType === 3 ? s.anchorNode.nodeValue.slice(0, s.anchorOffset).replace(/\u00A0/g, ' ') : ''; if (!tn) return; const bf = part(h);
  if (/\[\[$/.test(tn)) { const y = mx(h).replace('[[' + CUR, CUR); return linkSheet(r => redo(b, y.replace(CUR, r + CUR)), () => redo(b, y)); }
  if (b.t === 'p') { if (x === '/') { b.x = ''; activate(ed.act); return A.blockmenu(); } if (/^(-{3}|\*{3}|_{3})$/.test(x) && !MD.off.has('divisoria')) { Object.assign(b, { t: 'hr', v: x, x: '' }); ed.blocks.splice(ed.act + 1, 0, { t: 'p', x: '' }); save(); return activate(ed.act + 1); } if (/^```$/.test(x) && !MD.off.has('bloco')) { Object.assign(b, { t: 'code', x: '' }); return activate(ed.act); } for (const [r, f, k] of START0) { const m = !MD.off.has(k) && bf.match(r); if (m) { const rest = mx(h).slice(bf.length); Object.assign(b, { lv: 0 }, f(m)); return redo(b, rest); } } }
  const c = b.t === 'quote' && !MD.off.has('destaque') && bf.match(/^\[!(\p{L}+)\]([-+]?) $/u); if (c) { const rest = mx(h).slice(bf.length); Object.assign(b, { t: 'callout', kind: c[1], f: c[2] }); return redo(b, rest); }
  if (!s.anchorNode.parentElement.closest('code') && DONE.some(r => r.test(tn))) redo(b, mx(h));
}
const newp = (i, b, at) => { ed.blocks.splice(i, 0, b); save(); activate(i, at); };
function before(e, h) {
  if (e.inputType !== 'insertParagraph') return; e.preventDefault(); const b = ed.blocks[ed.act], r = inside(h); if (r && !r.collapsed) r.deleteContents(); const a = part(h), z = part(h, 1), L = MD.LIST[b.t];
  if (b.t === 'table') { const T = MD.table(b.x), [y, c] = ed.cell || [0, 0]; if (y + 1 >= T.rows.length) { T.rows.push(T.al.map(() => '')); b.x = MD.tstr(T); save(); } ed.cell = [y + 1, c]; return activate(ed.act); }
  if (L && !(a + z).trim()) { if (b.lv) b.lv--; else { ed.blocks[ed.act] = { t: 'p', x: '' }; } save(); return activate(ed.act); }
  if ((b.t === 'quote' || b.t === 'callout') && a && !a.endsWith('\n')) return redo(b, a + '\n' + CUR + z);
  b.x = a.replace(/\n$/, ''); newp(ed.act + 1, L ? { t: b.t, x: z, lv: b.lv, m: b.m, ...(b.t === 'todo' ? { s: ' ' } : {}) } : { t: 'p', x: z }, 'start');
}
function keys(e, h) {
  const b = ed.blocks[ed.act], L = MD.LIST[b.t]; if (e.key === 'Tab') { if (b.t === 'table') { e.preventDefault(); const T = MD.table(b.x), w = T.al.length, k = (ed.cell[0] * w + ed.cell[1]) + (e.shiftKey ? -1 : 1); if (k >= 0 && k < w * T.rows.length) { ed.cell = [Math.floor(k / w), k % w]; activate(ed.act); } } else if (L) { e.preventDefault(); A.bset('lv', e.shiftKey ? -1 : 1); } return; }
  if (e.key !== 'Backspace') return; const s = getSelection(); if (!s.isCollapsed) return; const n = s.anchorNode; if (n.nodeType === 3 && n.nodeValue[s.anchorOffset - 1] === '\u200B' && part(h)) { const o = s.anchorOffset; n.nodeValue = n.nodeValue.slice(0, o - 1) + n.nodeValue.slice(o); s.collapse(n, o - 1); return; }
  if (part(h)) return; e.preventDefault(); if (b.t === 'table' || b.t === 'img') return; if (L && b.lv) { b.lv--; return redo(b, CUR + b.x); } if (b.t !== 'p') { ed.blocks[ed.act] = { t: 'p', x: b.x }; return redo(ed.blocks[ed.act], CUR + b.x); }
  const p = ed.blocks[ed.act - 1]; if (!p) return; if (['embed', 'hr', 'img'].includes(p.t)) { ed.blocks.splice(--ed.act, 1); return redo(b, CUR + b.x); } if (['table', 'code'].includes(p.t)) { if (!b.x) ed.blocks.splice(ed.act, 1); save(); return activate(ed.blocks.indexOf(p)); } ed.blocks.splice(ed.act, 1); ed.act--; redo(p, p.x + CUR + b.x);
}
function paste(e, h) {
  e.preventDefault(); const T = (e.clipboardData?.getData('text/plain') || '').replace(/\r/g, '').trim(); if (!T) return; const b = ed.blocks[ed.act], r = inside(h), sel = r && !r.collapsed ? r.toString() : ''; if (r && !r.collapsed) r.deleteContents(); const x = mx(h);
  if (/^https?:\/\/\S+$/.test(T)) return redo(b, x.replace(CUR, (sel ? `[${sel}](${T})` : T) + CUR)); const B = MD.parse(T); if (B.length < 2 || b.t === 'table') return redo(b, x.replace(CUR, () => (b.x || b.t !== 'p' || B[0].t === 'p' ? T.replace(/\n+/g, b.t === 'table' ? ' ' : '\n') : '') + CUR) || ''), !b.x && B[0].t !== 'p' && (ed.blocks.splice(ed.act, 1, ...B), save(), activate(ed.act));
  put(b, x.replace(CUR, '')); const at = b.x ? ed.act + 1 : ed.act; ed.blocks.splice(at, b.x ? 0 : 1, ...B); save(); activate(at + B.length - 1);
}
/* Nome e ícone de cada bloco. Os títulos dividem o mesmo nome. */
const BT = { p: ['Texto', 'paragraph'], h1: ['Título 1', 'text-h-one'], h2: ['Título', 'text-h-one'], h3: ['Subtítulo', 'text-h-two'], h4: ['Título 4', 'text-h'], h5: ['Título 5', 'text-h'], h6: ['Título 6', 'text-h'], todo: ['Tarefa', 'list-checks'], ul: ['Lista', 'list-bullets'], ol: ['Numerada', 'list-numbers'], quote: ['Citação', 'quotes'], callout: ['Destaque', 'lightbulb'], img: ['Imagem', 'image'], table: ['Tabela', 'table'], code: ['Código', 'code'], hr: ['Divisória', 'minus'], embed: ['Cartão', 'cards'], fn: ['Rodapé', 'asterisk'] };
const bib = (a, i, l) => `<button class="ib" data-a="${a}" data-keep aria-label="${l}">${I(i, 22)}</button>`;
/* Uma barra só, que cabe inteira. O que é próprio do bloco fica no popup dele. */
function ctx() {
  const el = $('#fmt'); if (!el) return; const b = ed.raw ? null : ed.blocks[ed.act], m = O('em'); el.hidden = !b && !ed.raw; el.className = 'fmt ' + (ed.raw ? 'marcas' : m); if (el.hidden) return;
  const blk = b && (([t, i]) => `<button class="bk" data-a="blockpop" data-keep aria-label="Opções do bloco: ${t}">${m === 'continua' ? `<span>${t}</span>` : I(i, 22)}${I('caret-up-down', 16)}</button>`)(BT[b.t]);
  el.innerHTML = ed.raw ? bib('blockmenu', 'plus', 'Inserir bloco') + bib('wiki', 'link', 'Ligar') + bib('bt:h2', 'text-h', 'Título') + bib('bt:todo', 'list-checks', 'Tarefa') + bib('wrap:**', 'text-b', 'Negrito') + bib('wrap:*', 'text-italic', 'Itálico') + bib('wrap:==', 'highlighter-circle', 'Marca-texto')
    : m === 'continua' ? bib('blockmenu', 'plus', 'Inserir bloco') + bib('textpop', 'text-aa', 'Estilo do texto') + bib('wiki', 'link', 'Ligar') + bib('bt:todo', 'list-checks', 'Tarefa') + blk
    : m === 'margem' ? blk + bib('wrap:**', 'text-b', 'Negrito') + bib('wrap:*', 'text-italic', 'Itálico') + bib('wrap:==', 'highlighter-circle', 'Marca-texto') + bib('wiki', 'link', 'Ligar') + bib('blockmenu', 'plus', 'Inserir bloco')
    : blk + bib('textpop', 'text-aa', 'Estilo do texto') + bib('wiki', 'link', 'Ligar') + bib('blockmenu', 'plus', 'Inserir bloco');
  seat();
}
/* Põe a marca da margem e a barra solta junto do bloco ativo. */
function seat() {
  const e = $('#md .act'), g = $('#mg'), f = $('#fmt'); if (!g) return; const m = O('em'); g.classList.toggle('on', !!e && m === 'margem'); if (!e) return;
  if (m === 'margem') { g.style.top = e.offsetTop + 'px'; g.style.height = e.offsetHeight + 'px'; }
  if (m === 'foco' && f && !ed.raw) { const D = doc().el.getBoundingClientRect(), k = D.width / doc().el.offsetWidth || 1, y = (e.getBoundingClientRect().top - D.top) / k; f.style.top = Math.round(Math.max(88, Math.min(y - 56, doc().el.offsetHeight - 120))) + 'px'; }
}
const po = (a, t, on, ic, dis) => `<button class="po" data-a="${a}" aria-pressed="${!!on}" ${dis ? 'disabled' : ''}>${ic || ''}<span class="el">${t}</span></button>`;
function blockOpts(b) {
  const L = MD.LIST[b.t] ? '</div><div class="pgr">' + po('bset:lv:1', 'Recuar', 0, I('text-indent', 20), (b.lv || 0) > 3) + po('bset:lv:-1', 'Voltar', 0, I('text-outdent', 20), !b.lv) : '';
  if (/^h\d/.test(b.t)) return [1, 2, 3, 4, 5, 6].map(i => po('bset:t:h' + i, 'Nível ' + i, b.t === 'h' + i)).join('');
  if (b.t === 'todo') return Object.entries(TS).map(([k, [t]]) => po('bset:s:' + k, t, (b.s || ' ') === k)).join('') + L;
  if (b.t === 'ul') return [['-', 'Ponto'], ['*', 'Anel'], ['+', 'Mais']].map(([k, t]) => po('bset:m:' + k, t, (b.m || '-') === k)).join('') + L;
  if (b.t === 'ol') return [['.', '1.'], [')', '1)']].map(([k, t]) => po('bset:m:' + k, t, (b.m || '.') === k)).join('') + L;
  if (b.t === 'callout') return Object.entries(KD).map(([k, [t, i, col]]) => po('bset:kind:' + k, t, MD.kind(b.kind) === k, `<span style="color:${col};display:contents">${F(i, 20)}</span>`)).join('') + po('bset:f:' + (b.f ? '' : '-'), 'Recolher', !!b.f);
  if (b.t === 'code') return ['dart', 'js', 'python', 'json', 'bash', ''].map(k => po('bset:lang:' + k, k || 'texto', (b.lang || '') === k)).join('');
  if (b.t === 'hr') return [['---', 'Linha'], ['***', 'Pontos'], ['___', 'Respiro']].map(([k, t]) => po('bset:v:' + k, t, (b.v || '---') === k)).join('');
  if (b.t === 'img') return po('pickimg', 'Trocar imagem', 0, I('image', 20));
  if (b.t === 'table') { const a = MD.table(b.x).al[ed.cell?.[1] || 0]; return po('tb:row', 'Mais linha', 0, I('plus', 20)) + po('tb:col', 'Mais coluna', 0, I('plus', 20)) + po('tb:drow', 'Tirar linha', 0, I('minus', 20)) + po('tb:dcol', 'Tirar coluna', 0, I('minus', 20)) + po('tb:al', 'Alinhar', 0, I({ c: 'text-align-center', r: 'text-align-right' }[a] || 'text-align-left', 20)); }
  return '';
}
/* O popup não tira o cursor do texto, então o teclado continua aberto. */
const turn = b => `<div class="pgr">${['p', 'h2', 'h3', 'todo', 'ul', 'ol', 'quote', 'callout'].map(t => po('bt:' + t, BT[t][0], b.t === t, I(BT[t][1], 20))).join('')}</div>`;
function editPop(key, html, stay, title) { const s = new Pop('<div class="pp"></div>', { key, full: 1, title }); s.el.dataset.keep = ''; s.draw = () => { $('.pp', s.el).innerHTML = html(); s.place(); }; s.x = s.over = null; s.draw(); s.el.addEventListener('click', e => { const a = e.target.closest('[data-a]')?.dataset.a; if (a && a !== 'blockturn') setTimeout(() => stay.test(a) && ed?.blocks[ed.act] ? s.draw() : closeMenus()); }); return s; }
/* Inserir com as marcas à vista. */
function rawIns(t, back = 0) { const r = $('#raw'); if (!r) return; const a = r.selectionStart, b = r.selectionEnd; r.focus(); r.setRangeText(t, a, b, 'end'); r.selectionStart = r.selectionEnd = a + t.length - back; r.oninput(); }
function rawLine(p) { const r = $('#raw'), v = r.value, a = v.lastIndexOf('\n', r.selectionStart - 1) + 1, e = (v.indexOf('\n', a) + 1 || v.length + 1) - 1, l = v.slice(a, e), m = l.match(/^(\s*)(#{1,6} |[-*+] \[.\] |[-*+] |\d+[.)] |> \[!\p{L}+\][-+]? |> )?(.*)$/u), n = m[2] === p ? m[1] + m[3] : m[1] + p + m[3]; r.focus(); r.setRangeText(n, a, e, 'end'); r.oninput(); }
const MARK = { h1: '# ', h2: '## ', h3: '### ', h4: '#### ', h5: '##### ', h6: '###### ', ul: '- ', ol: '1. ', todo: '- [ ] ', quote: '> ', callout: '> [!dica] ', p: '' };
function goTo(id, sec) { closeMenus(); if (fold(id)) { const f = fold(id); return openFolder(f.id); } openNote(id, sec ? 'full' : undefined); if (sec) setTimeout(() => ed && toSec(sec), 380); }
function toSec(s) { const k = x => norm(x).replace(/[^a-z0-9]+/g, ''), h = $$('#md h1,#md h2,#md h3,#md h4,#md h5,#md h6').find(h => k(h.textContent) === k(s)); h ? h.scrollIntoView({ block: 'center' }) : toast('Essa parte não existe na nota.'); }
function insertBlock(b) { const i = ed.act < 0 ? ed.blocks.length : ed.act + 1, c = ed.blocks[ed.act]; if (c && !c.x && c.t === 'p') { ed.blocks[ed.act] = b; } else { ed.blocks.splice(i, 0, b); ed.act = i; } if (['hr', 'embed'].includes(b.t)) { ed.blocks.splice(ed.act + 1, 0, { t: 'p', x: '' }); ed.act++; } save(); activate(ed.act); }
/* Um lugar só para ligar: cole um endereço ou ache uma nota. */
const isUrl = q => /^(https?:\/\/|www\.)\S+$/i.test(q) || /^[\w-]+(\.[\w-]+)+(\/\S*)?$/.test(q) && !/\.(pdf|xlsx?|docx?|csv|zip|png|jpe?g|webp)$/i.test(q);
function linkSheet(done, cancel, big) {
  let ok = 0; const s = new Sheet('menu', `<div class="grab"></div><div class="sb"><div class="sh"><h2 class="h2">${big ? 'Cartão grande' : 'Ligar'}</h2></div><label class="search">${I('link', 20)}<input id="kq" placeholder="Nota ou endereço" autocomplete="off" autocapitalize="off"></label><div id="kr" style="margin-top:16px"></div></div>`, { tall: true, onClose: () => { if (!ok) cancel?.(); } });
  const draw = () => { const q = $('#kq').value.trim(), N = (q ? find(q) : [...db.notes].sort((a, b) => b.at - a.at)).filter(n => n !== ed?.n).slice(0, 14), u = isUrl(q) ? (/^https?:/i.test(q) ? q : 'https://' + q) : ''; $('#kr').innerHTML = (u ? (w => `<button class="li" data-u="${esc(u)}">${fav(w, 40)}<span style="flex:1;min-width:0"><span class="t el" style="display:block">${esc(w.t)}</span><span class="s">${esc(w.h || w.name)}</span></span></button>`)(web(u)) : '') + N.map(n => `<button class="li" data-l="${n.id}">${nico(n, 40)}<span style="flex:1;min-width:0"><span class="t el" style="display:block">${esc(n.title)}</span><span class="s">${esc(rootOf(n.folder)?.title || '')}</span></span></button>`).join('') + (q && !u && !N.some(n => norm(n.title) === norm(q)) ? `<button class="li" data-n="1"><span class="no" style="--z:40px;--c:var(--faint)">${I('plus', 20)}</span><span class="t el">Nova nota “${esc(q)}”</span></button>` : ''); };
  s.el.addEventListener('click', e => { const b = e.target.closest('[data-u],[data-l],[data-n]'); if (!b) return; ok = 1; const q = $('#kq').value.trim(); s.close(); done(b.dataset.u ? (big ? `![[${b.dataset.u}]]` : b.dataset.u) : b.dataset.l ? (big ? `![[${b.dataset.l}]]` : `[[${b.dataset.l}|${note(b.dataset.l).title.replace(/[|\]]/g, '')}]]`) : `${big ? '!' : ''}[[${q.replace(/[|\][#]/g, '')}]]`); });
  $('#kq').oninput = draw; draw(); $('#kq').focus({ preventScroll: true }); return s;
}
function cite(big) {
  const named = (t, s) => !s ? t : t.startsWith('[[') ? t.replace(/\|.*(?=\]\])|(?=\]\])/, '|' + s.replace(/[|\]]/g, '')) : `[${s.replace(/[[\]]/g, '')}](${t})`;
  if (ed.raw) { const r = $('#raw'), s = r.value.slice(r.selectionStart, r.selectionEnd); return linkSheet(t => rawIns(big ? `\n\n${t}\n\n` : named(t, s)), null, big); } if (big) return linkSheet(t => insertBlock(MD.parse(t)[0]), null, true);
  if (ed.act < 0 || !host()) { ed.blocks.push({ t: 'p', x: '' }); activate(ed.blocks.length - 1); } const b = ed.blocks[ed.act], h = host(), g = inside(h), s = g && !g.collapsed ? g.toString().trim() : '', y = s ? part(h) + CUR + part(h, 1) : mx(h), i = ed.act; linkSheet(r => { ed.act = i; redo(b, y.replace(CUR, () => named(r, s) + CUR)); });
}
/* Tocar num cartão durante a edição abre as opções dele. */
function linkMenu(el) {
  const i = +el.closest('.blk').dataset.i, b = ed.blocks[i], big = b.t === 'embed', raw = big ? `![[${b.x}]]` : el.dataset.md, nth = big ? 0 : $$('[data-md]', el.closest('.blk')).filter(x => x.dataset.md === raw).indexOf(el), w = raw.match(/^!?\[\[([^\]|]+)\|?([^\]]*)\]\]$/), l = raw.match(/^!?\[([^\]]+)\]\((.+)\)$/), to = w ? w[1] : l ? l[2] : raw.replace(/^<|>$/g, ''), out = /^(https?|mailto|tel):/i.test(to) || !w; LK = { i, b, big, raw, nth, to, out, txt: (w ? w[2] : l ? l[1] : '') || '' };
  const canBig = !out || /^https?:/i.test(to);
  menu(null, `<div class="lkp">${canBig ? bigCard(to) : LNK.web(to, LK.txt, raw)}</div>${canBig && !MD.off.has('grande') ? `<div class="seg" style="margin:16px 0 8px">${[[0, 'Na linha'], [1, 'Cartão grande']].map(([v, t]) => `<button data-a="lk:${v ? 'big' : 'line'}" aria-pressed="${!!v === big}" style="flex:1;justify-content:center">${t}</button>`).join('')}</div>` : ''}${big ? '' : `<input class="fld" id="lkt" value="${esc(LK.txt)}" placeholder="Nome que aparece" aria-label="Nome que aparece" style="margin:8px 0 8px">`}${item(out ? 'arrow-square-out' : 'arrow-right', out ? 'Abrir' : 'Abrir nota', 'lk:open')}${item('swap', 'Trocar destino', 'lk:swap')}${big ? '' : item('link-break', 'Deixar só o texto', 'lk:off')}${item('trash', 'Remover', 'lk:del', { red: 1 })}`, { rect: el.getBoundingClientRect(), cls: 't-lk' });
  const p = $('.lkp'); p.addEventListener('click', e => { e.preventDefault(); e.stopPropagation(); }, true); const t = $('#lkt'); if (t) t.onchange = () => { const v = t.value.trim().replace(/[|\]]/g, ''); LK.txt = v; lkset(tok(LK.to, v)); };
}
const tok = (to, t) => LK.out ? (t ? `[${t}](${to})` : /^https?:/i.test(to) ? to : `[${to}](${to})`) : `[[${to}${t ? '|' + t : ''}]]`;
function lkset(x) { let k = -1, p = -1; do { p = LK.b.x.indexOf(LK.raw, p + 1); k++; } while (k < LK.nth && p >= 0); if (p < 0) return; LK.b.x = LK.b.x.slice(0, p) + x + LK.b.x.slice(p + LK.raw.length); LK.raw = x; LK.nth = 0; for (let q = LK.b.x.indexOf(x); x && q >= 0 && q < p; q = LK.b.x.indexOf(x, q + 1)) LK.nth++; save(); ed.act = -1; paintMd(); }

/* ---------- pasta e sub-espaço ---------- */
function openFolder(id) {
  const f = fold(id); let d = doc(); const was = d?.at; if (d) d.close(true); ed = null; const N = kidsN(id), K = kidsF(id), m = bmode(f), sub = f.type !== 'static';
  d = new Sheet('doc', `<div class="grab"></div><div class="dbar"><button class="ib" data-a="closedoc" aria-label="Fechar">${I('caret-down')}</button><span class="tt el">${esc(f.title)}</span><button class="ib" data-a="foldmenu:${id}" aria-label="Mais opções">${I('dots-three-vertical')}</button></div><div class="sb"><div class="ban ${m}" style="${f.banner ? 'background-image:' + url(f.banner) : ''}"></div><div class="dh">${tile(f, 52)}<h1 class="h1">${esc(f.title)}</h1><p class="s" style="font-size:var(--f3);margin-top:8px">${esc(f.about || '')}</p></div>
  ${sub ? `<div class="pad" style="margin-top:20px"><button class="btn w" data-a="enter:${id}">${I('graph', 20)}Entrar no grafo</button></div>` : ''}<div class="pad" style="margin-top:24px"><div class="row" style="margin-bottom:12px"><h2 class="h2 sp">${plural(N.length + K.length, 'item').replace('items', 'itens')}</h2><button class="ib" data-a="createin:${id}" aria-label="Criar aqui">${I('plus')}</button></div><div class="gal">${K.map(foldCard).join('')}${N.map(n => card(n)).join('')}</div></div></div>`, { at: was === 'full' ? 'full' : 'half', onClose: unfocus });
  d.f = f; d.n = { folder: id }; d.el.classList.toggle('nob', m === 'nenhum'); const sb = $('.sb', d.el); sb.onscroll = () => { d.el.classList.toggle('solid', sb.scrollTop > 150); chrome(); }; chrome(); focusNode(id);
}

/* ---------- coleção ---------- */
const chk = `<span class="ckb">${I('check', 16)}</span>`;
const card = (n, st) => `<button class="cd ${ui.sel?.has(n.id) ? 'on' : ''}" data-note="${n.id}">${cover(n, ui.sel ? chk : '', st)}<span class="t c2">${esc(n.title)}</span>${n.props.status ? `<span class="s" style="display:flex;align-items:center;gap:8px;margin-top:2px"><i class="dot" style="background:${ocol('status', n.props.status)};width:8px;height:8px"></i>${esc(n.props.status)}</span>` : ''}</button>`;
const foldCard = f => `<button class="cd" data-a="go:${f.id}">${cover(f)}<span class="t">${esc(f.title)}</span><span class="s" style="display:block">${plural(deepN(f.id).length, 'nota')}</span></button>`;
const line1 = n => `<button class="li ${ui.sel?.has(n.id) ? 'on' : ''}" data-note="${n.id}">${cover(n)}<span style="flex:1"><span class="t el" style="display:block">${esc(n.title)}</span><span class="meta s">${n.props.status ? `<span><i class="dot" style="background:${ocol('status', n.props.status)};width:8px;height:8px"></i>${esc(n.props.status)}</span>` : ''}<span class="el" style="display:block">${esc(fold(n.folder)?.title || 'Sem espaço')}</span></span></span>${ui.sel ? chk : ''}</button>`;
function mosCard(n) { const h = n.banner ? 120 + (n.title.length * 17) % 90 : 150; return n.banner ? card(n, `height:${h}px`) : `<button class="cd ${ui.sel?.has(n.id) ? 'on' : ''}" data-note="${n.id}"><span class="im nb" style="height:${h}px;-webkit-mask:linear-gradient(#000 75%,#0008)"><span class="ex">${esc(MD.plain(n.md).slice(0, 92))}</span>${ui.sel ? chk : ''}</span><span class="t c2">${esc(n.title)}</span></button>`; }
function coll(N) {
  const v = opts.view; if (v === 'tabela') { const P = db.props.filter(p => N.some(n => n.props[p.id] != null)); return `<div class="tb"><table><tr><th>Nota</th>${P.map(p => `<th>${esc(p.name)}</th>`).join('')}</tr>${N.map(n => `<tr><td><button class="row" data-note="${n.id}" style="width:100%;gap:12px;height:44px">${ui.sel ? `<span class="ck" style="margin:0;${ui.sel.has(n.id) ? 'background:var(--ink);color:var(--bg)' : ''}">${ui.sel.has(n.id) ? I('check', 16).replace('<svg', '<svg style="display:block"') : ''}</span>` : tile(n, 30)}<span class="el">${esc(n.title)}</span></button></td>${P.map(p => `<td><button data-a="cell:${n.id}:${p.id}" style="min-height:44px;min-width:44px;display:flex;align-items:center;gap:4px">${pnil(n.props[p.id]) ? '' : pv(p.id, n.props[p.id])}</button></td>`).join('')}</tr>`).join('')}</table></div>`; }
  return `<div class="pad"><div class="${{ galeria: 'gal', mosaico: 'mos', lista: '' }[v]}">${N.map(n => v === 'lista' ? line1(n) : v === 'mosaico' ? mosCard(n) : card(n)).join('')}</div></div>`;
}
const VIEWS = [['galeria', 'Galeria', 'squares-four'], ['mosaico', 'Mosaico', 'cards'], ['lista', 'Lista', 'list'], ['tabela', 'Tabela', 'table']];
/* Aba Notas enxuta: só título, data e texto. O resto aparece ao expandir. */
const DAY = 864e5, day0 = t => new Date(t).setHours(0, 0, 0, 0), ago = t => Math.round((day0(Date.now()) - day0(t)) / DAY);
const when = t => { const d = ago(t); return d <= 0 ? new Date(t).toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' }) : d === 1 ? 'Ontem' : new Date(t).toLocaleDateString('pt-BR', { day: 'numeric', month: 'short' }).replace(' de ', ' ').replace('.', ''); };
const period = t => { const d = ago(t), a = new Date(t), b = new Date(); if (d <= 0) return 'Hoje'; if (d < 7) return 'Últimos dias'; if (a.getMonth() === b.getMonth() && a.getFullYear() === b.getFullYear()) return 'Este mês'; const m = a.toLocaleDateString('pt-BR', { month: 'long' }); return m[0].toUpperCase() + m.slice(1) + (a.getFullYear() !== b.getFullYear() ? ' de ' + a.getFullYear() : ''); };
const peek = (n, k = 3) => MD.parse(n.md).filter(b => !['table', 'embed', 'hr', 'code', 'img', 'fn'].includes(b.t)).slice(0, k).map(b => (['ul', 'ol', 'todo'].includes(b.t) ? '• ' : '') + MD.plain(b.x)).filter(Boolean).join('\n');
const isX = id => opts.detail !== ui.exp.has(id);
const xb = (id, t) => ui.sel ? `<span class="ck nck ${ui.sel.has(id) ? 'y' : ''}">${I('check', 16)}</span>` : `<button class="ib xb" data-a="exp:${id}" aria-expanded="${isX(id)}" aria-label="${isX(id) ? 'Recolher' : 'Expandir'} ${esc(t)}">${I('caret-down', 16)}</button>`;
const extra = n => { const L = outs(n).length + ins(n).length, P = Object.keys(n.props).filter(k => k !== 'tags' && prop(k)); return `<button class="nx" data-note="${n.id}">${n.banner ? `<span class="nim" style="background-image:${url(n.banner)};background-position:50% ${n.fy ?? 50}%"></span>` : ''}<span class="nxp">${P.map(k => `<span><span class="s">${esc(prop(k).name)}</span><span>${pv(k, n.props[k])}</span></span>`).join('')}<span><span class="s">Espaço</span><span>${esc(fold(n.folder)?.title || 'Nenhum')}</span></span><span><span class="s">Ligações</span><span>${L}</span></span></span></button>`; };
/* Grids com banner. Sem banner, o relevo da nota faz o papel de imagem: quanto mais ligações, mais curvas. */
const nLinks = n => outs(n).length + ins(n).length;
function relief(n) {
  let h = 7; for (const c of n.id) h = (h * 31 + c.charCodeAt(0)) >>> 0; const r = () => (h = (h * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff;
  const cx = 45 + r() * 45, cy = 12 + r() * 40, w = [r() * 6, r() * 6, r() * 6], P = [], K = 4 + Math.min(nLinks(n), 7);
  for (let i = 1; i <= K; i++) { const R = 7 + i * 62 / K, p = []; for (let a = 0; a < 40; a++) { const t = a / 40 * 6.2832, d = R * (1 + .16 * Math.sin(2 * t + w[0]) + .09 * Math.sin(3 * t + w[1] + i * .12) + .05 * Math.sin(5 * t + w[2])); p.push((cx + d * Math.cos(t)).toFixed(1) + ' ' + (cy + d * Math.sin(t)).toFixed(1)); } P.push(`<path d="M${p.join('L')}Z" stroke-opacity="${(.75 - i / K * .5).toFixed(2)}"/>`); }
  return `<svg class="rel" viewBox="0 0 100 100" preserveAspectRatio="xMidYMid slice" fill="none" stroke="currentColor" stroke-width=".7" aria-hidden="true">${P.join('')}</svg>`;
}
const face = n => n.banner ? `<span class="gi" style="background-image:${url(n.banner)};background-position:50% ${n.fy ?? 50}%"></span>` : `<span class="gi gr0" style="--c:${accent(n.folder)}">${relief(n)}${n.icon && n.icon.k !== 'im' ? `<span class="gic">${glyph(n.icon)}</span>` : ''}</span>`;
const gck = n => ui.sel ? `<span class="ck nck ${ui.sel.has(n.id) ? 'y' : ''}">${I('check', 16)}</span>` : '';
const gdt = n => opts.detail ? `<span class="s">${n.props.status ? `<i class="dot" style="background:${ocol('status', n.props.status)};width:8px;height:8px;margin-inline-end:8px"></i>${esc(n.props.status)}` : when(n.mod)}</span>` : '';
const edt = n => ago(n.mod) <= 0 ? 'Editada hoje, ' + when(n.mod) : ago(n.mod) === 1 ? 'Editada ontem' : 'Editada em ' + when(n.mod);
const stx = n => n.props.status ? `<i class="dot" style="background:${ocol('status', n.props.status)};width:8px;height:8px;margin-inline-end:8px"></i>${esc(n.props.status)}` : '';
/* O que o cartão mostra. Sem escolha: título sempre, descrição quando cabe. */
const shows = (n, w, h) => { const c = n.card || {}; if (c.face === 'so') return {}; return { t: c.t ?? true, d: c.d ?? (w === 6 || (w > 2 && h > 2)), e: c.e ?? false, s: c.s ?? false }; };
function gtile(n, o = {}) {
  const w = o.w || 3, h = o.h || 2, c = n.card || {}, S = shows(n, w, h), page = c.face === 'texto', ph = n.banner && !page;
  const d = S.d && n.desc ? `<span class="gd" style="-webkit-line-clamp:${h > 3 ? 3 : h > 2 ? 2 : 1}">${esc(n.desc)}</span>` : '', x = (S.s && n.props.status ? `<span class="s">${stx(n)}</span>` : '') + (S.e ? `<span class="s">${edt(n)}</span>` : ''), t = S.t ? `<span class="t c2">${esc(n.title)}</span>` : '';
  return `<button class="gt w${w} ${ph ? 'ph' : ''} ${page ? 'pg' : ''} ${o.c || ''}" data-note="${n.id}" aria-label="${esc(n.title)}" style="${o.st || ''}">${page ? '' : face(n)}${gck(n)}${page ? `<span class="gp">${t}${d}<span class="gx">${esc(peek(n, 9)) || 'Nota vazia'}</span></span>${x ? `<span class="gl">${x}</span>` : ''}` : t || d || x ? `<span class="gl">${t}${d}${x}</span>` : ''}</button>`;
}
/* Encaixe em 6 colunas. Tamanho imposto é lei; nota automática estica ou encolhe para fechar a faixa. */
function pack(N) {
  const Q = N.map(n => { const c = n.card || {}, k = nLinks(n); return { n, w: c.w || 0, h: c.h || 0, pw: k >= 6 ? 6 : 3, ph: (k >= 3 && n.banner) || c.face === 'texto' ? 4 : 2 }; }), out = []; let y = 1, band = 0;
  const take = f => { const i = Q.slice(0, 16).findIndex(f); return i < 0 ? null : Q.splice(i, 1)[0]; };
  while (Q.length) {
    const a = Q.shift(), w = a.w || a.pw, H = a.h || (w === 6 && !a.w ? 4 : w === 2 ? 2 : a.ph), cols = [{ w, free: !a.w, L: [{ ...a, h: H }] }], R = 6 - w;
    const fits = (q, cw, left) => q.w ? q.w === cw && (!q.h || q.h === left || left - q.h >= 2) : q.pw < 6 && (!q.h || q.h === left || left - q.h >= 2);
    const near = cw => Q.slice(0, 16).some(q => q.w === cw && fits(q, cw, H));
    for (const cw of !R ? [] : R === 4 ? (!near(4) && near(2) ? [2, 2] : [4]) : [R]) {
      const L = []; let left = H; while (left > 0) { const q = take(q => fits(q, cw, left)); if (!q) break; const h = q.h || (left < 4 ? left : cw === 4 ? left : Math.min(q.ph, left)); L.push({ ...q, h, fh: !q.h }); left -= h; }
      if (left > 0) { const z = [...L].reverse().find(q => q.fh); if (z) z.h += left; } if (L.length) cols.push({ w: cw, free: L.every(q => !q.w), L });
    }
    const gap = 6 - cols.reduce((s, c) => s + c.w, 0), el = cols.find(c => c.free); if (gap && el) el.w += gap;
    if (band++ % 2 && !a.w) cols.reverse(); let x = 1; for (const c of cols) { let yy = y; for (const q of c.L) { out.push({ n: q.n, x, w: c.w, y: yy, h: q.h }); yy += q.h; } x += c.w; } y += H;
  }
  return out;
}
const mosaic = N => `<div class="g-mosaico">${pack(N).map(p => gtile(p.n, { w: p.w, h: p.h, st: `grid-area:${p.y}/${p.x}/span ${p.h}/span ${p.w}` })).join('')}</div>`;
function trail(N) {
  const H = new Set(N.map(n => n.id)), used = new Set(), S = 128;
  const out = db.lines.map(l => { const L = l.nodes.filter(i => H.has(i)).map(note); if (L.length < 2) return ''; L.forEach(n => used.add(n.id)); const x = i => i % 2 ? 72 : 28, y = i => 62 + i * S; let d = ''; for (let i = 1; i < L.length; i++) d += `M50 ${y(i - 1)}H${i % 2 ? 62 : 38}Q${x(i) + (i % 2 ? 6 : -6)} ${y(i - 1)} ${x(i) + (i % 2 ? 6 : -6)} ${y(i - 1) + 34}V${y(i)}`; const h = y(L.length - 1) + 66 + 4;
    return `<section class="pad nwrap"><h2 class="ngh"><i class="dot" style="background:${l.color};width:14px;height:14px;margin-inline-end:12px"></i>${esc(l.title)}</h2><div class="trl" style="height:${h}px;--c:${l.color}"><svg viewBox="0 0 100 ${h}" preserveAspectRatio="none" fill="none" stroke="${l.color}" stroke-width="7" aria-hidden="true"><path d="${d}" vector-effect="non-scaling-stroke"/></svg>${L.map((n, i) => gtile(n, { c: i % 2 ? 'rt' : '', st: `top:${i * S}px` })).join('')}</div></section>`; }).join('');
  const R = N.filter(n => !used.has(n.id)); return out + (R.length ? `<section class="pad nwrap"><h2 class="ngh">Fora das Lines</h2>${mosaic(R)}</section>` : '');
}
const piles = () => `<div class="pad nwrap"><div class="cvg">${db.folders.filter(f => f.type === 'space').map(f => { const N = srt(deepN(f.id)), P = [...new Set(N.map(n => n.banner).filter(Boolean))].slice(0, 3); return `<button data-a="libset:${f.id}"><span class="fan n${P.length}" style="--c:${f.accent}">${P.map(b => `<i style="background-image:${url(b)}"></i>`).reverse().join('')}</span><span class="t" style="display:block">${esc(f.title)}</span><span class="s">${plural(N.length, 'nota')}</span></button>`; }).join('')}</div></div>`;
const NV = {
  galeria: n => `<button class="gg" data-note="${n.id}"><span class="gt ${n.banner ? 'ph' : ''}">${face(n)}${gck(n)}</span><span class="t c2">${esc(n.title)}</span>${gdt(n)}</button>`,
  folhas: n => `<article class="nf"><button class="nm" data-note="${n.id}"><span class="t">${esc(n.title)}</span><span class="s">${when(n.mod)}</span>${n.md ? `<span class="ntx" style="-webkit-line-clamp:${isX(n.id) ? 8 : 3}">${esc(peek(n, isX(n.id) ? 8 : 3))}</span>` : ''}</button>${xb(n.id, n.title)}${isX(n.id) ? extra(n) : ''}</article>`,
  linhas: n => `<article class="nl"><button class="nm" data-note="${n.id}"><span class="t el">${esc(n.title)}</span><span class="s">${when(n.mod)}</span></button>${xb(n.id, n.title)}${isX(n.id) ? `<button class="ntx" data-note="${n.id}" style="-webkit-line-clamp:4">${esc(peek(n, 4))}</button>${extra(n)}` : ''}</article>`,
  paginas: n => `<button class="np" data-note="${n.id}"><span class="npg">${opts.detail && n.banner ? `<span class="nim" style="background-image:${url(n.banner)}"></span>` : ''}<span>${esc(peek(n, 9)) || ' '}</span>${ui.sel ? `<span class="ck nck ${ui.sel.has(n.id) ? 'y' : ''}">${I('check', 16)}</span>` : ''}</span><span class="t c2">${esc(n.title)}</span><span class="s">${when(n.mod)}</span></button>`,
};
const srt = N => [...N].sort((a, b) => ui.sort === 'title' ? a.title.localeCompare(b.title) : b.mod - a.mod);
function foldRow(f, sub) { const o = ui.exp.has('f:' + f.id), K = kidsF(f.id), N = srt(kidsN(f.id)); return `<section class="${sub ? 'nsub' : 'nfd'}"><button class="nfh" data-a="exp:f:${f.id}" aria-expanded="${o}">${sub ? I('folder', 20) : `<span class="tile" style="--z:44px;background:${f.accent};color:#15171A">${f.icon?.k === 'ph' ? `<span style="display:contents">${svg(IC.duo[f.icon.n], 26)}</span>` : esc(f.title[0])}</span>`}<span class="t el" style="flex:1">${esc(f.title)}</span><span class="s">${deepN(f.id).length}</span>${I('caret-down', 16)}</button>${o ? `<div class="nfb">${N.map(n => `<button class="nfn" data-note="${n.id}"><span class="el">${esc(n.title)}</span>${ui.sel ? `<span class="ck nck ${ui.sel.has(n.id) ? 'y' : ''}">${I('check', 16)}</span>` : `<span class="s">${when(n.mod)}</span>`}</button>`).join('')}${K.map(k => foldRow(k, 1)).join('')}</div>` : ''}</section>`; }
function calmPage(v) {
  const N = srt(ui.lib === 'tudo' ? db.notes : deepN(ui.lib)), t = ui.lib === 'tudo' ? 'Notas' : fold(ui.lib).title, pas = v === 'pastas', pil = v === 'pilhas', root = ui.lib === 'tudo';
  if (pil && !root) v = 'mosaico';
  const head = ui.sel ? `<div class="pad row nhd"><h1 class="h1 sp">${ui.sel.size ? plural(ui.sel.size, 'nota') : 'Selecione'}</h1><button class="chip" data-a="selall">${ui.sel.size === N.length ? 'Limpar' : 'Todas'}</button><button class="ib" data-a="selend" aria-label="Sair da seleção">${I('x')}</button></div>` : `<div class="pad row nhd">${pil && !root ? `<button class="ib" data-a="libset:tudo" aria-label="Voltar" style="margin-left:-16px">${I('caret-left')}</button>` : ''}${pas || pil ? `<h1 class="h1 sp el">${esc(t)}</h1>` : `<h1 class="h1 sp"><button class="row" data-a="libm" style="gap:8px;max-width:100%"><span class="el">${esc(t)}</span>${I('caret-down', 16)}</button></h1>`}<button class="ib" data-a="notesm" aria-label="Opções da lista">${I('dots-three-vertical')}</button></div>`;
  if (pas) return head + `<div class="pad nwrap">${db.folders.filter(f => f.type === 'space').map(f => foldRow(f)).join('')}</div>`;
  if (v === 'pilhas') return head + piles();
  if (!N.length) return head + `<div class="empty"><p class="s">Nenhuma nota aqui ainda.</p><button class="btn" data-a="create">Criar nota</button></div>`;
  if (v === 'trilha') return head + trail(N);
  const m = new Map(), put = (k, n) => (m.get(k) || m.set(k, []).get(k)).push(n);
  if (ui.group) { values(ui.group).forEach(([k]) => m.set(k, [])); N.forEach(n => { const x = [n.props[ui.group] ?? []].flat(); x.length ? x.forEach(k => put(k, n)) : put('', n); }); } else N.forEach(n => put(ui.sort === 'title' || v === 'mosaico' || v === 'galeria' ? '' : period(n.mod), n));
  return head + [...m].filter(x => x[1].length).map(([k, L]) => `<section class="pad nwrap">${k !== '' ? `<h2 class="ngh">${ui.group && prop(ui.group).type === 'rating' ? ptxt(ui.group, k) : esc(k)}</h2>` : ui.group ? `<h2 class="ngh">Sem ${esc(prop(ui.group).name.toLowerCase())}</h2>` : ''}${v === 'mosaico' ? mosaic(L) : `<div class="g-${v}">${L.map(NV[v]).join('')}</div>`}</section>`).join('');
}
function notesPage() {
  if (O('nv') !== 'completa') return calmPage(O('nv'));
  let N = ui.lib === 'tudo' ? [...db.notes] : deepN(ui.lib); N.sort((a, b) => ui.sort === 'title' ? a.title.localeCompare(b.title) : b.at - a.at); const V = VIEWS.find(v => v[0] === opts.view);
  let body; if (!N.length) body = `<p class="pad s">Nenhuma nota aqui ainda.</p>`; else if (ui.group) { const m = new Map(); values(ui.group).forEach(([v]) => m.set(v, [])); m.set('', []); N.forEach(n => { const v = [n.props[ui.group] ?? ''].flat(); v.forEach(x => (m.get(x) || m.set(x, []).get(x)).push(n)); }); body = [...m].filter(x => x[1].length).map(([v, L]) => `<div class="gr pad">${v === '' ? `<h2 class="t">Sem ${esc(prop(ui.group).name.toLowerCase())}</h2>` : ocol(ui.group, v) ? `<i class="dot" style="background:${ocol(ui.group, v)}"></i><h2 class="t">${esc(v)}</h2>` : `<h2 class="t">${prop(ui.group).type === 'multi' || prop(ui.group).type === 'select' ? esc(v) : ptxt(ui.group, v)}</h2>`}<span class="s">${L.length}</span></div>${coll(L)}`).join(''); } else body = coll(N);
  return `<div class="pad row" style="min-height:48px;gap:0">${ui.sel ? `<h1 class="h1 sp">${ui.sel.size ? plural(ui.sel.size, 'nota') : 'Selecione'}</h1><button class="chip" data-a="selall">${ui.sel.size === N.length ? 'Limpar' : 'Todas'}</button><button class="ib" data-a="selend" aria-label="Sair da seleção">${I('x')}</button>` : `<h1 class="h1 sp">Notas</h1><button class="ib" data-a="views" aria-label="Visualização: ${V[1]}">${I(V[2])}</button><button class="ib" data-a="sortm" aria-label="Agrupar e ordenar">${I('funnel')}</button><button class="ib" data-a="selstart" aria-label="Selecionar notas" style="margin-right:-12px">${I('check-circle')}</button>`}</div>
  <div class="chips pad" style="margin:12px 0 20px">${[['tudo', 'Tudo'], ...db.folders.filter(f => f.type === 'space').map(f => [f.id, f.title])].map(([i, t]) => `<button class="chip ${ui.lib === i ? 'on' : ''}" data-a="lib:${i}">${esc(t)}</button>`).join('')}</div>${body}`;
}

/* ---------- busca ---------- */
const norm = s => s.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
const find = (q, L = db.notes) => { q = norm(q.trim()); return L.map(n => { const T = norm(n.title), P = norm(Object.values(n.props).flat().join(' ')), B = norm((n.desc || '') + ' ' + MD.plain(n.md)); return [n, T.startsWith(q) ? 4 : T.includes(q) ? 3 : P.includes(q) ? 2 : B.includes(q) ? 1 : 0]; }).filter(x => x[1]).sort((a, b) => b[1] - a[1]).map(x => x[0]); };
function results() {
  if (!ui.q.trim()) { const R = [...db.notes].sort((a, b) => b.at - a.at).slice(0, 8), T = values('tags').sort((a, b) => b[1] - a[1]); return `<h2 class="h2 pad" style="margin-bottom:12px">Abertas por último</h2><div class="shelf">${R.map(n => `<button data-note="${n.id}">${cover(n)}<span class="t c2" style="font-size:var(--f4)">${esc(n.title)}</span></button>`).join('')}</div><h2 class="h2 pad" style="margin:28px 0 12px">Tags</h2><div class="pad" style="display:flex;flex-wrap:wrap;gap:8px">${T.map(([t, n]) => `<button class="chip" data-a="q:${esc(t)}">${esc(t)}<span class="s">${n}</span></button>`).join('')}</div>`; }
  const q = norm(ui.q), N = find(ui.q), Fd = db.folders.filter(f => norm(f.title).includes(q)), L = db.lines.filter(l => norm(l.title).includes(q));
  if (!N.length && !Fd.length && !L.length) return `<p class="pad s">Nada com “${esc(ui.q)}”. Tente uma palavra do texto ou uma tag.</p>`;
  return `<div class="pad">${L.map(l => `<button class="li" data-a="line:${l.id}"><span class="im" style="background:${l.color};color:#fff">${I('path', 22)}</span><span><span class="t">${esc(l.title)}</span><span class="s" style="display:block">Line com ${plural(l.nodes.length, 'nota')}</span></span></button>`).join('')}${Fd.map(f => `<button class="li" data-a="${f.type === 'space' ? 'enter' : 'go'}:${f.id}">${cover(f)}<span><span class="t">${esc(f.title)}</span><span class="s" style="display:block">${{ space: 'Espaço', sub: 'Sub-espaço', static: 'Pasta' }[f.type]}</span></span></button>`).join('')}${N.map(line1).join('')}</div>`;
}
const mark = (txt, q) => { const i = norm(txt).indexOf(norm(q.trim())); if (i < 0 || !q.trim()) return esc(txt); const k = q.trim().length; return esc(txt.slice(0, i)) + '<mark>' + esc(txt.slice(i, i + k)) + '</mark>' + esc(txt.slice(i + k)); };
const snip = (n, q) => { const T = MD.plain(n.md).replace(/\s+/g, ' ').trim(), i = norm(T).indexOf(norm(q.trim())); if (i < 0) return mark([n.desc, ...Object.values(n.props).map(v => [v].flat().join(', '))].find(x => x && norm(x).includes(norm(q.trim()))) || n.desc || '', q); const a = i < 28 ? 0 : T.indexOf(' ', i - 24) + 1; return (a ? '…' : '') + mark(T.slice(a, a + 90), q); };
const field = `<label class="search sfl">${I('magnifying-glass', 20)}<input id="q" placeholder="Buscar" autocomplete="off" enterkeyhint="search"></label>`;
/* Peneira: todas as notas à vista; o que combina cresce, o resto encolhe. */
function sieve() {
  const q = ui.q.trim(), R = q ? find(q) : [], H = new Set(R.map(n => n.id)), O2 = srt(db.notes).filter(n => !H.has(n.id));
  const t = (n, c) => `<button class="gt sv ${c} ${n.banner ? 'ph' : ''}" data-note="${n.id}" aria-label="${esc(n.title)}">${face(n)}${c === 'mini' ? '' : `<span class="gl"><span class="t c2">${q ? mark(n.title, q) : esc(n.title)}</span>${c === 'hit' ? `<span class="gd" style="-webkit-line-clamp:2">${snip(n, q)}</span>` : ''}</span>`}</button>`;
  return `<div class="svg">${R.map((n, i) => t(n, i || R.length % 2 === 0 ? 'hit' : 'hit one')).join('')}</div>${q && !R.length ? `<div class="empty" style="padding:4px 0 24px"><p class="s">Nada com “${esc(q)}”.</p><button class="btn" data-a="mk:${esc(encodeURIComponent(q))}"><span class="el">Criar “${esc(q)}”</span></button></div>` : ''}<div class="svg ${q ? 'off' : ''}">${O2.map(n => t(n, q ? 'mini' : '')).join('')}</div>`;
}
function flip(root, fn) { const A0 = new Map($$('[data-note]', root).map(e => [e.dataset.note, e.getBoundingClientRect()])); fn(); if (matchMedia('(prefers-reduced-motion: reduce)').matches) return; $$('[data-note]', root).forEach(e => { const a = A0.get(e.dataset.note), b = e.getBoundingClientRect(); if (a && b.width && (Math.abs(a.x - b.x) + Math.abs(a.y - b.y) + Math.abs(a.width - b.width) > 2)) e.animate([{ transform: `translate(${a.x - b.x}px,${a.y - b.y}px) scale(${a.width / b.width},${a.height / b.height})`, transformOrigin: '0 0' }, { transform: 'none', transformOrigin: '0 0' }], { duration: 260, easing: 'cubic-bezier(.2,.8,.3,1)' }); }); }
/* Frase: a busca é uma frase, e cada parte sublinhada se troca. */
const PH = {
  tag: ['Assunto', () => values('tags').map(v => v[0]), 'qualquer assunto', (n, v) => (n.props.tags || []).includes(v)],
  sp: ['Espaço', () => db.folders.filter(f => f.type === 'space').map(f => f.title), 'qualquer espaço', (n, v) => rootOf(n.folder)?.title === v],
  st: ['Status', () => values('status').map(v => v[0]), 'qualquer status', (n, v) => n.props.status === v],
  dt: ['Edição', () => ['hoje', 'nos últimos 7 dias', 'neste mês'], 'em qualquer data', (n, v) => v === 'hoje' ? ago(n.mod) <= 0 : v === 'neste mês' ? new Date(n.mod).getMonth() === new Date().getMonth() && ago(n.mod) < 31 : ago(n.mod) <= 7],
};
function phrase() {
  const s = k => `<button data-a="slot:${k}" class="${ui.ph[k] ? 'on' : ''}">${esc(ui.ph[k] || PH[k][2])}</button>`, N = srt(db.notes).filter(n => Object.keys(PH).every(k => !ui.ph[k] || PH[k][3](n, ui.ph[k])));
  return `<div class="pad"><p class="phr">Notas sobre ${s('tag')} em ${s('sp')}, com ${s('st')} e editadas ${s('dt')}</p><div class="row" style="min-height:44px;margin-bottom:8px"><span class="s sp">${plural(N.length, 'nota')}</span>${Object.values(ui.ph).some(Boolean) ? '<button class="chip" data-a="phclear">Limpar</button>' : ''}</div></div><div class="pad nwrap">${N.length ? mosaic(N) : '<p class="s">Nenhuma nota combina. Troque uma parte da frase.</p>'}</div>`;
}
/* Direta: o título da tela é o próprio campo. */
function direct() {
  const q = ui.q.trim(), R = q ? find(q) : srt(db.notes).slice(0, 7); if (q && !R.length) return `<p class="pad s">Nada com “${esc(q)}”.</p>`;
  const row = n => `<button class="dr" data-note="${n.id}"><span class="t">${mark(n.title, q)}</span><span class="s c2">${q ? snip(n, q) : esc(n.desc || peek(n, 1))}</span></button>`;
  return `<div class="pad nwrap">${q ? `<div style="height:210px;margin-bottom:12px">${gtile(R[0], { w: 6, h: 3 })}</div>` : ''}${(q ? R.slice(1) : R).map(row).join('')}</div>`;
}
function searchPage() {
  const b = O('bs'), h = '<h1 class="h1 pad" style="line-height:48px;margin-bottom:12px">Buscar</h1>';
  if (b === 'peneira') return h + `<div id="res" class="pad nwrap">${sieve()}</div>`;
  if (b === 'mapa') return '<div class="g"><canvas id="mq" aria-label="Mapa de todas as notas"></canvas></div><div class="gtop"><h1 class="h1" style="padding:8px 12px">Buscar</h1></div>';
  if (b === 'frase') return h + phrase();
  if (b === 'direta') return `<div class="pad"><input id="q" class="bigq" placeholder="Buscar" aria-label="Buscar" autocomplete="off" enterkeyhint="search"></div><div id="res" style="margin-top:12px">${direct()}</div>`;
  return `<div class="pad"><h1 class="h1" style="margin-bottom:16px;line-height:48px">Buscar</h1><label class="search">${I('magnifying-glass', 20)}<input id="q" placeholder="Nota, tag, valor ou texto" autocomplete="off"></label></div><div id="res" style="margin-top:20px">${results()}</div>`;
}
let MQ = null;
function mapShelf() { const q = ui.q.trim(), R = q ? find(q) : []; if (MQ) { MQ.find = q ? new Set(R.map(n => n.id)) : null; MQ.fit(true, R.length ? R.map(n => n.id) : null, true); MQ.wake(); } $('#mres').innerHTML = !q ? '' : R.length ? `<div class="mshelf">${R.map(n => `<div>${gtile(n, { w: 3, h: 2 })}</div>`).join('')}</div>` : `<p class="s" style="padding:0 20px 16px">Nada com “${esc(q)}”.</p>`; }
function bindSearch() {
  const b = O('bs'), on = ui.tab === 'buscar', bar = on && (b === 'peneira' || b === 'mapa'); $('#sf').innerHTML = bar ? (b === 'mapa' ? '<div id="mres"></div>' : '') + field : ''; $('#sf').className = b === 'mapa' ? 'm' : ''; if (!on) return; const q = $('#q');
  if (b === 'mapa') { const E = []; db.notes.forEach(n => outs(n).forEach(o => note(o.id) && E.push({ a: n.id, b: o.id }))); const g = MQ = new Graph($('#mq'), { accent: '#8FA6C4', style: O('node'), relief: O('relief'), layout: 'force', labels: true, onTap: n => openNote(n.id, 'half') }); g.tag = 'busca'; g.pad = { t: 84, b: 100, l: 6, r: 6 }; small.push(g); g.set({ nodes: db.notes.map(n => ({ id: n.id, title: n.title, kind: 'note', banner: n.banner, icon: n.icon?.k === 'im' ? null : n.icon })), edges: E, rails: [] }); g.fit(false, null, true); setTimeout(() => { if (MQ === g && !ui.q.trim()) g.fit(true, null, true); }, 700); }
  if (!q) return; q.value = ui.q; if (b === 'mapa' && ui.q) mapShelf();
  q.oninput = () => { ui.q = q.value; if (b === 'mapa') return mapShelf(); const r = $('#res'); if (b === 'peneira') flip(r, () => { r.innerHTML = sieve(); pageEl.scrollTop = 0; }); else r.innerHTML = b === 'direta' ? direct() : results(); };
}

/* ---------- ajustes ---------- */
const rw = (ic, t, o = {}) => { const v = o.sw != null ? `<span class="swt"></span>` : `<span class="v"><span class="el">${o.v || ''}</span>${o.a ? I('caret-right', 16) : ''}</span>`, tag = o.a ? 'button' : 'div'; return `<${tag} class="rw" ${o.a ? `data-a="${o.a}"` : ''} ${o.sw != null ? `role="switch" aria-checked="${o.sw}"` : ''}>${ic ? `<span class="tile">${I(ic, 20)}</span>` : ''}<span class="x"><span class="t">${t}</span>${o.s ? `<span class="s" style="display:block">${o.s}</span>` : ''}</span>${v}</${tag}>`; };
const NAMES = { pp: { oculta: 'Ocultas', topo: 'No topo', fim: 'No fim' }, theme: { dark: 'Escuro', light: 'Claro' }, node: { retrato: 'Retrato', metal: 'Metal', constelacao: 'Constelação' }, relief: { relevo: 'Relevo', nevoa: 'Névoa', malha: 'Malha' }, layout: { force: 'Livre', tree: 'Árvore', radial: 'Radial' }, banner: { fundido: 'Fundido', inteiro: 'Borda a borda', cartao: 'Solto' }, open: { ler: 'Leitura', editar: 'Edição' }, src: { formatado: 'Formatado', tags: 'Com as marcas' }, nav: { botoes: 'Três botões', gestos: 'Gestos' }, bs: { peneira: 'Peneira', mapa: 'Mapa', frase: 'Frase', direta: 'Direta', anterior: 'Anterior' }, home: { notas: 'Notas', grafo: 'Último grafo', mapa: 'Mapa dos espaços', retomar: 'Retomar', trilhos: 'Trilhos' }, nv: { mosaico: 'Mosaico', galeria: 'Galeria', trilha: 'Trilha', pilhas: 'Pilhas', folhas: 'Folhas', linhas: 'Linhas', pastas: 'Pastas', paginas: 'Páginas', completa: 'Completa' }, view: { galeria: 'Galeria', mosaico: 'Mosaico', lista: 'Lista', tabela: 'Tabela' } };
const pick = (ic, t, k, s) => rw(ic, t, { v: NAMES[k][opts[k]], a: 'opt:' + k, s });
const SUBS = {
  tent: ['Tentativas', () => `<p class="s pad" style="margin-bottom:16px">Escolha uma parte do app, passe pelas opções e toque em Usar.</p><div class="set">${[['lc', 'link'], ['bs', 'magnifying-glass'], ['nv', 'notebook'], ['cv', 'image'], ['home', 'device-mobile'], ['node', 'graph'], ['relief', 'map-trifold']].map(([k, i]) => rw(i, TOP[k][0], { s: `${TOP[k][1].length} opções`, v: TOP[k][1].find(v => v[0] === opts[k])?.[1], a: 'try:' + k })).join('')}</div><div class="set">${rw('list-checks', 'Seus apontamentos', { a: 'apont' })}</div>`],
  aparencia: ['Aparência', () => `<div class="set">${pick('moon', 'Tema', 'theme')}${rw('paint-brush-broad', 'Cor deste espaço', { v: `<i class="dot" style="background:${accent(ui.last)};width:20px;height:20px;display:block"></i>`, a: 'acc' })}${rw('text-aa', 'Fonte', { v: 'Montserrat' })}</div>`],
  grafo: ['Grafo', () => `<div class="set">${pick('graph', 'Ao abrir o app', 'home')}${pick('circle-half', 'Estilo dos nodes', 'node')}${pick('map-trifold', 'Fundo', 'relief')}${pick('tree-structure', 'Organização', 'layout')}${rw('text-aa', 'Mostrar títulos', { sw: opts.labels, a: 'tog:labels' })}</div>`],
  editor: ['Notas', () => `<div class="set">${pick('book-open-text', 'Abrir em', 'open')}${pick('image', 'Banner padrão', 'banner', 'Vale para notas sem escolha própria')}${pick('squares-four', 'Lista de notas', 'nv')}</div>`],
  md: ['Markdown', () => `<div class="set">${pick('note-pencil', 'Ao editar', 'src')}${rw('notebook', 'Ver todas as marcas numa nota', { a: 'go:markdown' })}</div><p class="s pad" style="margin:0 0 16px">Uma marca desligada aparece como texto comum. O arquivo não muda.</p>${MD.SYN.map(([t, L]) => `<h2 class="t pad" style="margin-bottom:8px">${t}</h2><div class="set">${L.map(([k, n, ex]) => rw('', n, { s: `<code class="mono">${esc(ex)}</code>`, sw: !MD.off.has(k), a: 'mdt:' + k })).join('')}</div>`).join('')}`],
  dados: ['Arquivos', () => `<div class="set">${rw('folder', 'Local', { s: 'Documentos, pasta Lineable' })}${rw('database', 'Refazer índice', { a: 'say:Índice refeito com ' + plural(db.notes.length, 'nota') })}${rw('export', 'Exportar tudo em .md', { a: 'say:No app, isso gera um arquivo zip' })}</div>`],
  acesso: ['Acessibilidade', () => `<div class="set">${rw('', 'Reduzir movimento', { s: 'Segue o sistema' })}${rw('', 'Tamanho do texto', { s: 'Segue o sistema' })}</div>`],
  sobre: ['Sobre', () => `<div class="set">${rw('', 'Versão', { v: '0.1.0' })}${rw('', 'Fontes e ícones', { s: FACE[O('font')] + ' (OFL), Phosphor (MIT), Fluent Emoji (MIT), SVG Logos (CC0)' })}</div>`],
  props: ['Propriedades', () => `<div class="set">${pick('eye', 'Mostrar nas notas', 'pp')}</div><div class="set">${db.props.map(p => rw(PT[p.type][1], esc(p.name), { s: PT[p.type][0], v: plural(used(p.id).length, 'nota'), a: 'editprop:' + p.id })).join('')}<button class="more" data-a="newprop" style="min-height:60px">${I('plus', 16)}Nova propriedade</button></div>`],
};
function settingsPage() {
  if (ui.sub) { const [t, f] = SUBS[ui.sub]; return `<div class="row" style="padding:0 8px;margin-bottom:16px;gap:2px;min-height:48px"><button class="ib" data-a="sub:" aria-label="Voltar">${I('caret-left')}</button><h1 class="h1">${t}</h1></div>${f()}`; }
  return `<h1 class="h1 pad" style="line-height:48px;margin-bottom:16px">Ajustes</h1><div class="set">${rw('sparkle', 'Tentativas', { s: 'Outras ideias para as telas', a: 'sub:tent' })}</div><div class="set">${rw('sun-dim', 'Aparência', { v: NAMES.theme[opts.theme], a: 'sub:aparencia' })}${rw('graph', 'Grafo', { v: NAMES.node[opts.node], a: 'sub:grafo' })}${rw('notebook', 'Notas', { v: NAMES.nv[opts.nv], a: 'sub:editor' })}</div><div class="set">${rw('sliders-horizontal', 'Propriedades', { v: db.props.length, a: 'sub:props' })}${rw('text-h', 'Markdown', { v: MD.off.size ? `${MD.off.size} ${MD.off.size === 1 ? 'desligada' : 'desligadas'}` : 'Tudo ligado', a: 'sub:md' })}${rw('database', 'Arquivos', { v: plural(db.notes.length, 'nota'), a: 'sub:dados' })}${rw('trash', 'Lixeira', { v: (db.trash || []).length || 'Vazia', a: 'trash' })}</div><div class="set">${rw('person-arms-spread', 'Acessibilidade', { a: 'sub:acesso' })}${rw('info', 'Sobre', { v: '0.1.0', a: 'sub:sobre' })}</div>`;
}

/* ---------- aberturas alternativas ---------- */
function resume() { const s = fold(ui.last), R = [...db.notes].sort((a, b) => b.at - a.at), n = R.find(x => x.banner) || R[0]; return `<button class="hero" data-a="enter:${s.id}" style="display:block;width:100%"><canvas data-g="${s.id}"></canvas><div><span class="h1" style="display:block">${esc(s.title)}</span><span class="s">${plural(deepN(s.id).length, 'nota')} no mapa</span></div></button><div class="pad" style="margin-top:20px"><button class="big1" data-note="${n.id}" style="background-image:${url(n.banner)}"><span><span class="h2" style="display:block">${esc(n.title)}</span><span class="c2" style="font-size:var(--f4);margin-top:4px">${esc(MD.plain(n.md))}</span></span></button></div><h2 class="h2 pad" style="margin:28px 0 12px">Outros espaços</h2><div class="shelf">${db.folders.filter(f => f.type === 'space' && f !== s).map(f => `<button data-a="enter:${f.id}">${cover(f)}<span class="t">${esc(f.title)}</span></button>`).join('')}</div><h2 class="h2 pad" style="margin:28px 0 8px">Recentes</h2><div class="pad">${R.filter(x => x !== n).slice(0, 5).map(line1).join('')}</div>`; }
function rails() { return `<h1 class="h1 pad" style="line-height:48px">Suas Lines</h1>${db.lines.map(l => `<section style="margin-top:28px"><div class="pad row"><h2 class="h2">${esc(l.title)}</h2><span class="s sp">${esc(fold(l.space).title)}</span><button class="chip" data-a="seeline:${l.id}">No grafo</button></div><div class="trk" style="--c:${l.color}">${l.nodes.map(i => note(i)).filter(Boolean).map(n => `<button data-note="${n.id}">${cover(n)}<span>${esc(n.title)}</span>${n.props.data ? `<span class="s" style="display:block">${fdate(n.props.data).slice(0, -5)}</span>` : ''}</button>`).join('')}</div></section>`).join('')}<h2 class="h2 pad" style="margin:36px 0 12px">Espaços</h2><div class="shelf">${db.folders.filter(f => f.type === 'space').map(f => `<button data-a="enter:${f.id}">${cover(f)}<span class="t">${esc(f.title)}</span></button>`).join('')}</div>`; }
function minis(root) { $$('canvas[data-g]', root).forEach(c => { const g = new Graph(c, { still: true, labels: false, accent: accent(c.dataset.g), style: O('node'), relief: O('relief') }); g.pad = c.closest('.hero') ? { t: 34, b: 70, l: 10, r: 10 } : g.pad; g.tag = 'mini'; small.push(g); g.set(graphData(c.dataset.g)); }); }

/* ---------- desenhar ---------- */
function render(keepScroll) { app.classList.remove('lc-no', 'lc-etiqueta', 'lc-fio'); app.classList.add('lc-' + O('lc'));
  const h = HM(); if (!ui.space && h === 'grafo') ui.space = ui.last; const isG = ui.tab === 'home' && (ui.space || h === 'mapa'); ge.hidden = !isG; pageEl.hidden = isG; chrome(); dock(); clearSmall('mini'); clearSmall('busca'); MQ = null; if (isG) bindSearch();
  if (isG) graphScreen(); else { const s = pageEl.scrollTop, tx = $('.tb', pageEl)?.scrollLeft; pageEl.innerHTML = ui.tab === 'home' ? (h === 'retomar' ? resume() : rails()) : { notas: notesPage, buscar: searchPage, ajustes: settingsPage }[ui.tab](); pageEl.scrollTop = keepScroll ? s : 0; if (keepScroll && tx) $$('.tb', pageEl).forEach(t => { t.scrollLeft = tx; }); minis(pageEl); bindSearch(); }
}
const refreshBack = () => render(true);
function refresh() { refreshBack(); const d = doc(); if (ed && d) { if (!note(ed.n.id)) return d.close(); ed.n = d.n = note(ed.n.id); if (ed.mode !== 'editar') ed.blocks = MD.parse(ed.n.md); paintNote(); } if (d) focusNodeSoft(); redraw(); }
function focusNodeSoft() { if (G && doc()) { G.sel = (ed?.n || doc().f)?.id; G.wake(); } }

/* ---------- propriedades (uma ou várias notas) ---------- */
let tgt = [];
const common = p => { const v = tgt.map(n => JSON.stringify(n.props[p] ?? null)); return v.every(x => x === v[0]) ? { v: tgt[0]?.props[p] } : { mixed: true }; };
const keyOf = pid => tgt.length === 1 && who() === tgt[0] ? 'prop:' + pid : '';
const byName = L => L.sort((a, b) => String(a).localeCompare(String(b), 'pt-BR', { sensitivity: 'base' }));
function addProp(L, key) {
  tgt = L; const here = key === 'addprop', rect = tapR;
  const body = q => { const P = db.props.filter(p => (!here || !(p.id in L[0].props)) && norm(p.name).includes(norm(q))), ex = db.props.some(p => norm(p.name) === norm(q.trim())); return P.map(p => { const v = common(p.id); return pi(`data-k="${p.id}"`, PT[p.type][1], esc(p.name), { s: here ? '' : v.mixed ? 'Diferentes' : pnil(v.v) ? '' : ptxt(p.id, [v.v].flat().join(', ')) }); }).join('') + (q.trim() && !ex ? pi(`data-new="${esc(q.trim())}"`, 'plus', `Criar “${esc(q.trim())}”`) : ''); };
  const s = new Pop(`${L.length > 1 ? `<p class="s ph">${plural(L.length, 'nota')}</p>` : ''}<input class="pq" id="pq" placeholder="Nome da propriedade" aria-label="Nome da propriedade" autocomplete="off"><div id="pl">${body('')}</div>`, { key, rect, title: 'Adicionar propriedade' }), q = $('#pq', s.el);
  q.oninput = () => { $('#pl', s.el).innerHTML = body(q.value); s.place(); };
  s.el.addEventListener('click', e => { const b = e.target.closest('[data-k],[data-new]'); if (!b) return; s.close(); b.dataset.k ? putProp(b.dataset.k, rect) : newProp(b.dataset.new, rect); }); return s;
}
/* Na nota aberta a linha aparece primeiro e o valor é editado nela. */
function putProp(pid, rect) { const n = tgt[0]; if (tgt.length === 1 && who() === n) { if (!(pid in n.props)) change('', () => { n.props[pid] = ''; }); tgt = [note(n.id)]; } else tapR = rect; valueEdit(pid); }
function valueEdit(pid, key = keyOf(pid)) {
  const p = prop(pid), c = common(pid), many = tgt.length > 1, rect = tapR, el = key && $$(`[data-a="${CSS.escape(key)}"]`, app).filter(x => x.offsetParent).pop();
  if (el && ['text', 'number', 'url'].includes(p.type)) return inline(pid, el);
  if (el && p.type === 'check') return setValue(String(!c.v), pid);
  const has = v => { const k = tgt.filter(n => [n.props[pid]].flat().includes(v)).length; return k === tgt.length ? 1 : k ? .5 : 0; };
  const mark = v => { const h = has(v); return h ? I(h === 1 ? 'check' : 'minus', 16) : ''; };
  const head = many ? `<p class="s ph">${c.mixed ? 'Valores diferentes em' : 'Muda em'} ${plural(tgt.length, 'nota')}</p>` : '', clear = many ? `<div class="pf"><button data-a="clearv">Limpar valor</button></div>` : '';
  let b = '', draw;
  if (p.type === 'multi') {
    b = `<input class="pq" id="vq" placeholder="Buscar ou criar" aria-label="Buscar ou criar" autocomplete="off" enterkeyhint="done"><div class="pgr" id="vl"></div>`;
    draw = s => { const q = $('#vq', s.el).value.trim(), V = byName(values(pid).map(v => v[0])), M = V.filter(v => norm(String(v)).includes(norm(q))); $('#vl', s.el).innerHTML = M.map(v => `<button class="po" data-a="setv:${esc(v)}" aria-pressed="${has(v) === 1}"><span class="el">${esc(v)}</span>${mark(v)}</button>`).join('') + (q && !V.some(v => norm(String(v)) === norm(q)) ? `<button class="po new" data-a="setv:${esc(q)}">${I('plus', 16)}<span class="el">Criar “${esc(q)}”</span></button>` : ''); s.place(); };
  } else if (p.type === 'select') b = `<div class="ps">${p.opts.map(([o, k]) => `<button data-a="setv:${esc(o)}" aria-pressed="${has(o) === 1}"><span class="tag c" style="--c:${k}">${esc(o)}</span>${mark(o)}</button>`).join('')}</div>${pi(`data-a="editprop:${pid}"`, 'pencil-simple', 'Editar opções')}`;
  else if (p.type === 'date') { b = '<div id="cal"></div>'; let m = new Date((c.v || iso(new Date())) + 'T12:00'); m.setDate(1); draw = s => { $('#cal', s.el).innerHTML = calHTML(m, c.v); $$('[data-m]', s.el).forEach(x => x.onclick = () => { m.setMonth(m.getMonth() + +x.dataset.m); draw(s); }); s.place(); }; }
  else if (p.type === 'check') b = `<div class="pgr">${[['true', 'Sim'], ['false', 'Não']].map(([v, t]) => `<button class="po" data-a="setv:${v}" aria-pressed="${String(c.v) === v}"><span>${t}</span></button>`).join('')}</div>`;
  else if (p.type === 'rating') b = `<div class="pstar">${[1, 2, 3, 4, 5].map(i => `<button data-a="setv:${i}" aria-label="${i} de 5" class="${i <= (c.v || 0) ? '' : 'off'}">${F('star', 24)}</button>`).join('')}</div>`;
  else b = `<input class="pq" id="vi" ${p.type === 'number' ? 'inputmode="decimal"' : ''} value="${esc(rawv(p, c.v))}" placeholder="${esc(p.name)}" aria-label="${esc(p.name)}" enterkeyhint="done">`;
  const s = new Pop(head + b + clear, { key, rect, title: p.name, full: p.type === 'date' || p.type === 'select' }); s.pid = pid; s.el.classList.add('t-' + p.type); s.x = s.over = null; s.draw = () => draw ? draw(s) : s.place(); s.draw();
  const q = $('#vq', s.el), i = $('#vi', s.el); if (q) { q.oninput = s.draw; q.onkeydown = e => { if (e.key !== 'Enter') return; e.preventDefault(); const t = q.value.trim(), h = byName(values(pid).map(v => v[0])).find(v => norm(String(v)) === norm(t)); if (t) setValue(h ?? t); }; }
  if (i) { i.focus(); i.onkeydown = e => { if (e.key === 'Enter') { e.preventDefault(); i.value.trim() ? setValue(i.value) : A.clearv(); } }; } return s;
}
const iso = d => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
function calHTML(m, v) {
  const y = m.getFullYear(), k = m.getMonth(), off = m.getDay(), N = new Date(y, k + 1, 0).getDate(), now = iso(new Date()), nm = m.toLocaleDateString('pt-BR', { month: 'long' });
  return `<div class="ch"><button class="ib" data-m="-1" aria-label="Mês anterior">${I('caret-left', 20)}</button><span class="t">${nm[0].toUpperCase() + nm.slice(1)} ${y}</span><button class="ib" data-m="1" aria-label="Próximo mês">${I('caret-right', 20)}</button></div>
  <div class="cg">${['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'].map(d => `<span>${d}</span>`).join('')}${Array.from({ length: N }, (_, i) => { const d = iso(new Date(y, k, i + 1)); return `<button data-a="setv:${d}" ${i ? '' : `style="grid-column:${off + 1}"`} class="${d === now ? 'now' : ''}" aria-pressed="${d === v}"><i>${i + 1}</i></button>`; }).join('')}</div>
  <div class="pf"><button data-a="setv:${now}">Hoje</button>${tgt.length === 1 && v ? '<button data-a="clearv">Limpar</button>' : ''}</div>`;
}
const rawv = (p, v) => v == null ? '' : p.type === 'number' ? String(v).replace('.', ',') : String(v);
const readv = (p, raw) => { raw = String(raw).trim(); if (raw === '') return ''; if (p.type === 'number' || p.type === 'rating') { const v = /^-?[\d.\s]*(,\d+)?$/.test(raw) ? parseFloat(raw.replace(/[.\s]/g, '').replace(',', '.')) : NaN; return isNaN(v) ? undefined : v; } return p.type === 'check' ? raw === 'true' : raw; };
/* Texto e número: a própria caixa vira campo, no mesmo lugar e do mesmo tamanho. */
function inline(pid, el) {
  const p = prop(pid), n = tgt[0], old = rawv(p, n.props[pid]), w = document.createElement('span'); w.className = el.className; w.style.cssText = el.style.cssText; w.innerHTML = `<input class="tag vin" ${p.type === 'number' ? 'inputmode="decimal"' : ''} value="${esc(old)}" aria-label="${esc(p.name)}" enterkeyhint="done">`; el.replaceWith(w); if (w.closest('td')) w.scrollIntoView({ block: 'nearest', inline: 'nearest' });
  const i = w.firstChild; let ok = 0; i.focus(); i.select();
  const end = keep => { if (ok) return; const v = readv(p, i.value); ok = 1; if (keep && i.value.trim() !== old) { if (v === undefined) toast('Digite um número.'); else { undoDb = JSON.stringify(db); n.props[pid] = v; n.mod = Date.now(); el.innerHTML = el.matches('.pc') ? pcIn(pid, v) : pv(pid, v); const b = $('#props'); if (b && ed?.n === n && !b.contains(w)) b.innerHTML = propLine(n); } } w.replaceWith(el); };
  i.onblur = () => end(true); i.onkeydown = e => { if (e.key === 'Enter') { e.preventDefault(); end(true); } else if (e.key === 'Escape') end(false); };
}
function setValue(raw, id) {
  const s = top()?.pid ? top() : null, pid = id || s.pid, p = prop(pid), n = tgt.length, ids = tgt.map(x => x.id), msg = n > 1 ? `${p.name}: ${n} notas alteradas` : ''; let v = readv(p, raw); if (v === undefined) return toast('Digite um número.');
  if (p.type === 'select' && n === 1 && tgt[0].props[pid] === v) v = '';
  change(msg, () => { if (p.type === 'multi') { const all = tgt.every(x => (x.props[pid] || []).includes(v)); tgt.forEach(x => { const a = (x.props[pid] || []).filter(y => y !== v); if (!all) a.push(v); x.props[pid] = a; }); } else tgt.forEach(x => x.props[pid] = v); });
  tgt = ids.map(note); if (p.type === 'multi' && s) { $('#vq', s.el).value = ''; s.draw(); } else s?.close();
}
function editProp(pid) {
  const p = prop(pid), U = used(pid); const s = menu(null, `<div class="sh"><input class="fld" id="pn" value="${esc(p.name)}" aria-label="Nome" style="font-weight:700"><button class="ib" data-a="delprop:${pid}" aria-label="Apagar propriedade" style="color:var(--red)">${I('trash')}</button></div><h3 class="t" style="margin:8px 0">Tipo</h3><div class="pgr">${Object.entries(PT).map(([k, [t, i]]) => po(`ptype:${pid}:${k}`, t, k === p.type, I(i, 20))).join('')}</div>${p.type === 'select' ? `<h3 class="t" style="margin:20px 0 8px">Opções</h3>${p.opts.map(([o, c], i) => `<div class="mi"><button class="ib" data-a="ocol:${pid}:${i}" aria-label="Trocar cor" style="margin-left:-12px"><i class="dot" style="background:${c};width:20px;height:20px"></i></button><input class="fld on" data-oi="${i}" value="${esc(o)}" aria-label="Opção" style="background:none;padding:0"></div>`).join('')}<button class="more" data-a="addopt:${pid}">${I('plus', 16)}Nova opção</button>` : ''}<h3 class="t" style="margin:20px 0 4px">Usada em ${plural(U.length, 'nota')}</h3>${U.map(n => `<button class="li" data-a="go:${n.id}">${cover(n)}<span class="t el" style="flex:1">${esc(n.title)}</span><span style="display:flex;gap:4px;overflow:hidden;max-width:46%">${pv(pid, n.props[pid])}</span></button>`).join('')}`, { tall: true });
  $('#pn', s.el).onchange = e => { const v = e.target.value.trim(); if (v) { const k = U.length; change(k ? `Nome trocado em ${plural(k, 'nota')}` : 'Nome trocado', () => { prop(pid).name = v; }); } };
  $$('[data-oi]', s.el).forEach(i => i.onchange = () => { const k = +i.dataset.oi, old = prop(pid).opts[k][0], v = i.value.trim(); if (!v || v === old) return; const c = used(pid).filter(n => n.props[pid] === old).length; change(`Opção trocada em ${plural(c, 'nota')}`, () => { prop(pid).opts[k][0] = v; db.notes.forEach(n => { if (n.props[pid] === old) n.props[pid] = v; }); }); }); s.pid = pid; return s;
}

/* ---------- ligar por imagem ---------- */
function picker({ back, title, from, many, single, done }) {
  const src = many || (from ? [from] : []), ids = src.map(n => n.id), tags = src.flatMap(n => n.props.tags || []), linked = from ? [...outs(from), ...ins(from)].map(o => o.id) : []; const st = { f: 'sug', q: '', on: [], label: '' };
  const pool = () => { let N = db.notes.filter(n => !ids.includes(n.id)); if (st.q.trim()) return find(st.q, N).map(n => [n]); if (st.f === 'sug') { return N.filter(n => single || !linked.includes(n.id)).map(n => { const t = (n.props.tags || []).filter(x => tags.includes(x)), near = src[0] && n.folder === src[0].folder; return [n, t.length ? 'Tag ' + t[0] : near ? 'Mesmo espaço' : '', t.length * 3 + (near ? 1 : 0) + (n.banner ? .5 : 0)]; }).filter(x => x[2] >= 1).sort((a, b) => b[2] - a[2]).slice(0, 12); } if (st.f === 'rec') return N.sort((a, b) => b.at - a.at).slice(0, 12).map(n => [n]); return N.filter(n => rootOf(n.folder)?.id === st.f).map(n => [n]); };
  const s = new Sheet('menu', `<div class="grab"></div><div class="sb"><div class="sh"><h2 class="h2">${esc(title)}</h2></div><label class="search">${I('magnifying-glass', 20)}<input id="lq" placeholder="Buscar nota" autocomplete="off"></label><div class="chips" style="margin:12px -20px 20px;padding-inline:20px" id="lf"></div><div class="gal" id="lg"></div></div><div class="sf" id="lt" hidden></div>`, { tall: true, onClose: back });
  const draw = () => { $('#lf').innerHTML = [['sug', 'Sugeridas'], ['rec', 'Recentes'], ...db.folders.filter(f => f.type === 'space').map(f => [f.id, f.title])].map(([i, t]) => `<button class="chip ${st.f === i && !st.q ? 'on' : ''}" data-f="${i}">${esc(t)}</button>`).join(''); const P = pool(); $('#lg').innerHTML = P.map(([n, why]) => `<button class="cd ${st.on.includes(n.id) ? 'on' : ''}" data-l="${n.id}">${cover(n, single ? '' : chk)}<span class="t c2">${esc(n.title)}</span><span class="s">${esc(linked.includes(n.id) ? 'Já ligada' : why || fold(n.folder)?.title || '')}</span></button>`).join('') || '<p class="s">Nenhuma nota encontrada.</p>'; const t = $('#lt'); t.hidden = !st.on.length; if (st.on.length) t.innerHTML = `<div class="tray">${st.on.slice(0, 6).map(i => cover(note(i))).join('')}</div><div class="chips" style="margin:0 -20px 12px;padding-inline:20px">${[['', 'Sem rótulo'], ...['faz parte de', 'inspirou', 'depende de', 'fica em'].map(x => [x, x[0].toUpperCase() + x.slice(1)])].map(([v, l]) => `<button class="chip ${st.label === v ? 'on' : ''}" data-r="${v}">${l}</button>`).join('')}</div><button class="btn m w" data-ok>Ligar ${plural(st.on.length, 'nota')}</button>`; };
  s.el.addEventListener('click', e => { const f = e.target.closest('[data-f]'), l = e.target.closest('[data-l]'), r = e.target.closest('[data-r]'); if (f) { st.f = f.dataset.f; st.q = $('#lq').value = ''; } else if (l) { const i = l.dataset.l; if (single) { s.close(); return done([i]); } st.on = st.on.includes(i) ? st.on.filter(x => x !== i) : [...st.on, i]; } else if (r) st.label = r.dataset.r; else if (e.target.closest('[data-ok]')) { s.close(); return done(st.on, st.label); } else return; draw(); });
  $('#lq').oninput = e => { st.q = e.target.value; draw(); }; draw(); return s;
}

/* ---------- ícone e banner ---------- */
let ipTab = 'ph', ipCol = PAL[0];
function iconSheet(x) {
  const ic = x.icon, T = [['ph', 'Ícones'], ['em', 'Emojis'], ['tx', 'Letras'], ['im', 'Banner']], col = `<div class="sws" style="margin-bottom:12px">${PAL.map(c => `<button data-a="icol:${c}" class="${ipCol === c ? 'on' : ''}" aria-label="Cor ${c}" style="--c:${c}"><i></i></button>`).join('')}</div>`;
  const b = ipTab === 'ph' ? col + `<div class="pk" style="color:${ipCol}">${Object.keys(IC.duo).map(n => `<button data-a="iset:ph:${n}" aria-label="${n}" class="${ic?.k === 'ph' && ic.n === n ? 'on' : ''}">${svg(IC.duo[n], 30)}</button>`).join('')}</div>` : ipTab === 'em' ? `<div class="pk">${Object.keys(IC.em).map(n => `<button data-a="iset:em:${n}" aria-label="${n}" class="${ic?.k === 'em' && ic.n === n ? 'on' : ''}">${svg(IC.em[n], 30, 32)}</button>`).join('')}</div>` : ipTab === 'tx' ? col + `<input class="fld" id="itx" maxlength="2" value="${esc(ic?.k === 'tx' ? ic.n : x.title.slice(0, 1))}" aria-label="Uma ou duas letras"><button class="btn m w" data-a="itx" style="margin-top:12px">Usar letras</button>` : x.banner ? `<div class="row"><span class="tile" style="--z:96px;background-image:${url(x.banner)}"></span><button class="btn m" data-a="iset:im:">Usar recorte do banner</button></div>` : '<p class="s">Esta nota ainda não tem banner.</p>';
  return menu('Ícone', `<div class="seg" style="margin-bottom:16px;width:100%">${T.map(([i, t]) => `<button data-a="itab:${i}" aria-pressed="${ipTab === i}" style="flex:1;justify-content:center;padding:0">${t}</button>`).join('')}</div>${b}`, { tall: true, act: ic ? '<button class="chip" data-a="iset:no:">Sem ícone</button>' : '' });
}
const setIcon = v => { ed.n.icon = v; closeMenus(); refresh(); };
function bannerSheet(x) { const m = bmode(x); return menu('Banner', `${x.banner ? `<div class="bm">${[['fundido', 'Fundido'], ['inteiro', 'Borda a borda'], ['cartao', 'Solto'], ['nenhum', 'Sem banner']].map(([k, t]) => `<button data-a="bmode:${k}" class="${k} ${m === k ? 'on' : ''}"><span class="ph" style="display:block"><b style="background-image:${url(x.banner)}"></b></span>${t}</button>`).join('')}</div><label style="display:block;margin-top:20px"><span class="t">Enquadramento</span><input type="range" id="fy" min="0" max="100" value="${x.fy ?? 50}"></label>` : ''}<h3 class="t" style="margin:16px 0 12px">Imagem</h3><div class="bi">${IMGS.map(i => `<button data-a="bimg:${i}" aria-label="Imagem ${i}" class="${x.banner === i ? 'on' : ''}" style="background-image:${url(i)}"></button>`).join('')}</div><p class="s" style="margin-top:12px">No app, a galeria do celular aparece aqui.</p>`, { sheet: 1 }); }

/* ---------- cartão da nota no mosaico ---------- */
let cardIds = [];
function cardSheet(ids) { cardIds = ids; const s = menu(ids.length > 1 ? `Cartão de ${plural(ids.length, 'nota')}` : 'Cartão', '<div id="cardb"></div>', { tall: true }); cardDraw(); return s; }
function cardDraw() {
  const L = cardIds.map(note).filter(Boolean), n = L[0], c = n.card || {}, el = $('#cardb'); if (!el) return;
  const w = c.w || 3, h = c.h || (c.w ? ((nLinks(n) >= 3 && n.banner && w > 2) || c.face === 'texto' ? 4 : 2) : (nLinks(n) >= 3 && n.banner) || c.face === 'texto' ? 4 : 2), S = shows(n, w, h), f = c.face || 'banner';
  const opt = (k, v, t, g) => `<button data-a="cset:${k}:${v}" aria-pressed="${String(c[k] || 0) === String(v)}">${g}<span>${t}</span></button>`, bars = (...W) => `<i class="gw">${W.map((x, i) => `<b style="flex:${x}" class="${i ? '' : 'on'}"></b>`).join('')}</i>`, col = p => `<i class="gw v"><b class="on" style="height:${p}%"></b></i>`;
  const sw = (k, t) => `<button class="mi" data-a="ctog:${k}" role="switch" aria-checked="${!!S[k]}" ${f === 'so' ? 'disabled' : ''}><span>${t}</span><span class="swt"></span></button>`;
  el.innerHTML = `<div class="cpv"><div style="width:${w / 6 * 100}%;height:${h * 60 + (h - 1) * 8}px">${gtile(n, { w, h }).replace('data-note', 'data-x')}</div></div>
  <h3 class="t">Largura</h3><div class="szs">${opt('w', 0, 'Auto', I('sparkle', 20))}${opt('w', 6, 'Inteira', bars(1))}${opt('w', 4, '2/3', bars(2, 1))}${opt('w', 3, '1/2', bars(1, 1))}${opt('w', 2, '1/3', bars(1, 1, 1))}</div>
  <h3 class="t">Altura</h3><div class="szs">${opt('h', 0, 'Auto', I('sparkle', 20))}${opt('h', 2, 'Baixa', col(40))}${opt('h', 3, 'Média', col(68))}${opt('h', 4, 'Alta', col(100))}</div>
  <h3 class="t">Aparência</h3><div class="seg" style="margin:12px 0 16px">${[['banner', 'Banner'], ['texto', 'Página'], ['so', 'Só banner']].map(([k, t]) => `<button data-a="cset:face:${k}" aria-pressed="${f === k}" style="flex:1;justify-content:center;padding:0 4px">${t}</button>`).join('')}</div>
  ${sw('t', 'Título')}${sw('d', 'Descrição')}${sw('e', 'Última edição')}${sw('s', 'Status')}
  ${L.length === 1 ? `<label style="display:block;margin-top:20px"><span class="t" style="display:block;margin-bottom:8px">Texto da descrição</span><input class="fld" id="cdesc" value="${esc(n.desc || '')}" placeholder="Uma frase sobre a nota" autocomplete="off"></label>` : ''}
  <button class="btn w" data-a="cauto" style="margin-top:20px" ${L.some(n => n.card) ? '' : 'disabled'}>Voltar ao automático</button>`;
  const i = $('#cdesc'); if (i) i.onchange = () => { n.desc = i.value.trim(); cardDraw(); refreshBack(); };
}

/* ---------- capa do espaço ---------- */
function coverSheet(id) { const f = fold(id); return menu('Capa de ' + f.title, `<div class="cvb" style="background-image:${f.banner ? url(f.banner) : 'none'};background-color:${f.accent};margin-bottom:20px"><span class="cvn"><span class="t">${esc(f.title)}</span></span></div><div class="bi">${IMGS.map(i => `<button data-a="cimg:${id}:${i}" aria-label="Imagem ${i}" class="${f.banner === i ? 'on' : ''}" style="background-image:${url(i)}"></button>`).join('')}</div><p class="s" style="margin-top:12px">No app, a galeria do celular aparece aqui.</p>`, { tall: true }); }

/* ---------- imagem do espaço ---------- */
function spaceSheet(cv) {
  const S = db.folders.filter(f => f.type === 'space'), cur = rootOf(ui.space || ui.last)?.id, nm = f => `<span class="t" style="display:block;font-size:var(--f3)">${esc(f.title)}</span><span class="s">${plural(deepN(f.id).length, 'nota')}</span>`, ck = f => f.id === cur ? `<span class="cur">${I('check', 16)}</span>` : '';
  const pics = f => { const P = [...new Set(deepN(f.id).sort((a, b) => b.at - a.at).map(n => n.banner).filter(Boolean))].slice(0, 3); return P.length ? P : f.banner ? [f.banner] : []; };
  const V = {
    capa: () => `<div class="cvs">${S.map(f => `<div class="cvb" style="${f.banner ? `background-image:${url(f.banner)}` : `background:${f.accent}`}">${ck(f)}<button class="cvn" data-a="enter:${f.id}">${nm(f)}</button><button class="ib cve" data-a="cover:${f.id}" aria-label="Trocar capa de ${esc(f.title)}">${I('image', 20)}</button></div>`).join('')}</div>`,
    colagem: () => `<div class="cvg">${S.map(f => { const P = pics(f); return `<button data-a="enter:${f.id}"><span class="fan n${P.length}" style="--c:${f.accent}">${P.map(b => `<i style="background-image:${url(b)}"></i>`).reverse().join('')}${ck(f)}</span>${nm(f)}</button>`; }).join('')}</div>`,
    emblema: () => `<div class="cvg">${S.map(f => `<button data-a="enter:${f.id}"><span class="emb2" style="background:${f.accent}">${f.icon?.k === 'ph' ? svg(IC.duo[f.icon.n], 150) : ''}${ck(f)}</span>${nm(f)}</button>`).join('')}</div>`,
  };
  return menu('Espaços', V[cv](), { tall: true, act: `<button class="ib" data-a="newspace" aria-label="Novo espaço">${I('plus')}</button>` });
}

/* ---------- menus ---------- */
function nodeMenu(id) { const x = any(id), n = note(id); G.sel = id; G.wake(); menu(null, `<p class="t ph el">${esc(x.title)}</p>${n ? item('link', 'Ligar a outra nota', 'link:' + id) + item('path', 'Adicionar a uma Line', 'toline:' + id) + item('sliders-horizontal', 'Propriedades', 'propsof:' + id) + item('trash', 'Mover para a lixeira', 'del:' + id, { red: 1 }) : item('graph', 'Entrar', 'enter:' + id) + item('plus', 'Criar aqui', 'createin:' + id)}`, { onClose: () => { if (!doc()) { G.sel = null; G.wake(); } } }); }
let cr = null;
function createSheet(folder, type = 'note') {
  cr = { type, folder: folder || doc()?.f?.id || (ui.tab === 'notas' && ui.lib !== 'tudo' ? ui.lib : ui.space || ui.last), title: '', link: null };
  createOpen(); setTimeout(() => $('#ct')?.focus({ preventScroll: true }), 360);
}
function createOpen() { menu(null, '<div id="cb"></div>', { foot: '<button class="btn m w" data-a="docreate">Criar</button>' }); drawCreate(); }
function drawCreate() { const T = [['note', 'Nota', 'file-text'], ['static', 'Pasta', 'folder'], ['sub', 'Sub-espaço', 'graph'], ['space', 'Espaço', 'planet'], ['line', 'Line', 'path']]; $('#cb').innerHTML = `<div class="chips" style="margin:0 -20px 16px;padding-inline:20px">${T.map(([i, t, c]) => `<button class="chip ${cr.type === i ? 'on' : ''}" data-a="ctype:${i}" data-keep>${t}</button>`).join('')}</div><input id="ct" class="h1" value="${esc(cr.title)}" placeholder="${{ note: 'Título da nota', static: 'Nome da pasta', sub: 'Nome do sub-espaço', space: 'Nome do espaço', line: 'Nome da Line' }[cr.type]}" aria-label="Título" style="width:100%;border:0;background:none;outline:0;padding:4px 0 16px" autocomplete="off">${cr.type !== 'space' ? `<button class="mi" data-a="cfold">${I('folder')}<span>Salvar em</span><span class="s">${esc(fold(cr.folder)?.title || '')}</span></button>` : ''}${cr.type === 'note' ? `<button class="mi" data-a="clink">${I('link')}<span>Ligar a</span><span class="s">${cr.link ? esc(any(cr.link).title) : 'Nenhuma'}</span></button>` : ''}`; const t = $('#ct'); t.oninput = () => cr.title = t.value; t.onkeydown = e => { if (e.key === 'Enter') A.docreate(); }; }
const foldRows = a => db.folders.map(f => `<button class="li" ${a}${f.id}" style="padding-left:${f.parent ? 24 : 0}px">${cover(f)}<span class="t">${esc(f.title)}</span></button>`).join('');
const foldPick = (title, cb) => { const s = menu(title, foldRows('data-k="')); s.el.addEventListener('click', e => { const b = e.target.closest('[data-k]'); if (b) { closeMenus(); cb(b.dataset.k); } }); };
const linePick = L => { const s = menu(L.length > 1 ? `Colocar ${L.length} notas em` : 'Adicionar à Line', db.lines.map(l => `<button class="mi" data-k="${l.id}"><i class="dot" style="background:${l.color};width:16px;height:16px"></i><span>${esc(l.title)}</span><span class="s">${plural(l.nodes.length, 'nota')}</span></button>`).join('')); s.el.addEventListener('click', e => { const b = e.target.closest('[data-k]'); if (!b) return; s.close(); closeMenus(); change(`Adicionado a ${db.lines.find(l => l.id === b.dataset.k).title}`, () => { const l = db.lines.find(l => l.id === b.dataset.k); L.forEach(i => l.nodes.includes(i) || l.nodes.push(i)); }); ui.sel = null; render(true); }); };
function trash(ids) { change(ids.length > 1 ? `${ids.length} notas na lixeira` : `${note(ids[0]).title} na lixeira`, () => { db.trash = [...(db.trash || []), ...ids.map(note)]; db.notes = db.notes.filter(n => !ids.includes(n.id)); db.lines.forEach(l => l.nodes = l.nodes.filter(i => !ids.includes(i))); }); }
const segO = (k, L) => `<div class="seg" style="width:100%;margin:8px 0 20px">${L.map(v => `<button data-a="seto:${k}:${v}" aria-pressed="${opts[k] === v}" style="flex:1;justify-content:center;padding:0 4px">${NAMES[k][v]}</button>`).join('')}</div>`;
const sel = () => [...ui.sel].map(note);
const setO = (k, v) => { opts[k] = v; store.set(opts); };

/* ---------- ações ---------- */
const A = {
  try(k) { st.t = k; st.i[k] = Math.max(0, TOP[k][1].findIndex(v => v[0] === opts[k])); proto('sugestoes'); }, apont() { proto('apontamentos'); },
  fab() { ui.fab = !ui.fab; dock(); }, noop() { }, tab(t) { if (ui.tab === t && t === 'home' && HM() !== 'grafo') ui.space = null; else if (t === 'home' && ui.tab === 'home') G?.fit(); if (t === ui.tab && ui.sub) ui.sub = null; doc()?.close(); closeMenus(); ui.tab = t; ui.sel = null; render(); },
  undo() { if (!undoDb) return; const id = ed?.n.id; db = JSON.parse(undoDb); undoDb = null; if (id && note(id)) { ed.n = note(id); ed.blocks = MD.parse(ed.n.md); ed.act = -1; } $('#toast').classList.remove('on'); refresh(); },
  back() { if (ui.fab) return A.fab(); if (top()?.kind === 'menu') return top().close(); if (ui.sel) return A.selend(); if (doc()) return doc().at === 'full' && !wide() && ui.tab === 'home' ? doc().go('half') : doc().close(); if (ui.sub) return A.sub(''); if (ui.focus) return A.focus(''); if (ui.tab === 'notas' && ui.lib !== 'tudo' && O('nv') === 'pilhas') return A.lib('tudo'); const f = fold(ui.space); if (ui.tab === 'home' && (f?.parent || (f && HM() !== 'grafo'))) return A.up(); if (ui.tab !== START()) A.tab(START()); },
  homekey() { closeMenus(); doc()?.close(); ui.sel = null; ui.sub = null; ui.tab = START(); ui.space = HM() === 'grafo' ? ui.last : null; ui.focus = null; render(); }, recent() { A.tab('buscar'); },
  up() { doc()?.close(); const p = fold(ui.space)?.parent; ui.space = p || null; ui.focus = null; render(); },
  fit() { G.fit(true, null, true); }, focus(id) { ui.focus = G.focus = id || null; G.wake(); overlay(); if (id) G.fit(true, G.rails.find(r => r.id === id)?.nodes.map(n => n.id)); else G.fit(); },
  seeline(id) { const l = db.lines.find(x => x.id === id); show(l.space); A.focus(id); },
  line(id) { const l = db.lines.find(x => x.id === id); menu(l.title, `<p class="s" style="margin:-8px 0 20px">Na ordem em que você montou</p>${l.nodes.map(note).filter(Boolean).map((n, i) => `<button class="st" data-a="go:${n.id}" style="--c:${l.color}"><span><b>${i + 1}</b></span><span>${cover(n)}<span class="t" style="display:block">${esc(n.title)}</span><span class="s">${n.props.data ? fdate(n.props.data) : esc(n.props.status || '')}</span></span></button>`).join('')}`, { tall: true }); },
  spaces() { const cv = O('cv'); if (cv !== 'grafo') return spaceSheet(cv); const s = menu('Espaços', `${db.folders.filter(f => f.type === 'space').map(f => `<button class="spr" data-a="enter:${f.id}"><canvas data-g="${f.id}"></canvas><span style="flex:1"><span class="t" style="display:block;font-size:var(--f3)">${esc(f.title)}</span><span class="s">${plural(deepN(f.id).length, 'nota')}</span></span>${f.id === rootOf(ui.space)?.id ? I('check') : ''}</button>`).join('')}<button class="mi" data-a="newspace" style="margin-top:8px">${I('plus')}<span>Novo espaço</span></button>`, { sheet: 1, onClose: () => clearSmall('mini') }); minis(s.el); },
  newspace() { closeMenus(); createSheet(null, 'space'); }, newline() { createSheet(ui.space, 'line'); }, create() { createSheet(); }, createin(id) { closeMenus(); createSheet(id); },
  gview() { return menu('Grafo', `<span class="t">Organização</span>${segO('layout', ['force', 'tree', 'radial'])}<span class="t">Nodes</span>${segO('node', ['retrato', 'metal', 'constelacao'])}<span class="t">Fundo</span>${segO('relief', ['relevo', 'nevoa', 'malha'])}<button class="rw" data-a="tog:labels" role="switch" aria-checked="${opts.labels}"><span class="x t">Mostrar títulos</span><span class="swt"></span></button>`); },
  seto(k, v) { setO(k, v); delete trial[k]; const inG = $('.pop [data-a^="seto"]'); if (k === 'layout') gKey = ''; render(true); if (inG) reopen(() => A.gview()); }, opt(k) { const s = menu({ pp: 'Mostrar nas notas', theme: 'Tema', home: 'Ao abrir o app', node: 'Estilo dos nodes', relief: 'Fundo', layout: 'Organização', open: 'Abrir em', banner: 'Banner padrão', view: 'Visualização', nv: 'Lista de notas' }[k], Object.entries(NAMES[k]).map(([v, t]) => `<button class="mi" data-k="${v}"><span>${t}</span><span class="s">${opts[k] === v ? I('check') : ''}</span></button>`).join('')); s.el.addEventListener('click', e => { const b = e.target.closest('[data-k]'); if (!b) return; setO(k, b.dataset.k); if (k === 'home') ui.space = HM() === 'grafo' ? ui.last : null; if (['layout', 'theme'].includes(k)) gKey = ''; closeMenus(); render(true); }); },
  tog(k) { if (k === 'detail') ui.exp = new Set([...ui.exp].filter(i => i.startsWith('f:'))); setO(k, !opts[k]); $$(`[data-a="tog:${k}"]`).forEach(b => b.setAttribute('aria-checked', opts[k])); render(true); },
  acc() { const s = menu('Cor de ' + fold(ui.last).title, `<div class="sws">${PAL.map(c => `<button data-k="${c}" class="${accent(ui.last) === c ? 'on' : ''}" style="--c:${c}" aria-label="Cor ${c}"><i></i></button>`).join('')}</div>`); s.el.addEventListener('click', e => { const b = e.target.closest('[data-k]'); if (b) { fold(ui.last).accent = b.dataset.k; s.close(); render(true); } }); },
  sub(s) { ui.sub = s || null; render(); }, say(m) { toast(m); }, trash() { const T = db.trash || []; menu('Lixeira', T.length ? T.map(n => `<div class="li">${cover(n)}<span class="t sp">${esc(n.title)}</span><button class="chip" data-a="restore:${n.id}">Restaurar</button></div>`).join('') : '<p class="s">Nada na lixeira.</p>', { sheet: 1 }); },
  restore(id) { const n = db.trash.find(x => x.id === id); db.trash = db.trash.filter(x => x !== n); db.notes.push(n); closeMenus(); refresh(); toast(`${n.title} restaurada`); },
  enter(id) { const s = fold(id); if (doc() || top()) { doc()?.close(); closeMenus(); } if (ui.tab === 'home' && !ui.space && HM() === 'mapa') enter(id); else show(id); }, go(id, sec) { goTo(id, sec && decodeURIComponent(sec)); },
  closedoc() { doc()?.close(); }, mode(m) { if (ed.raw) ed.blocks = MD.parse(ed.n.md); ed.mode = m; ed.raw = opts.src === 'tags'; ed.act = -1; if (m === 'editar' && doc().at !== 'full') doc().go('full'); refreshBack(); paintNote(); focusNodeSoft(); },
  raw(v) { const on = v == null ? !ed.raw : v === '1'; if (on === !!ed.raw) return; if (ed.raw) ed.blocks = MD.parse(ed.n.md); else save(); ed.raw = on; setO('src', on ? 'tags' : 'formatado'); ed.act = -1; paintNote(); }, check(i) { const b = ed.blocks[i]; b.s = b.s === 'x' ? ' ' : 'x'; save(); if (ed.mode === 'editar' && +i === ed.act) redo(b, mx(host())); else paintMd(); },
  fold(i) { const b = ed.blocks[i]; b.open = !(b.open ?? b.f === '+'); paintMd(); }, copy(i) { navigator.clipboard?.writeText(ed.blocks[i].x).then(() => toast('Código copiado'), () => toast('Não deu para copiar aqui.')); }, sec(s) { toSec(decodeURIComponent(s)); }, tagq(t) { closeMenus(); doc()?.close(); ui.q = t; A.tab('buscar'); },
  fnt(id) { const e = document.getElementById('fn-' + id); if (!e) return toast('Falta o texto desta nota de rodapé.'); e.scrollIntoView({ block: 'center' }); e.classList.add('hi'); setTimeout(() => e.classList.remove('hi'), 1200); },
  mk(t) { t = decodeURIComponent(t); const f = ed?.n.folder || ui.last, id = slug(t); db.notes.push({ id, title: t, desc: '', folder: f, banner: null, bmode: null, icon: null, props: {}, links: [], md: '', at: Date.now(), mod: Date.now() }); refresh(); openNote(id, 'full'); toast(`${t} criada`); },
  bset(k, ...v) { v = v.join(':'); const b = ed.blocks[ed.act]; if (!b) return; const h = host(), x = b.t !== 'code' && b.t !== 'hr' && h ? mx(h) : null; if (k === 'lv') { const p = ed.blocks[ed.act - 1], mxl = p && MD.LIST[p.t] ? (p.lv || 0) + 1 : 0; b.lv = Math.max(0, Math.min((b.lv || 0) + +v, mxl, 4)); } else b[k] = v; if (x != null) redo(b, x); else { save(); activate(ed.act); } },
  bdel() { save(); undoDb = JSON.stringify(db); ed.blocks.splice(ed.act, 1); ed.act = -1; save(); paintMd(); toast('Bloco apagado', true); },
  tb(k) { const b = ed.blocks[ed.act], T = MD.table(b.x); let [r, c] = ed.cell || [0, 0]; if (k === 'row') { T.rows.splice(++r, 0, T.al.map(() => '')); } else if (k === 'col') { c++; T.al.splice(c, 0, ''); T.rows.forEach(R => R.splice(c, 0, '')); } else if (k === 'al') T.al[c] = { '': 'c', c: 'r', r: '' }[T.al[c]]; else if (k === 'drow') { if (!r || T.rows.length < 3) return toast('A tabela precisa do título e de uma linha.'); T.rows.splice(r, 1); r = Math.min(r, T.rows.length - 1); } else { if (T.al.length < 2) return toast('A tabela precisa de uma coluna.'); T.al.splice(c, 1); T.rows.forEach(R => R.splice(c, 1)); c = Math.min(c, T.al.length - 1); } b.x = MD.tstr(T); save(); ed.cell = [r, c]; activate(ed.act); },
  pickimg() { const b = ed.raw ? null : ed.blocks[ed.act]?.t === 'img' ? ed.blocks[ed.act] : null, s = menu('Imagem', `<div class="bi">${IMGS.map(i => `<button data-k="${i}" aria-label="Imagem ${i}" class="${b?.u === i ? 'on' : ''}" style="background-image:${url(i)}"></button>`).join('')}</div><p class="s" style="margin-top:12px">No app, a galeria do celular aparece aqui.</p>`, { tall: true }); s.el.addEventListener('click', e => { const k = e.target.closest('[data-k]')?.dataset.k; if (!k) return; s.close(); if (ed.raw) return rawIns(`\n\n![](${k})\n\n`); if (b) { b.u = k; save(); activate(ed.act); } else insertBlock({ t: 'img', x: '', u: k }); }); },
  lk(k) { const L = LK; if (k === 'open') { closeMenus(); if (!L.out) return goTo(ref(L.to.split('#')[0])?.id || L.to); if (/^(https?|mailto|tel):/i.test(L.to)) window.open(L.to, '_blank', 'noopener'); else toast('No app, isso abre o arquivo'); return; }
    if (k === 'big' && !L.big) { lkset(L.b.x.trim() === L.raw ? '' : L.txt || (L.out ? web(L.to).t : ref(L.to)?.title || L.to)); L.b.x = L.b.x.trim(); const e = { t: 'embed', x: L.to }; ed.blocks.splice(L.b.x ? L.i + 1 : L.i, L.b.x ? 0 : 1, e); save(); paintMd(); return closeMenus(); } if (k === 'line' && L.big) { ed.blocks[L.i] = { t: 'p', x: L.out ? L.to : `[[${L.to}]]` }; save(); ed.act = -1; paintMd(); return closeMenus(); }
    if (k === 'swap') { closeMenus(); return linkSheet(t => { if (L.big) L.b.x = MD.parse(t)[0].x; else { LK = L; lkset(t); } save(); paintMd(); }, null, L.big); } if (k === 'off') lkset(L.txt || (L.out ? web(L.to).t : ref(L.to)?.title || L.to)); if (k === 'del') { if (L.big) { ed.blocks.splice(L.i, 1); ed.act = -1; save(); paintMd(); } else lkset(''); } closeMenus(); },
  mdt(k) { MD.off.has(k) ? MD.off.delete(k) : MD.off.add(k); setO('mdoff', [...MD.off]); render(true); },
  addprop() { addProp([who()], 'addprop'); }, prop(id) { tgt = [who()]; valueEdit(id); },
  pname(id) { const p = prop(id), s = new Pop(pi(`data-a="editprop:${id}"`, 'pencil-simple', 'Editar propriedade') + pi(`data-a="rmprop:${id}"`, 'minus', 'Tirar desta nota'), { key: 'pname:' + id, title: p.name }); s.el.classList.add('sm'); }, rmprop(id) { top().close(); const n = who(); change(`${prop(id).name} saiu da nota`, () => { delete n.props[id]; }); },
  propsof(id) { propsPop(id); }, cell(n, p) { tgt = [note(n)]; valueEdit(p, `cell:${n}:${p}`); }, setv(...v) { setValue(v.join(':')); }, 
  clearv() { const s = top(), ids = tgt.map(n => n.id); s.close(); change(ids.length > 1 ? `${prop(s.pid).name}: ${ids.length} notas alteradas` : '', () => tgt.forEach(n => { n.props[s.pid] = ''; })); tgt = ids.map(note); },
  newprop() { tgt = []; const s = new Pop('<input class="pq" id="np" placeholder="Nome da propriedade" aria-label="Nome" autocomplete="off">' + typeRows(), { rect: tapR, full: 1 }); $('#np', s.el).focus(); s.el.addEventListener('click', e => { const b = e.target.closest('[data-t]'); if (!b) return; const v = $('#np', s.el).value.trim(); if (!v) { $('#np', s.el).focus(); return toast('Dê um nome primeiro.'); } if (db.props.some(p => norm(p.name) === norm(v))) return toast('Já existe uma com esse nome.'); s.close(); addType(v, b.dataset.t); }); },
  editprop(id) { closeMenus(); editProp(id); }, delprop(id) { const U = used(id).length; closeMenus(); change(`${prop(id).name} removida de ${plural(U, 'nota')}`, () => { db.props = db.props.filter(p => p.id !== id); db.notes.forEach(n => delete n.props[id]); if (ui.group === id) ui.group = ''; }); },
  ptype(id, t) { if (prop(id).type === t) return; change('Tipo trocado', () => { const p = prop(id); p.type = t; if (t === 'select') { p.opts = values(id).map(([v], i) => [String(v), PAL[i % PAL.length]]); db.notes.forEach(n => { if (Array.isArray(n.props[id])) n.props[id] = n.props[id][0]; }); } if (t === 'multi') db.notes.forEach(n => { if (n.props[id] != null) n.props[id] = [n.props[id]].flat().map(String); }); }); reopen(() => editProp(id)); },
  ocol(id, i) { const o = prop(id).opts[i]; o[1] = PAL[(PAL.indexOf(o[1]) + 1) % PAL.length]; refreshBack(); reopen(() => editProp(id)); }, addopt(id) { prop(id).opts.push(['Nova opção', PAL[prop(id).opts.length % PAL.length]]); reopen(() => editProp(id)); },
  link(id) { closeMenus(); const n = note(id); picker({ title: 'Ligar ' + n.title, from: n, done: (L, label) => change(`${plural(L.length, 'nota')} ${L.length > 1 ? 'ligadas' : 'ligada'} a ${n.title}`, () => L.forEach(t => note(id).links.push({ to: t, label: label || undefined }))) }); },
  toline(id) { linePick([id]); }, del(id) { closeMenus(); if (ed?.n.id === id) doc()?.close(); trash([id]); },
  blockturn() { editPop('blockpop', () => turn(ed.blocks[ed.act]), /^$/, 'Transformar em'); },
  blockpop() { editPop('blockpop', () => { const b = ed.blocks[ed.act], o = blockOpts(b), x = !['table', 'code', 'hr', 'img', 'embed'].includes(b.t); return (o ? `<div class="pgr">${o}</div>` : '') + (!x ? '' : o ? pi('data-a="blockturn"', 'swap', 'Transformar em', { s: BT[b.t][0] }) : turn(b)) + pi('data-a="bdel"', 'trash', 'Apagar bloco', { red: 1 }); }, /^(bset|tb):/); },
  textpop() { editPop('textpop', () => `<div class="pic six">${[['text-b', '**', 'Negrito'], ['text-italic', '*', 'Itálico'], ['text-underline', 'u', 'Sublinhado'], ['text-strikethrough', '~~', 'Riscado'], ['highlighter-circle', '==', 'Marca-texto'], ['code-simple', '`', 'Código']].map(([i, m, l]) => `<button data-a="wrap:${m}" aria-label="${l}">${I(i, 22)}</button>`).join('')}</div>`, /^wrap:/).el.classList.add('t-six'); tstate(); },
  look() { const n = ed.n; menu('Aparência', item('image', 'Banner', 'banner') + item('smiley', 'Ícone', 'icon') + (n.desc ? '' : item('text-align-left', 'Descrição', 'adddesc')) + item('squares-four', 'Cartão no mosaico', 'card:' + n.id)); }, adddesc() { closeMenus(); if (ed.mode !== 'editar') A.mode('editar'); ed.dsc = true; paintNote(); $('#dsc')?.focus(); },
  marks() { closeMenus(); if (ed.mode !== 'editar') { A.mode('editar'); if (!ed.raw) A.raw('1'); } else A.raw(); $('#raw')?.focus({ preventScroll: true }); },
  notemenu() { const n = ed.n, rw = ed.raw && ed.mode === 'editar'; menu(null, item('sliders-horizontal', 'Propriedades', 'propsof:' + n.id) + item('palette', 'Aparência', 'look') + item('code-simple', rw ? 'Esconder as marcas' : 'Editar com as marcas', 'marks') + item('link', 'Ligar a outra nota', 'link:' + n.id) + item('path', 'Adicionar a uma Line', 'toline:' + n.id) + item('folder', 'Mover', 'move:' + n.id, { s: esc(fold(n.folder).title) }) + item('graph', 'Ver no grafo', 'seegraph:' + n.id) + item('trash', 'Mover para a lixeira', 'del:' + n.id, { red: 1 })); },
  foldmenu(id) { menu(fold(id).title, item('image', 'Trocar capa', 'cover:' + id) + item('graph', 'Ver como grafo', 'enter:' + id) + item('plus', 'Criar aqui', 'createin:' + id) + item('notebook', 'Abrir em Notas', 'libof:' + id)); }, libof(id) { closeMenus(); doc()?.close(); ui.lib = rootOf(id).id; ui.tab = 'notas'; render(); },
  move(id) { foldPick('Mover para', f => change(`Movida para ${fold(f).title}`, () => { note(id).folder = f; })); }, seegraph(id) { closeMenus(); const n = note(id); show(n.folder); openNote(id, 'half'); },
  banner() { closeMenus(); const s = bannerSheet(ed.n), r = $('#fy'); if (r) r.oninput = () => { ed.n.fy = +r.value; $('.ban', doc().el).style.setProperty('--fy', r.value + '%'); }; return s; }, bmode(m) { ed.n.bmode = m; paintNote(); reopen(() => A.banner() || top()); }, bimg(i) { ed.n.banner = i; if (ed.n.bmode === 'nenhum') ed.n.bmode = null; refreshBack(); paintNote(); reopen(() => A.banner() || top()); },
  icon() { closeMenus(); iconSheet(ed.n); }, itab(t) { ipTab = t; reopen(() => iconSheet(ed.n)); }, icol(c) { ipCol = c; if (ed.n.icon && ed.n.icon.k !== 'em') { ed.n.icon.c = c; refreshBack(); paintNote(); } reopen(() => iconSheet(ed.n)); }, iset(k, n) { setIcon(k === 'no' ? null : k === 'im' ? { k } : k === 'em' ? { k, n } : { k, n, c: ipCol }); }, itx() { const v = $('#itx').value.trim(); if (v) setIcon({ k: 'tx', n: v, c: ipCol }); },
  blockmenu() { const s = new Pop('<div class="pgr">' + [['p', 'Texto', 'paragraph'], ['h2', 'Título', 'text-h-one'], ['h3', 'Subtítulo', 'text-h-two'], ['todo', 'Tarefa', 'list-checks'], ['ul', 'Lista', 'list-bullets'], ['ol', 'Numerada', 'list-numbers'], ['quote', 'Citação', 'quotes'], ['callout', 'Destaque', 'lightbulb'], ['img', 'Imagem', 'image'], ['table', 'Tabela', 'table'], ['code', 'Código', 'code'], ['hr', 'Divisória', 'minus'], ['embed', 'Cartão', 'cards'], ['fn', 'Rodapé', 'asterisk']].map(([t, l, i]) => `<button class="po" data-k="${t}">${I(i, 20)}<span class="el">${l}</span></button>`).join('') + '</div>', { key: 'blockmenu', full: 1 }); s.el.addEventListener('click', e => { const b = e.target.closest('[data-k]'); if (!b) return; s.close(); const t = b.dataset.k, T0 = '| Item | Valor |\n| --- | --- |\n|  |  |'; if (t === 'embed') return cite(true); if (t === 'img') return A.pickimg(); if (t === 'fn') { const k = 1 + Math.max(0, ...[...ed.n.md.matchAll(/\[\^(\d+)\]/g)].map(m => +m[1])); if (ed.raw) return rawIns(`[^${k}]`), ed.n.md += `\n\n[^${k}]: `, ed.blocks = MD.parse(ed.n.md), paintMd(); const c = ed.blocks[ed.act], h = host(); if (c && h && c.t !== 'table') { const y = mx(h); c.x = y.replace(CUR, `[^${k}]`); } ed.blocks.push({ t: 'fn', id: String(k), x: '' }); save(); return activate(ed.blocks.length - 1); } if (ed.raw) return t in MARK ? rawLine(MARK[t]) : rawIns({ table: '\n\n' + T0 + '\n\n', code: '\n\n```\n\n```\n\n', hr: '\n\n---\n\n' }[t], t === 'code' ? 6 : 0); insertBlock({ t, x: t === 'table' ? T0 : '' }); }); },
  wiki() { cite(); }, bt(t) { if (ed.raw) return rawLine(MARK[t]); if (ed.act < 0 || !ed.blocks[ed.act]) return insertBlock({ t, x: '' }); const b = ed.blocks[ed.act]; if (b.t === t && t === 'p') return; if (['table', 'code', 'hr', 'img', 'embed'].includes(b.t)) return insertBlock({ t, x: '' }); const same = b.t === t || (t === 'h2' && /^h/.test(b.t)), x = mx(host()); b.t = same ? 'p' : t; redo(b, x); },
  wrap(m) {
    const [o, c] = /^\w/.test(m) ? [`<${m}>`, `</${m}>`] : [m, m]; if (ed.raw) { const r = $('#raw'), a = r.selectionStart, b = r.selectionEnd, v = r.value.slice(a, b); rawIns(o + v + c, v ? 0 : c.length); if (v) r.setSelectionRange(a + o.length, b + o.length); return; }
    const h = host(), r = inside(h); if (!r) return toast('Toque em um trecho primeiro.'); const cmd = { '**': 'bold', '*': 'italic', '~~': 'strikeThrough', u: 'underline' }[m]; if (cmd) { document.execCommand('styleWithCSS', false, false); document.execCommand(cmd); return typed(h), tstate(); }
    const tag = m === '==' ? 'mark' : 'code', s = getSelection(), q = (r.startContainer.nodeType === 3 ? r.startContainer.parentElement : r.startContainer).closest(tag); if (q && h.contains(q)) { if (r.collapsed) { const z = document.createTextNode('\u200B'); q.after(z); s.collapse(z, 1); } else q.replaceWith(...q.childNodes); return typed(h), tstate(); }
    const e = document.createElement(tag); if (r.collapsed) { e.textContent = '\u200B'; r.insertNode(e); s.collapse(e.firstChild, 1); } else { if (tag === 'code') { e.textContent = r.toString(); r.deleteContents(); } else e.append(r.extractContents()); r.insertNode(e); s.selectAllChildren(e); } typed(h); tstate();
  },
  exp(...a) { const i = a.join(':'); ui.exp.has(i) ? ui.exp.delete(i) : ui.exp.add(i); render(true); },
  libm() { menu('Mostrar', [['tudo', 'Todas as notas'], ...db.folders.filter(f => f.type === 'space').map(f => [f.id, f.title])].map(([i, t]) => `<button class="mi" data-a="libset:${i}"><span>${esc(t)}</span><span class="s">${ui.lib === i ? I('check') : ''}</span></button>`).join('')); }, libset(i) { closeMenus(); A.lib(i); },
  notesm() { const v = O('nv'); menu(null, item('squares-four', 'Visualização', 'viewgo', { s: NAMES.nv[v] }) + (v === 'pilhas' && ui.lib === 'tudo' ? '' : item('check-circle', 'Selecionar notas', 'selgo')) + (['pastas', 'pilhas', 'trilha'].includes(v) ? '' : item('funnel', 'Agrupar e ordenar', 'sortgo')) + (['pastas', 'mosaico', 'trilha', 'pilhas'].includes(v) ? '' : `<button class="mi" data-a="tog:detail" role="switch" aria-checked="${opts.detail}">${I('eye')}<span>Mostrar detalhes</span><span class="swt"></span></button>`)); }, viewgo() { A.opt('nv'); }, selgo() { closeMenus(); A.selstart(); }, sortgo() { A.sortm(); },
  lib(i) { ui.lib = i; if (ui.sel) ui.sel.clear(); render(); }, views() { const s = menu('Visualização', VIEWS.map(([k, t, i]) => `<button class="mi" data-k="${k}">${I(i)}<span>${t}</span><span class="s">${opts.view === k ? I('check') : ''}</span></button>`).join('')); s.el.addEventListener('click', e => { const b = e.target.closest('[data-k]'); if (b) { setO('view', b.dataset.k); s.close(); render(); } }); },
  sortm() { const s = menu('Agrupar e ordenar', `<span class="t">Agrupar por</span>${[['', 'Nada'], ...db.props.filter(p => ['select', 'multi', 'rating', 'check'].includes(p.type)).map(p => [p.id, p.name])].map(([k, t]) => `<button class="mi" data-k="${k}"><span>${esc(t)}</span><span class="s">${ui.group === k ? I('check') : ''}</span></button>`).join('')}<span class="t" style="display:block;margin-top:20px">Ordenar por</span>${[['', 'Mais recentes'], ['title', 'Título']].map(([k, t]) => `<button class="mi" data-o="${k}"><span>${t}</span><span class="s">${(ui.sort || '') === k ? I('check') : ''}</span></button>`).join('')}<button class="btn w" data-a="sub2props" style="margin-top:16px">Gerenciar propriedades</button>`); s.el.addEventListener('click', e => { const b = e.target.closest('[data-k]'), o = e.target.closest('[data-o]'); if (b) ui.group = b.dataset.k; else if (o) ui.sort = o.dataset.o; else return; s.close(); render(); }); },
  sub2props() { closeMenus(); ui.tab = 'ajustes'; ui.sub = 'props'; render(); }, selstart() { ui.sel = new Set(); render(true); }, selend() { ui.sel = null; render(true); }, selall() { const N = ui.lib === 'tudo' ? db.notes : deepN(ui.lib); ui.sel = new Set(ui.sel.size === N.length ? [] : N.map(n => n.id)); render(true); },
  batchcard() { cardSheet([...ui.sel]); }, card(id) { closeMenus(); cardSheet([id]); },
  cset(k, v) { cardIds.map(note).forEach(n => { const c = n.card = { ...n.card }; if (k === 'face') { if (v === 'banner') delete c.face; else c.face = v; } else if (+v) c[k] = +v; else delete c[k]; if (!Object.keys(c).length) n.card = null; }); cardDraw(); refreshBack(); },
  ctog(k) { const n = note(cardIds[0]), c = n.card || {}, v = !shows(n, c.w || 3, c.h || 4)[k]; cardIds.map(note).forEach(n => { n.card = { ...n.card, [k]: v }; }); cardDraw(); refreshBack(); }, cauto() { cardIds.map(note).forEach(n => n.card = null); cardDraw(); refreshBack(); },
  cover(id) { closeMenus(); coverSheet(id); }, cimg(id, i) { fold(id).banner = i; refreshBack(); reopen(() => coverSheet(id)); },
  slot(k) { const [t, L, any0] = PH[k], s = menu(t, [any0, ...L()].map((v, i) => `<button class="mi" data-k="${i}"><span>${esc(v[0].toUpperCase() + v.slice(1))}</span><span class="s">${(ui.ph[k] || any0) === v ? I('check') : ''}</span></button>`).join('')); s.el.addEventListener('click', e => { const b = e.target.closest('[data-k]'); if (!b) return; ui.ph[k] = +b.dataset.k ? [any0, ...L()][+b.dataset.k] : null; s.close(); render(true); }); }, phclear() { ui.ph = {}; render(true); },
  batchprop() { addProp(sel(), 'batchprop'); }, batchlink() { const S = [...ui.sel]; picker({ title: `Ligar ${plural(S.length, 'nota')} a`, many: sel(), done: (L, label) => { ui.sel = null; change(`${plural(S.length * L.length, 'ligação').replace('ligaçãos', 'ligações')} ${S.length * L.length > 1 ? 'criadas' : 'criada'}`, () => S.forEach(a => L.forEach(b => { if (!outs(note(a)).some(o => o.id === b)) note(a).links.push({ to: b, label: label || undefined }); }))); } }); },
  batchline() { linePick([...ui.sel]); }, batchmove() { const S = [...ui.sel]; foldPick('Mover para', f => { ui.sel = null; change(`${plural(S.length, 'nota')} em ${fold(f).title}`, () => S.forEach(i => note(i).folder = f)); }); }, batchdel() { const S = [...ui.sel]; ui.sel = null; trash(S); }, q(t) { ui.q = t; render(); },
  ctype(t) { cr.type = t; drawCreate(); $('#ct').focus({ preventScroll: true }); }, cfold() { $('#cb').innerHTML = `<div class="pb"><button class="ib" data-a="cback" aria-label="Voltar">${I('caret-left', 20)}</button><span class="h2">Salvar em</span></div>` + foldRows('data-a="cfset:'); }, cback() { drawCreate(); }, cfset(f) { cr.folder = f; drawCreate(); }, clink() { picker({ back: createOpen, title: 'Ligar a', from: { id: '', folder: cr.folder, props: {}, md: '', links: [], title: '' }, single: true, done: ([i]) => { cr.link = i; drawCreate(); } }); },
  docreate() { const t = cr.title.trim(); if (!t) { $('#ct').focus(); return toast('Dê um nome primeiro.'); } const id = slug(t), c = cr; closeMenus(); if (c.type === 'note') { db.notes.push({ id, title: t, folder: c.folder, banner: null, bmode: null, icon: null, props: {}, links: c.link ? [{ to: c.link }] : [], md: '', at: Date.now(), mod: Date.now() }); refresh(); openNote(id, 'full'); A.mode('editar'); activate(0); } else if (c.type === 'line') { db.lines.push({ id, title: t, space: rootOf(c.folder).id, color: PAL[(db.lines.length * 3) % PAL.length], nodes: [] }); refresh(); picker({ title: 'Notas de ' + t, many: [], done: L => { change(`${t} criada`, () => { db.lines.find(l => l.id === id).nodes = L; }); } }); } else { db.folders.push({ id, type: c.type, title: t, parent: c.type === 'space' ? null : c.folder, accent: c.type === 'space' ? PAL[db.folders.length % PAL.length] : undefined, banner: null, icon: { k: 'ph', n: c.type === 'static' ? 'folder' : 'planet', c: '#C9CBD0' }, about: '' }); if (c.type === 'space') show(id); else refresh(); toast(`${t} criado`); } },
};
const typeRows = () => `<div class="pgr">${Object.entries(PT).map(([k, [t, i]]) => `<button class="po" data-t="${k}">${I(i, 20)}<span class="el">${t}</span></button>`).join('')}</div>`;
const typePick = (cb, rect = tapR) => { const s = new Pop(typeRows(), { rect, full: 1, title: 'Tipo' }); s.el.addEventListener('click', e => { const b = e.target.closest('[data-t]'); if (b) { s.close(true); cb(b.dataset.t); } }); return s; };
const newProp = (name, rect) => typePick(t => addType(name, t, rect), rect);
const addType = (name, t, rect) => { const id = slug(name).replace(/-/g, '_'); db.props.push({ id, name, type: t, opts: t === 'select' || t === 'multi' ? [] : undefined }); if (tgt.length) putProp(id, rect); else { refreshBack(); toast(`${name} criada`); } };

let lp = 0, lpAt = 0;
app.addEventListener('pointerdown', e => { if (e.target.closest('.pop,.scrim')) return; tapR = e.target.closest('[data-a],button')?.getBoundingClientRect() || new DOMRect(e.clientX, e.clientY, 0, 0); }, true);
app.addEventListener('pointerdown', e => { const b = e.target.closest('[data-note]'); clearTimeout(lp); if (b && ui.tab === 'notas' && !ui.sel && !doc()) lp = setTimeout(() => { navigator.vibrate?.(12); lpAt = Date.now(); ui.sel = new Set([b.dataset.note]); render(true); }, 420); });
for (const x of ['pointerup', 'pointercancel']) app.addEventListener(x, () => clearTimeout(lp)); pageEl.addEventListener('scroll', () => clearTimeout(lp)); app.addEventListener('contextmenu', e => { if (!e.target.closest('input,textarea,.md')) e.preventDefault(); });
app.addEventListener('mousedown', e => { if (e.target.closest('[data-keep]') || e.target.matches('.scrim.clear')) e.preventDefault(); });
app.addEventListener('click', e => {
  if (Date.now() - lpAt < 700) { lpAt = 0; return; }
  const lk = ed?.mode === 'editar' && e.target.closest('#md .lc,#md .emb'); if (lk) { e.preventDefault(); return linkMenu(lk); }
  /* Cartão dentro do texto tem 24 px de altura; o toque perto dele também vale. */
  if (ed?.mode === 'ler' && e.isTrusted && e.target.closest('#md') && !e.target.closest('button,a,[data-a]')) { const N = $$('#md .lc,#md .ht,#md .fr button').map(x => { const r = x.getBoundingClientRect(); return [Math.max(r.left - e.clientX, e.clientX - r.right, 0) + Math.max(r.top - e.clientY, e.clientY - r.bottom, 0), x]; }).sort((a, b) => a[0] - b[0])[0]; if (N && N[0] <= (O('em') === 'continua' ? 4 : 12)) return N[1].click(); }
  const a = e.target.closest('[data-a]'); if (a && !(ed?.mode === 'editar' && a.matches('#md .ht'))) { if (a.disabled) return; { const [f, ...r] = a.dataset.a.split(':'); if (ui.fab && f !== 'fab' && f !== 'back') { ui.fab = false; dock(); if (r[0] === ui.tab && !ui.sub) return; } return A[f]?.(...r); } }
  /* Contínua: ler e editar são a mesma tela. O toque no texto põe o cursor ali. */
  if (ed?.mode === 'ler' && O('em') === 'continua' && e.target.closest('.doc .sb') && !e.target.closest('.ban,.props,button,a') && getSelection().isCollapsed) { const T = e.target.closest('.dh .h1'), S = e.target.closest('.dsc'), q = e.target.closest('.blk'); if (e.target.closest('.dh') && !T && !S) return; if (doc().at !== 'full' && !wide()) return doc().go('full'); A.mode('editar'); if (T || S) return $(T ? '#ttl' : '#dsc').focus({ preventScroll: true }); if (ed.raw) return $('#raw').focus({ preventScroll: true }); if (q) return activate(+q.dataset.i, [e.clientX, e.clientY]); const l = ed.blocks[ed.blocks.length - 1]; return l?.t === 'p' && !l.x ? activate(ed.blocks.length - 1) : newp(ed.blocks.length, { t: 'p', x: '' }); }
  const n = e.target.closest('[data-note]'); if (n) { const id = n.dataset.note; if (ui.sel) { ui.sel.has(id) ? ui.sel.delete(id) : ui.sel.add(id); return render(true), dock(); } return openNote(id, ui.tab === 'home' && ui.space ? 'half' : 'full'); }
  const b = e.target.closest('.blk'); if (b && ed?.mode === 'editar' && !e.target.closest('.ed')) { if (ed.blocks[+b.dataset.i].t === 'embed') { ed.act = +b.dataset.i; const i = ed.act; return picker({ title: 'Trocar nota', from: ed.n, single: true, done: ([id]) => { ed.blocks[i].x = id; save(); paintMd(); } }); } return activate(+b.dataset.i, [e.clientX, e.clientY]); }
  if (ed?.mode === 'editar' && !ed.raw && e.target.closest('.doc .sb') && !e.target.closest('.dh,.props,.ban,.blk')) { const l = ed.blocks[ed.blocks.length - 1]; if (l?.t === 'p' && !l.x) activate(ed.blocks.length - 1); else newp(ed.blocks.length, { t: 'p', x: '' }); }
});
/* Acende na barra o que vale no ponto do cursor. */
function tstate() { const h = ed && !ed.raw && host(); if (!h || !inside(h)) return; const n = getSelection().anchorNode, e = n.nodeType === 3 ? n.parentElement : n, S = { '**': 'b,strong', '*': 'i,em', '~~': 's,strike', '==': 'mark', '`': 'code', u: 'u' }; $$('.fmt [data-a^="wrap:"],.pop [data-a^="wrap:"]').forEach(b => { const q = e.closest(S[b.dataset.a.slice(5)]); b.classList.toggle('lit', !!q && h.contains(q)); }); const t = ed.blocks[ed.act].t; $$('.fmt [data-a^="bt:"]').forEach(b => { const k = b.dataset.a.slice(3); b.classList.toggle('lit', k === t || (k === 'h2' && /^h/.test(t))); }); }
document.addEventListener('selectionchange', tstate);
$('#scrim').onclick = () => { if (Date.now() - (top()?.born || 0) > 400) top() instanceof Pop ? closeMenus() : top()?.close(); };
new ResizeObserver(() => { sheets.forEach(s => s.go(s.at)); }).observe(app);

/* ---------- protótipo: fluxo, sugestões, apontamentos ---------- */
const TOP = {
  font: ['Fonte', [['geist', 'Geist', 'Da Vercel. Seca e exata, com traço suíço.'], ['montserrat', 'Montserrat', 'A anterior. Letras largas e redondas.'], ['inter', 'Inter', 'Feita para telas. Neutra, muito usada em interfaces.'], ['figtree', 'Figtree', 'Simples e amigável, sem parecer infantil.'], ['jakarta', 'Plus Jakarta Sans', 'Moderna, mais estreita que a atual e ainda redonda.'], ['dm', 'DM Sans', 'Geométrica e compacta, forte em títulos.'], ['instrument', 'Instrument Sans', 'Editorial e um pouco condensada.'], ['bricolage', 'Bricolage Grotesque', 'A de mais personalidade, com cortes nos títulos.']]],
  em: ['Edição da nota', [['continua', 'Contínua', 'Ler e editar são a mesma tela. Toque no texto e escreva.'], ['margem', 'Margem', 'O lápis abre a edição. Um traço na margem segue o cursor.'], ['foco', 'Foco', 'O lápis abre a edição. O resto apaga e a barra fica junto do bloco.']]],
  lc: ['Ligações no texto', [['etiqueta', 'Etiqueta', 'Caixa com borda e o status da nota, como no Jira.'], ['no', 'Nó', 'Redondo é nota do grafo. Quadrado vem de fora.'], ['fio', 'Fio', 'Só o ícone e um traço embaixo. Some no texto.']]],
  bs: ['Busca', [['peneira', 'Peneira', 'Todas à vista. Digite: o que combina cresce, o resto encolhe.'], ['mapa', 'Mapa', 'A busca acende as notas no grafo e apaga as outras.'], ['frase', 'Frase', 'Sem digitar. Toque nas partes sublinhadas.'], ['direta', 'Direta', 'O título é o campo. O melhor resultado vem grande.'], ['anterior', 'Anterior', 'A que você achou feia, só para comparar.']]],
  nv: ['Aba Notas', [['mosaico', 'Mosaico', 'Quanto mais ligações a nota tem, maior ela fica.'], ['galeria', 'Galeria', 'Tudo do mesmo tamanho, com o nome embaixo.'], ['trilha', 'Trilha', 'Cada Line vira um cordão que passa pelas notas.'], ['pilhas', 'Pilhas', 'Cada espaço é uma pilha. Toque para abrir a grid.'], ['folhas', 'Folhas', 'Cartões com título, data e texto. A seta mostra o resto.'], ['linhas', 'Linhas', 'Só título e data. A seta abre a prévia ali mesmo.'], ['pastas', 'Pastas', 'Só os espaços. Toque para ver as notas de cada um.'], ['paginas', 'Páginas', 'Folhinhas lado a lado, com o começo do texto.'], ['completa', 'Completa', 'A primeira versão, com filtros e status à vista.']]],
  cv: ['Imagem do espaço', [['capa', 'Capa', 'Uma imagem que você escolhe para o espaço.'], ['grafo', 'Grafo', 'Miniatura do grafo.'], ['colagem', 'Colagem', 'Montada com os banners das notas recentes.'], ['emblema', 'Emblema', 'A cor do espaço com o ícone em destaque.']]],
  home: ['Tela inicial', [['notas', 'Notas', 'O mosaico abre primeiro. O grafo fica no botão.'], ['grafo', 'Último grafo', 'Abre direto no último espaço usado.'], ['mapa', 'Mapa dos espaços', 'Cada espaço é uma ilha. Toque para mergulhar.'], ['retomar', 'Retomar', 'Grafo ao vivo no topo e a última nota logo abaixo.'], ['trilhos', 'Trilhos', 'As Lines viram trilhos e as notas, estações.']]],
  node: ['Nodes', [['retrato', 'Retrato', 'O banner da nota dentro de um aro de metal.'], ['metal', 'Metal', 'Discos escovados com o ícone gravado.'], ['constelacao', 'Constelação', 'Pontos de luz. Bom para espaços muito cheios.']]],
  relief: ['Fundo do grafo', [['relevo', 'Relevo', 'Terreno criado pelas suas notas e ligações.'], ['nevoa', 'Névoa', 'Luz na cor do espaço em volta das notas.'], ['malha', 'Malha', 'Grade técnica que acompanha o zoom.']]],
}; let st = { t: 'font', i: { font: 0, em: 0, lc: 0, bs: 0, nv: 0, cv: 0, home: 0, node: 1, relief: 1 } };
function sug() { const [, V] = TOP[st.t], i = st.i[st.t], v = V[i], on = opts[st.t] === v[0]; trial = { [st.t]: v[0] }; $('#sug').innerHTML = `<div class="row" style="gap:4px;margin-bottom:8px"><div class="chips" style="flex:1;margin:0">${Object.entries(TOP).map(([k, [t]]) => `<button class="chip ${k === st.t ? 'on' : ''}" data-t="${k}">${t}</button>`).join('')}</div><button class="ib" data-x aria-label="Voltar para Ajustes">${I('x')}</button></div><div class="row" style="gap:8px"><button class="ib" data-d="-1" aria-label="Opção anterior">${I('caret-left')}</button><div style="flex:1"><div class="t">${v[1]} <span class="s">${i + 1} de ${V.length}</span></div><div class="s">${v[2]}</div></div><button class="ib" data-d="1" aria-label="Próxima opção">${I('caret-right')}</button><button class="btn ${on ? '' : 'm'}" data-use ${on ? 'disabled' : ''}>${on ? 'No fluxo' : 'Usar'}</button></div>`; doc()?.close(); closeMenus(); ui.sel = null; ui.tab = st.t === 'bs' ? 'buscar' : st.t === 'nv' || st.t === 'font' || (st.t === 'home' && v[0] === 'notas') ? 'notas' : 'home'; if (st.t === 'bs') ui.q = ''; ui.focus = null; ui.space = st.t === 'home' && v[0] !== 'grafo' ? null : ui.last; render(); if (st.t === 'cv') A.spaces(); if (st.t === 'lc') openNote('flutter', 'full'); if (st.t === 'em') { openNote('toquio', 'full'); A.mode('editar'); ed.act = 0; paintMd(); } }
const toTent = () => { proto('fluxo'); ui.tab = 'ajustes'; ui.sub = 'tent'; render(); };
$('#sug').onclick = e => { if (e.target.closest('[data-x]')) return toTent(); const t = e.target.closest('[data-t]'), d = e.target.closest('[data-d]'); if (t) st.t = t.dataset.t; else if (d) { const n = TOP[st.t][1].length; st.i[st.t] = (st.i[st.t] + +d.dataset.d + n) % n; } else if (e.target.closest('[data-use]')) { setO(st.t, TOP[st.t][1][st.i[st.t]][0]); toast(`${TOP[st.t][1][st.i[st.t]][1]} entrou no fluxo principal`); } else return; sug(); };
const N1 = (id, m) => () => { show('asia'); openNote(id, 'full'); if (m) A.mode('editar'); };
const FB = [
  ['Fonte e fotos', 'Geist é a escolhida. As outras sete seguem em Tentativas.', () => { st.t = 'font'; proto('sugestoes'); }],
  ['Edição refeita', 'Nada muda de lugar ao editar. Três variantes em Tentativas.', () => { st.t = 'em'; proto('sugestoes'); }],
  ['Revisão de acabamento', 'Espaços em múltiplos de 4, toque de 44 px, texto centrado e nomes longos.', () => A.homekey()],
  ['Cada marca do Markdown', 'Uma nota mostra todas, cada uma com desenho próprio.', () => { ui.last = 'estudos'; openNote('markdown', 'full'); }],
  ['Editar com as marcas', 'No menu da nota. As marcas aparecem coloridas.', () => { N1('toquio', 1)(); A.raw('1'); }],
  ['Ligações como no Jira', 'Etiqueta é a escolhida: ícone, nome e status numa caixa.', () => { ui.last = 'estudos'; openNote('flutter', 'full'); }],
  ['Permitir ou não cada marca', 'Lista completa em Ajustes, Markdown.', () => { ui.tab = 'ajustes'; ui.sub = 'md'; render(); }],
  ['Página de busca feia', 'Peneira foi a escolhida e está no fluxo.', () => A.tab('buscar')],
  ['Abrir nas Notas', 'O app abre no mosaico. O grafo fica no botão de opções.', () => A.homekey()],
  ['Tamanho e conteúdo por nota', 'Largura, altura, título, descrição, edição, texto ou só o banner.', () => { A.tab('notas'); cardSheet(['quioto']); }],
  ['Descrição da nota', 'Fica abaixo do título, na nota e no cartão.', N1('toquio', 1)],
  ['Ver as tentativas no celular', 'Agora ficam em Ajustes, na primeira linha.', () => toTent()],
  ['Navbar', 'Saiu. Um botão redondo no canto abre as opções em bolas.', () => { show('asia'); A.fab(); }],
  ['Tamanhos de fonte', 'Eram 12, agora são 5. Todo título de tela tem o mesmo tamanho.', () => { show('asia'); A.tab('ajustes'); }],
  ['Aba Notas poluída', 'As grids com banner voltaram, sem filtros nem status à vista.', () => A.tab('notas')],
  ['Painéis pouco arredondados', 'Cantos bem maiores em todos os painéis, botões e campos.', () => { show('asia'); G.sel = 'quioto'; openNote('quioto', 'half'); }],
  ['Imagem do espaço', 'Capa escolhida por você. O botão de imagem troca.', () => A.spaces()],
  ['Fonte cromada', 'Saiu. Uma fonte só em tudo, texto em cor sólida.', N1('toquio')],
  ['Leitura e edição', 'O seletor saiu. Toque no texto para escrever, e no certo para concluir.', N1('toquio')],
  ['Modos do banner', 'Fundido, borda a borda, solto ou sem banner, por nota.', () => { N1('ramen', 1)(); A.banner(); }],
  ['Outras visualizações', 'Galeria, mosaico, lista e tabela, usando os banners.', () => { A.tab('notas'); A.views(); }],
  ['Ícones', 'Ícones, emojis próprios, letras ou recorte do banner, todos no mesmo tamanho.', () => { N1('ramen', 1)(); ipTab = 'em'; A.icon(); }],
  ['Outras telas iniciais', 'Grafo, mapa dos espaços, retomar e trilhos seguem em Tentativas.', () => { st.t = 'home'; proto('sugestoes'); }],
  ['Reutilizar propriedades', 'Um popup ao lado do botão, com as que já existem.', () => { N1('mala', 1)(); setTimeout(() => { A.propsof('mala'); A.addprop(); }, 420); }],
  ['Propriedades fora da nota', 'Ficam no menu da nota. Em Ajustes, dá para mostrar no topo ou no fim.', () => { N1('toquio')(); setTimeout(() => A.propsof('toquio'), 420); }],
  ['Gerenciar propriedades', 'Tela própria: nome, tipo, opções e onde cada uma é usada.', () => { ui.sub = 'props'; ui.tab = 'ajustes'; doc()?.close(); render(); A.editprop('status'); }],
  ['Alterar em lote', 'Segure uma nota ou toque em Selecionar.', () => { A.tab('notas'); ui.lib = 'asia'; ui.sel = new Set(['toquio', 'quioto', 'fuji']); render(); }],
    ['Ligar arquivos com imagem', 'Seletor visual com sugestões. No grafo, segure uma nota e arraste até outra.', () => { N1('fuji')(); A.link('fuji'); }],
  ['Barra do celular', 'Tudo respeita a barra do Android. Aqui troca entre botões e gestos.', () => { setO('nav', opts.nav === 'botoes' ? 'gestos' : 'botoes'); show('asia'); }],
  ['Grafo com identidade', 'Nodes com imagem e aro de metal, sobre um relevo criado pelas notas.', () => show('asia')],
  ['Abrir pasta e arquivo', 'Tocou, o painel sobe. Puxe para cima para ver inteiro.', () => { show('asia'); G.sel = 'refs'; openFolder('refs'); }],
  ['Ajustes', 'Lista com ícone, nome e valor. Acessibilidade é só mais uma linha.', () => { ui.sub = null; A.tab('ajustes'); }],
  ['Tema claro', 'Mesmo desenho, com metal claro.', () => { setO('theme', opts.theme === 'dark' ? 'light' : 'dark'); gKey = ''; show('asia'); }],
];
function proto(p) { ui.p = p; ui.fab = false; trial = {}; $$('.proto [data-p]').forEach(b => b.setAttribute('aria-current', b.dataset.p === p)); $('#sug').hidden = p !== 'sugestoes'; $('#notes').hidden = p !== 'apontamentos'; $('.stage').hidden = p === 'apontamentos'; try { history.replaceState(null, '', '#' + p); } catch { } if (p === 'sugestoes') sug(); else if (p === 'fluxo') { doc()?.close(); closeMenus(); ui.space = HM() === 'grafo' ? ui.last : null; ui.tab = START(); ui.sel = null; render(); } else $('#notes').innerHTML = `<button class="btn" data-x style="margin-bottom:20px">${I('caret-left', 16)}Tentativas</button><h1 class="h1">Seus apontamentos</h1><p class="s">Toque em Ver para abrir a resposta de cada um no fluxo principal.</p>${FB.map(([t, s], i) => `<article><div><h2 class="t">${t}</h2><p class="s">${s}</p></div><button class="btn" data-fb="${i}">Ver</button></article>`).join('')}`; }
$('.proto').onclick = e => { const b = e.target.closest('[data-p]'); if (b) proto(b.dataset.p); };
$('#notes').onclick = e => { if (e.target.closest('[data-x]')) return toTent(); const b = e.target.closest('[data-fb]'); if (b) { const f = FB[b.dataset.fb][2]; proto('fluxo'); f(); } };
$('#dev').onchange = e => { const [w, h] = e.target.value.split('x'); app.style.setProperty('--dw', w + 'px'); app.style.setProperty('--dh', h + 'px'); gKey = ''; setTimeout(() => render(), 60); };
addEventListener('hashchange', () => { const h = location.hash.slice(1); if (['fluxo', 'sugestoes', 'apontamentos'].includes(h) && h !== ui.p) proto(h); });
const boot = d => { if (d?.db) db = d.db; const h = location.hash.slice(1); proto(['sugestoes', 'apontamentos'].includes(h) ? h : 'fluxo'); };
window.claude?.hot?.snapshot(() => ({ db }));
setFace(); document.fonts.load(`700 20px ${window.FF}`).finally(() => window.claude?.hot?.ready ? window.claude.hot.ready(boot) : boot(window.claude?.hot?.data));
window.LN = { A, ui, get db() { return db; }, get G() { return G; }, proto, openNote, show, sheets, nodeMenu, act: i => activate(i) };
}
