// Builds the screens packed in screendata.svg as editable layers. Run with the
// Figma tool use_figma, a few screens at a time: see README.md here.
const PAGE = 'Assignment';
const FROM = 0, TO = 21; // which screens, counted light first and then dark
// Or, to add or redo only some: their ids, e.g. ['guide']. Both themes are built.
const ONLY = null;

// Screen flow: each screen and the screens it leads to. It is drawn as a tree,
// left to right: a column for each step, a row for each last screen of a branch.
// A new screen must be added here too.
const KIDS = {
  home: ['guide', 'shop', 'rules', 'settings'],
  guide: ['map'],
  map: ['story', 'chronicle_map'],
  story: ['obstacle'],
  obstacle: ['obstacle_word', 'obstacle_cipher'],
  obstacle_word: ['obstacle_solved'],
  obstacle_solved: ['battle'],
  battle: ['battle_word', 'defeat'],
  battle_word: ['battle_hit'],
  battle_hit: ['battle_word2'],
  battle_word2: ['battle_won'],
  battle_won: ['outro'],
  outro: ['outro_last'],
  outro_last: ['victory', 'reader'],
  victory: ['map_cleared'],
  map_cleared: ['reader_map'],
  shop: ['shop_signed_in'],
  settings: ['auth_signin'],
  auth_signin: ['auth_register', 'auth_account'],
  chronicle_map: ['chronicle_story'],
  chronicle_story: ['chronicle_obstacle'],
  chronicle_obstacle: ['chronicle_battle'],
  chronicle_battle: ['chronicle_outro'],
  chronicle_outro: ['chronicle_map_cleared', 'chronicle_reader'],
};
const GAP_X = 200, GAP_Y = 148, TOP = 300, THEME_GAP = 900;
const cell = {};
let leaves = 0;
const place = (id, col) => {
  const kids = KIDS[id] || [];
  const rows = kids.map(k => place(k, col + 1));
  cell[id] = {col, row: kids.length ? rows[0] : leaves++};
  return cell[id].row;
};
place('home', 0);
const treeHeight = leaves * (852 + GAP_Y) - GAP_Y;

let page = figma.root.children.find(p => p.name === PAGE);
if (!page) { page = figma.createPage(); page.name = PAGE; }
await figma.setCurrentPageAsync(page);
const holder = page.children.find(n => n.name === 'screendata');
if (!holder) throw new Error('Upload screendata.svg to the page first');
const items = holder.findAllWithCriteria({types: ['TEXT']}).map(t => JSON.parse(t.characters));
const icons = items.find(i => i.icons).icons;
const screens = items.filter(i => !i.icons);
// «12б» comes between «12» and «13».
const rank = s => { const k = s.name.split(' ')[0]; return parseInt(k, 10) * 10 + ('бв'.indexOf(k.slice(-1)) + 1); };
const order = screens.filter(s => s.theme === 'light').sort((a, b) => rank(a) - rank(b)).map(s => s.id);
const all = ['light', 'dark'].flatMap(theme => order.map(id => screens.find(s => s.theme === theme && s.id === id)));
// Screens painted dark at the top in both themes: their clock is white.
const DARK_TOP = ['home', 'map', 'map_cleared', 'chronicle_map', 'shop', 'shop_signed_in', 'battle', 'battle_word', 'battle_hit', 'battle_word2', 'battle_won', 'chronicle_battle', 'victory', 'defeat'];

const STYLE = {400: 'Regular', 500: 'Medium', 600: 'SemiBold', 700: 'Bold', 800: 'ExtraBold', 900: 'Black'};
for (const style of Object.values(STYLE)) await figma.loadFontAsync({family: 'Nunito', style});
await figma.loadFontAsync({family: 'Roboto', style: 'Bold'});

const rgba = h => ({r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255, a: h.length > 7 ? parseInt(h.slice(7, 9), 16) / 255 : 1});
const solid = h => { const c = rgba(h); return {type: 'SOLID', color: {r: c.r, g: c.g, b: c.b}, opacity: c.a}; };
// [x0, y0, x1, y1] are where the gradient starts and ends in the box, 0 to 1.
const linear = (stops, [x0, y0, x1, y1]) => { const dx = x1 - x0, dy = y1 - y0, l = dx * dx + dy * dy || 1; return {type: 'GRADIENT_LINEAR', gradientTransform: [[dx / l, dy / l, -(x0 * dx + y0 * dy) / l], [-dy / l, dx / l, 0.5 + (x0 * dy - y0 * dx) / l]], gradientStops: stops.map(([p, c]) => ({position: Math.min(1, Math.max(0, p)), color: rgba(c)}))}; };
const radial = g => ({type: 'GRADIENT_RADIAL', gradientTransform: [[1 / (2 * g.rx), 0, 0.5 - g.cx / (2 * g.rx)], [0, 1 / (2 * g.ry), 0.5 - g.cy / (2 * g.ry)]], gradientStops: g.stops.map(([p, c]) => ({position: p, color: rgba(c)}))});
const shadows = list => list.map(([c, x, y, blur, spread]) => ({type: 'DROP_SHADOW', color: rgba(c), offset: {x, y}, radius: blur, spread: spread || 0, visible: true, blendMode: 'NORMAL'}));
const problems = [];

