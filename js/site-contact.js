window.LL = {
// Paste your Google Apps Script Web App URL here (see backend/SETUP.md).
// While empty, forms and bookings fall back to pre-filled WhatsApp / email messages.
endpoint: 'https://script.google.com/macros/s/AKfycbxFukmYuBZ7_7w36NTmxSaB9d2_T09ODroBLuuI6HR8tJydF258wxcBgdHIlfOQswCf/exec',
email: 'laolulogic@gmail.com',
whatsapp: '2349169731457',          // international format, digits only
phoneDisplay: '+234 916 973 1457',
// Visitor analytics (free). Paste your IDs to switch them on; they only load after a visitor accepts.
ga4: 'G-HVP9XM6ZR2',                // Google Analytics 4 Measurement ID, e.g. 'G-XXXXXXXXXX'
clarity: 'zx4vxxms8j',              // Microsoft Clarity project ID, e.g. 'abcd1234ef'
// Booking availability (used for the slot picker; the backend also checks your Google Calendar)
ownerTimeZoneOffset: 1,             // Africa/Lagos = UTC+1, no daylight saving
dayStartHour: 7,                    // 07:00 Lagos
dayEndHour: 23,                     // 23:00 Lagos
workDays: [1, 2, 3, 4, 5],          // Monday to Friday (0 = Sunday, 6 = Saturday)
daysOff: ['12-25', '12-26', '01-01'], // closed every year (MM-DD), or one-off dates as 'YYYY-MM-DD'
slotMinutes: 30,
minNoticeHours: 4,
daysAhead: 21
};
;
(() => {
'use strict';
const C = window.LL || {};
const root = document.documentElement;
const $ = (s, el = document) => el.querySelector(s);
const $$ = (s, el = document) => [...el.querySelectorAll(s)];
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
const fine = matchMedia('(hover: hover) and (pointer: fine)').matches;
const G = false; // native, dependency-free motion (no animation library)
root.classList.add(G ? 'has-gsap' : 'no-gsap');
let lenis = null;
const toastEl = document.createElement('div'); toastEl.className = 'toast'; toastEl.setAttribute('role', 'status'); document.body.appendChild(toastEl);
let toastT; const toast = msg => { toastEl.textContent = msg; toastEl.classList.add('is-on'); clearTimeout(toastT); toastT = setTimeout(() => toastEl.classList.remove('is-on'), 3200); };
const waLink = text => `https://wa.me/${C.whatsapp}?text=${encodeURIComponent(text)}`;
const mailLink = (subject, body) => `mailto:${C.email}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(body)}`;
const esc = s => String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
$$('[data-year]').forEach(el => { el.textContent = new Date().getFullYear(); });
let slotReq = null;
window.llSlots = fresh => {
if (fresh) { slotReq = null; try { sessionStorage.removeItem('ll-slots'); } catch (e) {} }
if (slotReq) return slotReq;
try { const c = JSON.parse(sessionStorage.getItem('ll-slots') || 'null'); if (c && Date.now() - c.at < 18e4) return (slotReq = Promise.resolve(c.slots)); } catch (e) {}
const now = Date.now();
slotReq = fetch(`${C.endpoint}?action=slots&start=${now}&end=${now + (C.daysAhead || 21) * 86400e3}`).then(r => r.json()).then(j => {
if (!j.ok || !Array.isArray(j.slots)) throw new Error('bad');
try { sessionStorage.setItem('ll-slots', JSON.stringify({ at: Date.now(), slots: j.slots })); } catch (e) {}
return j.slots;
});
slotReq.catch(() => { slotReq = null; });
return slotReq;
};
if (C.endpoint && !(navigator.connection && navigator.connection.saveData)) {
const warm = e => { const a = e.target.closest && e.target.closest('a[href*="/contact#book"]'); if (a) { llSlots().catch(() => {}); ['pointerover', 'touchstart'].forEach(n => document.removeEventListener(n, warm)); } };
['pointerover', 'touchstart'].forEach(n => document.addEventListener(n, warm, { passive: true }));
}
const themeBtn = $('.theme-toggle');
const setTheme = t => { root.setAttribute('data-theme', t); try { localStorage.setItem('ll-theme', t); } catch (e) {} if (themeBtn) themeBtn.setAttribute('aria-label', t === 'dark' ? 'Switch to light mode' : 'Switch to dark mode'); };
if (themeBtn) {
setTheme(root.getAttribute('data-theme') || 'light');
themeBtn.addEventListener('click', e => {
const next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
// every colour changes in one step, instead of hundreds of small transitions
root.classList.add('is-switching'); setTimeout(() => root.classList.remove('is-switching'), 120);
if (!document.startViewTransition || reduce || innerWidth < 901) return setTheme(next);
const x = e.clientX || innerWidth - 60, y = e.clientY || 40, r = Math.hypot(Math.max(x, innerWidth - x), Math.max(y, innerHeight - y));
document.startViewTransition(() => setTheme(next)).ready.then(() => {
root.animate({ clipPath: [`circle(0 at ${x}px ${y}px)`, `circle(${r}px at ${x}px ${y}px)`] }, { duration: 700, easing: 'cubic-bezier(.76,0,.24,1)', pseudoElement: '::view-transition-new(root)' });
}).catch(() => {});
});
}
const header = $('.site-header');
const menuBtn = $('.menu-btn'), menu = $('.menu-panel');
let lastY = 0;
const onScroll = () => {
const y = scrollY;
if (header) {
header.classList.toggle('is-scrolled', y > 24);
header.classList.toggle('is-hidden', y > 500 && y > lastY + 2 && !(menu && menu.classList.contains('is-open')));
if (y < lastY - 2) header.classList.remove('is-hidden');
}
lastY = y;
updateTop(y);
};
const setMenu = open => {
if (!menu) return;
menu.classList.toggle('is-open', open);
menuBtn.setAttribute('aria-expanded', String(open));
menuBtn.setAttribute('aria-label', open ? 'Close menu' : 'Open menu');
menu.setAttribute('aria-hidden', String(!open));
if (lenis) open ? lenis.stop() : lenis.start();
document.body.style.overflow = open ? 'hidden' : '';
};
if (menuBtn && menu) {
menuBtn.addEventListener('click', () => setMenu(!menu.classList.contains('is-open')));
$$('a', menu).forEach(a => a.addEventListener('click', () => setMenu(false)));
document.addEventListener('keydown', e => { if (e.key === 'Escape' && menu.classList.contains('is-open')) { setMenu(false); menuBtn.focus(); } });
}
const topBtn = $('.to-top'), ring = topBtn && $('.ring circle', topBtn);
let pageMax = 1; const measure = () => { pageMax = Math.max(1, root.scrollHeight - innerHeight); };
addEventListener('load', measure); addEventListener('resize', measure);
function updateTop(y) {
if (!topBtn) return;
topBtn.classList.toggle('is-on', y > 700);
if (y > 700 && ring) ring.style.strokeDashoffset = String(163.4 * (1 - Math.min(1, y / pageMax)));
}
if (topBtn) topBtn.addEventListener('click', () => lenis ? lenis.scrollTo(0, { duration: 1.4 }) : scrollTo({ top: 0, behavior: reduce ? 'auto' : 'smooth' }));
let sq = false; addEventListener('scroll', () => { if (sq) return; sq = true; requestAnimationFrame(() => { sq = false; onScroll(); }); }, { passive: true }); onScroll();
let zoomDlg = null;
const openZoom = (src, alt) => {
if (!zoomDlg) {
zoomDlg = document.createElement('dialog'); zoomDlg.className = 'lightbox'; zoomDlg.setAttribute('aria-label', 'Image preview');
zoomDlg.innerHTML = '<figure><div class="lb-img"><img alt=""></div></figure><button class="lb-btn lb-close" type="button" aria-label="Close"><svg><use href="/assets/icons.svg#x"/></svg></button>';
document.body.appendChild(zoomDlg);
$('.lb-close', zoomDlg).addEventListener('click', () => zoomDlg.close());
zoomDlg.addEventListener('click', e => { if (e.target === zoomDlg) zoomDlg.close(); });
}
const im = $('img', zoomDlg); im.src = src; im.alt = alt || ''; zoomDlg.showModal();
};
$$('[data-zoom]').forEach(b => b.addEventListener('click', () => openZoom(b.dataset.zoom, ($('img', b) || {}).alt)));
const toc = $$('.art-toc a');
if (toc.length && 'IntersectionObserver' in window) {
const map = new Map(toc.map(a => [a.getAttribute('href').slice(1), a]));
const io = new IntersectionObserver(ents => ents.forEach(en => {
if (en.isIntersecting) { toc.forEach(a => a.classList.remove('is-active')); const a = map.get(en.target.id); if (a) a.classList.add('is-active'); }
}), { rootMargin: '-15% 0px -70% 0px' });
$$('.art-body h2[id]').forEach(h => io.observe(h));
}
$$('[data-copy-url]').forEach(b => b.addEventListener('click', () => { navigator.clipboard && navigator.clipboard.writeText(location.href.split('#')[0]).then(() => toast('Link copied')); }));
$$('[data-share="linkedin"]').forEach(a => { a.href = 'https://www.linkedin.com/sharing/share-offsite/?url=' + encodeURIComponent(location.href.split('#')[0]); });
const filters = $$('.filter'), cases = $$('[data-cat]'), fStatus = $('[data-filter-status]');
filters.forEach(b => b.addEventListener('click', () => {
const f = b.dataset.filter; let n = 0;
filters.forEach(x => x.setAttribute('aria-pressed', String(x === b)));
cases.forEach(c => {
const on = f === 'all' || c.dataset.cat.split(' ').includes(f);
c.classList.toggle('is-hidden', !on);
if (on) { n++; c.style.opacity = 1; c.style.transform = 'none'; if (G) gsap.fromTo(c, { y: 30, opacity: 0 }, { y: 0, opacity: 1, duration: .7, delay: n * .05, ease: 'power3.out' }); }
});
if (fStatus) fStatus.textContent = `Showing ${n} case stud${n === 1 ? 'y' : 'ies'}`;
if (G) ScrollTrigger.refresh();
}));
// Deep-link a filter: work.html?filter=realestate
const qs = new URLSearchParams(location.search), qf = qs.get('filter') || qs.get('cat');
if (qf) { const b = filters.find(x => x.dataset.filter === qf); if (b) b.click(); }
const sideLinks = $$('.svc-nav a');
if (sideLinks.length && 'IntersectionObserver' in window) {
const io = new IntersectionObserver(ents => ents.forEach(en => {
if (en.isIntersecting) sideLinks.forEach(a => a.classList.toggle('is-active', a.getAttribute('href') === '#' + en.target.id));
}), { rootMargin: '-40% 0px -55% 0px' });
$$('.svc-block[id]').forEach(s => io.observe(s));
}
const tabs = $$('.contact-grid [role="tab"]');
const selectTab = id => tabs.forEach(t => { const on = t.getAttribute('aria-controls') === id; t.setAttribute('aria-selected', String(on)); t.tabIndex = on ? 0 : -1; const p = document.getElementById(t.getAttribute('aria-controls')); if (p) p.hidden = !on; });
tabs.forEach(t => {
t.addEventListener('click', () => selectTab(t.getAttribute('aria-controls')));
t.addEventListener('keydown', e => { if (e.key !== 'ArrowRight' && e.key !== 'ArrowLeft') return; const i = tabs.indexOf(t), n = tabs[(i + (e.key === 'ArrowRight' ? 1 : -1) + tabs.length) % tabs.length]; n.focus(); n.click(); });
});
if (tabs.length && /message/.test(location.hash)) selectTab('panel-message');
/* =========================================================
TIME ZONES (all IANA zones; DST handled by Intl)
========================================================= */
const detectedTz = (() => { try { return Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC'; } catch (e) { return 'UTC'; } })();
const FALLBACK_TZ = ['Pacific/Honolulu', 'America/Anchorage', 'America/Los_Angeles', 'America/Denver', 'America/Phoenix', 'America/Chicago', 'America/New_York', 'America/Toronto', 'America/Halifax', 'America/Sao_Paulo', 'Atlantic/Azores', 'Europe/London', 'Europe/Dublin', 'Europe/Lisbon', 'Africa/Lagos', 'Europe/Paris', 'Europe/Berlin', 'Africa/Johannesburg', 'Africa/Cairo', 'Africa/Nairobi', 'Europe/Istanbul', 'Asia/Dubai', 'Asia/Karachi', 'Asia/Kolkata', 'Asia/Dhaka', 'Asia/Bangkok', 'Asia/Singapore', 'Asia/Manila', 'Asia/Shanghai', 'Asia/Tokyo', 'Australia/Perth', 'Australia/Sydney', 'Pacific/Auckland', 'UTC'];
const tzOffsetMin = (zone, at = Date.now()) => {
try {
const p = new Intl.DateTimeFormat('en-US', { timeZone: zone, hourCycle: 'h23', year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric' }).formatToParts(at).reduce((o, x) => (o[x.type] = x.value, o), {});
return Math.round((Date.UTC(+p.year, +p.month - 1, +p.day, +p.hour % 24, +p.minute) - Math.floor(at / 60000) * 60000) / 60000);
} catch (e) { return 0; }
};
const fmtOffset = m => { const s = m < 0 ? '-' : '+', a = Math.abs(m); return `GMT${s}${String(Math.floor(a / 60)).padStart(2, '0')}:${String(a % 60).padStart(2, '0')}`; };
const zoneNames = () => {
let zones = [];
try { zones = Intl.supportedValuesOf('timeZone'); } catch (e) { zones = FALLBACK_TZ.slice(); }
if (!zones.includes(detectedTz)) zones.push(detectedTz);
if (!zones.includes('UTC')) zones.push('UTC');
return zones;
};
const zoneText = (z, off) => `(${fmtOffset(off)}) ${z.replace(/_/g, ' ').replace(/\//g, ' / ')}`;
const tzSelects = $$('select[data-tz-select]');
tzSelects.forEach(sel => { sel.innerHTML = ''; sel.add(new Option(zoneText(detectedTz, tzOffsetMin(detectedTz)), detectedTz, true, true)); });
if (tzSelects.length) {
const names = zoneNames(), rows = []; let i = 0, done = false;
const finish = () => {
if (done) return; done = true;
while (i < names.length) { rows.push({ z: names[i], off: tzOffsetMin(names[i]) }); i++; }
rows.sort((a, b) => a.off - b.off || a.z.localeCompare(b.z));
tzSelects.forEach(sel => { const keep = sel.value, frag = document.createDocumentFragment(); rows.forEach(r => frag.appendChild(new Option(zoneText(r.z, r.off), r.z))); sel.replaceChildren(frag); sel.value = keep; });
};
const idle = window.requestIdleCallback || (fn => setTimeout(() => fn({ timeRemaining: () => 8 }), 60));
const slice = dl => { if (done) return; const t0 = performance.now(); while (i < names.length && performance.now() - t0 < 12) { rows.push({ z: names[i], off: tzOffsetMin(names[i]) }); i++; } i < names.length ? idle(slice) : finish(); };
addEventListener('load', () => setTimeout(() => idle(slice), 1200), { once: true });
tzSelects.forEach(sel => ['pointerdown', 'focus'].forEach(ev => sel.addEventListener(ev, finish, { once: true })));
}
/* =========================================================
BOOKING
========================================================= */
const bk = $('[data-booking]');
if (bk) initBooking(bk);
function initBooking(el) {
let tz = detectedTz;
const daysEl = $('.bk-days', el), timesEl = $('.bk-times', el), step1 = $('[data-step="1"]', el), step2 = $('[data-step="2"]', el), result = $('.result', el);
const form = $('form', el), summary = $('.bk-summary strong', el), tzSel = $('[data-tz-select]', el), tzNow = $('[data-tz-now]', el);
let keyFmt, dayFmt, numFmt, monFmt, timeFmt, longFmt;
const buildFmts = () => {
keyFmt = new Intl.DateTimeFormat('en-CA', { timeZone: tz, year: 'numeric', month: '2-digit', day: '2-digit' });
dayFmt = new Intl.DateTimeFormat('en-US', { timeZone: tz, weekday: 'short' });
numFmt = new Intl.DateTimeFormat('en-US', { timeZone: tz, day: 'numeric' });
monFmt = new Intl.DateTimeFormat('en-US', { timeZone: tz, month: 'short' });
timeFmt = new Intl.DateTimeFormat('en-US', { timeZone: tz, hour: 'numeric', minute: '2-digit' });
longFmt = new Intl.DateTimeFormat('en-US', { timeZone: tz, weekday: 'long', month: 'long', day: 'numeric', hour: 'numeric', minute: '2-digit', timeZoneName: 'short' });
if (tzNow) tzNow.textContent = `It's currently ${timeFmt.format(Date.now())} there (${fmtOffset(tzOffsetMin(tz))}). Daylight saving is applied automatically.`;
};
buildFmts();
if (tzSel) tzSel.addEventListener('change', () => {
tz = tzSel.value || detectedTz; buildFmts();
group(); chosenDay = null; renderDays();
if (!step2.hidden && chosen) summary.textContent = longFmt.format(chosen);
});
let slots = [], byDay = {}, chosenDay = null, chosen = null, live = false, checking = false;
// Working days and holidays are checked here as well as in the calendar backend, always in the owner's time zone
const openDay = t => {
const d = new Date(t + (C.ownerTimeZoneOffset || 0) * 3600e3);
return (C.workDays || [1, 2, 3, 4, 5]).includes(d.getUTCDay()) && !(C.daysOff || []).includes(d.toISOString().slice(5, 10)) && !(C.daysOff || []).includes(d.toISOString().slice(0, 10));
};
const localSlots = () => {
const out = [], now = Date.now(), off = (C.ownerTimeZoneOffset || 0) * 3600e3, step = (C.slotMinutes || 30) * 60e3;
const earliest = now + (C.minNoticeHours || 4) * 3600e3, latest = now + (C.daysAhead || 21) * 86400e3;
for (let i = 0; i <= (C.daysAhead || 21) + 1; i++) {
const d = new Date(now + off + i * 86400e3);
if (!openDay(d.getTime() - off)) continue;
const start = Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate(), C.dayStartHour || 9) - off;
const end = Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate(), C.dayEndHour || 17) - off;
for (let t = start; t + step <= end; t += step) if (t >= earliest && t <= latest) out.push(t);
}
return out;
};
const group = () => { byDay = {}; slots.forEach(t => { const k = keyFmt.format(t); (byDay[k] = byDay[k] || []).push(t); }); };
const load = async (fresh) => {
// The day strip is drawn straight away from the working days; only the times wait for the live calendar
slots = localSlots(); group(); live = false; checking = !!C.endpoint; renderDays();
if (!C.endpoint) return;
try {
const list = await window.llSlots(fresh);
slots = list.filter(openDay); live = true;
} catch (e) { slots = localSlots(); }
checking = false; group(); renderDays();
};
const renderDays = () => {
daysEl.innerHTML = '';
const keys = []; const now = Date.now();
for (let i = 0; i < 14; i++) { const t = now + i * 86400e3; const k = keyFmt.format(t); if (!keys.find(x => x.k === k)) keys.push({ k, t }); }
let first = null;
keys.forEach(({ k, t }) => {
const has = (byDay[k] || []).length > 0;
const b = document.createElement('button'); b.type = 'button'; b.className = 'bk-day'; b.disabled = !has;
b.setAttribute('aria-pressed', 'false'); b.dataset.key = k;
b.innerHTML = `<small>${dayFmt.format(t)}</small><b>${numFmt.format(t)}</b><small>${monFmt.format(t)}</small>`;
b.setAttribute('aria-label', `${dayFmt.format(t)} ${monFmt.format(t)} ${numFmt.format(t)}${has ? (checking ? '' : `, ${byDay[k].length} times available`) : ', no times'}`);
b.addEventListener('click', () => pickDay(k));
daysEl.appendChild(b); if (has && !first) first = k;
});
if (first) pickDay(chosenDay && byDay[chosenDay] ? chosenDay : first); else timesEl.innerHTML = '<p class="bk-empty">No open times in the next two weeks. Message me on WhatsApp and we will find a time.</p>';
};
const pickDay = k => {
chosenDay = k;
$$('.bk-day', daysEl).forEach(b => b.setAttribute('aria-pressed', String(b.dataset.key === k)));
if (checking) { timesEl.setAttribute('aria-busy', 'true'); timesEl.innerHTML = '<p class="bk-wait">Checking my live calendar for open times…</p>' + '<div class="skeleton" aria-hidden="true"></div>'.repeat(12); return; }
timesEl.removeAttribute('aria-busy'); timesEl.innerHTML = '';
(byDay[k] || []).forEach(t => {
const b = document.createElement('button'); b.type = 'button'; b.className = 'bk-time'; b.textContent = timeFmt.format(t); b.setAttribute('aria-pressed', 'false');
b.addEventListener('click', () => pickTime(t, b)); timesEl.appendChild(b);
});
};
const pickTime = (t, b) => {
chosen = t; $$('.bk-time', timesEl).forEach(x => x.setAttribute('aria-pressed', String(x === b)));
summary.textContent = longFmt.format(t);
step1.hidden = true; step2.hidden = false; result.classList.remove('is-on');
setTimeout(() => { const f = $('input', form); if (f) f.focus({ preventScroll: true }); }, 50);
};
$('[data-change-time]', el).addEventListener('click', () => { step2.hidden = true; step1.hidden = false; });
const v = attachValidation(form, { name: x => x.trim().length >= 2 || 'Please enter your name.', email: x => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(x.trim()) || 'Please enter a valid email.' });
form.addEventListener('submit', async e => {
e.preventDefault(); if (!v()) return;
const fd = Object.fromEntries(new FormData(form).entries());
const label = longFmt.format(chosen);
const btn = $('button[type="submit"]', form), lab = $('.btn-text', btn); btn.disabled = true; lab.textContent = 'Booking…';
const show = html => { result.innerHTML = html; step2.hidden = true; result.classList.add('is-on'); result.focus && result.focus(); };
const msg = `Hi Laolu, I'd like to book a strategy call on ${label} (${tz}).\n\nName: ${fd.name}\nEmail: ${fd.email}${fd.phone ? '\nPhone: ' + fd.phone : ''}${fd.company ? '\nCompany: ' + fd.company : ''}\nTopic: ${fd.topic}${fd.notes ? '\n\n' + fd.notes : ''}`;
try {
if (!C.endpoint) throw Object.assign(new Error('offline'), { offline: true });
const r = await fetch(C.endpoint, { method: 'POST', body: JSON.stringify({ type: 'booking', start: chosen, tz, localLabel: label, ...fd }) });
const j = await r.json();
if (!j.ok) { toast(j.error || 'That time is no longer available.'); btn.disabled = false; lab.textContent = 'Confirm booking'; step2.hidden = true; step1.hidden = false; load(true); return; }
window.llTrack && llTrack('book_call', { method: 'calendar' });
show(`<h3>You're booked. See you then.</h3><p><strong>${esc(label)}</strong> (${esc(tz.replace(/_/g, ' '))}). A calendar invite${j.meet ? ' with a Google Meet link' : ''} is on its way to <strong>${esc(fd.email)}</strong>.</p>${j.meet ? `<div class="hero-cta"><a class="btn btn--solid btn--sm" href="${esc(j.meet)}" target="_blank" rel="noopener">Open Meet link</a></div>` : ''}`);
form.reset();
} catch (err) {
show(`<h3>Almost done: confirm your time</h3><p>Send this request and I'll confirm <strong>${esc(label)}</strong> (${esc(tz.replace(/_/g, ' '))}) with a calendar invite, usually within an hour.</p><div class="hero-cta"><a class="btn btn--accent btn--sm" href="${waLink(msg)}" target="_blank" rel="noopener">Confirm on WhatsApp</a><a class="btn btn--line btn--sm" href="${mailLink('Strategy call request: ' + label, msg)}">Confirm by email</a></div>`);
} finally { btn.disabled = false; lab.textContent = 'Confirm booking'; }
});
load();
}
/* =========================================================
CONTACT FORM
========================================================= */
function attachValidation(form, rules) {
const check = n => {
const input = form.elements[n]; if (!input) return true;
const wrap = input.closest('.field'), res = rules[n](input.value), ok = res === true;
wrap.classList.toggle('has-error', !ok); input.setAttribute('aria-invalid', String(!ok));
const er = $('.error', wrap); if (er) er.textContent = ok ? '' : res; return ok;
};
Object.keys(rules).forEach(n => { const i = form.elements[n]; if (!i) return; i.addEventListener('blur', () => check(n)); i.addEventListener('input', () => { if (i.closest('.field').classList.contains('has-error')) check(n); }); });
return () => { const bad = Object.keys(rules).filter(n => !check(n)); if (bad.length) { form.elements[bad[0]].focus(); return false; } return true; };
}
const cf = $('[data-contact-form]');
if (cf) {
const result = $('.result', cf.parentElement);
const v = attachValidation(cf, { name: x => x.trim().length >= 2 || 'Please enter your name.', email: x => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(x.trim()) || 'Please enter a valid email.', message: x => x.trim().length >= 15 || 'A little more detail helps (15+ characters).' });
cf.addEventListener('submit', async e => {
e.preventDefault(); if (!v()) return;
const fd = new FormData(cf);
const data = Object.fromEntries(fd.entries());
data.services = fd.getAll('service').join(', '); delete data.service;
data.page = location.pathname;
const btn = $('button[type="submit"]', cf), lab = $('.btn-text', btn); btn.disabled = true; lab.textContent = 'Sending…';
const msg = `Hi Laolu, I'm ${data.name}${data.company ? ' from ' + data.company : ''}.\n\n${data.message}\n\nServices: ${data.services || '-'}\nCRM: ${data.crm || '-'}\nTimeline: ${data.timeline || '-'}\nEmail: ${data.email}${data.phone ? '\nPhone: ' + data.phone : ''}`;
const show = html => { result.innerHTML = html; cf.hidden = true; result.classList.add('is-on'); };
try {
if (!C.endpoint) throw Object.assign(new Error('offline'), { offline: true });
const r = await fetch(C.endpoint, { method: 'POST', body: JSON.stringify({ type: 'contact', ...data }) });
const j = await r.json(); if (!j.ok) throw new Error(j.error || 'failed');
window.llTrack && llTrack('generate_lead', { form: 'contact' });
show(`<h3>Message received. Thank you, ${esc(data.name.split(' ')[0])}.</h3><p>A confirmation is on its way to ${esc(data.email)}. I'll reply personally, usually within an hour.</p><div class="hero-cta"><a class="btn btn--line btn--sm" href="work.html">Browse case studies</a></div>`);
cf.reset();
} catch (err) {
if (err.offline) show(`<h3>Your message is ready to send</h3><p>Choose how you'd like to send it. Everything you typed is already filled in.</p><div class="hero-cta"><a class="btn btn--accent btn--sm" href="${waLink(msg)}" target="_blank" rel="noopener">Send on WhatsApp</a><a class="btn btn--line btn--sm" href="${mailLink('Project enquiry from ' + data.name, msg)}">Send by email</a></div>`);
else { toast('Could not send right now. Opening WhatsApp instead.'); window.open(waLink(msg), '_blank', 'noopener'); }
} finally { btn.disabled = false; lab.textContent = 'Send message'; }
});
}
const PDF = '/assets/downloads/crm-leak-checklist.pdf';
$$('[data-lead-magnet]').forEach(f => {
f.addEventListener('submit', async e => {
e.preventDefault();
const name = f.elements.name.value.trim(), email = f.elements.email.value.trim();
const bad = [[f.elements.name, name.length >= 2], [f.elements.email, /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)]];
bad.forEach(([el, ok]) => { el.closest('.field').classList.toggle('has-error', !ok); el.setAttribute('aria-invalid', String(!ok)); });
const first = bad.find(([, ok]) => !ok); if (first) { first[0].focus(); $('.lm-note', f).textContent = 'Please add your first name and a valid email.'; return; }
const btn = $('button[type="submit"]', f), lab = $('.btn-text', btn); btn.disabled = true; lab.textContent = 'Preparing your download…';
if (C.endpoint && !f.elements.website_url.value) {
try { await fetch(C.endpoint, { method: 'POST', body: JSON.stringify({ type: 'resource', resource: 'CRM Leak Checklist', name, email, services: 'Free checklist', message: 'Requested the free CRM Leak Checklist (PDF).', page: location.pathname, website_url: f.elements.website_url.value }) }); } catch (err) {}
}
window.llTrack && llTrack('generate_lead', { form: 'checklist' });
const box = f.closest('.lm');
f.outerHTML = `<div class="lm-done" role="status"><b>It's yours, ${esc(name.split(' ')[0])}.</b><p>Your download should start now. A copy is on its way to ${esc(email)}.</p><div class="hero-cta"><a class="btn btn--accent btn--sm" href="${PDF}" download>Download the PDF</a><a class="btn btn--line btn--sm" href="/contact#book">Book a free review call</a></div><p data-nl="checklist-done" style="margin:1rem 0 0"><a class="link" href="https://laolu-logic.kit.com/the-follow-up-leak" target="_blank" rel="noopener">Get The Follow-Up Leak — Tue/Fri, one leak, one fix.</a></p></div>`;
box.classList.add('is-done');
const a = document.createElement('a'); a.href = PDF; a.download = 'Laolu-Logic-CRM-Leak-Checklist.pdf'; document.body.appendChild(a); a.click(); a.remove();
});
});
$$('[data-copy]').forEach(b => b.addEventListener('click', e => { e.preventDefault(); navigator.clipboard && navigator.clipboard.writeText(b.dataset.copy).then(() => toast('Copied: ' + b.dataset.copy)); }));
/* =========================================================
MOTION: native and lightweight. Content is visible by default;
only blocks below the first screen fade in once.
========================================================= */
const wide = matchMedia('(min-width: 901px)').matches;
if ('IntersectionObserver' in window && !reduce && wide) {
const io = new IntersectionObserver(es => es.forEach(en => { if (en.isIntersecting) { io.unobserve(en.target); en.target.classList.add('is-visible'); } }), { rootMargin: '0px 0px -8% 0px' });
const seen = new IntersectionObserver((es, o) => { es.forEach(en => { if (!en.isIntersecting && en.boundingClientRect.top > 0) { en.target.classList.add('rv'); io.observe(en.target); } }); o.disconnect(); });
$$('main h2, .sec-head .lead, .rv-block').forEach(el => { if (!el.closest('dialog, .prose, .hero, .page-hero')) seen.observe(el); });
}
const bar = $('.art') && $('.progress');
if (bar) { let max = 1; const size = () => { max = Math.max(1, root.scrollHeight - innerHeight); }; const upd = () => { bar.style.transform = `scaleX(${Math.min(1, scrollY / max)})`; }; addEventListener('resize', size); addEventListener('load', () => { size(); upd(); }); addEventListener('scroll', upd, { passive: true }); }
})();
;
/* Laolu Logic: interaction layer. No libraries, respects reduced motion.
Rule of thumb: one thing moves at a time, and only to point at something, reveal proof or explain the system. */
(() => {
'use strict';
const $ = (s, el = document) => el.querySelector(s);
const $$ = (s, el = document) => [...el.querySelectorAll(s)];
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
const fine = matchMedia('(hover: hover) and (pointer: fine)').matches;
const raf = fn => { let q = false; return (...a) => { if (q) return; q = true; requestAnimationFrame(() => { q = false; fn(...a); }); }; };
if (fine && !reduce) $$('.hero, .page-hero').forEach(h => {
const spot = document.createElement('div'); spot.className = 'hfx-spot'; spot.setAttribute('aria-hidden', 'true'); h.prepend(spot);
const move = raf(e => { const r = h.getBoundingClientRect(); spot.style.setProperty('--mx', ((e.clientX - r.left) / r.width * 100).toFixed(1) + '%'); spot.style.setProperty('--my', ((e.clientY - r.top) / r.height * 100).toFixed(1) + '%'); });
h.addEventListener('pointermove', e => { h.classList.add('is-lit'); move(e); });
h.addEventListener('pointerleave', () => h.classList.remove('is-lit'));
});
$$('[data-mq]').forEach(m => {
const btn = $('[data-mq-btn]', m);
btn.addEventListener('click', () => { const p = m.classList.toggle('is-paused'); btn.setAttribute('aria-pressed', p); $('span', btn).textContent = p ? 'Play' : 'Pause'; if (!p) btn.blur(); });
new IntersectionObserver(es => m.classList.toggle('is-off', !es[0].isIntersecting)).observe(m);
});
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
if (fine && !reduce) $$('.portrait, .about-photo').forEach(p => {
const host = p.closest('section') || p;
const move = raf(e => { const r = p.getBoundingClientRect(); const x = (e.clientX - (r.left + r.width / 2)) / innerWidth, y = (e.clientY - (r.top + r.height / 2)) / innerHeight; p.style.setProperty('--px', x.toFixed(3)); p.style.setProperty('--py', y.toFixed(3)); });
host.addEventListener('pointermove', move);
host.addEventListener('pointerleave', () => { p.style.setProperty('--px', 0); p.style.setProperty('--py', 0); });
});
if (fine && !reduce) document.addEventListener('pointerover', e => {
const c = e.target.closest && e.target.closest('.case, .pkg, .post-card, .cert, .cred, .channel, .stack-cell, .rel-grid > a');
if (!c || c.classList.contains('has-glow')) return;
const g = document.createElement('span'); g.className = 'glow'; g.setAttribute('aria-hidden', 'true'); c.prepend(g); c.classList.add('has-glow');
c.addEventListener('pointermove', raf(ev => { const r = c.getBoundingClientRect(); g.style.setProperty('--gx', ((ev.clientX - r.left) / r.width * 100).toFixed(1) + '%'); g.style.setProperty('--gy', ((ev.clientY - r.top) / r.height * 100).toFixed(1) + '%'); }));
}, { passive: true });
if (fine && !reduce) document.addEventListener('pointerover', e => {
const m = e.target.closest && e.target.closest('.case .case-media'); if (!m || m.classList.contains('has-cursor')) return;
const b = document.createElement('span'); b.className = 'case-cursor'; b.setAttribute('aria-hidden', 'true');
b.innerHTML = `<svg viewBox="0 0 24 24"><path d="M7 17 17 7M8 7h9v9"/></svg>${m.closest('.case').tagName === 'A' ? 'View' : 'Open'}`;
m.appendChild(b); m.classList.add('has-cursor', 'is-hover');
const move = raf(ev => { const r = m.getBoundingClientRect(); b.style.transform = `translate(${ev.clientX - r.left}px, ${ev.clientY - r.top}px) translate(-50%, -50%) scale(1)`; });
m.addEventListener('pointerenter', ev => { m.classList.add('is-hover'); move(ev); });
m.addEventListener('pointermove', move); m.addEventListener('pointerleave', () => m.classList.remove('is-hover')); move(e);
}, { passive: true });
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
if (fine && !reduce) $$('.hero-cta .btn--accent, .f-cta .btn--accent, .site-header .btn--solid, .big-cta .btn--accent').forEach(b => {
const move = raf(e => { const r = b.getBoundingClientRect(); const x = e.clientX - (r.left + r.width / 2), y = e.clientY - (r.top + r.height / 2); b.style.transform = `translate(${(x * .18).toFixed(1)}px, ${(y * .28).toFixed(1)}px)`; });
b.addEventListener('pointermove', move);
b.addEventListener('pointerleave', () => { b.style.transform = ''; });
b.classList.add('is-magnetic');
});
document.addEventListener('click', e => {
const a = e.target.closest('a[href^="mailto:"]'); if (!a || !navigator.clipboard) return;
const addr = a.getAttribute('href').slice(7).split('?')[0];
navigator.clipboard.writeText(addr).then(() => {
let t = $('.toast'); if (!t) return; t.textContent = 'Email copied: ' + addr; t.classList.add('is-on'); setTimeout(() => t.classList.remove('is-on'), 2600);
}).catch(() => {});
});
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
;
/* Laolu Logic: consent-based analytics (Google Analytics 4 + Microsoft Clarity).
Nothing loads until the IDs are set in js/config.js AND the visitor accepts. */
(() => {
'use strict';
const C = window.LL || {};
const KEY = 'll-consent';
const enabled = !!(C.ga4 || C.clarity);
const get = () => { try { return localStorage.getItem(KEY); } catch (e) { return null; } };
const set = v => { try { localStorage.setItem(KEY, v); } catch (e) {} };
let loaded = false;
// Public helper used by the forms: llTrack('generate_lead', {...})
window.llTrack = (name, params) => { try { if (window.gtag) gtag('event', name, params || {}); if (window.clarity) clarity('event', name); } catch (e) {} };
const load = () => {
if (loaded) return; loaded = true;
setTimeout(aiFrom, 0);
if (C.ga4) {
const s = document.createElement('script'); s.async = true; s.src = 'https://www.googletagmanager.com/gtag/js?id=' + encodeURIComponent(C.ga4); document.head.appendChild(s);
window.dataLayer = window.dataLayer || []; window.gtag = function () { dataLayer.push(arguments); };
gtag('consent', 'default', { ad_storage: 'denied', ad_user_data: 'denied', ad_personalization: 'denied', analytics_storage: 'granted' });
gtag('js', new Date()); gtag('config', C.ga4, { allow_google_signals: false, allow_ad_personalization_signals: false });
}
if (C.clarity) {
(function (c, l, a, r, i, t, y) { c[a] = c[a] || function () { (c[a].q = c[a].q || []).push(arguments); }; t = l.createElement(r); t.async = 1; t.src = 'https://www.clarity.ms/tag/' + i; y = l.getElementsByTagName(r)[0]; y.parentNode.insertBefore(t, y); })(window, document, 'clarity', 'script', C.clarity);
clarity('consentv2', { ad_Storage: 'denied', analytics_Storage: 'granted' });
}
};
// AI answers as a traffic source: one event when a visit starts from an AI assistant (accepted visitors only)
const aiFrom = () => {
const h = document.referrer ? new URL(document.referrer).hostname : '', u = new URLSearchParams(location.search).get('utm_source') || '';
const m = [['chatgpt', /chatgpt\.com|chat\.openai\.com/], ['perplexity', /perplexity\.ai/], ['gemini', /gemini\.google\.com/], ['copilot', /copilot\.microsoft\.com/], ['claude', /claude\.ai/]].find(([, r]) => r.test(h) || r.test(u));
if (m) llTrack('ai_referral', { assistant: m[0], page: location.pathname });
};
// Count the clicks that matter: WhatsApp, email, phone, booking links
document.addEventListener('click', e => {
const a = e.target.closest('a'); if (!a) return;
const h = a.getAttribute('href') || '';
if (h.includes('wa.me/')) llTrack('click_whatsapp', { page: location.pathname });
else if (h.startsWith('mailto:')) llTrack('click_email', { page: location.pathname });
else if (h.startsWith('tel:')) llTrack('click_call', { page: location.pathname });
else if (h.includes('kit.com/')) llTrack('click_newsletter', { page: location.pathname, placement: (a.closest('[data-nl]') || { dataset: { nl: 'footer' } }).dataset.nl });
else if (h.includes('#book')) llTrack('click_book_call', { page: location.pathname });
});
// Remove analytics cookies when a visitor changes their mind
const clear = () => document.cookie.split(';').forEach(c => {
const n = c.split('=')[0].trim(); if (!/^(_ga|_clck|_clsk)/.test(n)) return;
['', '; domain=' + location.hostname, '; domain=.' + location.hostname].forEach(d => { document.cookie = n + '=; expires=Thu, 01 Jan 1970 00:00:00 GMT; path=/' + d; });
});
// Small, non-blocking consent card
let card;
const show = () => {
if (!enabled) return;
if (!card) {
card = document.createElement('div'); card.className = 'consent'; card.setAttribute('role', 'dialog'); card.setAttribute('aria-label', 'Cookie preferences');
card.innerHTML = '<p>I use privacy-friendly analytics to see which pages help visitors. No ads, no selling data. <a href="/privacy">Privacy policy</a></p><div><button type="button" class="btn btn--accent btn--sm" data-c="yes">Accept</button><button type="button" class="btn btn--line btn--sm" data-c="no">Decline</button></div>';
card.addEventListener('click', e => {
const b = e.target.closest('[data-c]'); if (!b) return;
const yes = b.dataset.c === 'yes'; set(yes ? 'granted' : 'denied'); card.classList.remove('is-on');
if (yes) load(); else { clear(); if (loaded) location.reload(); }
});
document.body.appendChild(card);
}
requestAnimationFrame(() => card.classList.add('is-on'));
};
document.querySelectorAll('[data-cookie-settings]').forEach(b => { if (!enabled) { b.previousSibling && b.previousSibling.nodeType === 3 && b.previousSibling.remove(); b.remove(); } else b.addEventListener('click', show); });
if (!enabled) return;
const c = get();
if (c === 'denied') clear(); // also catches cookies rewritten while the page was closing
if (c === 'granted') load();
else if (c !== 'denied') {
// Ask once the first screen has been read, so the card never covers the offer
const ask = () => { removeEventListener('scroll', on); clearTimeout(t); if (!get()) show(); };
const on = () => { if (scrollY > innerHeight * .6) ask(); };
const t = setTimeout(ask, 12000);
addEventListener('scroll', on, { passive: true });
}
})();
;