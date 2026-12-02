// Builds the «Үгийн Баатар» screens in Figma from DESIGN (the layers exported
// from the running app) and connects them into a clickable prototype.
// Edit this file or the app, then run: python3 tool/make_figma_plugin.py

const THEMES = { light: 'Гэрэл', dark: 'Харанхуй' };
const FONTS = { 400: 'Regular', 500: 'Medium', 700: 'Bold', 900: 'Black' };
const COLUMN = 453;
const ROW = 1052;

const ICONS = {
  chevron_left: 'M15.41 7.41L14 6l-6 6 6 6 1.41-1.41L10.83 12z',
  settings: 'M19.1 12.9c.04-.3.06-.6.06-.9s-.02-.6-.07-.9l2-1.6c.18-.14.23-.4.12-.6l-1.9-3.3c-.12-.22-.37-.3-.59-.22l-2.4 1c-.5-.4-1-.7-1.6-.94l-.36-2.5A.48.48 0 0 0 13.9 2h-3.8a.48.48 0 0 0-.48.42l-.36 2.5c-.6.24-1.1.55-1.6.94l-2.4-1c-.22-.08-.47 0-.59.22L2.75 8.4c-.12.2-.07.47.12.6l2 1.6c-.05.3-.08.6-.08.9s.02.6.07.9l-2 1.6c-.18.14-.23.4-.12.6l1.9 3.3c.12.22.37.3.59.22l2.4-1c.5.4 1 .7 1.6.94l.36 2.5c.05.24.25.42.49.42h3.8c.24 0 .44-.18.48-.42l.36-2.5c.6-.24 1.1-.55 1.6-.94l2.4 1c.22.08.47 0 .59-.22l1.9-3.3c.12-.22.07-.47-.12-.6zM12 15.6a3.6 3.6 0 1 1 0-7.2 3.6 3.6 0 0 1 0 7.2z',
  chevron_right: 'M10 6L8.59 7.41 13.17 12l-4.58 4.59L10 18l6-6z',
  lock: 'M18 8h-1V6a5 5 0 0 0-10 0v2H6a2 2 0 0 0-2 2v10a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V10a2 2 0 0 0-2-2zm-6 9a2 2 0 1 1 0-4 2 2 0 0 1 0 4zm3.1-9H8.9V6a3.1 3.1 0 0 1 6.2 0v2z',
  light_mode: 'M12 7a5 5 0 1 0 0 10 5 5 0 0 0 0-10zM11 1h2v4h-2zM11 19h2v4h-2zM1 11h4v2H1zM19 11h4v2h-4zM4.2 5.6l1.4-1.4 2.8 2.8-1.4 1.4zM15.6 17l1.4-1.4 2.8 2.8-1.4 1.4zM4.2 18.4L7 15.6 8.4 17l-2.8 2.8zM15.6 7l2.8-2.8 1.4 1.4L17 8.4z',
  dark_mode: 'M12 3a9 9 0 1 0 9 9c0-.5 0-.9-.1-1.4A5.4 5.4 0 0 1 13.4 3.1C12.9 3 12.5 3 12 3z',
  brightness_auto: 'M20 8.7V4h-4.7L12 .7 8.700 4H4v4.7L.7 12 4 15.3V20h4.7l3.3 3.3 3.3-3.3H20v-4.7l3.3-3.3zM14.3 16l-.7-2h-3.2l-.7 2H7.8L11 7h2l3.2 9zM10.900 12.600h2.2L12 9z',
};

