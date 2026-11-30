window.exportGodotGround = id =>
  KiriImport.bakeGround(KiriMaps.maps[id], 32).toDataURL('image/png').split(',')[1];

window.writeGodotContent = () => {
  const size = 32, images = new Map();
  const { paintBuilding, propFrame, foliage, view } = KiriImport;
  view.tile = size;
  const point = (x, y) => [x * size, y * size];
  const png = (name, w, h, paint) => {
    if (!images.has(name)) {
      const canvas = document.createElement('canvas');
      canvas.width = Math.ceil(w); canvas.height = Math.ceil(h);
      const pen = canvas.getContext('2d');
      pen.imageSmoothingEnabled = false;
      paint(pen);
      images.set(name, canvas.toDataURL('image/png').split(',')[1]);
    }
    return name;
  };
  const rect = (frame) => {
    if (frame.rect) return frame.rect;
    const w = frame.source.naturalWidth / frame.columns, h = frame.source.naturalHeight / frame.rows;
    return { x: frame.sprite % frame.columns * w + 4,
      y: Math.floor(frame.sprite / frame.columns) * h + 4, w: w - 8, h: h - 8 };
  };
  const propImage = frame => {
    const r = rect(frame);
    const name = new URL(frame.source.src).pathname.split('/').at(-1).replace('.png', '') +
      '-' + r.x + '-' + r.y;
    return png(name, r.w, r.h, pen =>
      pen.drawImage(frame.source, r.x, r.y, r.w, r.h, 0, 0, r.w, r.h));
  };
  const maps = {};
  const story = structuredClone(KiriData);
  for (const [id, map] of Object.entries(KiriMaps.maps)) {
    for (const object of story.zones[id].objects) {
      object.cells = KiriMaps.interactionCells(id, object).map(({x,y}) => [x,y]);
      const focus = KiriMaps.focusPoint(id, object);
      object.focusAt = point(focus.x + .5, focus.y + .92);
    }
    maps[id] = {
      width: map.w, height: map.h, spawn: map.spawn, solids: map.solids.map(Number),
      gates: map.gates, lights: map.lights,
      water: map.tiles.flatMap((tile, index) => [6, 7].includes(tile) ? [index] : []),
      buildings: map.buildings.map(building => {
        const w = (building.width + 1.2) * size, h = (building.height + .4) * size;
        const [x, y] = point(building.x - .6, building.y - .1);
        const art = png(id + '-' + building.id + '-building', w, h,
          pen => paintBuilding(pen, map, building, size, x, y));
        return { art, at: [x,y], depth: building.frontY * size };
      }),
      scenery: map.scenery.map(plant => {
        const w = foliage.naturalWidth / 4, h = foliage.naturalHeight / 4;
        const art = png('plant-' + plant.sprite, w, h, pen => pen.drawImage(foliage,
          plant.sprite % 4 * w, Math.floor(plant.sprite / 4) * h, w, h, 0, 0, w, h));
        return { art, at: point(plant.x + .5 - plant.size / 2, plant.y + .92 - plant.size * .96),
          extent: point(plant.size, plant.size), depth: plant.sprite === 15 ? 1 : (plant.y + .91) * size,
          leaves: plant.sprite === 15 };
      }),
      props: map.props.map(prop => {
        const pose = KiriMaps.attachmentPose(id, prop), surface = KiriMaps.surfacePose(id, prop);
        const normal = propFrame(prop, [], { phase: 'echo', flags: {} });
        const art = propImage(normal);
        const flags = Object.fromEntries([prop.clearedBy, prop.completedFlag].filter(Boolean).map(key => [key, true]));
        const variant = propImage(propFrame(prop, [prop.gate, prop.completedPuzzle].filter(Boolean),
          { phase: 'present', flags }));
        const grid = prop.grid, n = normal.nativeItem ? normal.rect.w / size : prop.size;
        const x = surface ? surface.x + .5 : pose ? pose.x : prop.x + .5;
        const y = surface ? surface.y + .92 : pose ? pose.bottomY : prop.y + .92;
        return {
          id: prop.id, art, variant,
          at: grid ? point(grid.x, grid.top - (prop.drawLift || 0)) : point(x - n / 2, y - n * (surface ? .5 : .985)),
          extent: grid ? point(grid.w, grid.h) : point(n,n),
          depth: pose ? pose.building.frontY * size + .5 :
            (KiriMaps.propGroundY(id, prop) + .92) * size + (prop.surfaceOn ? .5 : 0),
          phase: prop.phase, clearFlag: prop.clearedBy || prop.completedFlag,
          solved: prop.gate || prop.completedPuzzle, echoVariant: prop.onlyItemInEcho,
          thread: pose ? [pose.x * size, pose.threadY * size, (pose.bottomY - prop.size * .5) * size] : undefined
        };
      })
    };
  }
  return { layout: KiriMaps.LAYOUT_VERSION, maps, story,
    images: [...images].map(([name, png]) => ({ name, png })) };
};
