// Runs figma_slides_plugin/code.js against a strict stand-in for the Figma API
// and checks the assignment's format rules. It is NOT Figma: it cannot measure
// text, so whether the text fits a slide is checked with the HTML preview.
//   node tool/figma/slides_smoke_test.js
'use strict';
const assert = require('assert');
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const code = fs.readFileSync(path.join(__dirname, '../../figma_slides_plugin/code.js'), 'utf8');

const SHAPE = ['name', 'x', 'y', 'fills', 'cornerRadius'];
const WRITABLE = {
  // A slide cannot be moved or resized.
  SLIDE: ['name', 'fills'],
  FRAME: [...SHAPE, 'clipsContent'],
  RECTANGLE: SHAPE,
  TEXT: ['x', 'y', 'fills', 'fontName', 'characters', 'fontSize', 'lineHeight',
    'textAlignHorizontal', 'textAutoResize'],
  PAGE: ['name', 'flowStartingPoints'],
};

function environment({ slides, occupied, pageLimit, fonts = ['Regular', 'Bold', 'Italic'] } = {}) {
  let nextId = 0;
  const loaded = new Set();
  const images = new Set();
  const nodes = [];
  const log = { closed: null, errors: [] };

  function makeNode(type) {
    const data = {
      id: '1:' + ++nextId, type, name: type, x: 0, y: 0, width: 100, height: 36,
      children: [], parent: null, reactions: [], pluginData: {},
    };
    if (type === 'SLIDE') Object.assign(data, { width: 1920, height: 1080 });
    const methods = {
      resize(w, h) {
        assert(type !== 'SLIDE', 'a slide cannot be resized');
        assert(w >= 0.01 && h >= 0.01 && Number.isFinite(w + h), `resize ${w}×${h}`);
        data.width = w;
        data.height = h;
      },
      appendChild(child) {
        assert(['FRAME', 'PAGE', 'SLIDE'].includes(type), type + ' cannot have children');
        if (child.parent) child.parent.children.splice(child.parent.children.indexOf(child), 1);
        data.children.push(child);
        child._data.parent = proxy;
      },
      setPluginData(key, value) { data.pluginData[key] = value; },
      getPluginData(key) { return data.pluginData[key] || ''; },
      async setReactionsAsync(reactions) {
        assert(!slides, 'a deck needs no prototype links');
        data.reactions = reactions;
      },
    };
    const proxy = new Proxy(data, {
      get(target, key) {
        if (key === '_data') return target;
        if (key in methods) return methods[key];
        if (key in target) return target[key];
        if (typeof key === 'symbol' || key === 'then') return undefined;
        throw new Error(`${type} has no property ${String(key)}`);
      },
      set(target, key, value) {
        assert((WRITABLE[type] || []).includes(key), `${type}.${String(key)} is not writable`);
        if (key === 'fills') {
          for (const p of value) {
            if (p.type === 'IMAGE') assert(images.has(p.imageHash), 'unknown image');
            else for (const c of Object.values(p.color)) assert(c >= 0 && c <= 1, 'colour');
          }
        }
        if (key === 'x' || key === 'y') assert(Number.isFinite(value), key + ' = ' + value);
        if (['characters', 'fontSize', 'textAutoResize'].includes(key)) {
          assert(target.fontName && loaded.has(target.fontName.style), 'load the font first');
        }
        if (key === 'characters') assert(typeof value === 'string' && value.length > 0);
        target[key] = value;
        return true;
      },
    });
    nodes.push(proxy);
    return proxy;
  }

  const first = makeNode('PAGE');
  first._data.flowStartingPoints = [];
  // A new deck holds one empty slide; Slides has no flow starting points.
  const deck = [];
  if (slides) {
    delete first._data.flowStartingPoints;
    const blank = makeNode('SLIDE');
    first.appendChild(blank);
    deck.push(blank);
  }
  if (occupied) {
    const old = makeNode('FRAME');
    first.appendChild(old);
    first._data.flowStartingPoints = [{ nodeId: old.id, name: 'Хуучин урсгал' }];
  }
  let current = first;
  const attach = (node) => { current.appendChild(node); return node; };
  const figma = {
    get currentPage() { return current; },
    async setCurrentPageAsync(page) { current = page; },
    createPage() {
      if (pageLimit) throw new Error('page limit');
      const page = makeNode('PAGE');
      page._data.flowStartingPoints = [];
      return page;
    },
    editorType: slides ? 'slides' : 'figma',
    createFrame() {
      assert(!slides, 'a deck is made of slides');
      return attach(makeNode('FRAME'));
    },
    createRectangle: () => attach(makeNode('RECTANGLE')),
    createText: () => attach(makeNode('TEXT')),
    base64Decode: (s) => Buffer.from(s, 'base64'),
    createImage(bytes) {
      assert.strictEqual(bytes.subarray(1, 4).toString(), 'PNG');
      assert(bytes.readUInt32BE(16) <= 4096 && bytes.readUInt32BE(20) <= 4096, 'image too large');
      const hash = 'img' + images.size;
      images.add(hash);
      return { hash };
    },
    async listAvailableFontsAsync() {
      return fonts.map((style) => ({ fontName: { family: 'Times New Roman', style } }));
    },
    async loadFontAsync(font) {
      assert.strictEqual(font.family, 'Times New Roman');
      assert(fonts.includes(font.style));
      loaded.add(font.style);
    },
    viewport: { scrollAndZoomIntoView(list) { assert(list.length > 0); } },
    closePlugin(message) { log.closed = message; },
  };
  if (slides) {
    // The functions the Slides editor adds, and the one it lacks.
    figma.createSlide = () => {
      const slide = attach(makeNode('SLIDE'));
      deck.push(slide);
      return slide;
    };
    figma.getSlideGrid = () => [[...deck]];
    delete figma.createPage;
  }
  return { figma, log, page: () => current };
}

