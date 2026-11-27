#!/usr/bin/env python3
"""
VOXERA Studio Pro — Production-Grade Browser NLE Video Editor.
3-pane DaVinci/CapCut-style interface with Media Bin, Program Monitor with
Safe-Area Grid & Before/After Compare, Multi-Track Interactive Timeline,
Tabbed Inspector (Color, Transform, Titles, Audio/Speed), Keyboard Shortcuts,
and FFmpeg Export + Download.
"""

import http.server
import json
import os
import subprocess
import urllib.parse

VIDEO_DIR = "/home/bezaleelpaul/Projects/voxera"
PORT = 8090

HTML_UI = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8" />
<title>VOXERA Studio Pro — NLE Video Editor</title>
<style>
  :root {
    --bg: #080d0c; --panel: #0e1615; --panel2: #121d1b; --hover: #182724;
    --border: rgba(45, 212, 191, 0.16); --border-strong: rgba(45, 212, 191, 0.36);
    --teal: #2dd4bf; --amber: #f5a623; --red: #ef4444; --text: #edf6f4; --muted: #84a39c;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    background: var(--bg); color: var(--text);
    font-family: 'Inter', system-ui, -apple-system, sans-serif;
    height: 100vh; display: flex; flex-direction: column; overflow: hidden; user-select: none;
  }

  /* Top Toolbar */
  header {
    height: 52px; padding: 0 16px; background: #0b1211; border-bottom: 1px solid var(--border);
    display: flex; align-items: center; justify-content: space-between; gap: 12px;
  }
  .brand { display: flex; align-items: center; gap: 10px; font-weight: 800; font-size: 14px; letter-spacing: 0.8px; }
  .logo-dot { width: 10px; height: 10px; border-radius: 3px; background: linear-gradient(135deg, var(--teal), var(--amber)); }
  .badge { font-size: 11px; font-weight: 700; padding: 3px 9px; border-radius: 6px; background: rgba(45,212,191,0.12); color: var(--teal); border: 1px solid var(--border); }
  .header-actions { display: flex; align-items: center; gap: 8px; }
  .btn {
    border: none; border-radius: 8px; padding: 7px 14px; font-size: 12px; font-weight: 700;
    cursor: pointer; display: inline-flex; align-items: center; gap: 6px; transition: transform 0.1s ease, opacity 0.15s;
  }
  .btn:active { transform: scale(0.97); }
  .btn:disabled { opacity: 0.45; cursor: wait; }
  .btn-ghost { background: rgba(255,255,255,0.06); color: var(--text); border: 1px solid var(--border); }
  .btn-ghost.active { background: rgba(45,212,191,0.18); color: var(--teal); border-color: var(--teal); }
  .btn-primary { background: var(--teal); color: #05201b; }
  .btn-amber { background: var(--amber); color: #1a1102; }

  /* Workspace Grid */
  .workspace { flex: 1; display: grid; grid-template-columns: 270px 1fr 340px; grid-template-rows: 1fr 195px; overflow: hidden; }

  /* Left Media Bin */
  .media-bin {
    grid-row: 1 / 2; grid-column: 1 / 2; background: var(--panel);
    border-right: 1px solid var(--border); display: flex; flex-direction: column; overflow: hidden;
  }
  .pane-head {
    padding: 11px 14px; font-size: 11px; font-weight: 800; letter-spacing: 0.9px;
    color: var(--muted); text-transform: uppercase; border-bottom: 1px solid var(--border);
    display: flex; justify-content: space-between; align-items: center;
  }
  .bin-list { flex: 1; overflow-y: auto; padding: 10px; display: flex; flex-direction: column; gap: 8px; }
  .media-item {
    padding: 10px 12px; border-radius: 10px; background: var(--panel2);
    border: 1px solid var(--border); cursor: pointer; transition: border-color 0.15s, background 0.15s;
  }
  .media-item:hover { background: var(--hover); }
  .media-item.active { border-color: var(--teal); background: rgba(45,212,191,0.1); }
  .media-name { font-size: 12.5px; font-weight: 700; word-break: break-all; }
  .media-meta { font-size: 11px; color: var(--muted); margin-top: 4px; display: flex; justify-content: space-between; }

  .preset-grid { padding: 10px; border-top: 1px solid var(--border); display: grid; grid-template-columns: 1fr 1fr; gap: 6px; }
  .preset-chip {
    padding: 7px 8px; border-radius: 8px; font-size: 11px; font-weight: 700; text-align: center;
    background: var(--panel2); border: 1px solid var(--border); color: var(--text); cursor: pointer;
  }
  .preset-chip:hover { border-color: var(--amber); color: var(--amber); }

  /* Center Program Monitor */
  .monitor {
    grid-row: 1 / 2; grid-column: 2 / 3; background: #040807;
    display: flex; flex-direction: column; align-items: center; justify-content: center;
    padding: 14px 20px; gap: 10px; position: relative; overflow: hidden;
  }
  .stage-wrap {
    position: relative; width: 100%; max-width: 880px; aspect-ratio: 16 / 9;
    background: #000; border-radius: 12px; overflow: hidden;
    border: 1px solid var(--border-strong); box-shadow: 0 24px 60px rgba(0,0,0,0.7);
  }
  .video-box { width: 100%; height: 100%; overflow: hidden; position: relative; }
  video { width: 100%; height: 100%; object-fit: contain; display: block; transform-origin: center center; }
  .vignette-layer {
    position: absolute; inset: 0; pointer-events: none;
    background: radial-gradient(circle, transparent 48%, rgba(0,0,0,0.92) 100%); opacity: 0;
  }
  .safe-grid {
    position: absolute; inset: 0; pointer-events: none; display: none;
    background-image: linear-gradient(to right, rgba(45,212,191,0.22) 1px, transparent 1px),
                      linear-gradient(to bottom, rgba(45,212,191,0.22) 1px, transparent 1px);
    background-size: 33.333% 33.333%;
  }
  .title-overlay {
    position: absolute; pointer-events: none; padding: 10px 18px; border-radius: 10px;
    background: rgba(7, 19, 17, 0.78); border: 1px solid rgba(45,212,191,0.45);
    backdrop-filter: blur(10px); display: none; max-width: 75%;
  }
  .title-overlay .t-head { font-weight: 800; font-size: 20px; }
  .title-overlay .t-sub { font-size: 13px; color: var(--teal); margin-top: 2px; font-weight: 600; }

  .transport-bar {
    width: 100%; max-width: 880px; display: flex; align-items: center; justify-content: space-between;
    background: var(--panel); border: 1px solid var(--border); border-radius: 10px; padding: 7px 12px; gap: 10px;
  }
  .tc { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 13px; font-weight: 700; color: var(--teal); }

  /* Right Inspector */
  .inspector {
    grid-row: 1 / 3; grid-column: 3 / 4; background: var(--panel);
    border-left: 1px solid var(--border); display: flex; flex-direction: column; overflow: hidden;
  }
  .tabs { display: grid; grid-template-columns: repeat(4, 1fr); border-bottom: 1px solid var(--border); background: #0b1211; }
  .tab {
    padding: 11px 4px; font-size: 11px; font-weight: 700; text-align: center;
    color: var(--muted); cursor: pointer; border-bottom: 2px solid transparent;
  }
  .tab.active { color: var(--teal); border-bottom-color: var(--teal); background: rgba(45,212,191,0.06); }
  .tab-body { flex: 1; overflow-y: auto; padding: 14px; display: flex; flex-direction: column; gap: 14px; }
  .group { background: var(--panel2); border: 1px solid var(--border); border-radius: 12px; padding: 12px; display: flex; flex-direction: column; gap: 11px; }
  .s-row { display: flex; flex-direction: column; gap: 4px; }
  .s-head { display: flex; justify-content: space-between; font-size: 11.5px; font-weight: 600; color: var(--muted); }
  .s-head span:last-child { color: var(--text); font-family: ui-monospace, monospace; }
  input[type="range"] { width: 100%; accent-color: var(--teal); cursor: pointer; }
  input[type="text"], select {
    width: 100%; padding: 8px 10px; border-radius: 8px; background: #080d0c;
    border: 1px solid var(--border); color: var(--text); font-size: 12.5px;
  }

  /* Bottom Multi-Track Timeline */
  .timeline {
    grid-row: 2 / 3; grid-column: 1 / 3; background: #0a100f;
    border-top: 1px solid var(--border); display: flex; flex-direction: column; padding: 10px 16px; gap: 8px;
  }
  .ruler { display: flex; justify-content: space-between; font-size: 10px; color: var(--muted); font-family: ui-monospace, monospace; padding: 0 2px; }
  .tracks { flex: 1; display: flex; flex-direction: column; gap: 6px; position: relative; }
  .track {
    flex: 1; background: #101a18; border: 1px solid var(--border); border-radius: 8px;
    display: flex; align-items: center; padding: 0 10px; position: relative; overflow: hidden;
  }
  .track-label { font-size: 10px; font-weight: 800; color: var(--muted); width: 44px; flex-shrink: 0; }
  .clip-bar {
    flex: 1; height: 28px; border-radius: 6px; position: relative; overflow: hidden;
    display: flex; align-items: center; padding: 0 10px; font-size: 11px; font-weight: 700;
  }
  .clip-v1 { background: rgba(45, 212, 191, 0.22); border: 1px solid rgba(45, 212, 191, 0.55); color: #bff6ed; }
  .clip-t1 { background: rgba(245, 166, 35, 0.2); border: 1px solid rgba(245, 166, 35, 0.55); color: #fde1ad; }
  .clip-a1 { background: rgba(96, 165, 250, 0.2); border: 1px solid rgba(96, 165, 250, 0.5); color: #cbe2ff; }
  .trim-mask-left, .trim-mask-right {
    position: absolute; top: 0; bottom: 0; background: rgba(0,0,0,0.65); pointer-events: none;
  }
  .trim-mask-left { left: 0; }
  .trim-mask-right { right: 0; }
  .playhead {
    position: absolute; top: 0; bottom: 0; left: 44px; width: 2px; background: var(--red); pointer-events: none; z-index: 5;
  }
  .scrubber { width: 100%; accent-color: var(--red); height: 6px; }
</style>
</head>
<body>
<header>
  <div class="brand">
    <div class="logo-dot"></div>
    <span>VOXERA STUDIO PRO</span>
    <span class="badge" id="specBadge">1080p • 30fps • H.264</span>
  </div>
  <div class="header-actions">
    <span id="statusText" style="font-size:12px; color:var(--teal); margin-right:8px;">Ready</span>
    <a id="downloadLink" class="btn btn-primary" style="display:none; text-decoration:none;" download>Download Export</a>
    <button class="btn btn-ghost" onclick="toggleGrid()" id="gridBtn">Safe Grid</button>
    <button class="btn btn-ghost" onclick="toggleBypass()" id="bypassBtn">Compare Original</button>
    <button class="btn btn-ghost" onclick="resetAll()">Reset (R)</button>
    <button class="btn btn-amber" id="exportBtn" onclick="exportVideo()">Export Final MP4</button>
  </div>
</header>

<div class="workspace">
  <!-- Media Bin -->
  <aside class="media-bin">
    <div class="pane-head"><span>Media Bin</span><span id="clipCount">0 clips</span></div>
    <div class="bin-list" id="mediaList"></div>
    <div class="pane-head"><span>Color Presets</span></div>
    <div class="preset-grid">
      <div class="preset-chip" onclick="applyPreset('clean')">Studio Clean</div>
      <div class="preset-chip" onclick="applyPreset('cinema')">Teal & Amber</div>
      <div class="preset-chip" onclick="applyPreset('crisp')">High-Key Crisp</div>
      <div class="preset-chip" onclick="applyPreset('bw')">Editorial B&W</div>
    </div>
  </aside>

  <!-- Program Monitor -->
  <main class="monitor">
    <div class="stage-wrap">
      <div class="video-box" id="videoBox">
        <video id="player" playsinline></video>
        <div class="vignette-layer" id="vigLayer"></div>
        <div class="safe-grid" id="safeGrid"></div>
        <div class="title-overlay" id="titleOverlay">
          <div class="t-head" id="tHead"></div>
          <div class="t-sub" id="tSub"></div>
        </div>
      </div>
    </div>
    <div class="transport-bar">
      <div style="display:flex; gap:6px;">
        <button class="btn btn-primary" onclick="togglePlay()" id="playBtn">Play (Space)</button>
        <button class="btn btn-ghost" onclick="stepTime(-1)">-1s</button>
        <button class="btn btn-ghost" onclick="stepTime(1)">+1s</button>
        <button class="btn btn-ghost" onclick="toggleLoop()" id="loopBtn">Loop: Off</button>
      </div>
      <div class="tc" id="timecode">00:00.0 / 00:00.0</div>
    </div>
  </main>

  <!-- Right Inspector -->
  <aside class="inspector">
    <div class="tabs">
      <div class="tab active" onclick="switchTab('color', this)">Color</div>
      <div class="tab" onclick="switchTab('motion', this)">Motion</div>
      <div class="tab" onclick="switchTab('titles', this)">Titles</div>
      <div class="tab" onclick="switchTab('audio', this)">Audio</div>
    </div>
    <div class="tab-body">
      <div id="tab-color" class="group">
        <div class="s-row"><div class="s-head"><span>Brightness</span><span id="v_bright">0.00</span></div><input type="range" id="bright" min="-0.3" max="0.3" step="0.02" value="0" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Contrast</span><span id="v_contrast">1.00</span></div><input type="range" id="contrast" min="0.5" max="1.8" step="0.05" value="1" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Saturation</span><span id="v_sat">1.00</span></div><input type="range" id="sat" min="0" max="2.2" step="0.05" value="1" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Hue Shift (deg)</span><span id="v_hue">0°</span></div><input type="range" id="hue" min="-45" max="45" step="1" value="0" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Vignette</span><span id="v_vig">0.00</span></div><input type="range" id="vig" min="0" max="0.9" step="0.05" value="0" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Sharpness (Export)</span><span id="v_sharp">0.0</span></div><input type="range" id="sharp" min="0" max="2.0" step="0.2" value="0" oninput="updateFX()"></div>
      </div>

      <div id="tab-motion" class="group" style="display:none;">
        <div class="s-row"><div class="s-head"><span>Zoom / Scale</span><span id="v_zoom">1.00x</span></div><input type="range" id="zoom" min="1.0" max="1.5" step="0.02" value="1" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Trim Start (In)</span><span id="v_trimIn">0.0s</span></div><input type="range" id="trimIn" min="0" max="20" step="0.5" value="0" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Trim End (Out, 0=Full)</span><span id="v_trimOut">0.0s</span></div><input type="range" id="trimOut" min="0" max="30" step="0.5" value="0" oninput="updateFX()"></div>
      </div>

      <div id="tab-titles" class="group" style="display:none;">
        <div class="s-row"><div class="s-head"><span>Lower-Third Headline</span></div><input type="text" id="txtHead" placeholder="e.g. VOXERA — India Runs on Voice" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Subtitle</span></div><input type="text" id="txtSub" placeholder="e.g. 22 Languages • 86 Dialects" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Position</span></div>
          <select id="txtPos" onchange="updateFX()">
            <option value="bl">Bottom Left</option>
            <option value="bc">Bottom Center</option>
            <option value="tl">Top Left</option>
          </select>
        </div>
      </div>

      <div id="tab-audio" class="group" style="display:none;">
        <div class="s-row"><div class="s-head"><span>Playback Speed</span><span id="v_speed">1.00x</span></div><input type="range" id="speed" min="0.5" max="1.75" step="0.05" value="1" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Master Volume</span><span id="v_vol">100%</span></div><input type="range" id="vol" min="0" max="1.5" step="0.05" value="1" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Audio Fade In</span><span id="v_fadeIn">0.0s</span></div><input type="range" id="fadeIn" min="0" max="3.0" step="0.2" value="0" oninput="updateFX()"></div>
        <div class="s-row"><div class="s-head"><span>Audio Fade Out</span><span id="v_fadeOut">0.0s</span></div><input type="range" id="fadeOut" min="0" max="3.0" step="0.2" value="0" oninput="updateFX()"></div>
      </div>
    </div>
  </aside>

  <!-- Multi-Track Timeline -->
  <section class="timeline">
    <div style="display:flex; align-items:center; gap:10px;">
      <span style="font-size:10px; font-weight:800; color:var(--muted); width:44px;">SCRUB</span>
      <input type="range" class="scrubber" id="scrubber" min="0" max="100" step="0.1" value="0" oninput="scrubTo(this.value)">
    </div>
    <div class="tracks">
      <div class="track">
        <div class="track-label">V1</div>
        <div class="clip-bar clip-v1">
          <span id="v1Label">No clip loaded</span>
          <div class="trim-mask-left" id="maskL"></div>
          <div class="trim-mask-right" id="maskR"></div>
        </div>
      </div>
      <div class="track">
        <div class="track-label">T1</div>
        <div class="clip-bar clip-t1" id="t1Label">Title Overlay: Off</div>
      </div>
      <div class="track">
        <div class="track-label">A1</div>
        <div class="clip-bar clip-a1" id="a1Label">Master Stereo Audio (192 kbps AAC)</div>
      </div>
    </div>
  </section>
</div>

<script>
const player = document.getElementById('player');
const vigLayer = document.getElementById('vigLayer');
const safeGrid = document.getElementById('safeGrid');
const titleOverlay = document.getElementById('titleOverlay');
const statusText = document.getElementById('statusText');
let currentFile = '';
let bypass = false;
let showGrid = false;

async function refreshLibrary(selectName) {
  const res = await fetch('/api/videos');
  const items = await res.json();
  document.getElementById('clipCount').textContent = `${items.length} clips`;
  const list = document.getElementById('mediaList');
  list.innerHTML = items.map(it => `
    <div class="media-item ${it.name === (selectName || currentFile) ? 'active' : ''}" onclick="loadVideo('${it.name}')">
      <div class="media-name">${it.name}</div>
      <div class="media-meta"><span>${it.size_mb} MB</span><span>${it.duration}s</span></div>
    </div>
  `).join('');
  if (!currentFile && items.length) loadVideo(items[0].name);
  else if (selectName) loadVideo(selectName);
}

function loadVideo(name) {
  currentFile = name;
  player.src = '/videos/' + encodeURIComponent(name);
  player.load();
  document.getElementById('v1Label').textContent = name;
  statusText.textContent = 'Loaded ' + name;
  document.querySelectorAll('.media-item').forEach(el => {
    el.classList.toggle('active', el.querySelector('.media-name').textContent === name);
  });
}

function togglePlay() {
  if (player.paused) { player.play(); document.getElementById('playBtn').textContent = 'Pause (Space)'; }
  else { player.pause(); document.getElementById('playBtn').textContent = 'Play (Space)'; }
}
function stepTime(delta) { player.currentTime = Math.max(0, Math.min(player.duration || 0, player.currentTime + delta)); }
function toggleLoop() { player.loop = !player.loop; document.getElementById('loopBtn').textContent = 'Loop: ' + (player.loop ? 'On' : 'Off'); }
function toggleGrid() { showGrid = !showGrid; safeGrid.style.display = showGrid ? 'block' : 'none'; document.getElementById('gridBtn').classList.toggle('active', showGrid); }
function toggleBypass() { bypass = !bypass; document.getElementById('bypassBtn').classList.toggle('active', bypass); updateFX(); }

function scrubTo(pct) {
  if (!player.duration) return;
  player.currentTime = (parseFloat(pct) / 100) * player.duration;
}

player.addEventListener('timeupdate', () => {
  const d = player.duration || 0;
  const c = player.currentTime || 0;
  document.getElementById('timecode').textContent = `${fmt(c)} / ${fmt(d)}`;
  if (d > 0) document.getElementById('scrubber').value = (c / d) * 100;
});
function fmt(s) {
  const m = Math.floor(s / 60);
  const rem = (s % 60).toFixed(1).padStart(4, '0');
  return `${String(m).padStart(2, '0')}:${rem}`;
}

function switchTab(id, el) {
  document.querySelectorAll('.tab').forEach(t => t.classList.remove('active'));
  el.classList.add('active');
  ['color', 'motion', 'titles', 'audio'].forEach(k => {
    document.getElementById('tab-' + k).style.display = k === id ? 'flex' : 'none';
  });
}

function applyPreset(name) {
  resetAll(false);
  if (name === 'cinema') { document.getElementById('contrast').value = 1.15; document.getElementById('sat').value = 1.2; document.getElementById('vig').value = 0.35; }
  if (name === 'crisp') { document.getElementById('bright').value = 0.06; document.getElementById('contrast').value = 1.1; document.getElementById('sat').value = 1.15; }
  if (name === 'bw') { document.getElementById('sat').value = 0; document.getElementById('contrast').value = 1.25; }
  updateFX();
}

function updateFX() {
  const b = parseFloat(document.getElementById('bright').value);
  const c = parseFloat(document.getElementById('contrast').value);
  const s = parseFloat(document.getElementById('sat').value);
  const h = parseFloat(document.getElementById('hue').value);
  const v = parseFloat(document.getElementById('vig').value);
  const sh = parseFloat(document.getElementById('sharp').value);
  const z = parseFloat(document.getElementById('zoom').value);
  const tIn = parseFloat(document.getElementById('trimIn').value);
  const tOut = parseFloat(document.getElementById('trimOut').value);
  const spd = parseFloat(document.getElementById('speed').value);
  const vol = parseFloat(document.getElementById('vol').value);
  const fIn = parseFloat(document.getElementById('fadeIn').value);
  const fOut = parseFloat(document.getElementById('fadeOut').value);
  const th = document.getElementById('txtHead').value.trim();
  const ts = document.getElementById('txtSub').value.trim();
  const tp = document.getElementById('txtPos').value;

  document.getElementById('v_bright').textContent = b.toFixed(2);
  document.getElementById('v_contrast').textContent = c.toFixed(2);
  document.getElementById('v_sat').textContent = s.toFixed(2);
  document.getElementById('v_hue').textContent = h + '°';
  document.getElementById('v_vig').textContent = v.toFixed(2);
  document.getElementById('v_sharp').textContent = sh.toFixed(1);
  document.getElementById('v_zoom').textContent = z.toFixed(2) + 'x';
  document.getElementById('v_trimIn').textContent = tIn.toFixed(1) + 's';
  document.getElementById('v_trimOut').textContent = tOut.toFixed(1) + 's';
  document.getElementById('v_speed').textContent = spd.toFixed(2) + 'x';
  document.getElementById('v_vol').textContent = Math.round(vol * 100) + '%';
  document.getElementById('v_fadeIn').textContent = fIn.toFixed(1) + 's';
  document.getElementById('v_fadeOut').textContent = fOut.toFixed(1) + 's';

  if (bypass) {
    player.style.filter = 'none';
    player.style.transform = 'scale(1)';
    vigLayer.style.opacity = 0;
  } else {
    player.style.filter = `brightness(${1 + b}) contrast(${c}) saturate(${s}) hue-rotate(${h}deg)`;
    player.style.transform = `scale(${z})`;
    vigLayer.style.opacity = v;
  }
  player.playbackRate = spd;
  player.volume = Math.min(1, vol);

  const dur = player.duration || 24;
  document.getElementById('maskL').style.width = Math.min(80, (tIn / dur) * 100) + '%';
  document.getElementById('maskR').style.width = (tOut > tIn && tOut < dur) ? Math.max(0, ((dur - tOut) / dur) * 100) + '%' : '0%';

  if (th || ts) {
    titleOverlay.style.display = 'block';
    document.getElementById('tHead').textContent = th;
    document.getElementById('tSub').textContent = ts;
    titleOverlay.style.left = tp === 'bc' ? '50%' : '28px';
    titleOverlay.style.transform = tp === 'bc' ? 'translateX(-50%)' : 'none';
    titleOverlay.style.bottom = tp === 'tl' ? 'auto' : '28px';
    titleOverlay.style.top = tp === 'tl' ? '28px' : 'auto';
    document.getElementById('t1Label').textContent = 'Title: ' + (th || ts);
  } else {
    titleOverlay.style.display = 'none';
    document.getElementById('t1Label').textContent = 'Title Overlay: Off';
  }
}

function resetAll(doRefresh = true) {
  ['bright', 'hue', 'vig', 'sharp', 'trimIn', 'trimOut', 'fadeIn', 'fadeOut'].forEach(id => document.getElementById(id).value = 0);
  ['contrast', 'sat', 'zoom', 'speed', 'vol'].forEach(id => document.getElementById(id).value = 1);
  document.getElementById('txtHead').value = '';
  document.getElementById('txtSub').value = '';
  if (doRefresh) updateFX();
}

async function exportVideo() {
  const btn = document.getElementById('exportBtn');
  btn.disabled = true;
  statusText.textContent = 'Rendering export via FFmpeg...';
  const payload = {
    source: currentFile,
    brightness: parseFloat(document.getElementById('bright').value),
    contrast: parseFloat(document.getElementById('contrast').value),
    saturation: parseFloat(document.getElementById('sat').value),
    hue: parseFloat(document.getElementById('hue').value),
    vignette: parseFloat(document.getElementById('vig').value),
    sharpness: parseFloat(document.getElementById('sharp').value),
    zoom: parseFloat(document.getElementById('zoom').value),
    trim_in: parseFloat(document.getElementById('trimIn').value),
    trim_out: parseFloat(document.getElementById('trimOut').value),
    speed: parseFloat(document.getElementById('speed').value),
    volume: parseFloat(document.getElementById('vol').value),
    fade_in: parseFloat(document.getElementById('fadeIn').value),
    fade_out: parseFloat(document.getElementById('fadeOut').value),
    text_head: document.getElementById('txtHead').value.trim(),
    text_sub: document.getElementById('txtSub').value.trim(),
    text_pos: document.getElementById('txtPos').value,
  };
  try {
    const res = await fetch('/api/export', { method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(payload) });
    const data = await res.json();
    if (data.ok) {
      statusText.textContent = 'Exported: ' + data.output;
      const dl = document.getElementById('downloadLink');
      dl.href = '/videos/' + encodeURIComponent(data.output);
      dl.download = data.output;
      dl.style.display = 'inline-flex';
      await refreshLibrary(data.output);
    } else {
      statusText.textContent = 'Error: ' + data.error;
    }
  } catch (e) {
    statusText.textContent = 'Export failed: ' + e;
  } finally {
    btn.disabled = false;
  }
}

document.addEventListener('keydown', e => {
  if (['INPUT', 'SELECT'].includes(document.activeElement.tagName)) return;
  if (e.code === 'Space') { e.preventDefault(); togglePlay(); }
  else if (e.code === 'ArrowLeft') stepTime(-1);
  else if (e.code === 'ArrowRight') stepTime(1);
  else if (e.key === 'r' || e.key === 'R') resetAll();
});

refreshLibrary();
</script>
</body>
</html>
"""


def probe_duration(path: str) -> str:
    try:
        out = subprocess.check_output(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", path],
            text=True,
        ).strip()
        return f"{float(out):.1f}"
    except Exception:
        return "?"


class StudioHandler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/":
            body = HTML_UI.encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif parsed.path == "/api/videos":
            items = []
            for f in sorted(
                [x for x in os.listdir(VIDEO_DIR) if x.endswith(".mp4")],
                key=lambda x: os.path.getmtime(os.path.join(VIDEO_DIR, x)),
                reverse=True,
            ):
                p = os.path.join(VIDEO_DIR, f)
                if os.path.getsize(p) < 50000:
                    continue
                with open(p, "rb") as fp:
                    if b"moov" not in fp.read(65536):
                        continue
                items.append({
                    "name": f,
                    "size_mb": f"{os.path.getsize(p) / (1024 * 1024):.1f}",
                    "duration": probe_duration(p),
                })
            body = json.dumps(items).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(body)
        elif parsed.path.startswith("/videos/"):
            fname = os.path.basename(urllib.parse.unquote(parsed.path[8:]))
            fpath = os.path.join(VIDEO_DIR, fname)
            if not os.path.exists(fpath):
                self.send_error(404)
                return
            size = os.path.getsize(fpath)
            range_hdr = self.headers.get("Range")
            if range_hdr and range_hdr.startswith("bytes="):
                parts = range_hdr[6:].split("-")
                start = int(parts[0]) if parts[0] else 0
                end = int(parts[1]) if len(parts) > 1 and parts[1] else size - 1
                end = min(end, size - 1)
                length = end - start + 1
                with open(fpath, "rb") as fp:
                    fp.seek(start)
                    data = fp.read(length)
                self.send_response(206)
                self.send_header("Content-Type", "video/mp4")
                self.send_header("Accept-Ranges", "bytes")
                self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
                self.send_header("Content-Length", str(length))
                self.end_headers()
                self.wfile.write(data)
            else:
                with open(fpath, "rb") as fp:
                    data = fp.read()
                self.send_response(200)
                self.send_header("Content-Type", "video/mp4")
                self.send_header("Accept-Ranges", "bytes")
                self.send_header("Content-Length", str(size))
                self.end_headers()
                self.wfile.write(data)
        else:
            self.send_error(404)

    def do_POST(self):
        if self.path != "/api/export":
            self.send_error(404)
            return
        length = int(self.headers.get("Content-Length", "0"))
        payload = json.loads(self.rfile.read(length).decode("utf-8"))
        src_name = os.path.basename(payload["source"])
        src_path = os.path.join(VIDEO_DIR, src_name)
        base, _ = os.path.splitext(src_name)
        out_name = f"{base}_edited.mp4"
        out_path = os.path.join(VIDEO_DIR, out_name)

        vf = [f"eq=brightness={payload['brightness']}:contrast={payload['contrast']}:saturation={payload['saturation']}"]
        if abs(float(payload.get("hue", 0))) > 0.5:
            vf.append(f"hue=h={float(payload['hue']):.1f}")
        if float(payload.get("vignette", 0)) > 0.01:
            vf.append(f"vignette=angle={1.57 * float(payload['vignette']):.2f}")
        if float(payload.get("sharpness", 0)) > 0.05:
            vf.append(f"unsharp=5:5:{float(payload['sharpness']):.2f}:5:5:0.0")
        zoom = float(payload.get("zoom", 1.0))
        if zoom > 1.01:
            vf.append(f"scale=iw*{zoom:.3f}:ih*{zoom:.3f},crop=1920:1080")
        spd = float(payload.get("speed", 1.0))
        if abs(spd - 1.0) > 0.01:
            vf.append(f"setpts={1.0/spd:.4f}*PTS")
        th = (payload.get("text_head") or "").replace("'", "\\'").replace(":", "\\:")
        ts = (payload.get("text_sub") or "").replace("'", "\\'").replace(":", "\\:")
        txt = f"{th} — {ts}" if (th and ts) else (th or ts)
        if txt:
            pos = payload.get("text_pos", "bl")
            x_expr = "(w-text_w)/2" if pos == "bc" else "48"
            y_expr = "48" if pos == "tl" else "h-92"
            vf.append(f"drawtext=text='{txt}':fontcolor=white:fontsize=34:x={x_expr}:y={y_expr}:box=1:boxcolor=0x080d0c@0.78:boxborderw=14")

        af = []
        if abs(spd - 1.0) > 0.01:
            af.append(f"atempo={spd:.3f}")
        vol = float(payload.get("volume", 1.0))
        if abs(vol - 1.0) > 0.01:
            af.append(f"volume={vol:.2f}")
        if float(payload.get("fade_in", 0)) > 0.05:
            af.append(f"afade=t=in:st=0:d={float(payload['fade_in']):.2f}")

        cmd = ["ffmpeg", "-y"]
        if float(payload.get("trim_in", 0)) > 0:
            cmd.extend(["-ss", str(payload["trim_in"])])
        if float(payload.get("trim_out", 0)) > float(payload.get("trim_in", 0)):
            cmd.extend(["-to", str(payload["trim_out"])])
        cmd.extend(["-i", src_path, "-vf", ",".join(vf)])
        if af:
            cmd.extend(["-af", ",".join(af)])
        cmd.extend(["-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "fast", "-crf", "18", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out_path])

        try:
            subprocess.run(cmd, check=True, capture_output=True)
            body = json.dumps({"ok": True, "output": out_name}).encode("utf-8")
            self.send_response(200)
        except subprocess.CalledProcessError as exc:
            body = json.dumps({"ok": False, "error": exc.stderr.decode("utf-8", errors="ignore")[-300:]}).encode("utf-8")
            self.send_response(500)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    print(f"VOXERA Studio Pro running at http://127.0.0.1:{PORT}/")
    http.server.ThreadingHTTPServer(("127.0.0.1", PORT), StudioHandler).serve_forever()
