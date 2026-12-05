/* Shared uniforms, noise, colour helpers and the material patcher used by
   every procedural object in the world. */
import * as THREE from 'three';

export const U = {
  uTime: { value: 0 },
  uWind: { value: 1 },
  uSunCol: { value: new THREE.Color(1, 0.8, 0.6) },
  uSunView: { value: new THREE.Vector3(0, 0, -1) },
  uTrans: { value: 1 },
  uDusk: { value: 0 },
  uClip: { value: new THREE.Vector4(-1e4, 1e4, -1e4, 1e4) },
  uCore: { value: new THREE.Vector4(0, 0, 0, 0) },
};

export const V3 = THREE.Vector3;
export const col = (hex) => new THREE.Color(hex);
export const clamp01 = (x) => (x < 0 ? 0 : x > 1 ? 1 : x);
export const smooth = (a, b, x) => { const t = clamp01((x - a) / (b - a)); return t * t * (3 - 2 * t); };
export const lerp = (a, b, t) => a + (b - a) * t;

export function rng(seed) {
  let s = seed | 0;
  return () => {
    s = (s + 0x6d2b79f5) | 0;
    let t = Math.imul(s ^ (s >>> 15), 1 | s);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function hash2(x, y) {
  let h = (Math.imul(x | 0, 374761393) + Math.imul(y | 0, 668265263)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}
export function vnoise(x, y) {
  const xi = Math.floor(x), yi = Math.floor(y);
  const xf = x - xi, yf = y - yi;
  const u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
  const a = hash2(xi, yi), b = hash2(xi + 1, yi), c = hash2(xi, yi + 1), d = hash2(xi + 1, yi + 1);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
export function fbm(x, y, oct = 4) {
  let s = 0, a = 0.5, f = 1, n = 0;
  for (let i = 0; i < oct; i++) { s += a * vnoise(x * f + i * 17.3, y * f - i * 9.1); n += a; f *= 2.03; a *= 0.5; }
  return s / n;
}

export const GLSL_NOISE = /* glsl */`
float h21(vec2 p){ p = fract(p*vec2(123.34, 456.21)); p += dot(p, p+45.32); return fract(p.x*p.y); }
float vnoise(vec2 p){ vec2 i=floor(p), f=fract(p); vec2 u=f*f*(3.0-2.0*f);
  return mix(mix(h21(i),h21(i+vec2(1,0)),u.x), mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),u.x), u.y); }
float fbm(vec2 p){ float s=0.0, a=0.5; for(int i=0;i<5;i++){ s+=a*vnoise(p); p=p*2.03+vec2(1.7,9.2); a*=0.5; } return s; }
`;

/* Patch a built-in material: diorama clipping, wind sway and back-lit
   translucency (for leaves facing the low sun). */
export function patch(mat, { clip = false, outer = false, wind = 0, trans = 0, extra = null } = {}) {
  const key = `p${+clip}${+outer}${wind}${trans}${extra ? extra.key : ''}`;
  mat.customProgramCacheKey = () => key;
  mat.onBeforeCompile = (s) => {
    Object.assign(s.uniforms, {
      uTime: U.uTime, uWind: U.uWind, uClip: U.uClip, uCore: U.uCore,
      uSunCol: U.uSunCol, uSunView: U.uSunView, uTrans: U.uTrans,
    });
    let vh = 'uniform float uTime;\nuniform float uWind;\nvarying vec3 vWP;\n';
    if (wind) vh += 'attribute float aSway;\n';
    s.vertexShader = vh + s.vertexShader;
    if (wind) {
      s.vertexShader = s.vertexShader.replace('#include <begin_vertex>', `#include <begin_vertex>
      {
      #ifdef USE_INSTANCING
        vec2 ip = instanceMatrix[3].xz;
      #else
        vec2 ip = vec2(0.0);
      #endif
        float ph = uTime*1.05 + ip.x*0.17 + ip.y*0.11;
        float sw = aSway*aSway*uWind*${wind.toFixed(3)};
        transformed.x += (sin(ph)*0.6 + sin(ph*2.7+1.3)*0.22)*sw;
        transformed.z += (cos(ph*0.83)*0.35)*sw;
        transformed.y += sin(uTime*4.1 + position.x*3.0 + position.z*2.0)*0.05*max(aSway-0.85,0.0)*uWind;
      }`);
    }
    s.vertexShader = s.vertexShader.replace('#include <project_vertex>', `#include <project_vertex>
      { vec4 cw = vec4(transformed, 1.0);
      #ifdef USE_INSTANCING
        cw = instanceMatrix * cw;
      #endif
        vWP = (modelMatrix * cw).xyz; }`);
    s.fragmentShader = 'uniform vec4 uClip;\nuniform vec4 uCore;\nuniform vec3 uSunCol;\nuniform vec3 uSunView;\nuniform float uTrans;\nuniform float uTime;\nvarying vec3 vWP;\n' + s.fragmentShader;
    let disc = '';
    if (clip) disc += 'if (vWP.x < uClip.x || vWP.x > uClip.y || vWP.z < uClip.z || vWP.z > uClip.w) discard;\n';
    if (outer) disc += 'if (vWP.x > uCore.x && vWP.x < uCore.y && vWP.z > uCore.z && vWP.z < uCore.w) discard;\n';
    s.fragmentShader = s.fragmentShader.replace('void main() {', 'void main() {\n' + disc);
    if (trans) {
      s.fragmentShader = s.fragmentShader.replace('#include <opaque_fragment>', `
      { float bl = pow(max(dot(normalize(-vViewPosition), uSunView), 0.0), 4.0);
        outgoingLight += diffuseColor.rgb * uSunCol * (bl * 1.6 + 0.12) * uTrans * ${trans.toFixed(3)}; }
      #include <opaque_fragment>`);
    }
    if (extra) extra.fn(s);
  };
  return mat;
}

/* Small geometry helpers ------------------------------------------------ */
export function paint(g, c) {
  const n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3));
  return g;
}

const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _e = new THREE.Euler(), _s = new THREE.Vector3(1, 1, 1), _p = new THREE.Vector3();

/* Kit: accumulate coloured primitives and merge into one geometry. */
export class Kit {
  constructor() { this.parts = []; }
  add(g, c, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, sx = 1, sy = 1, sz = 1) {
    if (g.index) g = g.toNonIndexed();
    if (!g.attributes.uv) g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(g.attributes.position.count * 2), 2));
    _e.set(rx, ry, rz); _q.setFromEuler(_e); _p.set(x, y, z); _s.set(sx, sy, sz);
    _m.compose(_p, _q, _s);
    g.applyMatrix4(_m);
    paint(g, c);
    this.parts.push(g);
    return g;
  }
  box(w, h, d, c, x, y, z, rx = 0, ry = 0, rz = 0) { return this.add(new THREE.BoxGeometry(w, h, d), c, x, y, z, rx, ry, rz); }
  cyl(rt, rb, h, seg, c, x, y, z, rx = 0, ry = 0, rz = 0) { return this.add(new THREE.CylinderGeometry(rt, rb, h, seg), c, x, y, z, rx, ry, rz); }
  merge(list) { for (const g of list) this.parts.push(g); }
  build() {
    const out = mergeAll(this.parts);
    this.parts.forEach((p) => p.dispose());
    this.parts = [];
    return out;
  }
}

