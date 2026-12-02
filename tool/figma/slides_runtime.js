// Draws the course presentation in Figma. tool/make_slides.py puts the DECK
// constant (slide text, layout and screenshots) in front of this file.
//
// The assignment asks for Times New Roman, 24 pt and 1.5 line spacing. The
// layout is made for 960 × 540, a 13.33 × 7.5 inch slide in points, where 24 is
// 24 pt. Every text on every slide uses exactly these settings.
//
// It runs in both editors. A Figma Design file gets 960 × 540 frames. A Figma
// Slides deck has fixed 1920 × 1080 slides, so there everything is drawn twice
// as large: the same slide, with the font reading 48.
'use strict';

const SLIDES_EDITOR = figma.editorType === 'slides';
const S = SLIDES_EDITOR ? 2 : 1;
const SIZE = 24;
const FAMILY = 'Times New Roman';
const fonts = {};

function paint(hex) {
  const n = parseInt(hex.slice(1), 16);
  return {
    type: 'SOLID',
    color: { r: (n >> 16) / 255, g: ((n >> 8) & 255) / 255, b: (n & 255) / 255 },
  };
}

function rect(parent, x, y, w, h, color, radius) {
  const node = figma.createRectangle();
  parent.appendChild(node);
  node.resize(w * S, h * S);
  node.x = x * S;
  node.y = y * S;
  node.fills = [paint(color)];
  if (radius) node.cornerRadius = radius * S;
  return node;
}

// A text of fixed width whose height follows its lines. Positions, sizes and
// the returned height are all in the 960 × 540 layout's units.
function text(parent, value, x, y, w, options = {}) {
  const node = figma.createText();
  parent.appendChild(node);
  node.fontName = options.bold ? fonts.bold : fonts.regular;
  node.characters = value;
  node.fontSize = SIZE * S;
  node.lineHeight = { unit: 'PERCENT', value: 150 };
  node.fills = [paint(options.color || DECK.colors.text)];
  node.textAlignHorizontal = options.align || 'LEFT';
  node.resize(w * S, 36 * S);
  node.textAutoResize = 'HEIGHT';
  node.x = x * S;
  node.y = y * S;
  return { height: node.height / S };
}

// Draws one item at (x, y) and returns the height it took.
function item(frame, it, x, y, w, dark) {
  const color = it.color || (dark ? DECK.colors.onDark : DECK.colors.text);
  if (it.t === 'space') return it.h;
  if (it.t === 'p') {
    return text(frame, it.s, x, y, w, { bold: it.bold, color, align: it.align }).height;
  }
  if (it.t === 'bullet') {
    const mark = text(frame, it.mark, x, y, 30, { color: DECK.colors.accent, bold: true });
    const body = text(frame, it.s, x + 32, y, w - 32, { color });
    return Math.max(mark.height, body.height);
  }
  if (it.t === 'note') {
    const back = rect(frame, x, y, w, 36, DECK.colors.note, 10);
    const body = text(frame, it.s, x + 14, y + 6, w - 28, { bold: it.bold });
    back.resize(w * S, (body.height + 12) * S);
    return body.height + 12;
  }
  if (it.t === 'table') {
    let top = y;
    it.rows.forEach((row, r) => {
      const head = r === 0;
      const fill = head ? DECK.colors.header : r % 2 ? DECK.colors.row : DECK.colors.note;
      const back = rect(frame, x, top, w, 36, fill);
      let left = x;
      let height = 36;
      row.forEach((cell, c) => {
        const node = text(frame, cell, left + 8, top + 3, it.widths[c] - 16, {
          bold: head || (c === 0 && it.firstBold),
          color: head ? DECK.colors.onDark : DECK.colors.text,
        });
        height = Math.max(height, node.height);
        left += it.widths[c];
      });
      back.resize(w * S, (height + 6) * S);
      top += height + 6 + 2;
    });
    return top - y;
  }
  throw new Error('Танихгүй элемент: ' + it.t);
}

function picture(frame, name, x, y, w, h) {
  const image = figma.createImage(figma.base64Decode(DECK.images[name]));
  const node = rect(frame, x, y, w, h, DECK.colors.note, 14);
  node.name = name;
  node.fills = [{ type: 'IMAGE', scaleMode: 'FILL', imageHash: image.hash }];
}

