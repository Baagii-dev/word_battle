// After the last build.js run: removes what the uploads left on the page and
// links the screens into a clickable prototype. Run with use_figma.
const PAGE = 'Assignment';

const page = figma.root.children.find(p => p.name === PAGE);
if (!page) throw new Error('No page ' + PAGE);
await figma.setCurrentPageAsync(page);

// upload_assets placed the data, and a frame for each picture named by it.
const picture = n => /^[0-9a-f]{8,16}(\.png)?$/.test(n.name) && 'fills' in n && Array.isArray(n.fills) && n.fills.some(f => f.type === 'IMAGE');
let removed = 0;
for (const n of [...page.children]) {
  if (n.name === 'screendata' || picture(n)) { n.remove(); removed++; }
}

// Screen number -> layer name -> where a click on it goes.
const tiles = to => Object.fromEntries(Array.from({length: 10}, (_, i) => ['tile-' + i, to]));
const LINKS = {
  '01': {settings: '17', 'account-home': '22', theme: 'THEME', play: '25', 'home-shop': '14', rules: '16'},
  '02': {back: '01', 'book-chronicle': '18', 'stage-1': '03', shop: '14'},
  '03': {back: '02', 'story-skip': '04', 'story-next': '04'},
  '04': {back: '02', cipher: '04б', ...tiles('05')},
  '04б': {back: '02', ...tiles('05')},
  '05': {back: '02', clear: '04', attack: '06'},
  '06': {continue: '07'},
  '07': {back: '02', shuffle: '15', ...tiles('08')},
  '08': {back: '02', clear: '07', attack: '09'},
  '09': {back: '02', ...tiles('10')},
  '10': {back: '02', clear: '09', attack: '11'},
  '11': {continue: '12'},
  '12': {'story-skip': '13', 'story-next': '12б'},
  '12б': {'read-full': '12в', 'story-skip': '13', 'story-next': '13'},
  '12в': {back: '12б'},
  '13': {'next-stage': '02', 'to-map': '13б'},
  '13б': {back: '01', 'book-chronicle': '18', 'stage-1': '03', 'read-1': '13в', shop: '14'},
  '13в': {back: '13б'},
  '14': {back: 'BACK', 'shop-sign-in': '22'},
  '14б': {back: 'BACK'},
  '15': {retry: '04', 'Button: Хэрэглэл ба дэлгүүр': '14', 'to-map': '02'},
  '16': {back: 'BACK'},
  '17': {back: 'BACK', theme: 'THEME', account: '22'},
  '18': {back: '01', 'book-tales': '02', 'stage-101': '19', shop: '14'},
  '19': {back: '18', 'story-skip': '20', 'story-next': '20'},
  '20': {back: '18', ...tiles('21')},
  '21': {back: '18'},
  '21б': {'read-full': '21в', 'story-skip': '18б', 'story-next': '18б'},
  '18б': {back: '01', 'book-tales': '02', 'read-101': '21в', shop: '14'},
  '21в': {back: '18б'},
  '22': {back: 'BACK', 'auth-toggle': '23', 'auth-submit': '24'},
  '23': {back: 'BACK', 'auth-toggle': '22', 'auth-submit': '24'},
  '24': {back: 'BACK', 'sign-out': '22'},
  '25': {back: '01', 'guide-start': '02'},
};

const frames = {};
for (const f of page.children) {
  const m = f.name.match(/^(Гэрэл|Харанхуй) · (\S+) /);
  if (m) frames[m[1] + ' ' + m[2]] = f;
}
let linked = 0;
const missing = [];
for (const [key, frame] of Object.entries(frames)) {
  const [theme, number] = key.split(' ');
  const byName = new Map();
  for (const n of frame.findAll(n => 'setReactionsAsync' in n)) if (!byName.has(n.name)) byName.set(n.name, n);
  for (const [name, to] of Object.entries(LINKS[number] || {})) {
    const node = byName.get(name);
    const dest = to === 'THEME' ? frames[(theme === 'Гэрэл' ? 'Харанхуй' : 'Гэрэл') + ' 01'] : frames[theme + ' ' + to];
    if (!node || (to !== 'BACK' && !dest)) { missing.push(key + ' ' + name); continue; }
    const action = to === 'BACK' ? {type: 'BACK'} : {type: 'NODE', destinationId: dest.id, navigation: 'NAVIGATE', transition: null, resetScrollPosition: true};
    await node.setReactionsAsync([{trigger: {type: 'ON_CLICK'}, actions: [action]}]);
    linked++;
  }
}
page.flowStartingPoints = [['Гэрэл', 'гэрэл'], ['Харанхуй', 'харанхуй']]
  .filter(([theme]) => frames[theme + ' 01'])
  .map(([theme, label]) => ({nodeId: frames[theme + ' 01'].id, name: PAGE + ' · ' + label}));
return {removed, screens: Object.keys(frames).length, linked, missing: missing.slice(0, 12)};
