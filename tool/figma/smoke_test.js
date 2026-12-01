// Runs figma_plugin/code.js against a strict stand-in for the Figma API:
// unknown properties or methods, unloaded fonts, bad sizes, bad colours and
// broken prototype links all fail. It is NOT Figma: it only knows the rules
// written here.
//   node tool/figma/smoke_test.js
'use strict';
const assert = require('assert');
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const code = fs.readFileSync(path.join(__dirname, '../../figma_plugin/code.js'), 'utf8');

const COMMON = ['name', 'x', 'y', 'fills', 'opacity'];
const SHAPE = [...COMMON, 'strokes', 'strokeWeight', 'strokeAlign', 'cornerRadius'];
const WRITABLE = {
  FRAME: [...SHAPE, 'clipsContent'],
  RECTANGLE: SHAPE,
  TEXT: [...COMMON, 'fontName', 'characters', 'fontSize', 'lineHeight', 'textAlignHorizontal', 'textAutoResize'],
  PAGE: ['name', 'flowStartingPoints'],
};

function checkColor(c, alpha) {
  const keys = alpha ? ['r', 'g', 'b', 'a'] : ['r', 'g', 'b'];
  assert.deepStrictEqual(Object.keys(c).sort(), keys.sort(), 'colour keys');
  for (const k of keys) assert(c[k] >= 0 && c[k] <= 1, 'colour channel ' + c[k]);
}

function checkPaints(paints) {
  for (const p of paints) {
    if (p.type === 'SOLID') {
      checkColor(p.color, false);
      const opacity = p.opacity === undefined ? 1 : p.opacity;
      assert(opacity >= 0 && opacity <= 1);
    } else {
      assert.strictEqual(p.type, 'GRADIENT_LINEAR');
      let last = -1;
      for (const s of p.gradientStops) {
        checkColor(s.color, true);
        assert(s.position >= last && s.position <= 1, 'gradient order');
        last = s.position;
      }
    }
  }
}

function environment(options = {}) {
  let nextId = 0;
  const loaded = new Set();
  const nodes = new Map();
  const log = { closed: null, reactions: 0, variables: 0, bound: 0, warnings: [] };

  function makeNode(type) {
    const checkRange = (start, end) => {
      assert.strictEqual(type, 'TEXT');
      const length = (data.characters || '').length;
      assert(start >= 0 && start < end && end <= length, `range ${start}-${end} of ${length}`);
    };
    const data = {
      id: '1:' + ++nextId, type, name: type, x: 0, y: 0, width: 100, height: 100,
      children: [], parent: null, reactions: [],
    };
    const methods = {
      resize(w, h) {
        assert(Number.isFinite(w) && Number.isFinite(h) && w >= 0.01 && h >= 0.01, `resize ${w}×${h}`);
        data.width = w;
        data.height = h;
      },
      appendChild(child) {
        assert(['FRAME', 'PAGE'].includes(type), type + ' cannot have children');
        if (child.parent) {
          const list = child.parent.children;
          list.splice(list.indexOf(child), 1);
        }
        data.children.push(child);
        child._data.parent = proxy;
      },
      setRangeFills(start, end, paints) {
        checkRange(start, end);
        checkPaints(paints);
      },
      setRangeFontName(start, end, font) {
        checkRange(start, end);
        assert(loaded.has(font.style), 'font not loaded: ' + font.style);
      },
      setRangeTextDecoration(start, end, decoration) {
        checkRange(start, end);
        assert.strictEqual(decoration, 'UNDERLINE');
      },
      async setReactionsAsync(reactions) {
        for (const r of reactions) {
          assert.strictEqual(r.trigger.type, 'ON_CLICK');
          for (const a of r.actions) {
            if (a.type === 'BACK') continue;
            assert.strictEqual(a.type, 'NODE');
            assert.strictEqual(a.navigation, 'NAVIGATE');
            const target = nodes.get(a.destinationId);
            assert(target && target.parent.type === 'PAGE', 'destination must be a top level frame');
            let from = proxy;
            while (from.parent.type !== 'PAGE') from = from.parent;
            assert.strictEqual(target.parent, from.parent, 'destination on another page');
          }
        }
        data.reactions = reactions;
        log.reactions++;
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
        if (key === 'fills' || key === 'strokes') checkPaints(value);
        if (['x', 'y', 'strokeWeight', 'cornerRadius', 'fontSize', 'opacity'].includes(key)) {
          assert(Number.isFinite(value), `${type}.${key} = ${value}`);
        }
        if (key === 'fontName') assert(loaded.has(value.style), 'font not loaded: ' + value.style);
        if (key === 'characters') {
          assert(target.fontName && loaded.has(target.fontName.style), 'load the font before the text');
          assert(typeof value === 'string' && value.length > 0);
          const rows = value.split('\n');
          target.width = Math.max(...rows.map((r) => r.length)) * 7;
          target.height = rows.length * 18;
        }
        if (key === 'lineHeight') assert(value.unit === 'PIXELS' && value.value > 0);
        target[key] = value;
        return true;
      },
    });
    nodes.set(data.id, proxy);
    return proxy;
  }

  const firstPage = makeNode('PAGE');
  firstPage._data.flowStartingPoints = [];
  if (options.occupied) {
    const old = makeNode('FRAME');
    firstPage.appendChild(old);
  }
  const collections = [];
  const variables = new Map();
  let current = firstPage;

  const attach = (node) => {
    current.appendChild(node);
    return node;
  };
  const figma = {
    get currentPage() { return current; },
    async setCurrentPageAsync(page) { current = page; },
    createPage() {
      if (options.pageLimit) throw new Error('page limit');
      const page = makeNode('PAGE');
      page._data.flowStartingPoints = [];
      return page;
    },
    createFrame: () => attach(makeNode('FRAME')),
    createRectangle: () => attach(makeNode('RECTANGLE')),
    createText: () => attach(makeNode('TEXT')),
    createNodeFromSvg(svg) {
      const m = svg.match(/^<svg width="([\d.]+)" height="([\d.]+)" /);
      assert(m && svg.endsWith('</svg>') && svg.includes('viewBox="'), 'bad svg ' + svg.slice(0, 80));
      assert(!svg.includes('undefined'), 'svg with undefined');
      assert(!/"#[0-9A-Fa-f]{8}"/.test(svg), 'eight digit colour in svg');
      const node = attach(makeNode('FRAME'));
      node.resize(Number(m[1]), Number(m[2]));
      return node;
    },
    async loadFontAsync(font) {
      assert.strictEqual(font.family, 'Roboto');
      assert(['Regular', 'Medium', 'Bold', 'Black'].includes(font.style));
      loaded.add(font.style);
    },
    variables: {
      async getLocalVariableCollectionsAsync() { return collections; },
      async getVariableByIdAsync(id) { return variables.get(id) || null; },
      createVariableCollection(name) {
        if (options.noVariables) throw new Error('variables unavailable');
        const c = { name, modes: [{ modeId: 'm1' }], variableIds: [] };
        collections.push(c);
        return c;
      },
      createVariable(name, collection, type) {
        assert.strictEqual(type, 'COLOR');
        const id = 'v' + variables.size;
        assert(!collection.variableIds.some((i) => variables.get(i).name === name), 'duplicate ' + name);
        const v = { id, name, setValueForMode(mode, value) { assert.strictEqual(mode, 'm1'); checkColor(value, true); } };
        variables.set(id, v);
        collection.variableIds.push(id);
        log.variables++;
        return v;
      },
      setBoundVariableForPaint(paint, field, variable) {
        assert.strictEqual(paint.type, 'SOLID');
        assert.strictEqual(field, 'color');
        assert(variable.id);
        log.bound++;
        return { ...paint, boundVariables: { color: { type: 'VARIABLE_ALIAS', id: variable.id } } };
      },
    },
    viewport: { scrollAndZoomIntoView(list) { assert(list.length > 0); } },
    closePlugin(message) { log.closed = message; },
  };
  return { figma, log, page: () => current, collections };
}