function text(n, parent, px, py) {
  const node = figma.createText();
  parent.appendChild(node);
  const weight = STYLE[n.weight] || 'Regular';
  node.fontName = {family: 'Nunito', style: weight};
  node.characters = n.rows ? n.rows.join('\n') : n.n;
  node.fontSize = n.size;
  node.lineHeight = {unit: 'PIXELS', value: n.line};
  if (n.ls) node.letterSpacing = {unit: 'PIXELS', value: n.ls};
  node.fills = [n.tgrad ? linear(n.tgrad, [0, 0, 0, 1]) : solid(n.fill)];
  const align = {center: 'CENTER', right: 'RIGHT', end: 'RIGHT'}[n.align] || 'LEFT';
  node.textAlignHorizontal = align;
  node.textAutoResize = 'WIDTH_AND_HEIGHT';
  if (n.multi) { const width = node.width; node.textAutoResize = 'HEIGHT'; node.resize(Math.max(n.w, width) + 1, node.height); }
  node.x = n.x - px + (align === 'CENTER' ? (n.w - node.width) / 2 : align === 'RIGHT' ? n.w - node.width : 0);
  node.y = n.y - py + (n.h - node.height) / 2;
  for (const r of n.runs || []) {
    const end = Math.min(r.end, node.characters.length);
    if (r.start >= end) continue;
    node.setRangeFills(r.start, end, [solid(r.fill)]);
    node.setRangeFontName(r.start, end, {family: 'Nunito', style: STYLE[r.weight] || weight});
    if (r.underline) node.setRangeTextDecoration(r.start, end, 'UNDERLINE');
  }
  // Half the app's stroke shows outside the letters.
  if (n.stroke) { node.strokes = [solid(n.stroke)]; node.strokeWeight = n.sw / 2; node.strokeAlign = 'OUTSIDE'; }
  if (n.shadow) node.effects = shadows(n.shadow);
}

function icon(n, parent, px, py) {
  if (!icons[n.n]) { problems.push('no icon ' + n.n); return; }
  const node = figma.createNodeFromSvg(`<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="${icons[n.n]}" fill="#000000"/></svg>`);
  parent.appendChild(node);
  node.rescale(Math.max(1, Math.min(n.w, n.h)) / 24);
  for (const v of node.findAll(() => true)) if ('fills' in v) v.fills = [solid(n.fill)];
  node.fills = [];
  node.name = n.n;
  node.x = n.x - px + (n.w - node.width) / 2;
  node.y = n.y - py + (n.h - node.height) / 2;
}

function build(n, parent, px, py) {
  if (n.t === 'text') return text(n, parent, px, py);
  if (n.t === 'icon') return icon(n, parent, px, py);
  // A drawing from assets/art: no screen has one while everything is painted.
  if (n.t === 'art') { problems.push('left out drawing ' + n.n); return; }
  const flat = n.t === 'image' || n.t === 'rect';
  const node = flat ? figma.createRectangle() : figma.createFrame();
  parent.appendChild(node);
  node.resize(Math.max(n.w, 0.01), Math.max(n.h, 0.01));
  if (flat) {
    node.fills = [n.t === 'image' ? {type: 'IMAGE', imageHash: n.src, scaleMode: 'FILL'} : solid(n.fill)];
  } else {
    node.clipsContent = !!n.clip;
    const fills = [];
    if (n.fill) fills.push(solid(n.fill));
    if (n.grad) fills.push(linear(n.grad, n.axis || [0.5, 0, 0.5, 1]));
    if (n.radial) fills.push(radial(n.radial));
    node.fills = fills;
    if (n.r) node.cornerRadius = n.r;
    if (n.stroke) { node.strokes = [solid(n.stroke)]; node.strokeWeight = n.sw; node.strokeAlign = 'INSIDE'; }
    if (n.shadow) { try { node.effects = shadows(n.shadow); } catch (e) { problems.push('shadow ' + e.message); } }
    if (n.opacity !== undefined) node.opacity = n.opacity;
  }
  // finish.js finds what to link by these names.
  node.name = n.n;
  node.x = n.x - px;
  node.y = n.y - py;
  for (const c of n.c || []) build(c, node, n.x, n.y);
}

function statusBar(frame, colour) {
  const clock = figma.createText();
  frame.appendChild(clock);
  clock.fontName = {family: 'Roboto', style: 'Bold'};
  clock.characters = '9:41';
  clock.fontSize = 16;
  clock.fills = [solid(colour)];
  clock.x = 40;
  clock.y = 20;
  const island = figma.createRectangle();
  frame.appendChild(island);
  island.name = 'Dynamic Island';
  island.resize(124, 36);
  island.x = 135;
  island.y = 11;
  island.cornerRadius = 18;
  island.fills = [solid('#000000')];
}

const built = [];
for (const s of ONLY ? all.filter(s => ONLY.includes(s.id)) : all.slice(FROM, TO)) {
  const name = (s.theme === 'light' ? 'Гэрэл · ' : 'Харанхуй · ') + s.name;
  for (const old of page.children.filter(c => c.name === name)) old.remove();
  const frame = figma.createFrame();
  page.appendChild(frame);
  frame.name = name;
  frame.resize(393, 852);
  if (!cell[s.id]) throw new Error('Add ' + s.id + ' to KIDS');
  frame.x = cell[s.id].col * (393 + GAP_X);
  frame.y = TOP + cell[s.id].row * (852 + GAP_Y) + (s.theme === 'light' ? 0 : treeHeight + THEME_GAP);
  frame.clipsContent = true;
  frame.fills = [solid(s.fill)];
  for (const c of s.c) build(c, frame, 0, 0);
  statusBar(frame, s.theme === 'dark' || DARK_TOP.includes(s.id) ? '#FFFFFF' : '#3A2A1A');
  built.push(name);
}
return {total: all.length, built: built.length, last: built[built.length - 1], problems: [...new Set(problems)].slice(0, 10)};
