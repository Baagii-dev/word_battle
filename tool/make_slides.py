#!/usr/bin/env python3
"""Builds the course presentation as a Figma Slides / Design development plugin.

  python3 tool/make_slides.py              # needs docs/screenshots
  node tool/figma/slides_smoke_test.js     # checks the plugin without Figma

The slides follow the assignment's rules: Times New Roman, 24 pt, 1.5 line
spacing, and the sections title, aim, objectives, theory, similar systems,
conclusion and references. Edit the text here and run both commands again.

Writes figma_slides_plugin/, docs/ugiin_baatar_iltgel_figma.zip and
docs/iltgeliin_bichver.txt (all slide text, for the spelling check).
With an argument it also writes an HTML preview there, used to check that
every slide's text fits.
"""
import base64
import html
import json
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLUGIN = ROOT / 'figma_slides_plugin'
SHOTS = ROOT / 'docs' / 'screenshots' / 'light'

MANIFEST = {
    'name': 'Үгийн Баатар — илтгэл үүсгэгч',
    'id': 'ugiin-baatar-slides-builder',
    'api': '1.0.0',
    'main': 'code.js',
    'editorType': ['figma', 'slides'],
    'documentAccess': 'dynamic-page',
    'networkAccess': {'allowedDomains': ['none']},
}

COLORS = {
    'background': '#FBF6EA', 'header': '#1F2A44', 'onDark': '#FFFFFF',
    'text': '#2B2018', 'accent': '#A8351F', 'gold': '#E9B44C',
    'note': '#F1E3C0', 'row': '#FFFFFF',
}
GOLD = COLORS['gold']
# Width over height of the exported phone screens.
PHONE = 786 / 1704


def p(s, **extra):
    return {'t': 'p', 's': s, **extra}


def bullets(*lines, mark='•'):
    return [{'t': 'bullet', 's': s, 'mark': mark} for s in lines]


def numbered(*lines):
    return [{'t': 'bullet', 's': s, 'mark': f'{n}.'} for n, s in enumerate(lines, 1)]


def note(s, **extra):
    return {'t': 'note', 's': s, **extra}


def table(widths, *rows, first_bold=True):
    return {'t': 'table', 'widths': widths, 'rows': [list(r) for r in rows],
            'firstBold': first_bold}


def space(h):
    return {'t': 'space', 'h': h}


def stack(items, x=40, y=92, w=880, gap=10):
    return {'x': x, 'y': y, 'w': w, 'gap': gap, 'items': items}


def phones(names, x, y, h, gap=14):
    w = round(h * PHONE)
    return [{'name': n, 'x': x + i * (w + gap), 'y': y, 'w': w, 'h': h}
            for i, n in enumerate(names)]


def slide(name, title, stacks, pictures=(), dark=False):
    return {'name': name, 'title': title, 'stacks': stacks,
            'pictures': list(pictures), 'dark': dark}


