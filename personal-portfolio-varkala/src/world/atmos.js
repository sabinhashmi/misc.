/* Sky dome, the Arabian Sea, fishing boats, birds and the evening lights. */
import * as THREE from 'three';
import { GLSL_NOISE, U, Kit, col, rng, V3 } from './common.js';
import { GLSL_LAND } from './land.js';

/* Pure additive light that leaves alpha (the paper mask) untouched. */
export const ADD = {
  blending: THREE.CustomBlending, blendEquation: THREE.AddEquation,
  blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor,
  blendSrcAlpha: THREE.ZeroFactor, blendDstAlpha: THREE.OneFactor,
};

export const SKY = {
  uSunDir: { value: new V3(-0.8, 0.2, -0.5).normalize() },
  uZenith: { value: new THREE.Color() },
  uHorizon: { value: new THREE.Color() },
  uGlow: { value: new THREE.Color() },
  uSunI: { value: 1 },
  uDiorama: { value: 1 },
  uFogD: { value: 0 },
  uWaterL: { value: 1 },
};

const SKY_GLSL = /* glsl */`
uniform vec3 uSunDir; uniform vec3 uZenith; uniform vec3 uHorizon; uniform vec3 uGlow;
vec3 skyBase(vec3 d){
  float h = d.y;
  float s = max(dot(d, uSunDir), 0.0);
  vec3 c = mix(uHorizon, uZenith, pow(clamp(h, 0.0, 1.0), 0.42));
  c = mix(c, uHorizon * 0.9, smoothstep(0.0, -0.25, h));
  float hz = exp(-abs(h) * 9.0);
  c += uGlow * (pow(s, 5.0) * 0.45 + pow(s, 28.0) * 0.9) * (0.55 + 0.45 * hz);
  c += uHorizon * hz * 0.1;
  return c;
}`;

export function buildSky() {
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false,
    uniforms: { ...SKY, uTime: U.uTime, uSunCol: U.uSunCol },
    vertexShader: /* glsl */`
      varying vec3 vDir;
      void main(){ vDir = position; vec4 p = projectionMatrix * modelViewMatrix * vec4(position, 1.0); gl_Position = p.xyww; }`,
    fragmentShader: /* glsl */`
      uniform float uTime; uniform vec3 uSunCol; uniform float uSunI; uniform float uDiorama;
      varying vec3 vDir;
      ${SKY_GLSL}
      ${GLSL_NOISE}
      void main(){
        vec3 d = normalize(vDir);
        vec3 c = skyBase(d);
        float s = max(dot(d, uSunDir), 0.0);
        if (d.y > 0.0) {
          vec2 p = d.xz / (d.y + 0.1);
          p = vec2(p.x * 0.5 + p.y * 0.18, p.y * 1.6) * 0.8 + vec2(uTime * 0.004, 0.0);
          float n = fbm(p * 1.2);
          float cov = smoothstep(0.5, 0.78, n) * smoothstep(0.015, 0.1, d.y) * (1.0 - smoothstep(0.3, 0.7, d.y));
          vec3 lit = mix(uHorizon * 1.08, uGlow * 1.5 + uSunCol * 0.3, pow(s, 3.0));
          vec3 shade = mix(uZenith, uHorizon, 0.5) * 0.82;
          vec3 cc = mix(shade, lit, smoothstep(0.5, 0.85, n) * 0.7 + 0.3);
          c = mix(c, cc, cov * 0.85);
        }
        float disc = smoothstep(0.99935, 0.99968, s);
        c += uSunCol * disc * uSunI * 7.0;
        gl_FragColor = vec4(c, 1.0 - uDiorama);
      }`,
  });
  const mesh = new THREE.Mesh(new THREE.SphereGeometry(900, 48, 24), mat);
  mesh.renderOrder = -10;
  mesh.frustumCulled = false;
  return mesh;
}