async function run(options) {
  const env = environment(options);
  const quiet = { log() {}, warn() {}, error: (e) => env.log.errors.push(String(e.stack || e)) };
  vm.runInNewContext(code, { figma: env.figma, console: quiet });
  for (let i = 0; i < 200 && env.log.closed === null; i++) await new Promise(setImmediate);
  assert(env.log.closed, 'the plugin never closed');
  return env;
}

const texts = (node) => (node.type === 'TEXT' ? [node] : node.children.flatMap(texts));

(async () => {
  for (const [label, options] of [
    ['empty file', {}],
    ['Slides deck', { slides: true }],
    ['file with content', { occupied: true }],
    ['page limit reached', { occupied: true, pageLimit: true }],
  ]) {
    const env = await run(options);
    const S = options.slides ? 2 : 1;
    const hint = options.slides ? ' Эхэнд байгаа хоосон слайдыг устгана уу.' : '';
    assert.strictEqual(env.log.closed, '13 слайд үүслээ.' + hint, env.log.errors.join('\n'));
    const slides = env.page().children.filter((n) => /^\d\d /.test(n.name));
    assert.strictEqual(slides.length, 13);

    let count = 0;
    for (const slide of slides) {
      assert.strictEqual(slide.type, options.slides ? 'SLIDE' : 'FRAME');
      assert.strictEqual(slide.width, 960 * S);
      assert.strictEqual(slide.height, 540 * S);
      for (const n of slide.children) {
        assert(n.x >= 0 && n.y >= 0 && n.x + n.width <= 960 * S, `${slide.name}: off the slide`);
        if (n.type === 'RECTANGLE') assert(n.y + n.height <= 540 * S, `${slide.name}: too low`);
      }
      for (const t of texts(slide)) {
        assert.strictEqual(t.fontName.family, 'Times New Roman');
        assert.strictEqual(t.fontSize, 24 * S);
        assert.deepStrictEqual({ ...t.lineHeight }, { unit: 'PERCENT', value: 150 });
        assert.strictEqual(t.textAutoResize, 'HEIGHT');
        assert(t.x >= 0 && t.x + t.width <= 960 * S, `${slide.name}: text off the side`);
        count++;
      }
    }

    // The sections the assignment lists, in this order.
    const all = slides.map((s) => texts(s).map((t) => t.characters).join('\n'));
    let at = -1;
    for (const section of ['ҮГИЙН БААТАР', 'Зорилго', 'Зорилт', 'Онолын судалгаа',
      'Ижил төстэй систем', 'Дүгнэлт', 'Ашигласан материал']) {
      const found = all.findIndex((t, i) => i > at && t.split('\n')[0 + (section === 'ҮГИЙН БААТАР' ? 2 : 0)].startsWith(section));
      assert(found > at, 'section missing or out of order: ' + section);
      at = found;
    }
    // Every citation has an entry and every entry is cited.
    const body = all.slice(0, 11).join('\n');
    const cited = new Set();
    for (const m of body.matchAll(/\[(\d+(?:[–,] ?\d+)*)\]/g)) {
      for (const part of m[1].split(/, ?/)) {
        const [a, b = a] = part.split('–').map(Number);
        for (let n = a; n <= b; n++) cited.add(n);
      }
    }
    const listed = new Set([...all.slice(11).join('\n').matchAll(/^\[(\d+)\]/gm)].map((m) => +m[1]));
    assert.deepStrictEqual([...cited].sort((a, b) => a - b), [...listed].sort((a, b) => a - b));

    // Clicking walks through the whole deck.
    for (let i = 0; !options.slides && i + 1 < slides.length; i++) {
      assert.strictEqual(slides[i].reactions[0].actions[0].destinationId, slides[i + 1].id);
    }
    if (!options.slides) {
      const flows = env.page().flowStartingPoints;
      assert.strictEqual(flows[flows.length - 1].nodeId, slides[0].id);
      // On a shared page the flow that was already there survives.
      assert.strictEqual(flows.length, options.pageLimit ? 2 : 1);
    }
    console.log(`ok  ${label}: 13 slides, ${count} texts, ${listed.size} references`);
  }

  const missing = await run({ fonts: ['Italic'] });
  assert(missing.log.closed.startsWith('Алдаа: Times New Roman олдсонгүй'), missing.log.closed);
  assert.strictEqual(missing.page().children.length, 0, 'drew without the font');
  console.log('ok  stops when Times New Roman is missing');
})().catch((error) => {
  console.error('FAILED:', error.message);
  process.exit(1);
});
