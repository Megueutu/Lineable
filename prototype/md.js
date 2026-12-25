// Motor de Markdown. Cada marca tem leitura, escrita e desenho próprios.
// parse/str: texto <-> blocos. inline: trecho -> HTML. ser: HTML editado -> trecho. hl: texto com as marcas coloridas.
window.MD = (() => {
  const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const CUR = '\uE000', off = new Set(), ok = k => !off.has(k);
  /* Tudo o que o motor entende. A chave desliga a marca em Ajustes. */
  const SYN = [
    ['Blocos', [['titulo', 'Títulos', '# até ######'], ['lista', 'Lista', '- item'], ['numerada', 'Lista numerada', '1. item'], ['tarefa', 'Tarefa', '- [ ] item'], ['citacao', 'Citação', '> frase'], ['destaque', 'Destaque', '> [!dica] texto'], ['bloco', 'Bloco de código', '``` código ```'], ['tabela', 'Tabela', '| a | b |'], ['divisoria', 'Divisória', '---  ***  ___'], ['imagem', 'Imagem', '![legenda](imagem)'], ['rodape', 'Nota de rodapé', '[^1]']]],
    ['Texto', [['negrito', 'Negrito', '**texto**'], ['italico', 'Itálico', '*texto*'], ['riscado', 'Riscado', '~~texto~~'], ['marca', 'Marca-texto', '==texto=='], ['sublinhado', 'Sublinhado', '<u>texto</u>'], ['sobrescrito', 'Sobrescrito', '^texto^'], ['subscrito', 'Subscrito', '~texto~'], ['codigo', 'Código', '`texto`'], ['tecla', 'Tecla', '<kbd>Ctrl</kbd>'], ['tag', 'Tag', '#tag']]],
    ['Ligações', [['nota', 'Nota', '[[nota]]'], ['link', 'Site ou arquivo', '[texto](endereço)'], ['url', 'Endereço solto', 'https://...'], ['grande', 'Cartão grande', '![[nota]]']]],
  ];
  const KIND = { nota: 'nota', note: 'nota', info: 'nota', dica: 'dica', tip: 'dica', atencao: 'atencao', warning: 'atencao', caution: 'atencao', aviso: 'atencao', perigo: 'perigo', danger: 'perigo', important: 'perigo', pergunta: 'pergunta', question: 'pergunta', feito: 'feito', success: 'feito', exemplo: 'exemplo', example: 'exemplo' };
  const kind = k => KIND[String(k || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase()] || 'nota';
  const LIST = { ul: 1, ol: 1, todo: 1 };
  const T = [
    ['bloco', /^\s*```\s*(\S*)\s*$/, m => ({ t: 'code', lang: m[1] })],
    ['titulo', /^(#{1,6})\s+(.*)/, m => ({ t: 'h' + m[1].length, x: m[2] })],
    ['divisoria', /^(-{3,}|\*{3,}|_{3,})\s*$/, m => ({ t: 'hr', x: '', v: m[1].slice(0, 3) })],
    ['grande', /^!\[\[([^\]|]+)(?:\|[^\]]*)?\]\]\s*$/, m => ({ t: 'embed', x: m[1].trim() })],
    ['imagem', /^!\[([^\]]*)\]\(([^)\s]+)\)\s*$/, m => ({ t: 'img', x: m[1], u: m[2] })],
    ['rodape', /^\[\^([^\]\s]+)\]:\s*(.*)/, m => ({ t: 'fn', id: m[1], x: m[2] })],
    ['destaque', /^>\s*\[!([\p{L}]+)\]([-+]?)\s*(.*)/u, m => ({ t: 'callout', kind: m[1], f: m[2], x: m[3] })],
    ['citacao', /^>\s?(.*)/, m => ({ t: 'quote', x: m[1] })],
    ['tarefa', /^(\s*)([-*+]) \[([ xX/!-])\](?:\s+(.*)|\s*)$/, m => ({ t: 'todo', pad: m[1], m: m[2], s: m[3].toLowerCase(), x: m[4] || '' })],
    ['lista', /^(\s*)([-*+])\s+(.*)/, m => ({ t: 'ul', pad: m[1], m: m[2], x: m[3] })],
    ['numerada', /^(\s*)(\d+)([.)])\s+(.*)/, m => ({ t: 'ol', pad: m[1], n: +m[2], m: m[3], x: m[4] })],
    ['tabela', /^\s*\|(.*)/, m => ({ t: 'table', x: m[0].trim() })],
  ];
  const line = l => { for (const [k, r, f] of T) { const m = ok(k) && l.match(r); if (m) return f(m); } return null; };
  function parse(src) {
    const out = []; let W0 = []; const L = src.replace(/\r/g, '').split('\n');
    for (let i = 0; i < L.length; i++) {
      if (!L[i].trim()) continue;
      const b = line(L[i]), prev = out[out.length - 1];
      if (!b) {
        if (prev && LIST[prev.t] && L[i - 1]?.trim() && /^\s{2,}\S/.test(L[i])) { prev.x += '\n' + L[i].trim(); continue; }
        const p = [L[i]]; while (L[i + 1]?.trim() && !line(L[i + 1])) p.push(L[++i]); out.push({ t: 'p', x: p.join('\n') }); continue;
      }
      if (b.t === 'code') { const c = []; while (++i < L.length && !/^\s*```\s*$/.test(L[i])) c.push(L[i]); b.x = c.join('\n'); }
      if (b.t === 'quote' || b.t === 'callout') { const c = [b.x]; while (L[i + 1]?.startsWith('>') && !/^>\s*\[!/.test(L[i + 1])) c.push(L[++i].replace(/^>\s?/, '')); b.x = c.join('\n'); }
      if (b.t === 'table') { const c = [b.x]; while (/^\s*\|/.test(L[i + 1] || '')) c.push(L[++i].trim()); b.x = c.join('\n'); }
      if (LIST[b.t]) { const w = b.pad.replace(/\t/g, '  ').length; delete b.pad; if (!prev || !LIST[prev.t]) W0 = [w]; while (W0.length > 1 && w < W0[W0.length - 1]) W0.pop(); if (w >= W0[W0.length - 1] + 2 && W0.length < 5) W0.push(w); b.lv = W0.length - 1; }
      out.push(b);
    }
    return out;
  }
  /* Número de cada item, por nível. */
  function nums(bs) { let c = []; return bs.map(b => { if (!LIST[b.t]) { c = []; return 0; } const l = b.lv || 0; c.length = l + 1; if (b.t !== 'ol') { c[l] = 0; return 0; } return c[l] = c[l] ? c[l] + 1 : b.n || 1; }); }
  const q = x => x.split('\n').map(l => l ? '> ' + l : '>').join('\n');
  const W = {
    p: b => b.x, hr: b => b.v || '---', code: b => '```' + (b.lang || '') + '\n' + b.x + '\n```', embed: b => `![[${b.x}]]`, img: b => `![${b.x}](${b.u})`, fn: b => `[^${b.id}]: ${b.x}`, table: b => b.x, quote: b => q(b.x),
    callout: b => { const [a, ...r] = b.x.split('\n'); return `> [!${b.kind || 'dica'}]${b.f || ''} ${a}` + (r.length ? '\n' + q(r.join('\n')) : ''); },
    ul: b => `${b.m || '-'} ${b.x}`, ol: (b, n) => `${n}${b.m || '.'} ${b.x}`, todo: b => `${b.m || '-'} [${b.s || ' '}] ${b.x}`,
  };
  function str(bs) {
    const N = nums(bs); let s = '', S = [];
    bs.forEach((b, i) => { const a = bs[i - 1], l = b.lv || 0, li = LIST[b.t]; if (!li) S = []; const up = S[l - 1], pad = up ? up.p + ' '.repeat(up.t === 'ol' ? 3 : 2) : '', tight = a && ((li && S.length && (l > 0 || S[0].t === b.t)) || (b.t === 'fn' && a.t === 'fn')); if (li) { S.length = Math.min(S.length, l); S[l] = { t: b.t, p: pad }; } let o = /^h\d$/.test(b.t) ? '#'.repeat(+b.t[1]) + ' ' + b.x : W[b.t](b, N[i]); if (LIST[b.t]) o = pad + o.split('\n').join('\n' + pad + '  '); s += (i ? (tight ? '\n' : '\n\n') : '') + o; });
    return s;
  }

  /* ---------- tabela ---------- */
  const cells = l => { l = l.trim().replace(/^\|/, ''); const o = ['']; for (let i = 0, w = 0; i < l.length; i++) { const d = l.substr(i, 2); if (d === '[[') w = 1; if (d === ']]') w = 0; if (d === '\\|') { o[o.length - 1] += '|'; i++; } else if (l[i] === '|' && !w) o.push(''); else o[o.length - 1] += l[i]; } if (/\|\s*$/.test(l) && !o[o.length - 1].trim()) o.pop(); return o.map(x => x.trim()); };
  function table(x) {
    const L = x.split('\n').map(cells), si = L.findIndex((r, i) => i && r.length && r.every(c => /^:?-+:?$/.test(c))), sep = si > 0 ? L.splice(si, 1)[0] : [], n = Math.max(...L.map(r => r.length));
    return { al: Array.from({ length: n }, (_, i) => { const s = sep[i] || ''; return s.endsWith(':') ? (s.startsWith(':') ? 'c' : 'r') : ''; }), rows: L.map(r => Array.from({ length: n }, (_, i) => r[i] || '')) };
  }
  const bar = s => s.replace(/\n/g, ' ').split(/(\[\[[^\]]*\]\])/).map((p, i) => i % 2 ? p : p.replace(/\|/g, '\\|')).join('');
  const tstr = t => { const r = c => '| ' + c.join(' | ') + ' |'; return [r(t.rows[0].map(bar)), r(t.al.map(a => ({ c: ':---:', r: '---:' }[a] || '---'))), ...t.rows.slice(1).map(x => r(x.map(bar)))].join('\n'); };

  /* ---------- trecho ---------- */
  const TOK = /(`+)([\s\S]+?)\1(?!`)|\\([\\`*_~=[\]#^|<>!])|\[\[([^\]\n]+)\]\]|\[\^([^\]\s]+)\]|!?\[([^\]\n]+)\]\(([^)\s]+)\)|<(https?:\/\/[^>\s]+)>|(https?:\/\/[^\s<>*\uE000]*[^\s<>*\uE000.,;:!?)])|(?<=^|[\s(])#([\p{L}][\p{L}\d_-]*)/gu;
  const STY = [['negrito', /\*\*(?=\S)([\s\S]*?\S)\*\*(?!\*)/g, 'b', '**'], ['negrito', /(?<![\p{L}\d_])__(?=\S)([\s\S]*?\S)__(?![\p{L}\d_])/gu, 'b', '__'], ['italico', /(?<!\*)\*(?=[^\s*])([^*]*?[^\s*]|[^\s*])\*(?!\*)/g, 'i', '*'], ['italico', /(?<![\p{L}\d_])_(?=[^\s_])([^_]*?[^\s_])_(?![\p{L}\d_])/gu, 'i', '_'], ['riscado', /~~(?=\S)([\s\S]*?\S)~~/g, 's', '~~'], ['marca', /==(?=\S)([\s\S]*?\S)==/g, 'mark', '=='], ['subscrito', /(?<!~)~(?=[^\s~])([^~\n]*?)~(?!~)/g, 'sub', '~'], ['sobrescrito', /\^(?=[^\s^])([^^\n]*?)\^/g, 'sup', '^'], ['sublinhado', /&lt;u&gt;([\s\S]*?)&lt;\/u&gt;/g, 'u', 'u'], ['tecla', /&lt;kbd&gt;([\s\S]*?)&lt;\/kbd&gt;/g, 'kbd', 'kbd']];
  function inline(s, R) {
    const keep = [], hold = h => '\u0001' + (keep.push(h) - 1) + '\u0002';
    s = s.replace(TOK, (raw, _t, code, ex, wiki, fn, txt, to, ang, url, tag) => {
      if (code != null) return ok('codigo') ? hold(`<code>${esc(code)}</code>`) : raw;
      if (ex) return hold(`<span data-md="${esc(raw)}">${esc(ex)}</span>`);
      if (wiki) { if (!ok('nota')) return raw; const [a, ...t] = wiki.split('|'), [id, ...h] = a.split('#'); return hold(R.note(id.trim(), t.join('|').trim(), raw, h.join('#').trim())); }
      if (fn) return ok('rodape') ? hold(R.fn(fn, raw)) : raw;
      if (to) return ok('link') ? hold(R.web(to, txt, raw)) : raw;
      if (ang || url) return ok('url') ? hold(R.web(ang || url, '', raw)) : raw;
      return ok('tag') ? hold(R.tag(tag, raw)) : raw;
    });
    s = esc(s); for (const [k, r, el, m] of STY) if (ok(k)) s = s.replace(r, (_, x) => `<${el} data-m="${m}">${x}</${el}>`);
    s = s.replace(/\n/g, '<br>'); for (let i = 0; i < 2; i++) s = s.replace(/\u0001(\d+)\u0002/g, (_, i) => keep[i]); return s;
  }
  /* HTML editado volta a ser Markdown. */
  const BACK = { B: '**', STRONG: '**', I: '*', EM: '*', S: '~~', STRIKE: '~~', DEL: '~~', MARK: '==', SUB: '~', SUP: '^', U: 'u', KBD: 'kbd', CODE: '`' };
  function ser(n) {
    let o = '';
    for (const c of n.childNodes) {
      if (c.nodeType === 3) o += c.nodeValue.replace(/\u200B/g, '').replace(/\u00A0/g, ' ');
      else if (c.nodeType !== 1) continue;
      else if (c.dataset.md != null) o += c.dataset.md;
      else if (c.tagName === 'BR') o += '\n';
      else { const x = ser(c), m = c.dataset.m || BACK[c.tagName]; if (/^(DIV|P)$/.test(c.tagName)) o += (o ? '\n' : '') + x; else if (!m || !x.replace(CUR, '').trim()) o += x; else { const [, a, y, z] = x.match(/^(\s*)([\s\S]*?)(\s*)$/); o += a + (/^\w/.test(m) && m !== '_' && m !== '__' ? `<${m}>${y}</${m}>` : m + y + m) + z; } }
    }
    return o;
  }

  /* ---------- marcas à vista ---------- */
  const k = x => `<i class="k">${x}</i>`;
  function hli(s) {
    const keep = [], hold = h => '\u0001' + (keep.push(h) - 1) + '\u0002';
    s = s.replace(TOK, (raw, t, code, ex, wiki, fn, txt, to) => {
      if (code != null) return hold(k(t) + `<i class="c">${esc(code)}</i>` + k(t)); if (ex) return hold(k('\\') + esc(ex));
      if (wiki) { const j = wiki.indexOf('|'); return hold(k('[[') + (j < 0 ? `<i class="l">${esc(wiki)}</i>` : `<i class="u">${esc(wiki.slice(0, j + 1))}</i><i class="l">${esc(wiki.slice(j + 1))}</i>`) + k(']]')); }
      if (fn) return hold(k(esc(raw))); if (to) return hold((raw[0] === '!' ? k('![') : k('[')) + `<i class="l">${esc(txt)}</i>` + k('](') + `<i class="u">${esc(to)}</i>` + k(')')); return hold(`<i class="l">${esc(raw)}</i>`);
    });
    s = esc(s); for (const [key, r, el, m] of STY) if (ok(key)) s = s.replace(r, (_, x) => { const a = /^\w/.test(m) && m[0] !== '_' ? [`&lt;${m}&gt;`, `&lt;/${m}&gt;`] : [m, m]; return hold(k(a[0])) + `<${el === 'sup' || el === 'sub' || el === 'kbd' ? 'i class="c"' : el}>${x}</${el === 'sup' || el === 'sub' || el === 'kbd' ? 'i' : el}>` + hold(k(a[1])); });
    for (let i = 0; i < 2; i++) s = s.replace(/\u0001(\d+)\u0002/g, (_, i) => keep[i]); return s;
  }
  function hl(src) {
    let code = false; const PRE = /^(\s*(?:#{1,6}\s+|>\s*\[!\p{L}+\][-+]?\s*|>\s?|[-*+] \[[ xX/!-]\]\s*|[-*+]\s+|\d+[.)]\s+|\[\^[^\]\s]+\]:\s*))(.*)$/u;
    return src.split('\n').map(l => {
      if (/^\s*```/.test(l)) { code = !code; return k(esc(l)); } if (code) return `<i class="c">${esc(l)}</i>`; if (/^(-{3,}|\*{3,}|_{3,})\s*$/.test(l)) return k(l); if (/^!\[\[.*\]\]\s*$/.test(l)) return k('!') + hli(l.slice(1));
      if (/^\s*\|/.test(l)) return /^[\s|:-]+$/.test(l) ? k(l) : l.split(/(\[\[[^\]]*\]\]|\|)/).map(p => p === '|' ? k('|') : hli(p)).join('');
      const m = l.match(PRE); if (!m) return hli(l); return k(esc(m[1])) + (/^\s*#/.test(m[1]) ? `<b class="h">${hli(m[2])}</b>` : hli(m[2]));
    }).join('\n');
  }

  const plain = s => s.replace(/```[\s\S]*?```/g, '').replace(/!\[\[[^\]]*\]\]/g, '').replace(/!\[[^\]]*\]\([^)]*\)/g, '').replace(/\[\[([^\]|]+)\|?([^\]]*)\]\]/g, (_, a, b) => b || a.replace('#', ', ')).replace(/\[\^[^\]]+\]:?/g, '').replace(/\[([^\]\n]+)\]\([^)\s]+\)/g, '$1').replace(/<\/?(?:u|kbd)>/g, '').replace(/^\s*\|.*$/gm, '').replace(/^#+ .*$/gm, '').replace(/^>\s*\[!\p{L}+\][-+]?/gmu, '').replace(/^\s*(?:[-*+] \[.\] ?|[-*+] |\d+[.)] )/gm, '').replace(/^(-{3,}|_{3,})$/gm, '').replace(/\*|==|`|~|^> ?|\\(?=[*_#])|\uE000/gm, '').replace(/\s+/g, ' ').trim();
  const links = s => [...s.replace(/```[\s\S]*?```/g, '').matchAll(/\[\[([^\]|]+)(?:\|[^\]]*)?\]\]/g)].map(m => m[1].split('#')[0].trim()).filter(x => !x.includes('://'));
  return { parse, str, nums, inline, ser, hl, plain, links, table, tstr, esc, kind, line, SYN, off, CUR, LIST };
})();