// screen → { layer name: destination }. «tile-*» means every letter tile,
// «BACK» returns to the previous screen, «OTHER» is the other theme's home.
const FLOW = {
  home: { play: 'map', 'home-shop': 'shop', rules: 'rules', settings: 'settings', theme: 'OTHER' },
  settings: { back: 'BACK', theme: 'OTHER' },
  rules: { back: 'BACK' },
  shop: { back: 'BACK' },
  map: { back: 'home', 'stage-1': 'story', shop: 'shop', 'book-chronicle': 'chronicle_map' },
  chronicle_map: { back: 'home', 'book-tales': 'map', 'stage-101': 'chronicle_story', shop: 'shop' },
  chronicle_story: { 'story-next': 'chronicle_obstacle', 'story-skip': 'chronicle_obstacle', back: 'chronicle_map' },
  chronicle_obstacle: { 'tile-*': 'chronicle_battle', back: 'chronicle_map' },
  chronicle_battle: { back: 'chronicle_map' },
  story: { 'story-next': 'obstacle', 'story-skip': 'obstacle', back: 'map' },
  obstacle: { 'tile-*': 'obstacle_word', cipher: 'obstacle_cipher', back: 'map' },
  obstacle_cipher: { 'tile-*': 'obstacle_word', back: 'map' },
  obstacle_word: { attack: 'obstacle_solved', clear: 'obstacle', back: 'map' },
  obstacle_solved: { continue: 'battle' },
  battle: { 'tile-*': 'battle_word', shuffle: 'defeat', back: 'map' },
  battle_word: { attack: 'battle_hit', clear: 'battle', back: 'map' },
  battle_hit: { 'tile-*': 'battle_word2', back: 'map' },
  battle_word2: { attack: 'battle_won', clear: 'battle_hit', back: 'map' },
  battle_won: { continue: 'outro' },
  outro: { 'story-next': 'outro_last', 'story-skip': 'victory' },
  outro_last: { 'story-next': 'victory', 'story-skip': 'victory', 'read-full': 'reader' },
  reader: { back: 'outro_last' },
  victory: { 'next-stage': 'map', 'to-map': 'map_cleared' },
  map_cleared: { back: 'home', 'read-1': 'reader_map', 'stage-1': 'story', shop: 'shop', 'book-chronicle': 'chronicle_map' },
  reader_map: { back: 'map_cleared' },
  defeat: { retry: 'obstacle', 'to-map': 'map', 'Button: Хэрэглэл ба дэлгүүр': 'shop' },
};

const ORDER = [
  'home', 'map', 'story', 'obstacle', 'obstacle_cipher', 'obstacle_word', 'obstacle_solved',
  'battle', 'battle_word', 'battle_hit', 'battle_word2', 'battle_won',
  'outro', 'outro_last', 'reader', 'victory', 'map_cleared', 'reader_map', 'shop', 'defeat', 'rules', 'settings',
  'chronicle_map', 'chronicle_story', 'chronicle_obstacle', 'chronicle_battle',
];

const colorVariables = { light: {}, dark: {} };

function rgb(hex) {
  const part = (i) => parseInt(hex.slice(i, i + 2), 16) / 255;
  return {
    color: { r: part(1), g: part(3), b: part(5) },
    alpha: hex.length === 9 ? part(7) : 1,
  };
}

function paint(hex, theme) {
  const { color, alpha } = rgb(hex);
  const solid = { type: 'SOLID', color, opacity: alpha };
  const variable = alpha === 1 ? colorVariables[theme][hex] : undefined;
  return variable
    ? figma.variables.setBoundVariableForPaint(solid, 'color', variable)
    : solid;
}

// A free plan allows one mode per collection, so each theme is a collection.
async function makeCollection(name, colors) {
  const all = await figma.variables.getLocalVariableCollectionsAsync();
  const collection =
    all.find((c) => c.name === name) || figma.variables.createVariableCollection(name);
  const existing = {};
  for (const id of collection.variableIds) {
    const v = await figma.variables.getVariableByIdAsync(id);
    if (v) existing[v.name] = v;
  }
  const byHex = {};
  for (const [token, hex] of Object.entries(colors)) {
    let variable = existing[token];
    if (!variable) {
      variable = figma.variables.createVariable(token, collection, 'COLOR');
      const { color, alpha } = rgb(hex);
      variable.setValueForMode(collection.modes[0].modeId, {
        r: color.r, g: color.g, b: color.b, a: alpha,
      });
    }
    if (!byHex[hex]) byHex[hex] = variable;
  }
  return byHex;
}

async function makeVariables(warnings) {
  try {
    const fixed = await makeCollection('Өнгө · Тогтмол', DESIGN.colors.fixed);
    for (const theme of Object.keys(THEMES)) {
      const own = await makeCollection('Өнгө · ' + THEMES[theme], DESIGN.colors[theme]);
      colorVariables[theme] = Object.assign({}, fixed, own);
    }
  } catch (error) {
    warnings.push('Өнгөний хувьсагч үүсгэж чадсангүй: ' + error.message);
  }
}