SLIDES = [
    slide('Гарчиг', None, [stack([
        p('[Сургуулийн нэр]'),
        p('F.ITM309 Мобайл технологи · Бие даалтын ажил'),
        space(30),
        p('ҮГИЙН БААТАР', bold=True, color=GOLD),
        p('Монгол үгийн тулаант адал явдалт тоглоом', bold=True),
        space(30),
        p('Гүйцэтгэсэн: [Багийн гишүүдийн нэр, код]'),
        p('Удирдсан багш: [Багшийн нэр]'),
        space(30),
        p('2026 он'),
    ], x=60, y=48, w=600, gap=4)], phones(['home'], 695, 40, 460), dark=True),

    slide('Зорилго', 'Зорилго', [stack([
        note('Монгол хэлний үгийн санг тоглоомоор баяжуулахад туслах, монгол үлгэр '
             'болон «Монголын нууц товчоо»-той танилцуулах үгийн тулаант адал явдалт '
             'гар утасны аппликейшн хөгжүүлэх.', bold=True),
        space(10),
        p('Үндэслэл', bold=True, color=COLORS['accent']),
        *bullets(
            'Дижитал тоглоом хоёрдогч хэлний үг сурахад эерэг нөлөөтэй [2].',
            'Үзсэн апп-уудад монгол үгийн тулаант тоглоом байсангүй [5–10].',
        ),
    ], y=100)]),

    slide('Зорилт', 'Зорилт', [stack(numbered(
        'Тоглоомд суурилсан сургалтын онол болон ашиглах технологийг судлах.',
        'Гадаад, дотоодын ижил төстэй апп-уудыг харьцуулан судлах.',
        'Тоглоомын дүрэм, функцийг тодорхойлж, UI/UX загвар гаргах.',
        'Flutter технологиор аппликейшнийг хөгжүүлэх.',
        'Аппликейшнийг тестлэж, үр дүнг үнэлэх.',
    ), y=110, gap=22)]),

    slide('Онол: сургалт', 'Онолын судалгаа: тоглоомоор суралцах', [stack([
        *bullets(
            'Тоглоомд суурилсан сургалтыг танин мэдэхүй, сэдэлжилт, сэтгэл хөдлөл, '
            'нийгэм, соёлын талаас нь хамтад авч үзэх шаардлагатай [1].',
            '21 судалгааны тоймоор дижитал тоглоом хоёрдогч хэлний үгийг сурч тогтоох, '
            'суралцах сэдэлд ерөнхийдөө эерэг нөлөө үзүүлжээ [2].',
            'Бидний санаа: үг бүтээх нь тоглоомын гол үйлдэл байж, үлгэр, шагнал, ахиц '
            'нь сэдэл өгнө.',
        ),
        space(6),
        note('Манай тоглоом эх хэлний үгийн санд хэрхэн нөлөөлөхийг туршиж хэмжээгүй.'),
    ], y=100, gap=16)]),

    slide('Онол: технологи', 'Онолын судалгаа: технологи ба алгоритм', [stack([
        *bullets(
            'Flutter нь нэг кодоо олон платформд дахин ашиглах боломжтой UI '
            'хэрэгслийн багц [3].',
            'Үгийн сан: dict-mn толиос бэлтгэсэн 68 323 үг [4].',
            'Тавцан: эхлээд түгээмэл үгийн үсгийг байрлуулж, үлдсэн нүдийг давтамжийн '
            'жинтэй үсгээр дүүргэнэ. Ингэснээр тоглогч гацахгүй.',
            'Гэмтэл: урт × 10 + хүч × 5, ховор ба алтан үсэг бүрд +15.',
            'Дайсны сул талд тохирсон үг 1.5 дахин хүчтэй.',
        ),
    ], y=96, gap=12)]),

    slide('Ижил төстэй: гадаад', 'Ижил төстэй системийн судалгаа: гадаад', [stack([
        table([270, 400, 210],
              ('Апп', 'Онцлог', 'Үгийн хэл'),
              ('Bookworm Adventures, 2006 [5]',
               'Үсгээр үг бүтээх, дүрд тоглох (RPG) тулаан хосолсон', 'Англи'),
              ('Letter Quest, 2014 [6]',
               'Үгийн тоглоом ба RPG хосолсон; үгээр мангастай тулалдана', 'Зөвхөн англи'),
              ('Words of Wonders [7]',
               'Үсэг холбож кроссвордын далд үгсийг олно',
               '35 хэл; монгол хэл алга')),
        space(8),
        note('Давуу тал: үг бүтээхийг тулаан, адал явдалтай холбосон. Дутагдал: '
             'монгол үггүй.'),
    ], y=96)]),

    slide('Ижил төстэй: дотоод', 'Ижил төстэй систем: дотоод, монгол хэлт', [stack([
        table([250, 420, 210],
              ('Апп', 'Онцлог', 'Хөгжүүлэгч'),
              ('ҮГЛЭ, вэб [8]',
               'Өдөр бүр 5 үсэгтэй үгийг 6 оролдлогоор таана', 'Г. Батмэнд'),
              ('Үг Таавар [9]',
               'Үсэг холбож кроссворд шийднэ; интернэтгүй тоглоно', 'Kilem'),
              ('Үг Олох [10]',
               'Үсэг холбож кроссворд шийднэ; интернэтгүй тоглоно', 'Kilem')),
        space(8),
        note('Давуу тал: монгол үгтэй, энгийн дүрэмтэй. Дутагдал: тайлбарт нь тулаан, '
             'үлгэрийн агуулга дурдаагүй.'),
    ], y=96)]),

    slide('Харьцуулалт', 'Судалгааны нэгтгэл ба бидний санаа', [stack([
        table([340, 170, 180, 190],
              ('Боломж', 'Гадаад RPG [5, 6]', 'Монгол апп [8–10]', 'Үгийн Баатар'),
              ('Монгол үг', 'Үгүй', 'Тийм', 'Тийм'),
              ('Тулаант адал явдал', 'Тийм', 'Үгүй', 'Тийм'),
              ('Монгол үлгэр, түүх', 'Үгүй', 'Үгүй', 'Тийм'),
              ('Эр, эм үгийн дүрэм', 'Үгүй', 'Үгүй', 'Тийм')),
        space(8),
        note('Санаа: гадаад RPG-ийн тулааныг монгол үг, үлгэр, «Нууц товчоо»-той '
             'нэгтгэх. Харьцуулалтыг апп-ын нийтэд нээлттэй тайлбарт үндэслэв.'),
    ], y=92)]),

    slide('UI/UX дизайн', 'UI/UX дизайн', [stack([
        *bullets(
            'Figma дизайн: 25 дэлгэц',
            'Гэрэл ба харанхуй горим',
            'Дарж үзэх прототип',
            'Том үсгийн нүд, тод товч',
            'Бичвэрийн ялгарал ≥ 4.5:1',
        ),
    ], y=110, w=300, gap=14)], phones(['home', 'map', 'battle_word'], 366, 104, 400)),

    slide('Хэрэгжүүлэлт ба тест', 'Хэрэгжүүлэлт ба тестийн үр дүн', [stack([
        *bullets(
            'Flutter; тоглоомын дүрэм дэлгэцийн кодоос тусдаа.',
            '5 үлгэр, «Нууц товчоо»-ны 12 бүлгийн товчлол [11].',
            'Ахиц утсан дээр JSON хэлбэрээр хадгалагдана.',
            '106 тест тэнцсэн; кодын мөрийн 97.4%-ийг хамарсан.',
            'iPhone 15 Pro симулятор: автомат тест 17 үеийг дуустал тоглосон.',
            'Симуляц: эхлэгч робот 73–100%, хамгийн сайн үг сонгодог робот '
            '96–100% ялсан.',
        ),
    ], y=92, w=650, gap=6)], phones(['obstacle'], 718, 100, 420)),

    slide('Дүгнэлт', 'Дүгнэлт', [stack([
        *bullets(
            'Монгол үг, үлгэр, түүхийг тулаант адал явдалтай хослуулсан аппликейшн '
            'бүтээв.',
            'Судалгаа, дүрэм, UI/UX загвар, код, тестийн зорилтуудыг гүйцэтгэв.',
            'Дутуу: бодит хэрэглэгчийн туршилт, Android дээрх шалгалт, түүхэн агуулгын '
            'мэргэжлийн хяналт.',
            'Цаашид: хүмүүсээр туршуулж тэнцвэрийг тааруулах, ахицыг үүлэн санд '
            'хадгалах.',
        ),
        space(8),
        note('Анхаарал тавьсанд баярлалаа.', bold=True),
    ], y=96, gap=12)]),

    slide('Ашигласан материал 1', 'Ашигласан материал', [stack([
        p('[1] Plass, J. L., Homer, B. D., & Kinzer, C. K. (2015). Foundations of '
          'game-based learning. Educational Psychologist, 50(4), 258–283.'),
        p('[2] Zou, D., Huang, Y., & Xie, H. (2021). Digital game-based vocabulary '
          'learning: where are we and where are we going? Computer Assisted Language '
          'Learning, 34(5–6), 751–777.'),
        p('[3] Flutter architectural overview. '
          'https://docs.flutter.dev/resources/architectural-overview'),
        p('[4] dict-mn: Монгол үгийн алдаа шалгах толь. '
          'https://github.com/bataak/dict-mn'),
        p('[5] Bookworm Adventures. '
          'https://en.wikipedia.org/wiki/Bookworm_Adventures'),
    ], y=84, gap=4)]),

    slide('Ашигласан материал 2', 'Ашигласан материал', [stack([
        p('[6] Letter Quest: Grimm’s Journey. https://store.steampowered.com/app/328730'),
        p('[7] Words of Wonders. https://apps.apple.com/app/id1369521645'),
        p('[8] Unread туршив: «ҮГЛЭ» тоглоом. https://unread.today/c/techworm-ugle'),
        p('[9] Үг Таавар. https://play.google.com/store/apps/details?id=com.word.ug.taabar'),
        p('[10] Үг Олох. https://play.google.com/store/apps/details?id=com.ug.oloh'),
        p('[11] Монголын нууц товчоо. https://nuutstovchoo.com'),
        p('Вэб эх сурвалжуудыг 2026.12.02-нд үзсэн.'),
    ], y=84, gap=4)]),
]


