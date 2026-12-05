/* One HDR render target (MSAA) and one final pass: tilt-shift for the
   diorama, AgX tone mapping with a warm print look, vignette, fine grain,
   dithering, and compositing over the page's paper colour (via alpha). */
import * as THREE from 'three';

export class Post {
  constructor(renderer, { samples = 4 } = {}) {
    this.r = renderer;
    this.rt = new THREE.WebGLRenderTarget(2, 2, { type: THREE.HalfFloatType, samples, depthBuffer: true });
    this.u = {
      tScene: { value: this.rt.texture },
      uRes: { value: new THREE.Vector2(1, 1) },
      uTime: { value: 0 },
      uTilt: { value: 1 },
      uFocus: { value: 0.5 },
      uExposure: { value: 1 },
      uPaper: { value: new THREE.Vector3(0xF2 / 255, 0xED / 255, 0xE4 / 255) }, // display-referred
      uGrain: { value: 0.035 },
    };
    this.mat = new THREE.ShaderMaterial({
      uniforms: this.u, depthTest: false, depthWrite: false,
      vertexShader: 'varying vec2 vUv; void main(){ vUv = position.xy * 0.5 + 0.5; gl_Position = vec4(position.xy, 0.0, 1.0); }',
      fragmentShader: /* glsl */`
        uniform sampler2D tScene; uniform vec2 uRes; uniform float uTime; uniform float uTilt; uniform float uFocus;
        uniform float uExposure; uniform vec3 uPaper; uniform float uGrain;
        varying vec2 vUv;
        vec3 agxCurve(vec3 x){ vec3 x2 = x*x; vec3 x4 = x2*x2;
          return 15.5*x4*x2 - 40.14*x4*x + 31.96*x4 - 6.868*x2*x + 0.4298*x2 + 0.1191*x - 0.00232; }
        vec3 agx(vec3 v){
          const mat3 m = mat3(0.842479062253094, 0.0423282422610123, 0.0423756549057051,
                              0.0784335999999992, 0.878468636469772, 0.0784336,
                              0.0792237451477643, 0.0791661274605434, 0.879142973793104);
          const float lo = -12.47393, hi = 4.026069;
          v = m * v; v = clamp(log2(max(v, 1e-10)), lo, hi); v = (v - lo) / (hi - lo);
          return agxCurve(v);
        }
        vec3 agxLook(vec3 v){
          float l = dot(v, vec3(0.2126, 0.7152, 0.0722));
          v = pow(max(v, 0.0) * vec3(1.02, 1.0, 0.95), vec3(1.12));
          return l + 1.22 * (v - l);
        }
        vec3 agxEotf(vec3 v){
          const mat3 mi = mat3(1.19687900512017, -0.0528968517574562, -0.0529716355144438,
                              -0.0980208811401368, 1.15190312990417, -0.0980434501171241,
                              -0.0990297440797205, -0.0989611768448433, 1.15107367264116);
          v = mi * v; return pow(max(v, 0.0), vec3(2.2));
        }
        vec3 toSRGB(vec3 c){ return mix(1.055 * pow(c, vec3(1.0/2.4)) - 0.055, c * 12.92, step(c, vec3(0.0031308))); }
        float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
        void main(){
          vec4 s = texture2D(tScene, vUv);
          float blur = uTilt * smoothstep(0.1, 0.48, abs(vUv.y - uFocus));
          if (blur > 0.002) {
            vec4 acc = s; float wsum = 1.0;
            float rad = blur * 7.0;
            for (int i = 1; i < 18; i++) {
              float fi = float(i);
              float a = fi * 2.39996;
              float rr = sqrt(fi / 17.0) * rad;
              vec2 o = vec2(cos(a), sin(a)) * rr / uRes;
              acc += texture2D(tScene, vUv + o); wsum += 1.0;
            }
            s = acc / wsum;
          }
          vec3 c = s.rgb * uExposure;
          c = agxEotf(agxLook(agx(c)));
          vec2 q = vUv - 0.5;
          c *= 1.0 - 0.28 * pow(length(q * vec2(1.05, 1.2)) * 1.25, 2.6);
          c = clamp(toSRGB(clamp(c, 0.0, 1.0)), 0.0, 1.0);
          float a = clamp(s.a, 0.0, 1.0);
          c = mix(uPaper, c, a);
          float g = hash(vUv * uRes + fract(uTime) * 61.0) - 0.5;
          float g2 = hash(vUv * uRes * 1.37 - fract(uTime * 1.3) * 17.0) - 0.5;
          float lum = dot(c, vec3(0.333));
          c += g * uGrain * (0.35 + 0.65 * (1.0 - abs(lum - 0.5) * 2.0)) * a + (g2) / 255.0;
          gl_FragColor = vec4(c, 1.0);
        }`,
    });
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 3, -1, 0, -1, 3, 0], 3));
    this.quad = new THREE.Mesh(geo, this.mat);
    this.quad.frustumCulled = false;
    this.scene = new THREE.Scene();
    this.scene.add(this.quad);
    this.cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
  }
  setSize(w, h, pr) {
    const W = Math.max(2, Math.round(w * pr)), H = Math.max(2, Math.round(h * pr));
    this.rt.setSize(W, H);
    this.u.uRes.value.set(W, H);
  }
  render(scene, camera, t) {
    this.u.uTime.value = t;
    this.r.setRenderTarget(this.rt);
    this.r.clear(true, true, false);
    this.r.render(scene, camera);
    this.r.setRenderTarget(null);
    this.r.render(this.scene, this.cam);
  }
}
