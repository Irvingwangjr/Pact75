import * as THREE from 'three';

// Maintainable source for docs/assets/wax.js, matching build/seal.js with the
// context/font adaptations and window.PactWax wrapper from build/assets.cjs.
// Use locally installed three@0.180.0 and esbuild@0.28.2 (no downloads):
// esbuild scripts/site-wax.mjs --bundle --minify --format=iife --platform=browser --target=es2020 --charset=utf8 --legal-comments=inline --outfile=docs/assets/wax.js

// Model the puddle and a raised impression on one continuous surface.
function wax(canvas, button) {
  // Reuse the successful context rather than asking Three to create another.
  let context;
  try {
    context = canvas.getContext('webgl2', {
      alpha: true,
      antialias: true,
      preserveDrawingBuffer: true
    });
  } catch {
    return;
  }
  if (!context || context.isContextLost()) return;

  const renderer = new THREE.WebGLRenderer({
    canvas,
    context,
    alpha: true,
    antialias: true,
    preserveDrawingBuffer: true
  });
  const camera = new THREE.OrthographicCamera(-1.21, 1.21, 1.21, -1.21, 0.1, 10);
  camera.position.z = 5;
  const scene = new THREE.Scene();
  const material = new THREE.MeshPhysicalMaterial({
    color: 0xa32d40,
    vertexColors: true,
    roughness: 0.35,
    metalness: 0.14,
    clearcoat: 0.52,
    clearcoatRoughness: 0.26,
    side: THREE.DoubleSide
  });
  const surface = new THREE.Group();
  scene.add(surface);
  scene.add(new THREE.HemisphereLight(0xffeadd, 0xfbb69b, 1.02));

  function light(color, intensity, x, y, z) {
    const l = new THREE.DirectionalLight(color, intensity);
    l.position.set(x, y, z);
    scene.add(l);
  }

  light(0xffefe4, 3.5, -2, 3, 2);
  light(0xffdad2, 2.25, 3, -3, 1);

  const resolution = 512;
  const mold = document.createElement('canvas');
  mold.width = mold.height = resolution;
  const ctx = mold.getContext('2d', { willReadFrequently: true });
  let impression;

  function pour(mark) {
    ctx.clearRect(0, 0, resolution, resolution);
    ctx.font = 'italic 500 273px Fraunces, Georgia, serif';
    ctx.textAlign = 'center';
    ctx.fillStyle = 'white';
    ctx.filter = 'blur(3px)';
    ctx.fillText(mark, 247, 346);
    const relief = ctx.getImageData(0, 0, resolution, resolution).data;
    const rows = 138;
    const cols = 232;
    const position = [];
    const idx = [];
    const colors = [];

    for (let i = 0; i <= rows; i++) {
      const r = i / rows;
      for (let j = 0; j < cols; j++) {
        const theta = j / cols * 2 * Math.PI;
        const uneven = 0.041 * Math.sin(7 * theta + 0.6)
          + 0.015 * Math.cos(5 * theta)
          + 0.012 * Math.cos(13 * theta + 3);
        const edge = r + uneven * Math.pow(r, 5);
        const x = edge * Math.cos(theta);
        const y = edge * Math.sin(theta);
        const u = Math.min(511, Math.max(0, Math.round((x + 1) * 255.5)));
        const v = Math.min(511, Math.max(0, Math.round((1 - y) * 255.5)));
        const ridge = (at, w) => Math.exp(-(((r - at) / w) ** 2));
        const z = 0.025 + 0.034 * ridge(0.664, 0.012)
          + 0.043 * ridge(0.705, 0.014) - 0.025 * ridge(0.749, 0.02)
          + (0.139 + uneven * 0.3) * ridge(0.874, 0.094) - 0.15 * Math.pow(r, 45)
          + 0.086 * relief[(u + 512 * v) * 4 + 3] / 255
          + 0.0007 * Math.sin(61 * x) * Math.cos(49 * y);
        const raised = relief[(u + 512 * v) * 4 + 3] / 255;
        colors.push(1 + raised * 0.87, 1 + raised * 3.5, 1 + raised * 1.5);
        position.push(x, y, z);
        if (i) {
          const a = (i - 1) * cols + j;
          const b = (i - 1) * cols + (j + 1) % cols;
          idx.push(a, a + cols, b + cols, a, b + cols, b);
        }
      }
    }

    const shape = new THREE.BufferGeometry();
    shape.setAttribute('position', new THREE.Float32BufferAttribute(position, 3));
    shape.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
    shape.setIndex(idx);
    shape.computeVertexNormals();
    if (impression) {
      surface.remove(impression);
      impression.geometry.dispose();
    }
    impression = new THREE.Mesh(shape, material);
    surface.add(impression);
    draw(0, 0);
  }

  function draw(x, y) {
    surface.rotation.set(y * 0.28, -x * 0.28, -0.08);
    renderer.render(scene, camera);
  }

  button.addEventListener('pointermove', e => {
    if (button.disabled || matchMedia('(prefers-reduced-motion:reduce)').matches) return;
    const r = button.getBoundingClientRect();
    draw(2 * (e.clientX - r.left) / r.width - 1, 2 * (e.clientY - r.top) / r.height - 1);
  });
  button.addEventListener('pointerleave', () => draw(0, 0));
  return pour;
}

// Public API: one cached pour function per canvas, or false when unavailable.
const instances = new WeakMap();
window.PactWax = function PactWax(canvas, button) {
  if (!canvas || typeof canvas.getContext !== 'function' || !button || typeof button.addEventListener !== 'function') return false;
  if (instances.has(canvas)) return instances.get(canvas);
  try {
    const render = wax(canvas, button);
    if (typeof render !== 'function') return false;
    let lost = false;
    canvas.addEventListener('webglcontextlost', () => { lost = true; }, { once: true });
    const pour = function(markString) {
      if (lost) return false;
      try { render(String(markString == null ? '75' : markString)); return true; }
      catch { return false; }
    };
    instances.set(canvas, pour);
    return pour;
  } catch { return false; }
};
