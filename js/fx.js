/* Laolu Logic: interaction layer. No libraries, respects reduced motion.
   Rule of thumb: one thing moves at a time, and only to point at something, reveal proof or explain the system. */
(() => {
  'use strict';
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const fine = matchMedia('(hover: hover) and (pointer: fine)').matches;
  const raf = fn => { let q = false; return (...a) => { if (q) return; q = true; requestAnimationFrame(() => { q = false; fn(...a); }); }; };

  /* ---------- 1. Hero light that follows the pointer (the backdrop itself is plain CSS) ---------- */
  if (fine && !reduce) $$('.hero, .page-hero').forEach(h => {
    const spot = document.createElement('div'); spot.className = 'hfx-spot'; spot.setAttribute('aria-hidden', 'true'); h.prepend(spot);
    const move = raf(e => { const r = h.getBoundingClientRect(); spot.style.setProperty('--mx', ((e.clientX - r.left) / r.width * 100).toFixed(1) + '%'); spot.style.setProperty('--my', ((e.clientY - r.top) / r.height * 100).toFixed(1) + '%'); });
    h.addEventListener('pointermove', e => { h.classList.add('is-lit'); move(e); });
    h.addEventListener('pointerleave', () => h.classList.remove('is-lit'));
  });

  /* ---------- Platform row: pause button, and no movement while it is off screen ---------- */
  $$('[data-mq]').forEach(m => {
    const btn = $('[data-mq-btn]', m);
    btn.addEventListener('click', () => { const p = m.classList.toggle('is-paused'); btn.setAttribute('aria-pressed', p); $('span', btn).textContent = p ? 'Play' : 'Pause'; if (!p) btn.blur(); });
    new IntersectionObserver(es => m.classList.toggle('is-off', !es[0].isIntersecting)).observe(m);
  });

  /* ---------- 2. Home headline: the phrase changes on its own line, so nothing around it moves ---------- */
  const rot = $('.rot[data-rotate]');
  if (rot && !reduce) {
    const words = rot.dataset.rotate.split('|'); let k = 0, seen = true;
    rot.innerHTML = words.map((w, j) => `<span class="rot-w${j ? '' : ' is-on'}"${j ? ' aria-hidden="true"' : ''}>${w}</span>`).join('');
    const items = $$('.rot-w', rot);
    new IntersectionObserver(es => { seen = es[0].isIntersecting; }).observe(rot);
    setInterval(() => {
      if (!seen || document.hidden) return;
      const prev = items[k]; k = (k + 1) % items.length;
      prev.classList.remove('is-on'); prev.classList.add('is-out'); items[k].classList.add('is-on');
      setTimeout(() => prev.classList.remove('is-out'), 600);
    }, 3200);
  }

  /* ---------- 3. Home system map: the row you are reading lights up its place in the system ---------- */
  const sys = $('[data-sys]');
  if (sys) {
    const map = $('.sys-map', sys), rows = $$('[data-node]', sys), note = $('.sys-event', sys), dot = $('.sys-dot', sys);
    let now = null;
    const pick = row => {
      if (row === now) return; now = row; const id = row.dataset.node;
      rows.forEach(r => r.classList.toggle('is-on', r === row));
      map.dataset.on = id;
      $$('[data-n]', map).forEach(n => n.classList.toggle('is-on', id === 'all' || n.dataset.n === id));
      const wires = $$('[data-w]', map); wires.forEach(w => w.classList.toggle('is-on', id === 'all' || w.dataset.w.split(' ').includes(id)));
      if (note) { $('b', note).textContent = row.dataset.when; $('span', note).textContent = row.dataset.then; }
      const wire = wires.find(w => w.classList.contains('is-on'));
      if (dot && wire && !reduce && fine && CSS.supports('offset-path', 'path("M0 0L1 1")')) {
        dot.style.offsetPath = `path("${wire.getAttribute('d')}")`;
        dot.animate([{ offsetDistance: '0%', opacity: 0 }, { opacity: 1, offset: .15 }, { opacity: 1, offset: .85 }, { offsetDistance: '100%', opacity: 0 }], { duration: 900, easing: 'cubic-bezier(.5,0,.2,1)' });
      }
    };
    pick(rows[0]);
    if (fine) rows.forEach(r => { r.addEventListener('pointerenter', () => pick(r)); r.addEventListener('focus', () => pick(r)); });
    const io = new IntersectionObserver(es => es.forEach(e => { if (e.isIntersecting) pick(e.target); }), { rootMargin: '-48% 0px -48% 0px' });
    rows.forEach(r => io.observe(r));
  }

  /* ---------- 4. Cost of inaction: the reader's own numbers, worked out in the page and never sent anywhere ---------- */
  const cost = $('[data-cost]');
  if (cost) {
    const f = n => cost.querySelector(`[name="${n}"]`), out = n => $$(`[data-out="${n}"]`, cost);
    const num = (n, max) => Math.min(max, Math.max(0, parseFloat(String(f(n).value).replace(/[^\d.]/g, '')) || 0));
    const fmt = (v, d = 0) => v.toLocaleString('en-US', { maximumFractionDigits: v < 10 ? 1 : d });
    const calc = () => {
      const leads = num('leads', 1e6), missed = leads * num('missed', 100) / 100, clients = missed * num('close', 100) / 100, value = clients * num('value', 1e9);
      const set = (n, v) => out(n).forEach(o => { o.textContent = v; });
      set('missed', fmt(missed)); set('clients', fmt(clients)); set('value', fmt(value)); set('year', fmt(value * 12)); set('leads', fmt(leads));
      set('hours', fmt(leads * num('touches', 100) * num('minutes', 600) / 60));
    };
    const size = i => { i.style.width = Math.max(2, i.value.length + .6) + 'ch'; };
    $$('input', cost).forEach(i => {
      size(i);
      i.addEventListener('input', () => { size(i); cost.classList.add('is-yours'); calc(); });
      i.addEventListener('focus', () => i.select());
      i.addEventListener('keydown', e => { const d = e.key === 'ArrowUp' ? 1 : e.key === 'ArrowDown' ? -1 : 0; if (!d) return; e.preventDefault(); const step = +i.dataset.step || 1; i.value = fmt(Math.max(0, (parseFloat(i.value.replace(/[^\d.]/g, '')) || 0) + d * step)); size(i); cost.classList.add('is-yours'); calc(); });
    });
    const fig = $('.decay', cost);
    if (fig && !reduce) { const io = new IntersectionObserver(es => { if (es[0].isIntersecting) { fig.classList.add('is-drawn'); io.disconnect(); } }, { threshold: .4 }); fig.classList.add('is-armed'); io.observe(fig); }
  }

  /* ---------- 5. Portrait and photo lean slightly toward the pointer ---------- */
  if (fine && !reduce) $$('.portrait, .about-photo').forEach(p => {
    const host = p.closest('section') || p;
    const move = raf(e => { const r = p.getBoundingClientRect(); const x = (e.clientX - (r.left + r.width / 2)) / innerWidth, y = (e.clientY - (r.top + r.height / 2)) / innerHeight; p.style.setProperty('--px', x.toFixed(3)); p.style.setProperty('--py', y.toFixed(3)); });
    host.addEventListener('pointermove', move);
    host.addEventListener('pointerleave', () => { p.style.setProperty('--px', 0); p.style.setProperty('--py', 0); });
  });

  /* ---------- 6. Soft light under the pointer on cards (created only when a card is first touched by the pointer) ---------- */
  if (fine && !reduce) document.addEventListener('pointerover', e => {
    const c = e.target.closest && e.target.closest('.case, .pkg, .post-card, .cert, .cred, .channel, .stack-cell, .rel-grid > a');
    if (!c || c.classList.contains('has-glow')) return;
    const g = document.createElement('span'); g.className = 'glow'; g.setAttribute('aria-hidden', 'true'); c.prepend(g); c.classList.add('has-glow');
    c.addEventListener('pointermove', raf(ev => { const r = c.getBoundingClientRect(); g.style.setProperty('--gx', ((ev.clientX - r.left) / r.width * 100).toFixed(1) + '%'); g.style.setProperty('--gy', ((ev.clientY - r.top) / r.height * 100).toFixed(1) + '%'); }));
  }, { passive: true });

  /* ---------- 7. Case covers: a "view" bubble that follows the pointer ---------- */
  if (fine && !reduce) document.addEventListener('pointerover', e => {
    const m = e.target.closest && e.target.closest('.case .case-media'); if (!m || m.classList.contains('has-cursor')) return;
    const b = document.createElement('span'); b.className = 'case-cursor'; b.setAttribute('aria-hidden', 'true');
    b.innerHTML = `<svg viewBox="0 0 24 24"><path d="M7 17 17 7M8 7h9v9"/></svg>${m.closest('.case').tagName === 'A' ? 'View' : 'Open'}`;
    m.appendChild(b); m.classList.add('has-cursor', 'is-hover');
    const move = raf(ev => { const r = m.getBoundingClientRect(); b.style.transform = `translate(${ev.clientX - r.left}px, ${ev.clientY - r.top}px) translate(-50%, -50%) scale(1)`; });
    m.addEventListener('pointerenter', ev => { m.classList.add('is-hover'); move(ev); });
    m.addEventListener('pointermove', move); m.addEventListener('pointerleave', () => m.classList.remove('is-hover')); move(e);
  }, { passive: true });

  /* ---------- 8. Filter pills: a sliding highlight + staggered card entrance ---------- */
  $$('.filters').forEach(group => {
    const pills = $$('.filter', group); if (!pills.length) return;
    const ind = document.createElement('span'); ind.className = 'filter-ind'; ind.setAttribute('aria-hidden', 'true'); group.prepend(ind); group.classList.add('has-ind');
    const place = () => { const on = pills.find(p => p.getAttribute('aria-pressed') === 'true') || pills[0]; ind.style.width = on.offsetWidth + 'px'; ind.style.height = on.offsetHeight + 'px'; ind.style.transform = `translate(${on.offsetLeft}px, ${on.offsetTop}px)`; };
    place(); addEventListener('resize', raf(place));
    new MutationObserver(place).observe(group, { subtree: true, attributes: true, attributeFilter: ['aria-pressed'] });
    pills.forEach(p => p.addEventListener('click', () => {
      if (reduce || !Element.prototype.animate) return;
      requestAnimationFrame(() => {
        const grid = group.parentElement; let d = 0;
        $$('[data-cat]:not(.is-hidden), .lib-item:not([hidden]):not(.is-hidden)', grid).slice(0, 14).forEach(c => {
          c.animate([{ opacity: 0, transform: 'translateY(24px) scale(.97)' }, { opacity: 1, transform: 'none' }], { duration: 560, delay: d, easing: 'cubic-bezier(.2,.8,.2,1)', fill: 'backwards' }); d += 45;
        });
      });
    }));
  });

  /* ---------- 10. Scroll-linked: timeline line draw, statement fill, sticky service nav progress ---------- */
  const tl = $('.timeline');
  const fillEls = $$('[data-fill]');
  if (!reduce) fillEls.forEach(el => {
    const walk = node => [...node.childNodes].forEach(n => {
      if (n.nodeType === 3) { const f = document.createDocumentFragment(); n.textContent.split(/(\s+)/).forEach(p => { if (!p) return; if (/^\s+$/.test(p)) f.appendChild(document.createTextNode(p)); else { const s = document.createElement('span'); s.className = 'word'; s.textContent = p; f.appendChild(s); } }); n.replaceWith(f); }
      else if (n.nodeType === 1) walk(n);
    });
    walk(el); el.classList.add('is-fill');
  });
  const svcBlocks = $$('.svc-block'); const svcNav = $('.svc-nav');
  if (svcNav && svcBlocks.length) { const pr = document.createElement('span'); pr.className = 'svc-prog'; pr.innerHTML = '<i></i>'; svcNav.appendChild(pr); }
  if (tl) { tl.classList.add('tl--live'); const line = document.createElement('span'); line.className = 'tl-line'; line.setAttribute('aria-hidden', 'true'); tl.prepend(line); }
  const onScroll = raf(() => {
    const vh = innerHeight;
    if (tl) {
      const r = tl.getBoundingClientRect(); const p = Math.max(0, Math.min(1, (vh * .62 - r.top) / r.height));
      tl.style.setProperty('--tlp', p.toFixed(3));
      $$('.tl', tl).forEach(item => item.classList.toggle('is-on', item.getBoundingClientRect().top < vh * .62));
    }
    fillEls.forEach(el => {
      const ws = $$('.word', el); if (!ws.length) return; const r = el.getBoundingClientRect();
      const p = Math.max(0, Math.min(1, (vh * .85 - r.top) / (r.height + vh * .35)));
      const lit = Math.round(p * ws.length); ws.forEach((w, i) => w.classList.toggle('is-lit', i < lit));
    });
    if (svcNav && svcBlocks.length) {
      const first = svcBlocks[0].getBoundingClientRect(), last = svcBlocks[svcBlocks.length - 1].getBoundingClientRect();
      const p = Math.max(0, Math.min(1, (vh * .4 - first.top) / (last.bottom - first.top)));
      svcNav.style.setProperty('--sp', p.toFixed(3));
    }
  });
  addEventListener('scroll', onScroll, { passive: true }); addEventListener('resize', onScroll); onScroll();

  /* ---------- 11. Tabs (real estate "who it's for") ---------- */
  $$('[data-tabs]').forEach(w => {
    const tabs = $$('[role="tab"]', w), panels = $$('[role="tabpanel"]', w);
    const ind = $('.tab-ind', w);
    const sel = t => {
      tabs.forEach(x => { const on = x === t; x.setAttribute('aria-selected', String(on)); x.tabIndex = on ? 0 : -1; });
      panels.forEach(p => { const on = p.id === t.getAttribute('aria-controls'); p.hidden = !on; if (on && !reduce && p.animate) p.animate([{ opacity: 0, transform: 'translateY(10px)' }, { opacity: 1, transform: 'none' }], { duration: 420, easing: 'cubic-bezier(.2,.8,.2,1)' }); });
      if (ind) { ind.style.width = t.offsetWidth + 'px'; ind.style.transform = `translateX(${t.offsetLeft}px)`; }
    };
    tabs.forEach((t, i) => { t.addEventListener('click', () => sel(t)); t.addEventListener('keydown', e => { const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0; if (!d) return; e.preventDefault(); const n = tabs[(i + d + tabs.length) % tabs.length]; n.focus(); sel(n); }); });
    requestAnimationFrame(() => sel(tabs.find(t => t.getAttribute('aria-selected') === 'true') || tabs[0]));
    addEventListener('resize', raf(() => sel(tabs.find(t => t.getAttribute('aria-selected') === 'true'))));
  });

  /* ---------- 12. Platform explorer (real estate): pick a platform, read what I do there ---------- */
  $$('[data-explorer]').forEach(w => {
    const cells = $$('[data-detail]', w), out = $('.explorer-out', w);
    const show = c => {
      cells.forEach(x => { x.classList.toggle('is-active', x === c); x.setAttribute('aria-pressed', String(x === c)); });
      out.innerHTML = `<strong>${c.querySelector('strong').textContent}</strong><p>${c.dataset.detail}</p>`;
      if (!reduce && out.animate) out.animate([{ opacity: 0, transform: 'translateY(6px)' }, { opacity: 1, transform: 'none' }], { duration: 320, easing: 'ease-out' });
    };
    cells.forEach(c => { c.addEventListener('click', () => show(c)); if (fine) c.addEventListener('pointerenter', () => show(c)); });
    if (cells[0]) show(cells[0]);
  });

  /* ---------- 14. Custom cursor: a precise dot and a soft ring that reacts to what's underneath ---------- */
  if (fine && !reduce) {
    const dot = document.createElement('div'), ring = document.createElement('div');
    dot.className = 'cur-dot'; ring.className = 'cur-ring'; 
    dot.setAttribute('aria-hidden', 'true'); ring.setAttribute('aria-hidden', 'true');
    document.body.append(ring, dot); document.documentElement.classList.add('has-cur');
    let mx = -100, my = -100, rx = -100, ry = -100, running = false, shown = false;
    const loop = () => {
      rx += (mx - rx) * .2; ry += (my - ry) * .2;
      ring.style.transform = `translate3d(${rx}px, ${ry}px, 0)`;
      if (Math.abs(mx - rx) + Math.abs(my - ry) > .2) requestAnimationFrame(loop); else running = false;
    };
    const setState = t => {
      const el = t && t.closest ? t : null;
      const field = el && el.closest('input, textarea, select, [contenteditable="true"], .bk-times, iframe');
      const media = el && el.closest('.case-media.has-cursor');
      const act = el && el.closest('a, button, [role="tab"], label, summary, .lib-item, [data-zoom], [data-open]');
      document.documentElement.classList.toggle('cur-off', !!(field || media));
      ring.classList.toggle('is-act', !!act);
    };
    addEventListener('pointermove', e => {
      if (e.pointerType !== 'mouse') return;
      mx = e.clientX; my = e.clientY;
      dot.style.transform = `translate3d(${mx}px, ${my}px, 0)`;
      if (!shown) { shown = true; rx = mx; ry = my; document.documentElement.classList.add('cur-on'); }
      if (!running) { running = true; requestAnimationFrame(loop); }
    }, { passive: true });
    document.addEventListener('pointerover', e => setState(e.target), { passive: true });
    document.addEventListener('pointerdown', () => ring.classList.add('is-down'));
    document.addEventListener('pointerup', () => ring.classList.remove('is-down'));
    document.addEventListener('mouseleave', () => { document.documentElement.classList.remove('cur-on'); shown = false; });
    document.addEventListener('mouseenter', () => document.documentElement.classList.add('cur-on'));
  }

  /* ---------- 15. Magnetic pull on the main calls to action ---------- */
  if (fine && !reduce) $$('.hero-cta .btn--accent, .f-cta .btn--accent, .site-header .btn--solid, .big-cta .btn--accent').forEach(b => {
    const move = raf(e => { const r = b.getBoundingClientRect(); const x = e.clientX - (r.left + r.width / 2), y = e.clientY - (r.top + r.height / 2); b.style.transform = `translate(${(x * .18).toFixed(1)}px, ${(y * .28).toFixed(1)}px)`; });
    b.addEventListener('pointermove', move);
    b.addEventListener('pointerleave', () => { b.style.transform = ''; });
    b.classList.add('is-magnetic');
  });

  /* ---------- 17. Click an email address: copy it as well as opening the mail app ---------- */
  document.addEventListener('click', e => {
    const a = e.target.closest('a[href^="mailto:"]'); if (!a || !navigator.clipboard) return;
    const addr = a.getAttribute('href').slice(7).split('?')[0];
    navigator.clipboard.writeText(addr).then(() => {
      let t = $('.toast'); if (!t) return; t.textContent = 'Email copied: ' + addr; t.classList.add('is-on'); setTimeout(() => t.classList.remove('is-on'), 2600);
    }).catch(() => {});
  });

  /* ---------- 18. Quick contact: phone bar and WhatsApp button appear after the first screen, and step aside for forms and the footer ---------- */
  const mBar = $('.m-cta');
  if (mBar && 'IntersectionObserver' in window) {
    const d = document.documentElement, onContact = location.pathname.startsWith('/contact'); let past = false, foot = false, typing = false;
    const paint = () => { mBar.classList.toggle('is-on', !onContact && past && !foot && !typing); d.classList.toggle('is-past', past); d.classList.toggle('is-foot', foot); };
    const first = $('.hero, .page-hero, .art-hero, .nf'); if (first) new IntersectionObserver(es => { past = !es[0].isIntersecting; paint(); }, { rootMargin: '-120px 0px 0px' }).observe(first); else past = true;
    const f = $('.site-footer'); if (f) new IntersectionObserver(es => { foot = es[0].isIntersecting; paint(); }).observe(f);
    document.addEventListener('focusin', e => { typing = !!e.target.closest('input, textarea, select'); paint(); });
    document.addEventListener('focusout', () => { typing = false; paint(); });
    paint();
  }
})();
