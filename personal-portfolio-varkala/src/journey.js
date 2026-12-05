/* Scroll → camera. The intro descends from the diorama overview onto the
   path; after that the walker moves along the path, slowing to a stop at
   each café while its chapter card is on screen, and ends at the lighthouse. */
import { smooth, lerp, V3 } from './world/common.js';
import { LH } from './world/world.js';

const ease = (t) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
const easeS = (t) => 0.5 - 0.5 * Math.cos(Math.PI * Math.min(1, Math.max(0, t)));
const bez = (a, b, c, d, t, o) => {
  const u = 1 - t;
  return o.set(0, 0, 0).addScaledVector(a, u * u * u).addScaledVector(b, 3 * u * u * t).addScaledVector(c, 3 * u * t * t).addScaledVector(d, t * t * t);
};

export class Journey {
  constructor(world, tier) {
    this.w = world; this.path = world.path; this.tier = tier;
    this.eye = 1.72;
    this.fogD = 0.0045;
    // diorama overview → descent → path start
    this.A = new V3(262, 200, 262); this.TA = new V3(-10, -6, -70);
    this.P1 = new V3(150, 108, 170); this.P2 = new V3(24, 26, 58);
    this.T1 = new V3(-8, 3, -44); this.T2 = new V3(-4, 12, -4);
    if (tier.mobile) { this.A.set(250, 330, 330); this.TA.set(-12, 34, -78); this.P1.set(150, 160, 190); }
    this.W0 = this.path.at(0, new V3()).add(new V3(0, this.eye, 0));
    this.TW0 = this.path.at(9, new V3()).add(new V3(0, 1.45, 0));
    this.shackS = world.shacks.map((s) => this.path.sAtZ(s.z) - 11.5);
    this.endS = this.path.len - 13;
    this.lhFocus = new V3(LH.x - 6, world.lighthouse.group.position.y + 11, LH.z);
    this.keys = [];
    this.introEnd = 1;
    this.afterTop = 1e9;
    this.secs = [];
    this.pointer = { x: 0, y: 0, sx: 0, sy: 0 };
    this.st = { q: 0, s: 0, tod: 0, diorama: 1, expand: 0, fog: 0, tilt: 1, walkW: 0, focus: new V3(), chapter: -1, y: 0 };
    this._p = new V3(); this._t = new V3(); this._d = new V3(); this._a = new V3();
    addEventListener('pointermove', (e) => {
      this.pointer.x = (e.clientX / innerWidth) * 2 - 1;
      this.pointer.y = (e.clientY / innerHeight) * 2 - 1;
    }, { passive: true });
  }

  layout() {
    const vh = innerHeight;
    const intro = document.querySelector('.intro');
    this.introEnd = Math.max(1, intro.offsetTop + intro.offsetHeight - vh);
    const secs = [...document.querySelectorAll('.chapter')];
    this.keys = [{ y: this.introEnd, s: 0, ease: true }];
    this.secs = [];
    secs.forEach((sec, i) => {
      const top = sec.offsetTop, h = sec.offsetHeight;
      const c = top + h / 2 - vh / 2;
      const hold = h * 0.16;
      const S = i < this.shackS.length ? this.shackS[i] : this.endS;
      this.keys.push({ y: c - hold, s: S, ease: true }, { y: c + hold, s: Math.min(S + 0.9, this.endS), ease: false });
      this.secs.push({ top, bottom: top + h, el: sec });
    });
    this.afterTop = document.querySelector('.after').offsetTop;
  }

  sample(y) {
    const st = this.st, vh = innerHeight;
    st.y = y;
    const q = Math.min(1, Math.max(0, y / this.introEnd));
    st.q = q;
    let s = 0;
    const K = this.keys;
    if (y > K[0].y) {
      s = K[K.length - 1].s;
      for (let k = 0; k < K.length - 1; k++) {
        if (y < K[k + 1].y) {
          const u = (y - K[k].y) / Math.max(1, K[k + 1].y - K[k].y);
          s = lerp(K[k].s, K[k + 1].s, K[k + 1].ease ? easeS(u) : u);
          break;
        }
      }
    }
    st.s = s;
    st.diorama = 1 - smooth(0.5, 0.86, q);
    st.expand = smooth(0.56, 0.93, q);
    st.tilt = 1 - smooth(0.22, 0.66, q);
    st.fog = smooth(0.5, 1.0, q) * this.fogD;
    st.walkW = smooth(0.62, 1.0, q);
    st.tod = Math.pow(Math.min(1, s / this.endS), 1.15);
    st.chapter = -1;
    const mid = y + vh * 0.5;
    this.secs.forEach((sc, i) => { if (mid >= sc.top && mid < sc.bottom) st.chapter = i; });
    return st;
  }

  camera(cam, dt) {
    const st = this.st, P = this._p, T = this._t, pt = this.pointer;
    const k = Math.min(1, dt * 2.5);
    pt.sx += (pt.x - pt.sx) * k; pt.sy += (pt.y - pt.sy) * k;
    const qq = ease(smooth(0.08, 1.0, st.q));
    bez(this.A, this.P1, this.P2, this.W0, qq, P);
    bez(this.TA, this.T1, this.T2, this.TW0, qq, T);
    if (st.q >= 1) {
      const s = st.s;
      this.path.at(s, P);
      P.y += this.eye + Math.sin(s * 2.3) * 0.025;
      this.path.at(s + 9, T);
      T.y += 1.45;
      this.w.shacks.forEach((sh, i) => {
        const S = this.shackS[i];
        const w = smooth(S - 14, S - 2, s) * (1 - smooth(S + 2, S + 12, s));
        if (w > 0) T.lerp(sh.focus, w * 0.42);
      });
      const wl = smooth(this.endS - 32, this.endS, s);
      if (wl > 0) T.lerp(this.lhFocus, wl * 0.9);
    }
    // look around with the pointer (gentle parallax in the diorama)
    const d = this._d.subVectors(T, P);
    const yaw = -pt.sx * lerp(0.035, 0.1, st.walkW), pitch = -pt.sy * lerp(0.02, 0.045, st.walkW);
    const c = Math.cos(yaw), sn = Math.sin(yaw);
    const dx = d.x * c - d.z * sn, dz = d.x * sn + d.z * c;
    d.x = dx; d.z = dz;
    if (st.walkW < 1) { // orbit slightly around the target while overhead
      const o = this._a.copy(P).sub(T);
      const ya = -yaw * 1.4 * (1 - st.walkW);
      const ox = o.x * Math.cos(ya) - o.z * Math.sin(ya), oz = o.x * Math.sin(ya) + o.z * Math.cos(ya);
      P.set(T.x + ox, P.y, T.z + oz);
      d.subVectors(T, P);
    }
    T.copy(P).add(d);
    T.y += pitch * d.length();
    cam.position.copy(P);
    cam.lookAt(T);
    const fov = lerp(this.tier.mobile ? 34 : 25, this.tier.mobile ? 60 : 52, ease(smooth(0.25, 1, st.q))) + smooth(this.endS - 30, this.endS, st.s) * 6;
    const film = this.tier.mobile ? 0 : lerp(-3.6, 0, ease(smooth(0.05, 0.5, st.q)));
    if (Math.abs(cam.fov - fov) > 1e-3 || cam.filmOffset !== film) { cam.fov = fov; cam.filmOffset = film; cam.updateProjectionMatrix(); }
    // shadow focus: a little ahead of the walker
    if (st.walkW > 0) {
      this._a.copy(d).setY(0).normalize();
      st.focus.copy(P).addScaledVector(this._a, 18); st.focus.y = P.y - this.eye;
    }
  }
}
