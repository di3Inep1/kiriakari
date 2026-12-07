const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');

const project = path.join(__dirname, '..');
const releaseTag = /^v(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)$/;
const packageName = 'com.kiriakari.thirteenthbell.mobile';

function presets(text) {
  const found = new Map();
  for (const match of text.matchAll(/^\[preset\.(\d+)(\.options)?\]\s*\n([\s\S]*?)(?=^\[|$(?![\s\S]))/gm)) {
    const preset = found.get(match[1]) || {};
    for (const row of match[3].split(/\r?\n/)) {
      const equal = row.indexOf('=');
      if (equal < 1) continue;
      const value = row.slice(equal + 1).trim();
      preset[row.slice(0, equal)] = value.replace(/^"(.*)"$/, '$1');
    }
    found.set(match[1], preset);
  }
  return [...found.values()];
}

function androidCode(preset) {
  const value = preset?.['version/code'];
  if (!/^[1-9]\d*$/.test(value) || Number(value) > 2100000000) {
    throw new Error('Android ARM64 Release 缺少有效的 version/code。');
  }
  return Number(value);
}

function config(tag, projectText, presetsText) {
  if (!releaseTag.test(tag)) throw new Error('发布标签必须形如 v0.5.1。');
  const version = tag.slice(1);
  if (projectText.match(/^config\/version="([^"]+)"\s*$/m)?.[1] !== version) {
    throw new Error('标签与 project.godot 的 config/version 不一致。');
  }
  const all = presets(presetsText);
  const android = all.find(p => p.name === 'Android ARM64 Release');
  const windows = all.find(p => p.name === 'Windows Desktop');
  const code = androidCode(android);
  const abis = Object.keys(android).filter(k => k.startsWith('architectures/') && android[k] === 'true');
  if (android.platform !== 'Android' || android['package/unique_name'] !== packageName ||
      android['package/signed'] !== 'true' || abis.join() !== 'architectures/arm64-v8a') {
    throw new Error('发布预设须为正式包名、签名开启且仅包含 ARM64。');
  }
  if (all.filter(p => p.platform === 'Android').some(p =>
    p['version/name'] !== version || p['version/code'] !== String(code))) {
    throw new Error('全部 Android 预设的 version/name 和 version/code 必须一致。');
  }
  if (windows?.['binary_format/architecture'] !== 'x86_64' || windows?.['binary_format/embed_pck'] !== 'true' ||
      windows['application/file_version'] !== `${version}.0` || windows['application/product_version'] !== `${version}.0`) {
    throw new Error('Windows 预设须使用内嵌 PCK 的 x86_64 并同步两个版本字段。');
  }
  return { tag, version, code, packageName };
}

function checkHistory(current) {
  const git = args => execFileSync('git', args, { cwd: project, encoding: 'utf8' }).trim();
  if (git(['rev-parse', `${current.tag}^{commit}`]) !== git(['rev-parse', 'HEAD'])) {
    throw new Error('当前源码并非发布标签所指向的提交。');
  }
  const tags = git(['tag', '--merged', 'HEAD', '--list', 'v*']).split(/\r?\n/);
  for (const previous of tags.filter(tag => releaseTag.test(tag) && tag !== current.tag)) {
    const prior = presets(git(['show', `${previous}:godot/export_presets.cfg`]))
      .find(p => p.name === 'Android ARM64 Release');
    const priorVersion = previous.slice(1).split('.');
    const order = current.version.split('.').map((n, i) => BigInt(n) - BigInt(priorVersion[i])).find(n => n !== 0n);
    if (order === undefined || order < 0n || current.code <= androidCode(prior)) {
      throw new Error(`版本名称和 Android version/code 必须高于 ${previous}。`);
    }
  }
}

function verifyApk(current, badging, signature, expectedFingerprint) {
  const packageLine = badging.match(/^package:.*$/m)?.[0] || '';
  const field = name => packageLine.match(new RegExp(`(?:^| )${name}='([^']+)'`))?.[1];
  const abis = (badging.match(/^native-code:.*$/m)?.[0] || '').match(/'[^']+'/g) || [];
  if (field('name') !== current.packageName || field('versionCode') !== String(current.code) ||
      field('versionName') !== current.version || abis.join() !== "'arm64-v8a'" || /^application-debuggable\b/m.test(badging)) {
    throw new Error('APK 包名、版本、架构或调试标记不符合发布配置。');
  }
  const expected = String(expectedFingerprint || '').replace(/[:\s]/g, '').toLowerCase();
  const fingerprints = [...signature.matchAll(/^Signer #\d+ certificate SHA-256 digest: ([a-f0-9]+)\s*$/gmi)];
  if (!/^[a-f0-9]{64}$/.test(expected) || fingerprints.length !== 1 || fingerprints[0][1].toLowerCase() !== expected) {
    throw new Error('APK 必须只包含与 android-release 环境登记一致的签名证书。');
  }
  return expected;
}

if (require.main === module) {
  try {
    const [mode, tag, a, b] = process.argv.slice(2);
    const current = config(tag, fs.readFileSync(path.join(project, 'project.godot'), 'utf8'),
      fs.readFileSync(path.join(project, 'export_presets.cfg'), 'utf8'));
    if (mode === 'config' && b === undefined && (!a || a === '--history')) {
      if (a) checkHistory(current);
      console.log(JSON.stringify(current));
    } else if (mode === 'apk' && a && b) {
      console.log(verifyApk(current, fs.readFileSync(a, 'utf8'), fs.readFileSync(b, 'utf8'), process.env.ANDROID_RELEASE_CERT_SHA256));
    } else {
      throw new Error('用法：check-release.cjs config <tag> [--history] 或 apk <tag> <badging> <signature>');
    }
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}

module.exports = { config, verifyApk };
