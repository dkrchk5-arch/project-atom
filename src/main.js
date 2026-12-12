(() => {
  "use strict";
  const canvas = document.getElementById("world");
  const ctx = canvas.getContext("2d", { alpha: false });
  const W = canvas.width, H = canvas.height;
  const EMPTY = 0, SAND = 1, WATER = 2, STONE = 3, WOOD = 4, FIRE = 5, SMOKE = 6;
  const names = { sand: SAND, water: WATER, stone: STONE, wood: WOOD, fire: FIRE, smoke: SMOKE };
  const details = {
    sand: ["Песок", "Гравитация тянет частицы вниз. Песок обтекает препятствия и накапливается в кучах.", "sand-dot"],
    water: ["Вода", "Жидкость растекается по свободному пространству и заполняет низины.", "water-dot"],
    stone: ["Камень", "Неподвижный материал. Используй его, чтобы строить стены и удерживать другие частицы.", "stone-dot"],
    wood: ["Древесина", "Прочная органическая структура. При контакте с огнём постепенно воспламеняется.", "wood-dot"],
    fire: ["Огонь", "Поднимается вверх, распространяет тепло и может поджечь древесину.", "fire-dot"],
    smoke: ["Дым", "Лёгкий газ поднимается вверх и медленно рассеивается.", "smoke-dot"]
  };
  const palette = {
    [SAND]: ["#b9915f", "#d0ad78", "#dfc18d", "#a77e4f"],
    [WATER]: ["#537f8b", "#6798a4", "#7eabb4", "#426b79"],
    [STONE]: ["#777e78", "#858c85", "#969b92"],
    [WOOD]: ["#76563d", "#906847", "#a17a52"],
    [FIRE]: ["#e18a4d", "#d86d42", "#f0b35e"],
    [SMOKE]: ["#747f79", "#89928b", "#9aa19a"]
  };
  const grid = new Uint8Array(W * H);
  const life = new Uint8Array(W * H);
  const moved = new Uint8Array(W * H);
  let selected = "sand", tool = "brush", brushSize = 4, paused = false, drawing = false;
  let previous = null, frame = 0, lastFpsTime = performance.now(), fpsFrames = 0;
  let particleTotal = 0;
  const index = (x, y) => y * W + x;
  const inside = (x, y) => x >= 0 && x < W && y >= 0 && y < H;
  const random = n => Math.floor(Math.random() * n);
  const get = (x, y) => inside(x, y) ? grid[index(x, y)] : STONE;
  function set(x, y, type) {
    if (!inside(x, y)) return;
    const i = index(x, y);
    if (grid[i] === EMPTY && type !== EMPTY) particleTotal++;
    if (grid[i] !== EMPTY && type === EMPTY) particleTotal--;
    grid[i] = type;
    life[i] = type === FIRE ? 24 + random(30) : type === SMOKE ? 70 + random(80) : 0;
  }
  function swap(a, b) {
    const t = grid[a]; grid[a] = grid[b]; grid[b] = t;
    const l = life[a]; life[a] = life[b]; life[b] = l;
    moved[a] = 1; moved[b] = 1;
  }
  function clearWorld() { grid.fill(EMPTY); life.fill(0); moved.fill(0); particleTotal = 0; }
  function addMaterial(x, y, type) {
    const r = brushSize - 1;
    for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
      if (dx * dx + dy * dy > r * r + 1) continue;
      const px = x + dx, py = y + dy;
      if (!inside(px, py)) continue;
      const i = index(px, py);
      if (type === EMPTY || grid[i] === EMPTY) set(px, py, type);
    }
  }
  function drawLine(a, b, type) {
    const dx = b.x - a.x, dy = b.y - a.y, steps = Math.max(Math.abs(dx), Math.abs(dy), 1);
    for (let s = 0; s <= steps; s++) addMaterial(Math.round(a.x + dx * s / steps), Math.round(a.y + dy * s / steps), type);
  }
  function updateCell(x, y) {
    const i = index(x, y), type = grid[i];
    if (!type || moved[i]) return;
    const dir = Math.random() < .5 ? -1 : 1;
    const below = get(x, y + 1);
    if (type === SAND) {
      if (below === EMPTY || below === WATER) { swap(i, index(x, y + 1)); return; }
      if (get(x + dir, y + 1) === EMPTY || get(x + dir, y + 1) === WATER) { swap(i, index(x + dir, y + 1)); return; }
      if (get(x - dir, y + 1) === EMPTY || get(x - dir, y + 1) === WATER) { swap(i, index(x - dir, y + 1)); return; }
    } else if (type === WATER) {
      if (below === EMPTY) { swap(i, index(x, y + 1)); return; }
      if (get(x + dir, y + 1) === EMPTY) { swap(i, index(x + dir, y + 1)); return; }
      if (get(x - dir, y + 1) === EMPTY) { swap(i, index(x - dir, y + 1)); return; }
      const spread = 1 + random(4);
      for (let d = 1; d <= spread; d++) {
        if (get(x + dir * d, y) !== EMPTY) break;
        if (d === spread) { swap(i, index(x + dir * d, y)); return; }
      }
    } else if (type === FIRE) {
      if (get(x, y - 1) === EMPTY && Math.random() < .65) { swap(i, index(x, y - 1)); return; }
      for (const [nx, ny] of [[x+1,y],[x-1,y],[x,y+1],[x,y-1]]) {
        if (get(nx, ny) === WOOD && Math.random() < .035) set(nx, ny, FIRE);
      }
      if (--life[i] <= 0) set(x, y, Math.random() < .45 ? SMOKE : EMPTY);
    } else if (type === SMOKE) {
      if (get(x, y - 1) === EMPTY && Math.random() < .7) { swap(i, index(x, y - 1)); return; }
      if (get(x + dir, y - 1) === EMPTY && Math.random() < .35) { swap(i, index(x + dir, y - 1)); return; }
      if (--life[i] <= 0) set(x, y, EMPTY);
    }
  }
  function simulate() {
    moved.fill(0);
    for (let y = H - 2; y >= 0; y--) {
      if (Math.random() < .5) {
        for (let x = 1; x < W - 1; x++) updateCell(x, y);
      } else {
        for (let x = W - 2; x > 0; x--) updateCell(x, y);
      }
    }
  }
  function render() {
    const image = ctx.createImageData(W, H), data = image.data;
    const background = [22, 28, 24];
    for (let i = 0; i < grid.length; i++) {
      const type = grid[i], p = i * 4;
      if (!type) { data[p] = background[0]; data[p+1] = background[1]; data[p+2] = background[2]; }
      else {
        const c = palette[type][(i * 13 + (life[i] || 0)) % palette[type].length];
        const n = parseInt(c.slice(1), 16);
        data[p] = n >> 16 & 255; data[p+1] = n >> 8 & 255; data[p+2] = n & 255;
      }
      data[p+3] = 255;
    }
    ctx.putImageData(image, 0, 0);
    // Fine, restrained grain gives materials a tactile pixel surface.
    ctx.globalAlpha = .12; ctx.fillStyle = "#e9e2cf";
    for (let k = 0; k < 100; k++) {
      const x = (k * 73 + frame * 3) % W, y = (k * 41 + frame) % H;
      if (grid[index(x,y)] !== EMPTY) ctx.fillRect(x,y,1,1);
    }
    ctx.globalAlpha = 1;
  }
  function pointerPosition(event) {
    const rect = canvas.getBoundingClientRect();
    return { x: Math.max(0, Math.min(W - 1, Math.floor((event.clientX - rect.left) / rect.width * W))),
      y: Math.max(0, Math.min(H - 1, Math.floor((event.clientY - rect.top) / rect.height * H))) };
  }
  function applyAt(pos, erase = false) {
    const type = erase || tool === "erase" ? EMPTY : names[selected];
    if (tool === "line" && previous && drawing) drawLine(previous, pos, type);
    else addMaterial(pos.x, pos.y, type);
    previous = pos;
  }
  canvas.addEventListener("pointerdown", e => {
    drawing = true; canvas.setPointerCapture(e.pointerId);
    previous = pointerPosition(e); applyAt(previous, e.button === 2);
    document.getElementById("emptyHint").classList.add("hidden");
  });
  canvas.addEventListener("pointermove", e => {
    const pos = pointerPosition(e);
    document.getElementById("cursorReadout").textContent = `X: ${String(pos.x).padStart(3,"0")}  Y: ${String(pos.y).padStart(3,"0")}`;
    if (drawing) applyAt(pos, e.buttons === 2);
  });
  canvas.addEventListener("pointerup", () => { drawing = false; previous = null; });
  canvas.addEventListener("pointercancel", () => { drawing = false; previous = null; });
  canvas.addEventListener("contextmenu", e => e.preventDefault());
  canvas.addEventListener("wheel", e => {
    e.preventDefault(); brushSize = Math.max(1, Math.min(14, brushSize + (e.deltaY < 0 ? 1 : -1)));
    document.getElementById("brushSize").value = brushSize;
    document.getElementById("brushSizeValue").textContent = brushSize;
  }, { passive: false });
  document.querySelectorAll(".material-button").forEach(button => button.addEventListener("click", () => selectMaterial(button.dataset.material)));
  function selectMaterial(key) {
    selected = key;
    document.querySelectorAll(".material-button").forEach(b => b.classList.toggle("selected", b.dataset.material === key));
    const [name, description, dot] = details[key];
    document.getElementById("selectedName").textContent = name;
    document.getElementById("selectedDescription").textContent = description;
    document.querySelector(".detail-dot").className = "detail-dot " + dot;
  }
  document.querySelectorAll(".tool-button").forEach(button => button.addEventListener("click", () => {
    tool = button.dataset.tool;
    document.querySelectorAll(".tool-button").forEach(b => b.classList.toggle("active", b === button));
  }));
  document.getElementById("brushSize").addEventListener("input", e => {
    brushSize = Number(e.target.value); document.getElementById("brushSizeValue").textContent = brushSize;
  });
  function togglePause() {
    paused = !paused; document.getElementById("pauseIcon").textContent = paused ? "▶" : "Ⅱ";
    document.querySelector(".canvas-topline span").innerHTML = '<i class="tiny-live"></i> ' + (paused ? "SIMULATION PAUSED" : "SIMULATION RUNNING");
  }
  document.getElementById("pauseButton").addEventListener("click", togglePause);
  document.getElementById("clearButton").addEventListener("click", () => { clearWorld(); document.getElementById("emptyHint").classList.remove("hidden"); });
  document.getElementById("resetButton").addEventListener("click", () => { clearWorld(); paused = false; document.getElementById("pauseIcon").textContent = "Ⅱ"; document.querySelector(".canvas-topline span").innerHTML = '<i class="tiny-live"></i> SIMULATION RUNNING'; document.getElementById("emptyHint").classList.remove("hidden"); });
  window.addEventListener("keydown", e => {
    if (e.target.matches("input")) return;
    if (e.code === "Space") { e.preventDefault(); togglePause(); }
    const keys = { "1":"sand","2":"water","3":"stone","4":"wood","5":"fire","6":"smoke" };
    if (keys[e.key]) selectMaterial(keys[e.key]);
    if (e.key.toLowerCase() === "b") tool = "brush";
    if (e.key.toLowerCase() === "e") tool = "erase";
    if (e.key.toLowerCase() === "l") tool = "line";
    if (["b","e","l"].includes(e.key.toLowerCase())) document.querySelectorAll(".tool-button").forEach(b => b.classList.toggle("active", b.dataset.tool === tool));
  });
  function loop(now) {
    if (!paused) { for (let n = 0; n < 2; n++) simulate(); }
    render(); frame++; fpsFrames++;
    if (now - lastFpsTime >= 1000) {
      document.getElementById("fpsCount").textContent = fpsFrames;
      fpsFrames = 0; lastFpsTime = now;
      document.getElementById("particleCount").textContent = particleTotal.toLocaleString("ru-RU");
    }
    requestAnimationFrame(loop);
  }
  render();
  requestAnimationFrame(loop);
})();