export function buildSea() {
  const mat = new THREE.ShaderMaterial({
    uniforms: {
      ...SKY, uTime: U.uTime, uSunCol: U.uSunCol, uClip: U.uClip,
      uShallow: { value: col('#3B8C88') }, uDeep: { value: col('#0F3B52') }, uSand: { value: col('#C9A877') },
      uFoam: { value: new THREE.Color(1, 0.95, 0.9) },
    },
    vertexShader: /* glsl */`
      varying vec3 vW;
      void main(){ vec4 w = modelMatrix * vec4(position, 1.0); vW = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }`,
    fragmentShader: /* glsl */`
      uniform float uTime; uniform vec3 uSunCol; uniform float uSunI; uniform vec4 uClip; uniform float uFogD; uniform float uWaterL;
      uniform vec3 uShallow; uniform vec3 uDeep; uniform vec3 uSand; uniform vec3 uFoam;
      varying vec3 vW;
      ${SKY_GLSL}
      ${GLSL_NOISE}
      ${GLSL_LAND}
      vec2 wv(vec2 p, vec2 d, float f, float a, float sp){ float ph = dot(d, p) * f - uTime * sp; return d * f * a * cos(ph); }
      void main(){
        if (vW.x < uClip.x || vW.x > uClip.y || vW.z < uClip.z || vW.z > uClip.w) discard;
        vec3 V = cameraPosition - vW; float dist = length(V); V /= dist;
        float fade = (1.0 - smoothstep(30.0, 320.0, dist)) * smoothstep(0.02, 0.25, V.y + 0.05 * (1.0 - smoothstep(0.0, 60.0, dist)));
        fade = max(fade, 1.0 - smoothstep(20.0, 80.0, dist));
        vec2 p = vW.xz, g = vec2(0.0);
        g += wv(p, normalize(vec2(1.0, 0.25)), 0.21, 0.30, 1.1);
        g += wv(p, normalize(vec2(0.9, -0.4)), 0.37, 0.16, 1.5);
        g += wv(p, normalize(vec2(0.6, 0.8)), 0.73, 0.07, 2.1) * fade;
        g += wv(p, normalize(vec2(1.0, -0.1)), 1.31, 0.035, 2.9) * fade;
        g += wv(p, normalize(vec2(-0.3, 1.0)), 2.3, 0.018, 3.7) * fade;
        g += wv(p, normalize(vec2(0.8, 0.6)), 4.1, 0.009, 5.0) * fade;
        g += (vec2(vnoise(p * 1.7 + uTime * 0.4), vnoise(p * 1.7 - uTime * 0.35 + 9.0)) - 0.5) * 0.12 * fade;
        vec3 N = normalize(vec3(-g.x, 1.0, -g.y));
        float depth = max(0.0, (shoreX(vW.z) - vW.x) * 0.22);
        float fres = 0.02 + 0.98 * pow(1.0 - max(dot(N, V), 0.0), 5.0);
        vec3 R = reflect(-V, N); R.y = abs(R.y);
        vec3 refl = skyBase(normalize(R));
        vec3 body = mix(uShallow, uDeep, 1.0 - exp(-depth * 0.4)) * uWaterL;
        body = mix(uSand * uWaterL, body, smoothstep(0.0, 0.7, depth));
        vec3 c = mix(body, refl, fres);
        vec3 H = normalize(uSunDir + V);
        float nh = max(dot(N, H), 0.0);
        c += uSunCol * uSunI * (pow(nh, 900.0) * 50.0 + pow(nh, 80.0) * 1.2) * smoothstep(-0.03, 0.03, uSunDir.y);
        // surf: lines rolling in, and the wet edge
        float w1 = sin(depth * 5.0 - uTime * 1.5 + sin(vW.z * 0.25) * 1.5);
        float band = smoothstep(0.7, 1.0, w1) * (1.0 - smoothstep(0.0, 1.8, depth));
        float n = vnoise(p * 2.5 + uTime * 0.3);
        float edge = 1.0 - smoothstep(0.0, 0.16 + n * 0.12, depth);
        float fw = max(band * smoothstep(0.25, 0.7, n + 0.15), edge * (0.55 + 0.45 * n));
        c = mix(c, uFoam, fw * 0.9);
        float f = 1.0 - exp(-pow(uFogD * dist, 2.0));
        c = mix(c, skyBase(normalize(vec3(-V.x, 0.02, -V.z))), f);
        gl_FragColor = vec4(c, 1.0);
      }`,
  });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(6000, 6000), mat);
  mesh.rotation.x = -Math.PI / 2;
  mesh.frustumCulled = false;
  mesh.receiveShadow = false;
  return mesh;
}

