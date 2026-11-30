// One-way development import. The Android game runs only Godot and GDScript.
const { spawn } = require('node:child_process');
const fs = require('node:fs/promises');
const path = require('node:path');
const { pathToFileURL } = require('node:url');

const project = path.resolve(__dirname, '..');
const source = path.resolve(process.argv[2] || path.dirname(project));
const output = path.join(project, 'content');
const scripts = ['furniture', 'scenery', 'maps', 'core', 'data', 'interior-art', 'lighting'];
const keep = [
  'mio-walk-v2', 'sprites', 'portraits', 'title', 'guide-lantern-states-native-32',
  'item-icons-48', 'cg-first-flame', 'cg-sisters-platform', 'cg-crane-wish',
  'cg-shrine-promise', 'cg-archive-confession',
];

async function main() {
  await fs.mkdir(output, { recursive: true });
  const renderSource = await fs.readFile(path.join(source, 'world.js'), 'utf8');
  const mount = 'root.KiriRenderer =';
  if (!renderSource.includes(mount)) throw new Error('Web renderer initialization changed');
  const renderer = renderSource.replace(mount,
    'root.KiriImport = { bakeGround, paintBuilding, propFrame, foliage, view }; ' + mount);
  const scriptTags = scripts.map(name => '<script src="' + name + '.js"></script>').join('');
  const sourceURL = pathToFileURL(source + path.sep).href;
  const html = path.join(output, 'import.html.tmp');
  const boot = path.join(output, 'import.html');
  await fs.writeFile(html,
    '<!doctype html><meta charset="utf-8"><base href="' + sourceURL + '">' +
    '<div id="world"><canvas id="tile-map"></canvas></div>' + scriptTags +
    '<script>' + renderer + '</script>');
  await fs.rename(html, boot);
  let chrome, socket;
  try {
    const executable = process.env.CHROME_PATH ||
      'C:/Program Files/Google/Chrome/Application/chrome.exe';
    chrome = spawn(executable, ['--headless=new', '--disable-background-networking',
      '--disable-component-update', '--no-first-run', '--allow-file-access-from-files',
      '--remote-debugging-port=0', '--user-data-dir=' + path.join(project, '.godot', 'import-profile'),
      pathToFileURL(boot).href], { stdio: ['ignore', 'ignore', 'pipe'], windowsHide: true });
    const port = await new Promise((resolve, reject) => {
      const timeout = setTimeout(() => reject(new Error('Chromium did not start')), 15000);
      chrome.once('error', reject);
      chrome.stderr.on('data', bytes => {
        const match = bytes.toString().match(/DevTools listening on ws:\/\/127\.0\.0\.1:(\d+)/);
        if (match) { clearTimeout(timeout); resolve(match[1]); }
      });
    });
    const targets = await (await fetch('http://127.0.0.1:' + port + '/json/list')).json();
    socket = new WebSocket(targets.find(target => target.type === 'page').webSocketDebuggerUrl);
    await new Promise((resolve, reject) => {
      socket.addEventListener('open', resolve, { once: true });
      socket.addEventListener('error', reject, { once: true });
    });
    let sequence = 0;
    const evaluate = expression => new Promise((resolve, reject) => {
      const id = ++sequence;
      const timer = setTimeout(() => {
        socket.removeEventListener('message', onMessage);
        reject(new Error('Chromium import timed out'));
      }, 30000);
      function onMessage(event) {
        const reply = JSON.parse(event.data);
        if (reply.id !== id) return;
        socket.removeEventListener('message', onMessage);
        clearTimeout(timer);
        if (reply.error || reply.result.exceptionDetails)
          reject(new Error(JSON.stringify(reply.error || reply.result.exceptionDetails)));
        else resolve(reply.result.result.value);
      }
      socket.addEventListener('message', onMessage);
      socket.send(JSON.stringify({ id, method: 'Runtime.evaluate',
        params: { expression, returnByValue: true, awaitPromise: true } }));
    });
    const assetCheck = `new Promise((resolve, reject) => {
      const start = Date.now();
      function ready() {
        if (globalThis.KiriRenderer?.assetsReady()) resolve(true);
        else if (Date.now() - start > 12000) reject(new Error('Web assets did not load'));
        else setTimeout(ready, 80);
      }
      ready();
    })`;
    for (let attempt = 0; ; attempt++) {
      try { await evaluate(assetCheck); break; }
      catch (error) {
        if (attempt >= 4 || !error.message.includes('Execution context was destroyed')) throw error;
        await new Promise(resolve => setTimeout(resolve, 250));
      }
    }
    const exportSource = await fs.readFile(path.join(__dirname, 'map-export.js'), 'utf8');
    const data = await evaluate(exportSource + '\nwindow.writeGodotContent()');
    for (const id of Object.keys(data.maps)) {
      const ground = await evaluate('window.exportGodotGround(' + JSON.stringify(id) + ')');
      await fs.writeFile(path.join(output, id + '-ground.png'), Buffer.from(ground, 'base64'));
    }
    for (const file of data.images)
      await fs.writeFile(path.join(output, file.name + '.png'), Buffer.from(file.png, 'base64'));
    delete data.images;
    await fs.writeFile(path.join(output, 'world.json'), JSON.stringify(data));
    await Promise.all(keep.map(name => fs.copyFile(path.join(source, 'assets', name + '.png'),
      path.join(output, name + '.png'))));
    const icon = await evaluate(`(async () => {
      const image = new Image();
      image.src = 'android/res/drawable-nodpi/kiriakari_icon.png';
      await image.decode();
      const canvas = document.createElement('canvas');
      canvas.width = canvas.height = 256;
      const context = canvas.getContext('2d');
      context.imageSmoothingQuality = 'high';
      context.drawImage(image, 0, 0, 256, 256);
      return canvas.toDataURL().split(',')[1];
    })()`);
    await fs.writeFile(path.join(output, 'app-icon.png'), Buffer.from(icon, 'base64'));
    console.log('Imported ' + Object.keys(data.maps).length + ' maps and ' +
      Object.values(data.story.zones).reduce((sum, zone) => sum + zone.objects.length, 0) + ' interactions');
  } finally {
    socket?.close();
    chrome?.kill();
    await fs.rm(boot, { force: true });
  }
}

main().catch(error => { console.error(error); process.exitCode = 1; });