async function run(options, env = environment(options)) {
  const quiet = { log() {}, warn: (m) => env.log.warnings.push(m), error: (e) => env.log.warnings.push(String(e.stack || e)) };
  env.log.closed = null;
  vm.runInNewContext(code, { figma: env.figma, console: quiet });
  for (let i = 0; i < 200 && env.log.closed === null; i++) await new Promise(setImmediate);
  return env;
}

(async () => {
  for (const [label, options] of [
    ['empty file', {}],
    ['file with content', { occupied: true }],
    ['page limit reached', { occupied: true, pageLimit: true }],
    ['no variables', { noVariables: true }],
  ]) {
    const env = await run(options);
    const { log } = env;
    assert(log.closed, label + ': the plugin never closed');
    assert(!log.closed.startsWith('Алдаа'), label + ': ' + log.closed + '\n' + log.warnings.join('\n'));
    assert(!log.closed.includes('Холбоогүй'), label + ': ' + log.closed);
    const screens = env.page().children.filter((n) => / · /.test(n.name));
    assert.strictEqual(screens.length, 46, label + ': screens');
    assert.strictEqual(env.page().flowStartingPoints.length, 2);

    // Every screen is reachable from its theme's home by clicking.
    const byId = new Map(screens.map((s) => [s.id, s]));
    for (const start of env.page().flowStartingPoints) {
      const seen = new Set();
      const queue = [start.nodeId];
      while (queue.length) {
        const id = queue.pop();
        if (seen.has(id)) continue;
        seen.add(id);
        const walk = (n) => {
          for (const r of n.reactions) for (const a of r.actions) if (a.destinationId) queue.push(a.destinationId);
          n.children.forEach(walk);
        };
        walk(byId.get(id));
      }
      assert.strictEqual(seen.size, 46, `${label}: only ${seen.size} screens reachable from ${start.name}`);
    }
    if (options.noVariables) assert(log.closed.includes('хувьсагч'));
    console.log(`ok  ${label}: ${log.reactions} links, ${log.variables} variables, ${log.bound} bound paints`);

    if (label === 'empty file') {
      // Running twice must reuse the colour variables.
      const before = log.variables;
      await run(options, env);
      assert(!env.log.closed.startsWith('Алдаа'), 'second run: ' + env.log.closed);
      assert.strictEqual(log.variables, before, 'variables duplicated');
      assert.strictEqual(env.collections.length, 3);
      console.log('ok  second run reuses variables');
    }
  }
})().catch((error) => {
  console.error('FAILED:', error.message);
  process.exit(1);
});