/* Kerala fishing canoes — narrow, upturned ends, a painted band. */
function boatGeometry(seed) {
  const r = rng(seed), k = new Kit();
  const L = 4.6, n = 18, hull = col('#3A2A1E'), band = [col('#2F5F8A'), col('#9A3328'), col('#C9A13A')][seed % 3];
  const pos = [], cols = [];
  const sec = [];
  for (let i = 0; i <= n; i++) {
    const t = (i / n) * 2 - 1, w = 0.42 * Math.pow(1 - t * t, 0.55), top = 0.5 + 0.22 * Math.pow(t, 4), keel = 0.05 + 0.32 * Math.pow(Math.abs(t), 3);
    sec.push({ x: t * L / 2, w, top, keel });
  }
  const P = (s, a) => { // a: -1..1 around the U section
    const ang = a * Math.PI / 2;
    return new V3(s.x, s.keel + (s.top - s.keel) * (1 - Math.cos(ang)), s.w * Math.sin(ang));
  };
  const A = [-1, -0.6, -0.25, 0, 0.25, 0.6, 1];
  for (let i = 0; i < n; i++) for (let j = 0; j < A.length - 1; j++) {
    const a = P(sec[i], A[j]), b = P(sec[i + 1], A[j]), c = P(sec[i], A[j + 1]), d = P(sec[i + 1], A[j + 1]);
    const cc = Math.abs(A[j]) > 0.55 ? band : hull;
    for (const v of [a, b, c, b, d, c]) { pos.push(v.x, v.y, v.z); cols.push(cc.r, cc.g, cc.b); }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(cols, 3));
  g.computeVertexNormals();
  k.add(g, hull);
  k.parts[0].setAttribute('color', new THREE.Float32BufferAttribute(cols, 3));
  // thwarts
  for (const x of [-1.1, 0, 1.1]) k.box(0.12, 0.05, 0.75, col('#5A4030'), x, 0.42, 0);
  // outrigger
  if (r() < 0.6) {
    k.box(0.05, 0.05, 2.2, col('#4A3828'), 0.6, 0.5, 1.0);
    k.box(0.05, 0.05, 2.2, col('#4A3828'), -0.6, 0.5, 1.0);
    k.box(2.6, 0.12, 0.14, col('#4A3828'), 0, 0.15, 2.05);
  }
  return k.build();
}

export function buildBoats(L) {
  const group = new THREE.Group();
  const mat = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.7, side: THREE.DoubleSide });
  const list = [];
  const r = rng(91);
  const spots = [[-40, -20], [-62, -55], [-35, -88], [-80, -10], [-55, -125], [-110, -70]];
  spots.forEach(([dx, z], i) => {
    const m = new THREE.Mesh(boatGeometry(i), mat);
    m.position.set(L.shoreX(z) + dx * 0.6 - 6, 0, z);
    m.rotation.y = r() * 6.28;
    m.castShadow = true;
    m.userData = { ph: r() * 6.28, y0: -0.12 };
    group.add(m); list.push(m);
  });
  // two pulled up on the beach
  [[-14, 0.6], [-58, 2.2]].forEach(([z, yaw], i) => {
    const m = new THREE.Mesh(boatGeometry(10 + i), mat);
    const x = L.shoreX(z) + 2.2;
    m.position.set(x, L.height(x, z) - 0.05, z);
    m.rotation.set(0, yaw, 0.08);
    m.castShadow = true; m.receiveShadow = true;
    group.add(m);
  });
  return {
    group,
    update(t) {
      for (const m of list) {
        const p = m.userData.ph;
        m.position.y = m.userData.y0 + Math.sin(t * 1.1 + p) * 0.06;
        m.rotation.z = Math.sin(t * 0.9 + p) * 0.05;
        m.rotation.x = Math.sin(t * 0.7 + p * 2) * 0.03;
      }
    },
  };
}

