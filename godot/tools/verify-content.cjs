#!/usr/bin/env node
'use strict';
// 雾灯町 · 第十三次钟声 —— 不依赖引擎的内容校验。
// 用法：node godot/tools/verify-content.cjs
// 覆盖：world.json 结构、地图网格、地面/物件/CG 素材引用、资源 .import 完整性、
//       脚本里的字面量 res:// 路径。任何 FAIL 以非 0 退出码结束。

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
    const ground = 'content/' + zone + '-ground.png';
    if (!has(ground)) fail(where + ' 缺少地面图 ' + ground);

    const arts = new Set();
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
  if (!main || !has(main[1])) fail('project.godot 的 main_scene 不存在');
  ok('project.godot：引擎 ' + (features ? features[1] : '?') + '，主场景 ' + (main ? main[1] : '?'));
  if (!/renderer\/rendering_method="gl_compatibility"/.test(projectText)) {
    warn('渲染器不是 gl_compatibility，与文档记录的基线不一致');
  }
}

const world = readWorld();
if (world) {
  checkMaps(world);
  checkStory(world);
  checkProject();
  checkScriptAssets();
  checkImportFiles();
}

console.log('');
if (failures) {
  console.log('结果：' + failures + ' 项失败、' + warnings + ' 项警告');
  process.exit(1);
}
console.log('结果：全部通过（' + warnings + ' 项警告）');
