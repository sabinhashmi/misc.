/* DOM side: loader, HUD clock, walk meter, chapter cards, hero fade. */
import { smooth } from './world/common.js';

const $ = (s) => document.querySelector(s);

export class UI {
  constructor(content) {
    this.c = content;
    document.documentElement.classList.add('js');
    this.el = {
      pct: $('#loader-pct'), msg: $('#loader-msg'), loader: $('#loader'),
      time: $('#hud-time'), alt: $('#hud-alt'), phase: $('#hud-phase'),
      fill: $('#meter-fill'), label: $('#meter-label'), stops: $('#meter-stops'),
      hero: $('.hero'), hud: $('#hud'), meter: $('#meter'), nav: $('#nav'),
    };
    this.cards = [...document.querySelectorAll('.chapter')];
    this.names = [...content.chapters.map((c) => `${c.kicker.split('—')[1].trim()} · ${c.years.split('–')[0].trim()}`), 'Now · the lighthouse'];
    this.cache = {};
    this.shown = 0;
  }
  progress(p, msg) {
    const v = Math.round(p * 100);
    if (v > this.shown) { this.shown = v; this.el.pct.textContent = v + '%'; }
    if (msg) this.el.msg.textContent = msg;
  }
  buildMeter(journey) {
    const stops = [...journey.shackS, journey.endS];
    this.el.stops.innerHTML = stops.map((s, i) => `<li style="left:${(s / journey.endS) * 100}%"><span>${i < 5 ? this.c.chapters[i].years.slice(0, 4) : 'Now'}</span></li>`).join('');
    this.stopEls = [...this.el.stops.children];
  }
  ready() {
    document.body.classList.remove('is-loading');
    document.body.classList.add('is-ready');
    setTimeout(() => this.el.loader.remove(), 1400);
  }
  fallback() {
    document.body.classList.remove('is-loading');
    document.body.classList.add('no-gl');
    this.el.loader?.remove();
  }
  set(key, el, v) { if (this.cache[key] !== v) { this.cache[key] = v; el.textContent = v; } }
  cls(key, el, name, on) { if (this.cache[key] !== on) { this.cache[key] = on; el.classList.toggle(name, on); } }
  update(st, P, j) {
    const mins = 17 * 60 + 22 + Math.round(st.tod * 86);
    this.set('t', this.el.time, `${Math.floor(mins / 60)}:${String(mins % 60).padStart(2, '0')}`);
    this.set('a', this.el.alt, `${P.el >= 0 ? '' : '−'}${Math.abs(P.el).toFixed(1)}°`);
    this.set('p', this.el.phase, st.tod < 0.4 ? 'Golden hour' : st.tod < 0.72 ? 'Sunset' : st.tod < 0.9 ? 'Dusk' : 'Blue hour');
    const f = Math.min(1, st.s / j.endS);
    const fw = (f * 100).toFixed(2) + '%';
    if (this.cache.fw !== fw) { this.cache.fw = fw; this.el.fill.style.width = fw; }
    this.set('l', this.el.label, st.chapter >= 0 ? this.names[st.chapter] : st.q < 1 ? 'Scroll to walk' : 'Walking on…');
    this.cards.forEach((c, i) => this.cls('c' + i, c, 'in', st.chapter === i));
    this.stopEls?.forEach((s, i) => this.cls('s' + i, s, 'on', st.chapter >= i));
    const hf = 1 - smooth(0.04, 0.26, st.q);
    const hs = hf.toFixed(3);
    if (this.cache.hf !== hs) { this.cache.hf = hs; this.el.hero.style.opacity = hs; this.el.hero.style.transform = `translate3d(0, ${(-(1 - hf) * 40).toFixed(1)}px, 0)`; this.el.hero.style.visibility = hf < 0.01 ? 'hidden' : 'visible'; }
    const after = st.y > j.afterTop - innerHeight * 0.6;
    this.cls('walk', document.body, 'is-walking', st.q > 0.9 && !after);
    this.cls('after', document.body, 'is-after', after);
    this.cls('dusk', document.body, 'is-dusk', st.tod > 0.82 && !after);
  }
}
