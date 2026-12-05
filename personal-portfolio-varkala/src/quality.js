/* Device tiering and a frame-time governor that trades resolution for a
   steady frame rate. */
export function detectTier() {
  const coarse = matchMedia('(pointer: coarse)').matches;
  const mobile = innerWidth < 760 || (coarse && Math.min(innerWidth, innerHeight) < 900);
  let gpu = '';
  try {
    const gl = document.createElement('canvas').getContext('webgl2');
    const ext = gl && gl.getExtension('WEBGL_debug_renderer_info');
    gpu = ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : '';
  } catch { /* ignore */ }
  const weak = /Intel|Mali-G[0-6]\d|Adreno \(TM\) [3-5]\d\d|PowerVR|SwiftShader|llvmpipe|Apple GPU/i.test(gpu) && !/Apple M/i.test(gpu);
  const dpr = devicePixelRatio || 1;
  return {
    mobile, weak, gpu,
    startDpr: mobile ? Math.min(dpr, 1.5) : Math.min(dpr, weak ? 1 : 1.5),
    maxDpr: mobile ? 1.75 : 2,
    minDpr: mobile ? 0.8 : 0.75,
    samples: 4,
    shadow: mobile || weak ? 1024 : 2048,
    palms: mobile ? 0.55 : weak ? 0.75 : 1,
    grass: mobile ? 0.35 : weak ? 0.6 : 1,
    reduced: matchMedia('(prefers-reduced-motion: reduce)').matches,
  };
}

export class Adaptive {
  constructor(tier, apply) {
    this.t = tier; this.pr = tier.startDpr; this.apply = apply;
    this.acc = 0; this.n = 0; this.hold = 0; this.locked = false;
  }
  frame(dt) {
    if (this.locked || dt > 0.25) return;
    this.acc += dt; this.n++;
    if (this.n < 45) return;
    const avg = this.acc / this.n; this.acc = 0; this.n = 0;
    if (this.hold > 0) { this.hold--; return; }
    if (avg > 1 / 44 && this.pr > this.t.minDpr) {
      this.pr = Math.max(this.t.minDpr, +(this.pr - 0.15).toFixed(2)); this.apply(this.pr); this.hold = 3;
    } else if (avg < 1 / 58 && this.pr < this.t.maxDpr) {
      this.pr = Math.min(this.t.maxDpr, +(this.pr + 0.1).toFixed(2)); this.apply(this.pr); this.hold = 6;
    }
  }
}