def strings(s):
    """Every piece of text on a slide, in reading order."""
    if s['title']:
        yield s['title']
    for st in s['stacks']:
        for it in st['items']:
            if 's' in it:
                yield it['s']
            for row in it.get('rows', []):
                yield ' | '.join(row)


def preview(images):
    """The same layout as the plugin, drawn by a browser for checking."""
    def style(**values):
        return ';'.join(f'{k.replace("_", "-")}:{v}' for k, v in values.items())

    def block(content, color, bold=False, align='left', extra=''):
        return (f'<div style="{style(color=color, text_align=align.lower(), font_weight=700 if bold else 400)};'
                f'{extra}">{html.escape(content)}</div>')

    out = ['<!doctype html><meta charset="utf-8"><style>body{margin:0;width:1940px;background:#f0f;'
           'display:grid;grid-template-columns:960px 960px;gap:20px;'
           "font:24px/36px 'Times New Roman';overflow-wrap:anywhere}"
           '.s{position:relative;width:960px;height:540px;overflow:hidden}'
           '.a{position:absolute}.a div{box-sizing:border-box}</style>']
    for index, s in enumerate(SLIDES):
        dark = s['dark']
        bg = COLORS['header'] if dark else COLORS['background']
        out.append(f'<div class="s" style="background:{bg}">')
        if s['title']:
            out.append(f'<div class="a" style="left:0;top:0;width:960px;height:68px;background:{COLORS["header"]};'
                       f'border-bottom:4px solid {GOLD}"></div>')
            out.append(f'<div class="a" style="left:40px;top:16px;width:800px">{block(s["title"], "#fff", True)}</div>')
            out.append(f'<div class="a" style="left:860px;top:16px;width:60px">{block(str(index + 1), "#fff", align="right")}</div>')
        for st in s['stacks']:
            out.append(f'<div class="a stack" data-slide="{index + 1}" style="left:{st["x"]}px;top:{st["y"]}px;'
                       f'width:{st["w"]}px;display:flex;flex-direction:column;gap:{st["gap"]}px">')
            for it in st['items']:
                color = it.get('color') or (COLORS['onDark'] if dark else COLORS['text'])
                if it['t'] == 'space':
                    out.append(f'<div style="height:{it["h"]}px"></div>')
                elif it['t'] == 'p':
                    out.append(block(it['s'], color, it.get('bold'), it.get('align', 'left')))
                elif it['t'] == 'bullet':
                    out.append('<div style="display:flex">'
                               + block(it['mark'], COLORS['accent'], True, extra='width:32px;flex:none')
                               + block(it['s'], color, extra=f'width:{st["w"] - 32}px') + '</div>')
                elif it['t'] == 'note':
                    out.append(block(it['s'], COLORS['text'], it.get('bold'),
                                     extra=f'background:{COLORS["note"]};border-radius:10px;padding:6px 14px'))
                else:
                    out.append('<div style="display:flex;flex-direction:column;gap:2px;margin-bottom:2px">')
                    for r, row in enumerate(it['rows']):
                        fill = COLORS['header'] if r == 0 else COLORS['row'] if r % 2 else COLORS['note']
                        out.append(f'<div style="display:flex;background:{fill}">')
                        for c, cell in enumerate(row):
                            bold = r == 0 or (c == 0 and it['firstBold'])
                            out.append(block(cell, '#fff' if r == 0 else COLORS['text'], bold,
                                             extra=f'width:{it["widths"][c]}px;padding:3px 8px'))
                        out.append('</div>')
                    out.append('</div>')
            out.append('</div>')
        for pic in s['pictures']:
            out.append(f'<img class="a" src="data:image/png;base64,{images[pic["name"]]}" '
                       f'style="left:{pic["x"]}px;top:{pic["y"]}px;width:{pic["w"]}px;height:{pic["h"]}px;'
                       'border-radius:14px;object-fit:cover">')
        out.append('</div>')
    return ''.join(out)


