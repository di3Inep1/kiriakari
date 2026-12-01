#!/usr/bin/env node
'use strict';
// 雾灯町 · 第十三次钟声 —— 不依赖引擎的内容校验。
// 用法：node godot/tools/verify-content.cjs
// 覆盖：world.json 结构、地图网格、地面/物件/CG 素材引用、资源 .import 完整性、
//       未使用素材告警、脚本字面量 res:// 路径、导出预设版本一致、内置字库字形覆盖。
//       任何 FAIL 以非 0 退出码结束。

const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const contentDir = path.join(root, 'content');
let failures = 0;
let warnings = 0;

const fail = (message) => { failures += 1; console.log('FAIL ' + message); };
const warn = (message) => { warnings += 1; console.log('WARN ' + message); };
const ok = (message) => console.log('ok   ' + message);

const local = (rel) => path.join(root, rel.replace(/^res:\/\//, ''));
const has = (rel) => fs.existsSync(local(rel));

function readWorld() {
  const file = path.join(contentDir, 'world.json');
  if (!fs.existsSync(file)) { fail('缺少 content/world.json'); return null; }
  try {
    const world = JSON.parse(fs.readFileSync(file, 'utf8'));
    ok('world.json 可解析（' + (fs.statSync(file).size / 1024).toFixed(1) + ' KB）');
    return world;
  } catch (error) {
    fail('world.json 解析失败：' + error.message);
    return null;
  }
}

function requireKey(object, key, where) {
  if (!object || !(key in object)) { fail(where + ' 缺少 ' + key); return false; }
  return true;
}

function checkMaps(world) {
  const maps = world.maps;
  if (!maps || typeof maps !== 'object') { fail('world.json 缺少 maps'); return; }
  const zones = Object.keys(maps);
  ok('地图 zone 共 ' + zones.length + ' 个：' + zones.join(', '));

  for (const zone of zones) {
    const map = maps[zone];
    const where = 'maps.' + zone;
    if (!requireKey(map, 'width', where) || !requireKey(map, 'height', where) || !requireKey(map, 'solids', where)) continue;
    const width = Number(map.width);
    const height = Number(map.height);
    if (!Number.isInteger(width) || !Number.isInteger(height) || width <= 0 || height <= 0) {
      fail(where + ' 的 width/height 非法：' + map.width + 'x' + map.height);
      continue;
    }
    if (!Array.isArray(map.solids) || map.solids.length !== width * height) {
      fail(where + ' 的 solids 长度应为 ' + width * height + '，实际 ' + (Array.isArray(map.solids) ? map.solids.length : typeof map.solids));
    }
    if (!Array.isArray(map.spawn) || map.spawn.length !== 2) {
      fail(where + ' 的 spawn 应为 [x, y]');
    } else {
      const [x, y] = map.spawn.map(Number);
      if (!(x >= 0 && x < width && y >= 0 && y < height)) fail(where + ' 的 spawn 越界：' + JSON.stringify(map.spawn));
    }
    if (Array.isArray(map.water)) {
      const bad = map.water.filter((cell) => !(Number(cell) >= 0 && Number(cell) < width * height));
      if (bad.length) fail(where + ' 的 water 有 ' + bad.length + ' 个格子越界');
    }
    const arts = new Set();
    if (map.tilemap && typeof map.tilemap === 'object') {
      const sources = Array.isArray(map.tilemap.sources) ? map.tilemap.sources : [];
      if (!sources.length) fail(where + '.tilemap.sources 不能为空');
      for (const src of sources) {
        if (!src || typeof src.atlas !== 'string' || !src.atlas) {
          fail(where + '.tilemap.sources 缺少 atlas');
        } else {
          arts.add(src.atlas);
        }
      }
      if (!Array.isArray(map.tilemap.layers) || !map.tilemap.layers.length) {
        fail(where + '.tilemap.layers 不能为空');
      }
    } else {
      const ground = 'content/' + zone + '-ground.png';
      if (!has(ground)) fail(where + ' 缺少地面图 ' + ground);
    }

    for (const group of ['scenery', 'buildings', 'props']) {
      const entries = map[group];
      if (!entries) continue;
      if (!Array.isArray(entries)) { fail(where + '.' + group + ' 应为数组'); continue; }
      for (const asset of entries) {
        for (const key of ['art', 'variant']) {
          if (asset && typeof asset[key] === 'string' && asset[key]) arts.add(asset[key]);
        }
        for (const key of ['at', 'depth']) {
          if (asset && !(key in asset)) warn(where + '.' + group + ' 有一项缺少 ' + key + '（' + JSON.stringify(asset).slice(0, 80) + '）');
        }
      }
    }
    for (const art of [...arts].sort()) {
      if (!has('content/' + art + '.png')) fail(where + ' 引用不存在的物件图 content/' + art + '.png');
    }
    ok('  ' + zone + '  ' + width + 'x' + height + '，物件图 ' + arts.size + ' 张');
  }
}

function checkStory(world) {
  const story = world.story;
  if (!story || typeof story !== 'object') { fail('world.json 缺少 story'); return; }
  for (const key of ['zones', 'clues', 'memories', 'endings', 'sceneryEcho', 'characters', 'puzzleNames', 'hints']) {
    requireKey(story, key, 'story');
  }
  const zoneIds = new Set(Object.keys(story.zones || {}));
  const mapIds = new Set(Object.keys(world.maps || {}));
  for (const id of zoneIds) if (!mapIds.has(id)) fail('story.zones.' + id + ' 没有对应的 maps.' + id + ' 网格');
  for (const id of mapIds) if (!zoneIds.has(id)) fail('maps.' + id + ' 没有对应的 story.zones.' + id + ' 文案');

  const characters = new Set(Object.keys(story.characters || {}));
  const actions = new Set();
  for (const [id, zone] of Object.entries(story.zones || {})) {
    for (const link of zone.links || []) {
      if (!zoneIds.has(link)) fail('story.zones.' + id + '.links 指向不存在的 zone：' + link);
    }
    for (const object of zone.objects || []) {
      if (object.character !== undefined && !characters.has(String(object.character))
          && ![...characters].some((name) => (story.characters[name] || {}).portrait === object.character)) {
        warn('story.zones.' + id + '.' + object.id + ' 的 character=' + object.character + ' 找不到立绘索引');
      }
      if (typeof object.action === 'string' && object.action) actions.add(object.action);
    }
  }
  ok('story：' + zoneIds.size + ' 个 zone、' + characters.size + ' 个角色、' + actions.size + ' 种调查动作');

  const memories = Object.keys(story.memories || {});
  const endings = Object.keys(story.endings || {});
  ok('故事数据：回忆 ' + memories.length + ' 条、结局 ' + endings.length + ' 个');
  return actions;
}

function checkScriptAssets() {
  const scriptsDir = path.join(root, 'scripts');
  const files = fs.readdirSync(scriptsDir).filter((name) => name.endsWith('.gd'));
  const literals = new Set();
  const dynamic = new Set();
  for (const name of files) {
    const source = fs.readFileSync(path.join(scriptsDir, name), 'utf8');
    for (const match of source.matchAll(/(?:preload|load)\(\s*"(res:\/\/[^"]+)"/g)) literals.add(match[1]);
    for (const match of source.matchAll(/(?:preload|load)\(\s*"(res:\/\/[^"]*\/)"\s*\+/g)) dynamic.add(match[1] + '<动态>');
  }
  for (const target of [...literals].sort()) {
    if (!has(target)) fail('脚本引用不存在的资源：' + target);
  }
  ok('脚本字面量资源引用 ' + literals.size + ' 个，全部存在');
  for (const target of [...dynamic].sort()) {
    console.log('info 动态拼接路径（由数据保证）：' + target);
  }
}

function checkImportFiles() {
  const assets = fs.readdirSync(contentDir).filter((name) => /\.(png|wav|ttf|ogg|mp3)$/i.test(name));
  let missing = 0;
  for (const name of assets) {
    if (!fs.existsSync(path.join(contentDir, name + '.import'))) { fail('素材缺少导入文件 content/' + name + '.import'); missing += 1; }
  }
  const imports = fs.readdirSync(contentDir).filter((name) => name.endsWith('.import'));
  for (const name of imports) {
    const asset = path.join(contentDir, name.slice(0, -'.import'.length));
    if (!fs.existsSync(asset)) fail('孤儿导入文件 content/' + name + '（素材已删除）');
  }
  if (!missing) ok('content/ 下 ' + assets.length + ' 个素材的 .import 均齐全');
  if (!fs.existsSync(path.join(contentDir, 'NotoSansSC-OFL.txt'))) fail('缺少字体许可证 content/NotoSansSC-OFL.txt');
}

function checkProject() {
  const scene = path.join(root, 'main.tscn');
  if (!fs.existsSync(scene)) { fail('缺少 main.tscn'); return; }
  const text = fs.readFileSync(scene, 'utf8');
  for (const match of text.matchAll(/path="(res:\/\/[^"]+)"/g)) {
    if (!has(match[1])) fail('main.tscn 引用不存在的资源：' + match[1]);
  }
  const projectText = fs.readFileSync(path.join(root, 'project.godot'), 'utf8');
  const features = projectText.match(/config\/features=PackedStringArray\("([^"]+)"/);
  const main = projectText.match(/run\/main_scene="([^"]+)"/);
  const versionMatch = projectText.match(/config\/version="([^"]+)"/);
  if (!main || !has(main[1])) fail('project.godot 的 main_scene 不存在');
  ok('project.godot：引擎 ' + (features ? features[1] : '?') + '，版本 ' + (versionMatch ? versionMatch[1] : '?') + '，主场景 ' + (main ? main[1] : '?'));
  if (!/renderer\/rendering_method="gl_compatibility"/.test(projectText)) {
    warn('渲染器不是 gl_compatibility，与文档记录的基线不一致');
  }
  const presetsPath = path.join(root, 'export_presets.cfg');
  if (versionMatch && fs.existsSync(presetsPath)) {
    const presetsText = fs.readFileSync(presetsPath, 'utf8');
    const presetVersions = [...presetsText.matchAll(/version\/name="([^"]+)"/g)].map((m) => m[1]);
    const mismatched = presetVersions.filter((v) => v !== versionMatch[1]);
    if (mismatched.length) {
      fail('export_presets.cfg 中存在与 project.godot (' + versionMatch[1] + ') 不一致的版本号：' + [...new Set(mismatched)].join(', '));
    } else if (presetVersions.length) {
      ok('export_presets.cfg：' + presetVersions.length + ' 个导出预设版本号一致（' + versionMatch[1] + '）');
    }
  }
}

function readTtfCodepoints(ttfPath) {
  const buf = fs.readFileSync(ttfPath);
  const numTables = buf.readUInt16BE(4);
  let cmapOffset = 0;
  for (let i = 0; i < numTables; i++) {
    const off = 12 + i * 16;
    if (buf.toString('ascii', off, off + 4) === 'cmap') {
      cmapOffset = buf.readUInt32BE(off + 8);
      break;
    }
  }
  if (!cmapOffset) return null;
  const numSub = buf.readUInt16BE(cmapOffset + 2);
  const codepoints = new Set();
  for (let i = 0; i < numSub; i++) {
    const rec = cmapOffset + 4 + i * 8;
    const platform = buf.readUInt16BE(rec);
    const subOff = cmapOffset + buf.readUInt32BE(rec + 4);
    const format = buf.readUInt16BE(subOff);
    if (format === 4 && (platform === 3 || platform === 0)) {
      const segCount = buf.readUInt16BE(subOff + 6) / 2;
      const endOff = subOff + 14;
      const startOff = endOff + segCount * 2 + 2;
      const deltaOff = startOff + segCount * 2;
      const rangeOff = deltaOff + segCount * 2;
      for (let s = 0; s < segCount; s++) {
        const end = buf.readUInt16BE(endOff + s * 2);
        const start = buf.readUInt16BE(startOff + s * 2);
        if (start === 0xFFFF) break;
        const delta = buf.readInt16BE(deltaOff + s * 2);
        const ro = buf.readUInt16BE(rangeOff + s * 2);
        for (let cp = start; cp <= end; cp++) {
          let gid = 0;
          if (ro === 0) {
            gid = (cp + delta) & 0xFFFF;
          } else {
            const addr = rangeOff + s * 2 + ro + (cp - start) * 2;
            gid = buf.readUInt16BE(addr);
            if (gid !== 0) gid = (gid + delta) & 0xFFFF;
          }
          if (gid !== 0) codepoints.add(cp);
        }
      }
    } else if (format === 12 && (platform === 3 || platform === 0)) {
      const nGroups = buf.readUInt32BE(subOff + 12);
      for (let g = 0; g < nGroups; g++) {
        const go = subOff + 16 + g * 12;
        const start = buf.readUInt32BE(go);
        const end = buf.readUInt32BE(go + 4);
        for (let cp = start; cp <= end; cp++) codepoints.add(cp);
      }
    }
  }
  return codepoints;
}

function checkFontGlyphs() {
  const fontPath = path.join(contentDir, 'KiriakariUI.ttf');
  if (!fs.existsSync(fontPath)) { fail('缺少内置字体 content/KiriakariUI.ttf'); return; }
  const glyphs = readTtfCodepoints(fontPath);
  if (!glyphs || !glyphs.size) { fail('无法解析 KiriakariUI.ttf 的 cmap 字形表'); return; }
  const sources = [
    path.join(root, 'project.godot'),
    path.join(contentDir, 'world.json'),
    ...fs.readdirSync(path.join(root, 'scripts'))
      .filter((name) => name.endsWith('.gd'))
      .map((name) => path.join(root, 'scripts', name)),
  ];
  const missing = new Map();
  for (const file of sources) {
    const rel = path.relative(root, file);
    const text = fs.readFileSync(file, 'utf8');
    // Skip GDScript full-line comments when checking UI glyph coverage.
    const lines = file.endsWith('.gd')
      ? text.split(/\r?\n/).filter((line) => !line.trim().startsWith('#')).join('\n')
      : text;
    for (const ch of lines) {
      const cp = ch.codePointAt(0);
      if (cp >= 0x20 && cp !== 0x7F && !glyphs.has(cp)) {
        if (!missing.has(ch)) missing.set(ch, rel);
      }
    }
  }
  if (missing.size) {
    const preview = [...missing.entries()].slice(0, 20).map(([ch, where]) => `${ch}(${where})`).join(' ');
    fail('内置字库 KiriakariUI.ttf 缺少 ' + missing.size + ' 个字符：' + preview);
  } else {
    ok('内置字库 KiriakariUI.ttf 覆盖全部项目文案（' + glyphs.size + ' 个字形）');
  }
}

function checkUnusedAssets(world) {
  const used = new Set(['world.json', 'KiriakariUI.ttf', 'NotoSansSC-OFL.txt']);
  const proj = fs.readFileSync(path.join(root, 'project.godot'), 'utf8');
  for (const m of proj.matchAll(/res:\/\/content\/([A-Za-z0-9_.-]+)/g)) used.add(m[1]);
  for (const [zone, map] of Object.entries(world.maps || {})) {
    if (map.tilemap && Array.isArray(map.tilemap.sources)) {
      for (const src of map.tilemap.sources) {
        if (src && src.atlas) used.add(src.atlas + '.png');
      }
    } else {
      used.add(zone + '-ground.png');
    }
    for (const group of ['scenery', 'buildings', 'props']) {
      for (const asset of (map[group] || [])) {
        if (asset && asset.art) used.add(asset.art + '.png');
        if (asset && asset.variant) used.add(asset.variant + '.png');
      }
    }
  }
  for (const name of fs.readdirSync(path.join(root, 'scripts')).filter((f) => f.endsWith('.gd'))) {
    const src = fs.readFileSync(path.join(root, 'scripts', name), 'utf8');
    for (const m of src.matchAll(/res:\/\/content\/([A-Za-z0-9_.-]+)/g)) used.add(m[1]);
    for (const m of src.matchAll(/"(cg-[a-z-]+)"/g)) used.add(m[1] + '.png');
  }
  const actual = fs.readdirSync(contentDir).filter((f) => !f.endsWith('.import') && !f.endsWith('.uid'));
  const unused = actual.filter((f) => !used.has(f));
  if (unused.length) {
    warn('content/ 存在 ' + unused.length + ' 个未引用素材：' + unused.join(', '));
  } else {
    ok('content/ 下 ' + actual.length + ' 个文件均被引用（无冗余素材）');
  }
}

const world = readWorld();
if (world) {
  checkMaps(world);
  checkStory(world);
  checkProject();
  checkScriptAssets();
  checkImportFiles();
  checkFontGlyphs();
  checkUnusedAssets(world);
}

console.log('');
if (failures) {
  console.log('结果：' + failures + ' 项失败、' + warnings + ' 项警告');
  process.exit(1);
}
console.log('结果：全部通过（' + warnings + ' 项警告）');
