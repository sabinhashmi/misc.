import * as THREE from 'three';
import Lenis from 'lenis';
import * as content from './content.js';
import { detectTier, Adaptive } from './quality.js';
import { buildWorld } from './world/world.js';
import { Journey } from './journey.js';
import { Post } from './fx/post.js';
import { UI } from './ui.js';

const ui = new UI(content);

async function boot() {
  const tier = detectTier();
  const params = new URLSearchParams(location.search);
  if (params.has('dpr')) { const v = +params.get('dpr'); Object.assign(tier, { startDpr: v, maxDpr: v, minDpr: v }); }
  if (params.has('mobile')) Object.assign(tier, { mobile: true, palms: 0.55, grass: 0.35, shadow: 1024 });

  const canvas = document.getElementById('gl');
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: false, stencil: false, powerPreference: 'high-performance' });
  } catch (e) { ui.fallback(); return; }
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMapping = THREE.NoToneMapping;
  renderer.setClearColor(0x000000, 0);

  // canvas textures need the web fonts first
  await Promise.all(['600 112px "Inter Tight"', '500 30px "IBM Plex Mono"', 'italic 300 52px "IBM Plex Serif"'].map((f) => document.fonts.load(f).catch(() => {})));

  const world = await buildWorld(renderer, tier, content.chapters, (p, m) => ui.progress(p, m));
  const camera = new THREE.PerspectiveCamera(22, innerWidth / innerHeight, 0.3, 3000);
  const journey = new Journey(world, tier);
  const post = new Post(renderer, { samples: tier.samples });
  let pr = tier.startDpr;

  const resize = () => {
    renderer.setPixelRatio(pr);
    renderer.setSize(innerWidth, innerHeight, false);
    post.setSize(innerWidth, innerHeight, pr);
    camera.aspect = innerWidth / innerHeight;
    camera.updateProjectionMatrix();
    world.glows.material.uniforms.uPR.value = pr * (innerHeight / 900);
    journey.layout();
  };
  const adaptive = new Adaptive(tier, (p) => { pr = p; resize(); });
  resize();
  addEventListener('resize', resize);
  ui.buildMeter(journey);

  const lenis = tier.reduced ? null : new Lenis({ lerp: 0.085, wheelMultiplier: 0.85, smoothWheel: true });
  document.querySelectorAll('a[href^="#"]').forEach((a) => a.addEventListener('click', (e) => {
    const id = a.getAttribute('href');
    const el = id === '#top' ? document.body : document.querySelector(id);
    if (!el) return;
    e.preventDefault();
    let y = id === '#walk' ? journey.introEnd + 2 : el.offsetTop;
    if (el.classList?.contains('chapter')) y = el.offsetTop + el.offsetHeight / 2 - innerHeight / 2;
    lenis ? lenis.scrollTo(y, { duration: Math.min(6, 1.2 + Math.abs(y - scrollY) / 3000) }) : scrollTo(0, y);
  }));

  const scrollY_ = () => (lenis ? lenis.animatedScroll : scrollY);
  let t = 0, last = performance.now();
  journey.sample(scrollY_());
  journey.camera(camera, 1 / 60);
  camera.updateMatrixWorld();
  world.update(journey.st, camera, 0);
  ui.progress(0.95, 'Waiting for the sun');
  await renderer.compileAsync(world.scene, camera);
  post.render(world.scene, camera, 0);
  ui.progress(1, 'Here we are');
  ui.ready();

  window.__app = { journey, lenis, world, camera, tier, get pr() { return pr; }, adaptive };

  function frame(now) {
    const dt = Math.min(0.1, (now - last) / 1000);
    last = now; t += dt;
    lenis?.raf(now);
    const y = scrollY_();
    const st = journey.sample(y);
    journey.camera(camera, dt);
    camera.updateMatrixWorld();
    const P = world.update(st, camera, t);
    post.u.uExposure.value = P.exp;
    post.u.uTilt.value = st.tilt * (tier.mobile ? 0.6 : 1);
    post.u.uFocus.value = 0.42;
    if (y < journey.afterTop - 2) post.render(world.scene, camera, t);
    ui.update(st, P, journey);
    adaptive.frame(dt);
    window.__fps = 1 / Math.max(dt, 1e-3);
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
}

boot().catch((e) => { console.error(e); ui.fallback(e); });
