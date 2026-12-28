// New ArcheryClock — OBS overlay (Browser Source). Watch-only: it never sends commands.
//
// URL options:
//   ?key=<stream key>     needed when OBS is not on the clock computer (Start-up tab → Streaming)
//   ?layout=bar|box       bar = 4:1 strip (default), box = square for a corner
//   ?sound=1              play the signals (and the anthem) into the stream; off by default
//   ?lamps=0              hide the traffic light
//   ?bg=0                 no panel behind the digits (just shadows)
//   ?clock=0              between ends show the round's time instead of the time of day
//   ?title=Some%20text    small caption on the panel (e.g. the event name)
//   ?align=left|right     ?valign=top|bottom   where the widget sits if the source is a different shape
//   ?mock=1               no server: cycle sample states (for setting up the scene)

import { createSoundPlayer } from '../shared/sound.js';

const params = new URLSearchParams(location.search);
const KEY = params.get('key') || '';
const MOCK = params.get('mock') === '1';
const SOUND = params.get('sound') === '1' && !MOCK;
const CLOCK = params.get('clock') !== '0';
const b = document.body.classList;
if (params.get('layout') === 'box') b.add('box');
if (params.get('lamps') === '0') b.add('nolamps');
if (params.get('bg') === '0') b.add('nobg');
if (['left', 'right'].includes(params.get('align'))) b.add('al-' + params.get('align'));
if (['top', 'bottom'].includes(params.get('valign'))) b.add('va-' + params.get('valign'));

const $ = (id) => document.getElementById(id);
const ov = $('ov'), digits = $('digits'), tag = $('tag'), finals = $('finals'), lamps = $('lamps');
const endK = $('end').querySelector('.ov-end-k'), endV = $('end').querySelector('.ov-end-v');
const endEl = $('end'), detail = $('detail'), offline = $('offline');
const title = params.get('title');
if (title) { $('title').textContent = title.slice(0, 60); $('title').hidden = false; }

const pad = (n, w) => String(n).padStart(w, '0');
function formatTime(s, fmt) {
  if (s == null || !Number.isFinite(s)) return '';
  s = Math.max(0, Math.floor(s));
  if (fmt === 'min') return `${Math.floor(s / 60) % 10}:${pad(s % 60, 2)}`;
  return pad(Math.min(s, 999), 3);
}
const COLORS = ['idle', 'red', 'green', 'orange', 'blue'];
function setColor(el, c) {
  for (const x of COLORS) el.classList.toggle('c-' + x, x === (COLORS.includes(c) ? c : 'idle'));
}
function setText(el, t) { if (el.textContent !== t) el.textContent = t; }
const esc = (t) => String(t).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

let last = null;

