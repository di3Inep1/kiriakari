#!/usr/bin/env node
'use strict';
/**
 * Kiriakari Pixel Map Pipeline — Import Generator, Safe Asset Pruner & Full Content + BFS Verifier.
 * Usage:
 *   node .agents/skills/kiriakari-pixel-map-pipeline/scripts/wire-and-verify.cjs [--gen-imports] [--prune-prefix <prefix> ...]
 */
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { spawnSync } = require('node:child_process');

const repoRoot = path.resolve(__dirname, '..', '..', '..', '..');
const godotDir = path.join(repoRoot, 'godot');
const contentDir = path.join(godotDir, 'content');
const scriptsDir = path.join(godotDir, 'scripts');
const worldPath = path.join(contentDir, 'world.json');

const args = process.argv.slice(2);
const genImports = args.includes('--gen-imports');
const prunePrefixes = [];
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--prune-prefix' && args[i + 1]) prunePrefixes.push(args[++i]);
}

function makeTextureImport(filename) {
  const hash = crypto.createHash('md5').update('res://content/' + filename).digest('hex');
  const uid = 'uid://kp' + hash.slice(0, 12);
  return `[remap]

importer="texture"
type="CompressedTexture2D"
uid="${uid}"
path="res://.godot/imported/${filename}-${hash}.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://content/${filename}"
dest_files=["res://.godot/imported/${filename}-${hash}.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
`;
}

const world = JSON.parse(fs.readFileSync(worldPath, 'utf8'));

// 1. Optional: generate missing Godot 4.7 .import files for PNGs in godot/content/
if (genImports) {
  let created = 0;
  for (const fn of fs.readdirSync(contentDir)) {
    if (!fn.endsWith('.png')) continue;
    const imp = path.join(contentDir, fn + '.import');
    if (!fs.existsSync(imp)) {
      fs.writeFileSync(imp, makeTextureImport(fn), 'utf8');
      created++;
    }
  }
  console.log(`[imports] Created ${created} missing .import file(s).`);
}

// 2. Optional: safely prune unreferenced PNGs matching --prune-prefix (checking BOTH world.json AND scripts/*.gd!)
if (prunePrefixes.length > 0) {
  const used = new Set();
  for (const [zid, zm] of Object.entries(world.maps || {})) {
    used.add(zid + '-ground.png');
    for (const list of [zm.scenery || [], zm.buildings || [], zm.props || []]) {
      for (const a of list) {
        if (a && a.art) used.add(a.art + '.png');
        if (a && a.variant) used.add(a.variant + '.png');
      }
    }
  }
  for (const sf of fs.readdirSync(scriptsDir)) {
    if (!sf.endsWith('.gd')) continue;
    const src = fs.readFileSync(path.join(scriptsDir, sf), 'utf8');
    for (const m of src.matchAll(/content\/([A-Za-z0-9._-]+\.png)/g)) used.add(m[1]);
  }
  const removed = [];
  for (const fn of fs.readdirSync(contentDir)) {
    if (!fn.endsWith('.png')) continue;
    if (!prunePrefixes.some((p) => fn.startsWith(p))) continue;
    if (!used.has(fn)) {
      fs.unlinkSync(path.join(contentDir, fn));
      const imp = path.join(contentDir, fn + '.import');
      if (fs.existsSync(imp)) fs.unlinkSync(imp);
      removed.push(fn);
    }
  }
  console.log(`[prune] Safely removed ${removed.length} unreferenced PNG(s): ${removed.join(', ') || 'none'}`);
}

// 3. Run godot/tools/verify-content.cjs
console.log('\n=== Running godot/tools/verify-content.cjs ===');
const vc = spawnSync(process.execPath, [path.join(godotDir, 'tools', 'verify-content.cjs')], { stdio: 'inherit' });
if (vc.status !== 0) process.exit(vc.status || 1);

// 4. Full multi-era BFS reachability verification (phase + era-gate aware!)
console.log('\n=== Running multi-era BFS reachability check ===');
const dirs = [[0, 1], [-1, 0], [1, 0], [0, -1]];
const allEras = ['present', '0716', '0715'];
let checked = 0;
let failed = 0;
for (const [zid, zone] of Object.entries(world.story.zones || {})) {
  const m = world.maps[zid];
  const [sx, sy] = m.spawn;
  const runBfs = (era) => {
    const phase = era === 'present' ? 'present' : 'echo';
    const blocked = new Set();
    for (const g of m.gates || []) {
      if (!g) continue;
      const hit = g.eras ? g.eras.includes(era) : (g.phase ? g.phase === phase : false);
      if (hit) {
        for (const [gx, gy] of g.cells || []) blocked.add(`${gx},${gy}`);
      }
    }
    const open = (x, y) => x >= 0 && x < m.width && y >= 0 && y < m.height && !m.solids[y * m.width + x] && !blocked.has(`${x},${y}`);
    const dist = new Map();
    if (!open(sx, sy)) return { open, dist };
    const q = [[sx, sy]];
    dist.set(`${sx},${sy}`, 0);
    while (q.length) {
      const [x, y] = q.shift();
      for (const [dx, dy] of dirs) {
        const nx = x + dx, ny = y + dy, k = `${nx},${ny}`;
        if (open(nx, ny) && !dist.has(k)) {
          dist.set(k, dist.get(`${x},${y}`) + 1);
          q.push([nx, ny]);
        }
      }
    }
    return { open, dist };
  };
  const bfs = Object.fromEntries(allEras.map(e => [e, runBfs(e)]));
  if (allEras.some(e => !bfs[e].dist.size)) {
    console.error('FAIL spawn blocked:', zid, m.spawn);
    failed++;
    continue;
  }
  const canReach = (obj, era) => {
    const { open, dist } = bfs[era];
    for (const [cx, cy] of obj.cells || []) {
      if (open(cx, cy) && dist.has(`${cx},${cy}`)) return true;
      for (const [dx, dy] of dirs) {
        if (dist.has(`${cx + dx},${cy + dy}`)) return true;
      }
    }
    return false;
  };
  for (const obj of zone.objects || []) {
    checked++;
    const erasToCheck = obj.eras ? obj.eras : (obj.phase === 'present' ? ['present'] : (obj.phase === 'echo' ? ['0716', '0715'] : allEras));
    const ok = erasToCheck.some(e => canReach(obj, e));
    if (!ok) {
      console.error('FAIL unreachable:', zid, erasToCheck.join(','), obj.id, obj.cells);
      failed++;
    }
  }
}
console.log(`BFS reachability: ${checked} checked, ${failed} failed`);
if (failed > 0) process.exit(1);