export function mergeAll(parts) {
  let n = 0;
  for (const p of parts) n += p.attributes.position.count;
  const pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), uv = new Float32Array(n * 2), colr = new Float32Array(n * 3);
  let o = 0;
  for (const p of parts) {
    const c = p.attributes.position.count;
    pos.set(p.attributes.position.array, o * 3);
    nor.set(p.attributes.normal.array, o * 3);
    if (p.attributes.uv) uv.set(p.attributes.uv.array, o * 2);
    if (p.attributes.color) colr.set(p.attributes.color.array, o * 3);
    o += c;
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
  g.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  g.setAttribute('color', new THREE.BufferAttribute(colr, 3));
  g.computeBoundingSphere();
  return g;
}

/* Raw triangle soup builder with explicit normals, colours and sway. */
export class Soup {
  constructor() { this.p = []; this.n = []; this.c = []; this.s = []; }
  tri(a, b, c, ca, cb, cc, sa, sb, sc, na = null, nb = null, nc = null) {
    let A = a, B = b, CC = c, cA = ca, cB = cb, sA = sa, sB = sb;
    const e1x = B.x - A.x, e1y = B.y - A.y, e1z = B.z - A.z;
    const e2x = CC.x - A.x, e2y = CC.y - A.y, e2z = CC.z - A.z;
    let nx = e1y * e2z - e1z * e2y, ny = e1z * e2x - e1x * e2z, nz = e1x * e2y - e1y * e2x;
    if (!na && ny < 0) { // keep the 'front' facing up so leaves light consistently
      [A, B] = [B, A]; [cA, cB] = [cB, cA]; [sA, sB] = [sB, sA]; nx = -nx; ny = -ny; nz = -nz;
    }
    const l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l;
    if (!na) { ny = ny * 0.5 + 0.5; const l2 = Math.hypot(nx, ny, nz); nx /= l2; ny /= l2; nz /= l2; }
    const verts = [A, B, CC], cols = [cA, cB, cc], sw = [sA, sB, sc], nrm = [na, nb, nc];
    for (let i = 0; i < 3; i++) {
      this.p.push(verts[i].x, verts[i].y, verts[i].z);
      if (nrm[i]) this.n.push(nrm[i].x, nrm[i].y, nrm[i].z); else this.n.push(nx, ny, nz);
      this.c.push(cols[i].r, cols[i].g, cols[i].b);
      this.s.push(sw[i]);
    }
  }
  geometry() {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(this.n, 3));
    g.setAttribute('color', new THREE.Float32BufferAttribute(this.c, 3));
    g.setAttribute('aSway', new THREE.Float32BufferAttribute(this.s, 1));
    g.computeBoundingSphere();
    return g;
  }
}