function render(s) {
  if (!s) return;
  ov.hidden = false;
  const d = s.display || {};
  const running = ['red', 'green', 'orange', 'countdown'].includes(s.phase);
  const emergency = s.phase === 'emergency' || s.emergency;
  const anthem = s.anthem && s.anthem.playing;

  // traffic light
  const lit = emergency ? 'red' : s.light;
  for (const l of lamps.children) l.classList.toggle('on', l.classList.contains(lit));

  // tag over the digits
  let t = '', tc = '';
  if (anthem) { t = 'NATIONAL ANTHEM'; tc = 't-anthem'; }
  else if (emergency) t = '';
  else if (s.phase === 'countdown') { t = 'MATCH STARTS IN'; tc = 't-blue'; }
  else if (s.paused) t = 'PAUSED';
  else if (s.hold) t = 'HOLD';
  else if (s.phase === 'red' && s.system !== 'manual') { t = 'WALK UP'; tc = 't-walk'; }
  else if (s.shootoff) t = 'SHOOT-OFF';
  tag.hidden = !t;
  if (t) { setText(tag, t); tag.className = 'ov-tag ' + tc; }

  // digits (or the two finals timers)
  const f = s.system === 'finals' && s.finals;
  const idleClock = CLOCK && s.phase === 'wait' && !f && (d.clock === 'time' || d.clock === 'datetime');
  finals.hidden = !f || emergency;
  digits.hidden = !!f && !emergency;
  digits.classList.toggle('stop', !!emergency);
  digits.classList.toggle('small', !!idleClock);
  if (emergency) { setText(digits, 'STOP'); setColor(digits, 'red'); }
  else if (f) {
    const fmt = s.timeFormat;
    for (const [side, el] of [['left', $('fl')], ['right', $('fr')]]) {
      const v = el.querySelector('.ov-side-v');
      el.hidden = f.view !== 'both' && f.view !== side;
      // finals times are short: no leading zeros, so two timers fit side by side
      setText(v, fmt === 'min' ? formatTime(f[side].seconds, fmt) : (f[side].seconds == null ? '' : String(Math.max(0, Math.floor(f[side].seconds)))));
      setColor(v, f[side].color);
      el.classList.toggle('active', f.active === side);
      el.style.color = `var(--${f[side].color === 'idle' ? 'idle' : f[side].color})`;
    }
  } else if (idleClock) {
    const now = new Date();
    const h = now.getHours(), m = pad(now.getMinutes(), 2);
    const html = d.clock24h ? `${h}:${m}` : `${h % 12 || 12}:${m}<span class="ampm">${h < 12 ? 'AM' : 'PM'}</span>`;
    if (digits.innerHTML !== html) digits.innerHTML = html;
    setColor(digits, 'idle');
  } else {
    setText(digits, formatTime(s.seconds, s.phase === 'countdown' ? 'min' : s.timeFormat));
    setColor(digits, s.digitColor);
  }

  // end number
  const e = s.end || {};
  endEl.hidden = !e.visible || s.system === 'manual';
  setText(endK, e.label || 'End');
  setText(endV, e.practice ? `P${e.number}` : String(e.number ?? ''));

  // who shoots
  const det = s.details || {};
  let html = '';
  if (s.phase === 'wait' && det.next) html = `<span class="k">Next</span><span class="v">${esc(det.next)}</span>`;
  else if (det.kind === 'letters' && det.slots && det.slots.length) {
    html = '<span class="grp">' + det.slots.map((x) => `<span class="l${x.active ? ' on' : ''}">${esc(x.letter)}</span>`).join('') + '</span>';
  } else if (det.kind === 'topbottom' && det.topbottom) html = `<span class="v">${esc(det.topbottom.big + det.topbottom.small)}</span>`;
  else if (det.kind === 'archer' && det.archer != null) html = `<span class="k">Archer</span><span class="v">${esc(det.archer)}</span>`;
  else if (f && f.showTargets && f.targets) html = `<span class="k">Tgt</span><span class="v">${esc(f.targets.left)}·${esc(f.targets.right)}</span>`;
  if (detail.innerHTML !== html) detail.innerHTML = html;
  const n = (det.slots || []).length;
  detail.style.fontSize = det.kind === 'letters' && n > 4 && !(s.phase === 'wait' && det.next) ? `calc(var(--u) * ${n > 5 ? 20 : 24})` : '';
}

// time of day ticks over even when nothing else changes
setInterval(() => { if (last && last.phase === 'wait') render(last); }, 1000);

// ---------------------------------------------------------------- sound (only with ?sound=1)
const sound = SOUND ? createSoundPlayer() : null;
let soundOn = true;
function onSettings(st) {
  if (!sound || !st || !st.sound) return;
  soundOn = st.sound.enabled !== false;
  sound.setSound(st.sound.sound);
  sound.setVolume(st.sound.volume);
}
function onSignal(sig) {
  if (!sound || !sig || (!soundOn && !sig.test)) return;
  const n = Math.max(0, Math.min(10, sig.count | 0));
  if (n > 0) sound.play(n);
}
let anthemAudio = null, anthemKey = null;
function updateAnthem(a) {
  const playing = !!(a && a.playing);
  const key = playing ? `${a.id}@${a.startedAt}` : null;
  if (key === anthemKey) return;
  anthemKey = key;
  if (anthemAudio) { anthemAudio.pause(); anthemAudio.removeAttribute('src'); anthemAudio.load(); anthemAudio = null; }
  if (!playing || !SOUND) return;
  const audio = new Audio(`/anthem/${encodeURIComponent(a.file)}`);
  audio.volume = Math.min(1, Math.max(0, Number(a.volume) || 1));
  const elapsed = (Date.now() - a.startedAt) / 1000;
  if (elapsed > 1.5) audio.addEventListener('loadedmetadata', () => { audio.currentTime = Math.min(elapsed, audio.duration || elapsed); }, { once: true });
  audio.play().catch(() => {});
  anthemAudio = audio;
}