function place(node, layer, parent, origin) {
  parent.appendChild(node);
  node.x = layer.x - origin.x;
  node.y = layer.y - origin.y;
}

function size(node, width, height) {
  node.resize(Math.max(width, 0.01), Math.max(height, 0.01));
}

function svgNode(svg, width, height) {
  return figma.createNodeFromSvg(
    svg.replace('<svg ', '<svg width="' + width + '" height="' + height + '" '));
}

function build(layer, parent, origin, theme, named) {
  let node;
  if (layer.t === 'frame' || layer.t === 'rect') {
    node = layer.t === 'frame' ? figma.createFrame() : figma.createRectangle();
    size(node, layer.w, layer.h);
    node.fills = layer.fill ? [paint(layer.fill, theme)] : [];
    if (layer.grad) {
      node.fills = [{
        type: 'GRADIENT_LINEAR',
        gradientTransform: [[0, 1, 0], [-1, 0, 1]],
        gradientStops: layer.grad.map(([position, hex]) => {
          const { color, alpha } = rgb(hex);
          return { position, color: { r: color.r, g: color.g, b: color.b, a: alpha } };
        }),
      }];
    }
    if (layer.stroke) {
      node.strokes = [paint(layer.stroke, theme)];
      node.strokeWeight = layer.sw;
      node.strokeAlign = 'INSIDE';
    }
    if (layer.r) node.cornerRadius = layer.r;
    if (layer.opacity !== undefined) node.opacity = layer.opacity;
    if (layer.t === 'frame') node.clipsContent = Boolean(layer.clip);
    place(node, layer, parent, origin);
    for (const child of layer.c || []) build(child, node, layer, theme, named);
  } else if (layer.t === 'text') {
    node = figma.createText();
    node.fontName = { family: 'Roboto', style: FONTS[layer.weight] || 'Regular' };
    node.characters = layer.rows ? layer.rows.join('\n') : layer.n;
    node.fontSize = layer.size;
    node.lineHeight = { unit: 'PIXELS', value: layer.line };
    node.fills = [paint(layer.fill, theme)];
    const centred = layer.align === 'center' || !layer.rows;
    node.textAlignHorizontal = centred ? 'CENTER' : 'LEFT';
    node.textAutoResize = 'WIDTH_AND_HEIGHT';
    for (const run of layer.runs || []) {
      node.setRangeFills(run.start, run.end, [paint(run.fill, theme)]);
      node.setRangeFontName(run.start, run.end, {
        family: 'Roboto', style: FONTS[run.weight] || 'Regular',
      });
      if (run.underline) node.setRangeTextDecoration(run.start, run.end, 'UNDERLINE');
    }
    parent.appendChild(node);
    node.x = centred
      ? layer.x + layer.w / 2 - node.width / 2 - origin.x
      : layer.x - origin.x;
    node.y = layer.y + layer.h / 2 - node.height / 2 - origin.y;
  } else if (layer.t === 'art') {
    node = svgNode(DESIGN.art[layer.art], layer.w, layer.h);
    place(node, layer, parent, origin);
  } else if (layer.t === 'icon') {
    node = svgNode(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="' +
        layer.fill.slice(0, 7) + '" d="' + ICONS[layer.n] + '"/></svg>',
      layer.w, layer.h);
    place(node, layer, parent, origin);
  } else {
    throw new Error('Unknown layer type ' + layer.t);
  }
  node.name = layer.t === 'art' || layer.t === 'icon' || layer.t === 'frame'
    ? layer.n
    : node.name;
  if (layer.t === 'frame') (named[layer.n] = named[layer.n] || []).push(node);
}

// The iPhone status bar, drawn so the safe area does not look empty.
function statusBar(frame, theme) {
  const time = figma.createText();
  time.fontName = { family: 'Roboto', style: 'Bold' };
  time.characters = '9:41';
  time.fontSize = 16;
  time.fills = [paint(DESIGN.colors[theme].onBackground, theme)];
  frame.appendChild(time);
  time.x = 40;
  time.y = 20;
  const island = figma.createRectangle();
  island.name = 'Dynamic Island';
  island.resize(124, 36);
  island.cornerRadius = 18;
  island.fills = [{ type: 'SOLID', color: { r: 0, g: 0, b: 0 } }];
  frame.appendChild(island);
  island.x = (DESIGN.width - 124) / 2;
  island.y = 11;
}

