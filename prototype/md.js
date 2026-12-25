// Markdown <-> blocos, e blocos -> HTML interpretado.
window.MD = (() => {
  const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  function parse(src) {
    const out = [], L = src.split('\n');
    for (let i = 0; i < L.length; i++) {
      const l = L[i]; let m;
      if (!l.trim()) continue;
      if (l.startsWith('```')) { const b = []; const lang = l.slice(3); while (++i < L.length && !L[i].startsWith('```')) b.push(L[i]); out.push({ t: 'code', x: b.join('\n'), lang }); }
      else if ((m = l.match(/^(#{1,3})\s+(.*)/))) out.push({ t: 'h' + m[1].length, x: m[2] });
      else if (/^---+$/.test(l)) out.push({ t: 'hr', x: '' });
      else if ((m = l.match(/^!\[\[([^\]|]+)(?:\|[^\]]*)?\]\]$/))) out.push({ t: 'embed', x: m[1] });
      else if ((m = l.match(/^> \[!(\w+)\]\s*(.*)/))) out.push({ t: 'callout', x: m[2], kind: m[1] });
      else if (l.startsWith('>')) { const b = [l.replace(/^>\s?/, '')]; while (L[i + 1]?.startsWith('>')) b.push(L[++i].replace(/^>\s?/, '')); out.push({ t: 'quote', x: b.join('\n') }); }
      else if ((m = l.match(/^\s*- \[( |x)\]\s?(.*)/))) out.push({ t: 'todo', x: m[2], on: m[1] === 'x' });
      else if ((m = l.match(/^\s*[-*]\s+(.*)/))) out.push({ t: 'ul', x: m[1] });
      else if ((m = l.match(/^\s*\d+\.\s+(.*)/))) out.push({ t: 'ol', x: m[1] });
      else if (l.startsWith('|')) { const b = [l]; while (L[i + 1]?.startsWith('|')) b.push(L[++i]); out.push({ t: 'table', x: b.join('\n') }); }
      else { const b = [l]; while (L[i + 1]?.trim() && !/^(#{1,3}\s|[-*] |\d+\. |>|\||```|!\[\[|---)/.test(L[i + 1])) b.push(L[++i]); out.push({ t: 'p', x: b.join('\n') }); }
    }
    return out;
  }
  const one = (b, k) => ({ h1: '# ', h2: '## ', h3: '### ', ul: '- ', p: '' }[b.t] !== undefined ? ({ h1: '# ', h2: '## ', h3: '### ', ul: '- ', p: '' })[b.t] + b.x
    : b.t === 'ol' ? k + '. ' + b.x : b.t === 'todo' ? `- [${b.on ? 'x' : ' '}] ${b.x}` : b.t === 'quote' ? b.x.split('\n').map(x => '> ' + x).join('\n')
    : b.t === 'callout' ? `> [!${b.kind || 'dica'}] ${b.x}` : b.t === 'code' ? '```' + (b.lang || '') + '\n' + b.x + '\n```' : b.t === 'embed' ? `![[${b.x}]]` : b.t === 'hr' ? '---' : b.x);
  const LIST = { ul: 1, ol: 1, todo: 1 };
  function str(bs) { let s = '', k = 0; bs.forEach((b, i) => { k = b.t === 'ol' ? k + 1 : 0; s += (i ? (LIST[b.t] && bs[i - 1].t === b.t ? '\n' : '\n\n') : '') + one(b, k); }); return s; }
  function inline(s, note) {
    const keep = []; const hold = h => '\u0001' + (keep.push(h) - 1) + '\u0002';
    s = s.replace(/`([^`]+)`/g, (_, c) => hold(`<code>${esc(c)}</code>`))
      .replace(/\[\[([^\]|]+)(?:\|([^\]]+))?\]\]/g, (_, id, t) => hold(note(id.trim(), t)));
    s = esc(s).replace(/\*\*(.+?)\*\*/g, '<b>$1</b>').replace(/(^|[^*])\*([^*]+)\*/g, '$1<i>$2</i>').replace(/~~(.+?)~~/g, '<s>$1</s>').replace(/==(.+?)==/g, '<mark>$1</mark>').replace(/\n/g, '<br>');
    return s.replace(/\u0001(\d+)\u0002/g, (_, i) => keep[i]);
  }
  const plain = s => s.replace(/!\[\[[^\]]*\]\]/g, '').replace(/\[\[([^\]|]+)\|?([^\]]*)\]\]/g, (_, a, b) => b || a).replace(/^\|.*$/gm, '').replace(/^#+ .*$/gm, '').replace(/> \[!\w+\]/g, '').replace(/[*=`~>]|^- \[.\] ?|^- |^\d+\. /gm, '').replace(/\s+/g, ' ').trim();
  const links = s => [...s.matchAll(/\[\[([^\]|]+)(?:\|[^\]]*)?\]\]/g)].map(m => m[1].trim());
  return { parse, str, inline, plain, links, esc };
})();