// ---------------------------------------------------------------- connection
function onState(s) {
  if (s.version && last && last.version && s.version !== last.version) { location.reload(); return; }
  last = s;
  lastAt = Date.now();
  render(s);
  updateAnthem(s.anthem);
}
let es = null, lastAt = Date.now(), offTimer = 0;
function setOffline(v) {
  clearTimeout(offTimer);
  if (v) offTimer = setTimeout(() => { offline.hidden = false; ov.classList.add('is-offline'); }, 1500);
  else { offline.hidden = true; ov.classList.remove('is-offline'); }
}
function connect() {
  if (es) es.close();
  es = new EventSource('/events' + (KEY ? '?key=' + encodeURIComponent(KEY) : ''));
  const on = (fn) => (ev) => { setOffline(false); try { fn(JSON.parse(ev.data)); } catch (e) { console.error(e); } };
  es.addEventListener('state', on(onState));
  es.addEventListener('settings', on(onSettings));
  es.addEventListener('signal', on(onSignal));
  es.addEventListener('error', () => {
    setOffline(true);
    if (es.readyState === EventSource.CLOSED) setTimeout(connect, 3000);
  });
}
// a running clock pushes 4x a second; silence means a half-open connection
setInterval(() => {
  if (!MOCK && last && ['red', 'green', 'orange', 'countdown'].includes(last.phase) && !last.paused && Date.now() - lastAt > 5000) {
    lastAt = Date.now(); setOffline(true); connect();
  }
}, 1000);

// ---------------------------------------------------------------- mock (scene setup)
function startMock() {
  const base = {
    system: 'fita', phase: 'wait', paused: false, hold: false, timeFormat: 'sec', seconds: 240, digitColor: 'idle', light: 'red',
    end: { number: 3, label: 'End', practice: false, visible: true },
    details: { kind: 'letters', slots: [{ letter: 'A', active: true }, { letter: 'B', active: true }, { letter: 'C', active: false }, { letter: 'D', active: false }], next: null },
    display: { clock: 'off' }, anthem: { playing: false },
  };
  const S = [
    { details: { ...base.details, next: 'AB' } },
    { details: { ...base.details, next: 'AB' }, display: { clock: 'datetime' } },
    { phase: 'red', seconds: 10, digitColor: 'red', light: 'red' },
    { phase: 'green', seconds: 187, digitColor: 'green', light: 'green' },
    { phase: 'orange', seconds: 24, digitColor: 'orange', light: 'orange' },
    { phase: 'green', seconds: 142, digitColor: 'green', light: 'green', paused: true,
      details: { kind: 'letters', slots: [{ letter: 'C', active: true }, { letter: 'D', active: true }, { letter: 'A', active: false }, { letter: 'B', active: false }] } },
    { phase: 'countdown', seconds: 192, digitColor: 'blue', light: 'red' },
    { phase: 'emergency', emergency: true, seconds: null, light: 'red' },
    { system: 'finals', phase: 'green', seconds: 14, end: { number: 2, label: 'Arrow', visible: true }, details: { kind: 'none', slots: [] },
      finals: { view: 'both', active: 'left', showTargets: true, targets: { left: 7, right: 8 },
        left: { seconds: 14, color: 'green' }, right: { seconds: 20, color: 'red' } } },
    { anthem: { playing: true } },
  ].map((o) => ({ ...base, ...o }));
  const fixed = params.has('sample') ? Number(params.get('sample')) : null;
  let i = Number.isInteger(fixed) && S[fixed] ? fixed : 0;
  const show = () => { last = S[i]; render(S[i]); };
  show();
  if (fixed == null) setInterval(() => { i = (i + 1) % S.length; show(); }, 2500);
}

if (MOCK) startMock(); else connect();