async function targetPage() {
  const current = figma.currentPage;
  if (current.children.length === 0) {
    current.name = 'Үгийн Баатар прототип';
    return { page: current, top: 0 };
  }
  try {
    const page = figma.createPage();
    page.name = 'Үгийн Баатар прототип';
    await figma.setCurrentPageAsync(page);
    return { page, top: 0 };
  } catch (error) {
    // Page limit reached: draw below what is already on this page.
    const bottom = Math.max(...current.children.map((n) => n.y + n.height));
    return { page: current, top: bottom + 200 };
  }
}

async function wire(frames, layers) {
  let links = 0;
  const missing = [];
  for (const theme of Object.keys(THEMES)) {
    const other = theme === 'light' ? 'dark' : 'light';
    for (const [from, targets] of Object.entries(FLOW)) {
      for (const [layerName, to] of Object.entries(targets)) {
        const named = layers[theme + '/' + from];
        const nodes = layerName === 'tile-*'
          ? Object.keys(named).filter((n) => /^tile-\d$/.test(n)).flatMap((n) => named[n])
          : named[layerName] || [];
        if (nodes.length === 0) {
          missing.push(from + ' › ' + layerName);
          continue;
        }
        const action = to === 'BACK' ? { type: 'BACK' } : {
          type: 'NODE',
          destinationId: frames[to === 'OTHER' ? other + '/home' : theme + '/' + to].id,
          navigation: 'NAVIGATE',
          transition: { type: 'DISSOLVE', duration: 0.2, easing: { type: 'EASE_OUT' } },
        };
        for (const node of nodes) {
          await node.setReactionsAsync([{ trigger: { type: 'ON_CLICK' }, actions: [action] }]);
          links++;
        }
      }
    }
  }
  return { links, missing };
}

async function main() {
  for (const style of Object.values(FONTS)) {
    await figma.loadFontAsync({ family: 'Roboto', style });
  }
  const warnings = [];
  const { page, top } = await targetPage();
  await makeVariables(warnings);

  const frames = {};
  const layers = {};
  const themes = Object.keys(THEMES);
  for (let row = 0; row < themes.length; row++) {
    const theme = themes[row];
    for (let column = 0; column < ORDER.length; column++) {
      const id = ORDER[column];
      const screen = DESIGN.screens.find((s) => s.theme === theme && s.id === id);
      if (!screen) throw new Error('Дэлгэц алга: ' + theme + '/' + id);
      const frame = figma.createFrame();
      frame.name = THEMES[theme] + ' · ' + screen.name;
      frame.resize(DESIGN.width, DESIGN.height);
      frame.fills = [paint(screen.fill, theme)];
      frame.clipsContent = true;
      page.appendChild(frame);
      frame.x = column * COLUMN;
      frame.y = top + row * ROW;
      const named = {};
      for (const layer of screen.c) build(layer, frame, { x: 0, y: 0 }, theme, named);
      statusBar(frame, theme);
      frames[theme + '/' + id] = frame;
      layers[theme + '/' + id] = named;
    }
  }

  const { links, missing } = await wire(frames, layers);
  if (missing.length) warnings.push('Холбоогүй: ' + missing.join(', '));
  page.flowStartingPoints = themes.map((theme) => ({
    nodeId: frames[theme + '/home'].id,
    name: 'Үгийн Баатар · ' + THEMES[theme],
  }));
  figma.viewport.scrollAndZoomIntoView(Object.values(frames));
  const summary = Object.keys(frames).length + ' дэлгэц, ' + links + ' прототип холбоос үүслээ.';
  for (const warning of warnings) console.warn(warning);
  figma.closePlugin(warnings.length ? summary + ' Анхаар: ' + warnings.join(' | ') : summary);
}

main().catch((error) => {
  console.error(error);
  figma.closePlugin('Алдаа: ' + error.message);
});