def main():
    for s in SLIDES:
        for st in s['stacks']:
            for it in st['items']:
                if it['t'] == 'table':
                    assert sum(it['widths']) == st['w'], (s['name'], sum(it['widths']))
        for pic in s['pictures']:
            assert pic['x'] + pic['w'] <= 960 and pic['y'] + pic['h'] <= 540, (s['name'], pic)
    names = sorted({pic['name'] for s in SLIDES for pic in s['pictures']})
    images = {n: base64.b64encode((SHOTS / f'{n}.png').read_bytes()).decode() for n in names}

    PLUGIN.mkdir(exist_ok=True)
    deck = {'colors': COLORS, 'images': images, 'slides': SLIDES}
    runtime = (ROOT / 'tool' / 'figma' / 'slides_runtime.js').read_text(encoding='utf-8')
    (PLUGIN / 'code.js').write_text(
        f'const DECK = {json.dumps(deck, ensure_ascii=False)};\n{runtime}', encoding='utf-8')
    (PLUGIN / 'manifest.json').write_text(
        json.dumps(MANIFEST, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')

    text = []
    for index, s in enumerate(SLIDES):
        text += [f'--- Слайд {index + 1}: {s["name"]} ---', *strings(s), '']
    (ROOT / 'docs' / 'iltgeliin_bichver.txt').write_text('\n'.join(text), encoding='utf-8')

    archive = ROOT / 'docs' / 'ugiin_baatar_iltgel_figma.zip'
    with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as z:
        for f in sorted(PLUGIN.iterdir()):
            if not f.name.startswith('.'):
                z.write(f, f'figma_slides_plugin/{f.name}')

    if len(sys.argv) > 1:
        Path(sys.argv[1]).write_text(preview(images), encoding='utf-8')
    print(len(SLIDES), 'slides →', PLUGIN)


if __name__ == '__main__':
    main()