async function loadTimes() {
  const available = (await figma.listAvailableFontsAsync())
    .map((f) => f.fontName)
    .filter((f) => f.family === FAMILY);
  const pick = (wanted) => available.find((f) => f.style.toLowerCase() === wanted);
  fonts.regular = pick('regular') || pick('roman');
  fonts.bold = pick('bold');
  // The font is one of the graded rules, so nothing else may stand in for it.
  if (!fonts.regular || !fonts.bold) {
    throw new Error('Times New Roman олдсонгүй. Figma компьютерийн апп дээр ажиллуулна уу.');
  }
  await figma.loadFontAsync(fonts.regular);
  await figma.loadFontAsync(fonts.bold);
}

async function targetPage() {
  const current = figma.currentPage;
  if (current.children.length === 0) {
    current.name = 'Илтгэл';
    return { page: current, top: 0 };
  }
  try {
    const page = figma.createPage();
    page.name = 'Илтгэл';
    await figma.setCurrentPageAsync(page);
    return { page, top: 0 };
  } catch (error) {
    // Page limit reached: draw below what is already on this page.
    const bottom = Math.max(...current.children.map((n) => n.y + n.height));
    return { page: current, top: bottom + 200 };
  }
}

// The empty page a new deck starts with would be shown before the title.
function blankSlides() {
  try {
    return figma.getSlideGrid().flat().filter((n) => n.children.length === 0).length;
  } catch (error) {
    return 0;
  }
}

// Where the slides go: a new slide at the end of a deck, or a frame in a row.
async function canvas() {
  if (SLIDES_EDITOR) {
    return () => figma.createSlide();
  }
  const { page, top } = await targetPage();
  return (index) => {
    const frame = figma.createFrame();
    page.appendChild(frame);
    frame.resize(960, 540);
    frame.x = index * 1040;
    frame.y = top;
    frame.clipsContent = true;
    return frame;
  };
}

// A Design file needs prototype links to be presented; a deck advances itself.
async function link(frames) {
  for (let i = 0; i + 1 < frames.length; i++) {
    await frames[i].setReactionsAsync([{
      trigger: { type: 'ON_CLICK' },
      actions: [{
        type: 'NODE',
        destinationId: frames[i + 1].id,
        navigation: 'NAVIGATE',
        transition: { type: 'DISSOLVE', duration: 0.2, easing: { type: 'EASE_OUT' } },
      }],
    }]);
  }
  // Added to the page's flows: a design prototype on the same page keeps its own.
  const page = figma.currentPage;
  page.flowStartingPoints = [...page.flowStartingPoints, { nodeId: frames[0].id, name: 'Илтгэл' }];
}

async function main() {
  await loadTimes();
  const blank = SLIDES_EDITOR ? blankSlides() : 0;
  const create = await canvas();
  const frames = DECK.slides.map((slide, index) => {
    const frame = create(index);
    frame.name = String(index + 1).padStart(2, '0') + ' ' + slide.name;
    frame.fills = [paint(slide.dark ? DECK.colors.header : DECK.colors.background)];
    if (slide.title) {
      rect(frame, 0, 0, 960, 68, DECK.colors.header);
      rect(frame, 0, 68, 960, 4, DECK.colors.gold);
      text(frame, slide.title, 40, 16, 800, { bold: true, color: DECK.colors.onDark });
      text(frame, String(index + 1), 860, 16, 60, { color: DECK.colors.onDark, align: 'RIGHT' });
    }
    for (const stack of slide.stacks) {
      let y = stack.y;
      for (const it of stack.items) {
        y += item(frame, it, stack.x, y, stack.w, slide.dark) + stack.gap;
      }
      // Figma wraps with its own metrics: say so if anything runs off.
      if (y - stack.gap > 540) frame.setPluginData('overflow', String(Math.round(y)));
    }
    for (const p of slide.pictures) picture(frame, p.name, p.x, p.y, p.w, p.h);
    return frame;
  });

  if (!SLIDES_EDITOR) await link(frames);
  try {
    figma.viewport.scrollAndZoomIntoView(frames);
  } catch (error) {
    console.warn(error);
  }
  const overflow = frames.filter((f) => f.getPluginData('overflow')).map((f) => f.name);
  figma.closePlugin(
    frames.length + ' слайд үүслээ.' +
      (blank ? ' Эхэнд байгаа хоосон слайдыг устгана уу.' : '') +
      (overflow.length ? ' Анхаар: бичвэр багтаагүй байж магадгүй — ' + overflow.join(', ') : ''),
  );
}

main().catch((error) => {
  console.error(error);
  figma.closePlugin('Алдаа: ' + error.message);
});