/* Birds flying home over the water. */
export function buildBirds() {
  const N = 16;
  const g = new THREE.BufferGeometry();
  // body + two wings; wing tips flagged by aWing
  const v = [0, 0, -0.15, 0, 0, 0.25, -0.65, 0, -0.05, 0, 0, -0.15, 0.65, 0, -0.05, 0, 0, 0.25];
  const w = [0, 0, 1, 0, 1, 0];
  g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3));
  g.setAttribute('aWing', new THREE.Float32BufferAttribute(w, 1));
  const mat = new THREE.MeshBasicMaterial({ color: col('#2A2420'), side: THREE.DoubleSide, fog: true });
  mat.onBeforeCompile = (s) => {
    s.uniforms.uTime = U.uTime;
    s.vertexShader = 'uniform float uTime;\nattribute float aWing;\n' + s.vertexShader.replace('#include <begin_vertex>', `#include <begin_vertex>
      float ph = uTime * 7.0 + float(gl_InstanceID) * 1.7;
      transformed.y += aWing * sin(ph) * 0.45;`);
  };
  const mesh = new THREE.InstancedMesh(g, mat, N);
  mesh.frustumCulled = false;
  const seeds = Array.from({ length: N }, (_, i) => ({ o: new V3((Math.random() - 0.5) * 14, (Math.random() - 0.5) * 3, (Math.random() - 0.5) * 10), s: 0.8 + Math.random() * 0.5 }));
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), p = new V3(), sc = new V3();
  return {
    mesh,
    update(t, center) {
      const a = t * 0.05;
      for (let i = 0; i < N; i++) {
        const sd = seeds[i];
        const cz = Math.max(-150, Math.min(10, center.z - 40));
        p.set(-42 + Math.cos(a + i * 0.02) * 18, 22 + sd.o.y + Math.sin(t * 0.3 + i) * 0.6, cz + Math.sin(a) * 30).add(sd.o);
        q.setFromAxisAngle(new V3(0, 1, 0), -a + Math.PI / 2);
        sc.setScalar(sd.s);
        m.compose(p, q, sc); mesh.setMatrixAt(i, m);
      }
      mesh.instanceMatrix.needsUpdate = true;
    },
  };
}

/* Warm bulbs: fairy lights, lanterns, path lamps — one draw call. */
export function buildGlows(points) {
  const g = new THREE.BufferGeometry();
  const pos = new Float32Array(points.length * 3), seed = new Float32Array(points.length), size = new Float32Array(points.length);
  points.forEach((p, i) => { pos.set([p.x, p.y, p.z], i * 3); seed[i] = Math.random(); size[i] = p.size || 1; });
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setAttribute('aSeed', new THREE.BufferAttribute(seed, 1));
  g.setAttribute('aSize', new THREE.BufferAttribute(size, 1));
  const mat = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, ...ADD,
    uniforms: { uTime: U.uTime, uDusk: U.uDusk, uPR: { value: 1 }, uCol: { value: col('#FFB65C') } },
    vertexShader: /* glsl */`
      uniform float uTime; uniform float uPR; attribute float aSeed; attribute float aSize; varying float vF;
      void main(){
        vec4 mv = modelViewMatrix * vec4(position, 1.0);
        gl_Position = projectionMatrix * mv;
        gl_PointSize = min(aSize * uPR * 46.0 / -mv.z, 64.0 * uPR);
        vF = 0.82 + 0.18 * sin(uTime * 2.3 + aSeed * 40.0);
      }`,
    fragmentShader: /* glsl */`
      uniform float uDusk; uniform vec3 uCol; varying float vF;
      void main(){
        vec2 c = gl_PointCoord - 0.5; float d = length(c);
        float core = exp(-d * d * 120.0) * 3.0;
        float halo = exp(-d * d * 18.0) * 0.6;
        float a = (core + halo) * (1.0 - smoothstep(0.42, 0.5, d)) * uDusk * vF;
        gl_FragColor = vec4(uCol * a, 0.0);
      }`,
  });
  const pts = new THREE.Points(g, mat);
  pts.frustumCulled = false;
  return pts;
}
