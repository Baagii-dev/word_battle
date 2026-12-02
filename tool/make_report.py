#!/usr/bin/env python3
"""Builds docs/ugiin_baatar_tailan.pptx using only the standard library.

  flutter test tool/screenshots_test.dart   # refresh the screenshots first
  python3 tool/make_report.py
"""
import itertools
import zipfile
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
SHOTS = ROOT / 'docs' / 'screenshots'
OUT = ROOT / 'docs' / 'ugiin_baatar_tailan.pptx'

EMU = 914400
SLIDE_W, SLIDE_H = 13.333, 7.5
IMAGE_IDS = itertools.count(100)
FONT = 'Arial'  # ships with Office and has Ө and Ү

# Theme slots, matching the game's colour variables.
THEME = {
    'dk1': '3B2A1A', 'lt1': 'FFFFFF', 'dk2': '1F2A44', 'lt2': 'F4E4C1',
    'accent1': 'B8402A', 'accent2': 'E9B44C', 'accent3': '2E7DB5',
    'accent4': '4C9A52', 'accent5': '7A6248', 'accent6': 'FFD66B',
    'hlink': '2E7DB5', 'folHlink': '7A6248',
}

NS = ('xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
      'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"')
HEAD = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
REL = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/'
CT = 'application/vnd.openxmlformats-officedocument.'


def emu(inches):
    return int(round(inches * EMU))


def color(value):
    tag = 'schemeClr' if value in THEME or value in ('bg1', 'tx1', 'tx2') else 'srgbClr'
    return f'<a:{tag} val="{value}"/>'


def fill(value):
    return f'<a:solidFill>{color(value)}</a:solidFill>' if value else '<a:noFill/>'


def paragraph(text, size, col, bold=False, align='l', bullet=False, space=0):
    ppr = f'<a:pPr algn="{align}"'
    if bullet:
        ppr += ' marL="228600" indent="-228600"'
    ppr += '>'
    if space:
        ppr += f'<a:spcAft><a:spcPts val="{int(space * 100)}"/></a:spcAft>'
    ppr += '<a:buChar char="•"/>' if bullet else '<a:buNone/>'
    ppr += '</a:pPr>'
    rpr = (f'<a:rPr lang="mn-MN" sz="{int(size * 100)}" b="{int(bold)}" dirty="0">'
           f'{fill(col)}<a:latin typeface="+mn-lt"/><a:cs typeface="+mn-cs"/></a:rPr>')
    return f'<a:p>{ppr}<a:r>{rpr}<a:t>{escape(text)}</a:t></a:r></a:p>'


class Slide:
    def __init__(self, title=None, background=None):
        self.shapes = []
        self.images = []
        self.background = background
        self.next_id = 2
        if title:
            self.shapes.append(
                f'<p:sp><p:nvSpPr><p:cNvPr id="{self._id()}" name="Title"/>'
                '<p:cNvSpPr><a:spLocks noGrp="1"/></p:cNvSpPr>'
                '<p:nvPr><p:ph type="title"/></p:nvPr></p:nvSpPr><p:spPr/>'
                '<p:txBody><a:bodyPr/><a:lstStyle/>'
                f'<a:p><a:r><a:rPr lang="mn-MN" dirty="0"/><a:t>{escape(title)}</a:t></a:r></a:p>'
                '</p:txBody></p:sp>')

    def _id(self):
        self.next_id += 1
        return self.next_id

    def box(self, x, y, w, h, paragraphs='', bg=None, line=None, anchor='t',
            shape='rect', inset=0.0):
        outline = (f'<a:ln w="19050">{fill(line)}</a:ln>' if line
                   else '<a:ln><a:noFill/></a:ln>')
        geometry = f'<a:prstGeom prst="{shape}"><a:avLst>'
        if shape == 'roundRect':
            geometry += '<a:gd name="adj" fmla="val 8000"/>'
        geometry += '</a:avLst></a:prstGeom>'
        i = self._id()
        pad = emu(inset)
        self.shapes.append(
            f'<p:sp><p:nvSpPr><p:cNvPr id="{i}" name="Box {i}"/>'
            '<p:cNvSpPr txBox="1"/><p:nvPr/></p:nvSpPr><p:spPr>'
            f'<a:xfrm><a:off x="{emu(x)}" y="{emu(y)}"/><a:ext cx="{emu(w)}" cy="{emu(h)}"/></a:xfrm>'
            f'{geometry}{fill(bg)}{outline}</p:spPr>'
            f'<p:txBody><a:bodyPr wrap="square" lIns="{pad}" rIns="{pad}" tIns="{pad}" '
            f'bIns="{pad}" anchor="{anchor}"><a:noAutofit/></a:bodyPr><a:lstStyle/>'
            f'{paragraphs or "<a:p/>"}</p:txBody></p:sp>')

    def card(self, x, y, w, h, heading, lines, bg='lt2', head_col='dk2',
             text_col='dk1', size=15):
        body = paragraph(heading, 19, head_col, bold=True, space=8)
        body += ''.join(paragraph(t, size, text_col, bullet=True, space=5)
                        for t in lines)
        self.box(x, y, w, h, body, bg=bg, shape='roundRect', inset=0.2)

    def image(self, path, x, y, h, alt):
        data = path.read_bytes()
        pw = int.from_bytes(data[16:20], 'big')
        ph = int.from_bytes(data[20:24], 'big')
        w = h * pw / ph
        # Unique across the deck: Quick Look mixes up repeated image ids.
        rid = f'rId{next(IMAGE_IDS)}'
        self.images.append((rid, path))
        i = self._id()
        self.shapes.append(
            f'<p:pic><p:nvPicPr><p:cNvPr id="{i}" name="Picture {i}" descr="{escape(alt)}"/>'
            '<p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr><p:nvPr/></p:nvPicPr>'
            f'<p:blipFill><a:blip r:embed="{rid}"/><a:stretch><a:fillRect/></a:stretch></p:blipFill>'
            f'<p:spPr><a:xfrm><a:off x="{emu(x)}" y="{emu(y)}"/><a:ext cx="{emu(w)}" cy="{emu(h)}"/></a:xfrm>'
            '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr></p:pic>')
        return w

    def table(self, x, y, widths, rows, size=14, row_h=0.42):
        def cell(text, header, shade):
            bg = 'dk2' if header else ('lt2' if shade else 'lt1')
            fg = 'lt1' if header else 'dk1'
            border = ''.join(
                f'<a:{s} w="6350">{fill("D9C9A3")}</a:{s}>'
                for s in ('lnL', 'lnR', 'lnT', 'lnB'))
            return ('<a:tc><a:txBody><a:bodyPr/><a:lstStyle/>'
                    f'{paragraph(text, size, fg, bold=header)}</a:txBody>'
                    f'<a:tcPr marL="91440" marR="91440" anchor="ctr">{border}'
                    f'{fill(bg)}</a:tcPr></a:tc>')

        grid = ''.join(f'<a:gridCol w="{emu(w)}"/>' for w in widths)
        body = ''.join(
            f'<a:tr h="{emu(row_h)}">' +
            ''.join(cell(t, n == 0, n % 2 == 0) for t in row) + '</a:tr>'
            for n, row in enumerate(rows))
        i = self._id()
        self.shapes.append(
            f'<p:graphicFrame><p:nvGraphicFramePr><p:cNvPr id="{i}" name="Table {i}"/>'
            '<p:cNvGraphicFramePr><a:graphicFrameLocks noGrp="1"/></p:cNvGraphicFramePr>'
            '<p:nvPr/></p:nvGraphicFramePr>'
            f'<p:xfrm><a:off x="{emu(x)}" y="{emu(y)}"/>'
            f'<a:ext cx="{emu(sum(widths))}" cy="{emu(row_h * len(rows))}"/></p:xfrm>'
            '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/table">'
            f'<a:tbl><a:tblPr firstRow="1"/><a:tblGrid>{grid}</a:tblGrid>{body}</a:tbl>'
            '</a:graphicData></a:graphic></p:graphicFrame>')

    def xml(self):
        bg = (f'<p:bg><p:bgPr>{fill(self.background)}<a:effectLst/></p:bgPr></p:bg>'
              if self.background else '')
        return (f'{HEAD}<p:sld {NS}><p:cSld>{bg}<p:spTree>'
                '<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
                f'<p:grpSpPr/>{"".join(self.shapes)}</p:spTree></p:cSld>'
                '<p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>')


def text(content, size=15, col='dk1', **kw):
    return paragraph(content, size, col, **kw)


def build_slides():
    slides = []

    def add(*a, **k):
        slides.append(Slide(*a, **k))
        return slides[-1]

    # 1
    s = add(background='dk2')
    s.box(0.8, 1.7, 7.6, 1.2, text('ҮГИЙН БААТАР', 54, 'accent6', bold=True))
    s.box(0.8, 3.0, 7.4, 1.0, text('Монгол үгийн тулаант адал явдалт тоглоом', 24, 'lt2'))
    s.box(0.8, 4.4, 7.4, 0.5, text('Төслийн тайлан · 2026.12.01 · Flutter', 16, 'lt1'))
    s.image(SHOTS / 'dark' / 'home.png', 9.3, 0.4, 6.7, 'Тоглоомын нүүр дэлгэц')

    # 2
    s = add('Санаа: хоёр тоглоомыг нэгтгэсэн')
    s.card(0.6, 1.6, 5.9, 3.9, 'Words Warriors (замын адал явдал)',
           ['Баатар түүхийн мөрүүд дээр алхана',
            'Хаалга, мод зэрэг саадыг тохирох зүйлээр давна',
            'Бидний авсан нь: саад давах горим'], size=17)
    s.card(6.83, 1.6, 5.9, 3.9, 'Word Warrior (ээлжит тулаан)',
           ['Үсгийн нүднүүдээс үг угсарч цохино',
            'Хуяг, зэвсэг; Хүч, Хамгаалалт, Аз',
            'Бидний авсан нь: тулаан ба хэрэглэл'], size=17)
    s.box(0.6, 5.8, 12.13, 0.9,
          text('Монгол онцлог: кирилл үсэг, Ө ба Ү, эр үгийн дүрэм, шидэт монгол үгс', 18, 'lt1', bold=True, align='ctr'),
          bg='dk2', shape='roundRect', anchor='ctr')

    # 3
    s = add('Үндсэн дүрэм')
    s.card(0.6, 1.55, 5.9, 2.65, 'Үг бүтээх',
           ['Дор хаяж 3 үсэг, толь бичигт байх',
            'Нэг нүдийг нэг үгэнд нэг удаа',
            'Буруу үг ээлж алдуулахгүй'])
    s.card(6.83, 1.55, 5.9, 2.65, 'Гэмтэл',
           ['Урт × 10 + Хүч × 5',
            'Ө Ү Ё Щ Ъ Ь Ж З ба алтан нүд: +15',
            'Сул тал × 1.5, тэсвэр × 0.5, давтвал × 0.5'])
    s.card(0.6, 4.4, 5.9, 2.65, 'Ээлж ба нөөц',
           ['Дайсны дараагийн үйлдэл ил',
            'Холих 15 зоос (хүрэхгүй бол үнэгүй)',
            'Нэг үсэг солих 5 зоос'])
    s.card(6.83, 4.4, 5.9, 2.65, 'Шидэт үг (яг таарвал)',
           ['ГАЛ түлэгдэлт, МӨС хөлдөлт, ХОР хордлого',
            'СҮХ, ЖАД, ИЛД, НУМ дайсны бамбайг нэвтэлнэ',
            'РАШААН эмчилнэ, БАМБАЙ хамгаална'])

    # 4
    s = add('Таван монгол үлгэр: зам, тулаан')
    s.table(0.6, 1.6, [0.6, 2.7, 4.4, 3.0, 1.43], [
        ['№', 'Үлгэр', 'Саадын үгс', 'Дайсан (амь / цохилт)', 'Шагнал'],
        ['1', 'Хулгана тэмээ хоёр', 'алх, хутга, завь, бамбар', 'Мангасын чоно 140 / 15', '—'],
        ['2', 'Эрхий мэргэн', 'булаг, нөмрөг, гутал, олс', 'Долоо дахь нар 215 / 21', 'Сүх'],
        ['3', 'Үнэг чоно хоёр', 'гал, сүх, лууван, цана', 'Хүрэн баавгай 270 / 24', '—'],
        ['4', 'Хан Харангуй', 'дээл, түлхүүр, нум, гүүр', 'Атгаа хар мангас 360 / 23', 'Төмөр дуулга'],
        ['5', 'Гэсэр хаан', 'дэнлүү, илд, мөс, хор', 'Лобсоголдой 500 / 28', 'Илд'],
    ], size=14, row_h=0.6)
    s.box(0.6, 5.7, 12.13, 1.0,
          text('Үе бүр: эхлэлийн хуудас → 4 саад → тулаан → төгсгөлийн хуудас ба сургамж.', 17),
          bg='lt2', shape='roundRect', anchor='ctr', inset=0.2)

    s = add('«Монголын нууц товчоо»: 12 бүлэг')
    s.table(0.6, 1.4, [0.55, 3.55, 4.55, 3.48], [
        ['№', 'Бүлэг', 'Саадын үгс', 'Сорилт (амь / цохилт)'],
        ['1', 'Тэмүжиний уг гарал ба бага нас', 'сум, урхи, шагай, шонхор', 'Хатуу өвөл 180 / 17'],
        ['2', 'Чингисийн идэр нас', 'мангир, дөнгө, морь, тэрэг', 'Ганцаардал 255 / 21'],
        ['3', 'Тэмүжин Чингис хаан болсон нь', 'хэнгэрэг, сал, бүс, үнээ', 'Харанхуй шөнө 290 / 28'],
        ['4', 'Жамуха, тайчуудтай тэмцсэн нь', 'бөх, ээмэг, шуурга, зэв', 'Эв эвдрэл 400 / 23'],
        ['5', 'Ван хантай эвдэрсэн нь', 'олз, түүдэг, хурим, сүү', 'Хов жив 350 / 32'],
        ['6', 'Хэрэйд улсын мөхсөн нь', 'тоос, эмээл, нуур, асар', 'Урвалт 375 / 36'],
        ['7', 'Ван хан, Таян хан хоёрын төгсгөл', 'хундага, хуур, туг, харуул', 'Бардам зан 390 / 39'],
        ['8', 'Есөн хөлт цагаан туг', 'угалз, хөнжил, цагаан, мод', 'Эргэлзээ 530 / 33'],
        ['9', 'Шадар хишигтэн', 'өлгий, хонь, арав, ээлж', 'Нойрмог сэтгэл 470 / 43'],
        ['10', 'Уйгур ба ойн иргэд', 'үүл, хуяг, мөс, булга', 'Ойн манан 500 / 45'],
        ['11', 'Алс аян дайн', 'даваа, хаалга, элч, мөрөн', 'Алсын цөл 505 / 50'],
        ['12', 'Өгөөдэй хаан суусан нь', 'хулан, өртөө, худаг, ном', 'Мартагдал 765 / 43'],
    ], size=12, row_h=0.42)

    s = add('Нууц товчоог тоглоом болгосон нь')
    s.table(0.6, 1.6, [3.0, 9.13], [
        ['Хэсэг', 'Шийдэл'],
        ['Бичвэр', '§ 1–282-ыг бүлэг бүрээр өөрсдийн үгээр товчилсон'],
        ['Эх сурвалж', 'Бүлэг бүрийн төгсгөлд nuutstovchoo.com-ын холбоос (Ц. Дамдинсүрэнгийн орчуулга)'],
        ['Тайлбар', 'ZangiaTV-ийн нэвтрүүлгийн холбоос; видеоны агуулгыг ашиглаагүй'],
        ['Саад', 'Бүлэг бүрд тухайн үйл явдлаас авсан 4 түлхүүр үг (нийт 48)'],
        ['Сорилт', 'Бэрхшээлийн бэлгэдэл; бодит хүнийг дайсан болгоогүй; 4, 8, 12 нь босс'],
    ], size=15, row_h=0.7)
    s.box(0.6, 6.15, 12.13, 0.75,
          text('Түүхийн агуулгыг багш эсвэл мэргэжлийн хүнээр хянуулаагүй.', 17),
          bg='lt2', shape='roundRect', anchor='ctr', inset=0.2)

    # What came from the earlier prototype
    s = add('word_battle туршилтаас нэгтгэсэн')
    s.card(0.6, 1.55, 6.0, 5.2, 'Авсан',
           ['Таван үлгэр, эхлэл, төгсгөл, сургамж',
            'Өгүүлбэрээс хариу үгийг олж саад давах; «Шифр» нь зоосоор хариуг тодруулна',
            'Орчны дэвсгэр: тал, говь, өвөл, уул, агуй',
            'Дайсны хараал: 2 үсэг түгжих',
            'Санамж: тулаан бүрт 3 удаа',
            'Дуу, чичиргээ, тохиргооны дэлгэц'], size=17)
    s.card(6.83, 1.55, 5.9, 5.2, 'Аваагүй (дүрэмтэй зөрчилдөнө)',
           ['2 үсэгтэй үг',
            'Үсэг бүрийн оноо, дараалсан үгийн бонус',
            'Ээлжийн 40 секундийн хугацаа',
            'Замын амь ба 20 секунд',
            'Хойшлуулсан: түлхүүр үг, од, тулааны түүх'], bg='lt1', head_col='accent1', size=17)

    # 5
    s = add('Дизайны систем: гэрэл ба харанхуй')
    rows = [
        ('Гэрэл', [('background', 'F7EFDD'), ('panel', 'FFFFFF'), ('deep', 'EADBB5'),
                   ('text', '3B2A1A'), ('title', 'A8351F'), ('info', '1F618F')]),
        ('Харанхуй', [('background', '141C30'), ('panel', '253150'), ('deep', '0A0F1D'),
                      ('text', 'F4E4C1'), ('title', 'FFD66B'), ('info', '8CC8F5')]),
        ('Тогтмол', [('tile', 'F7D58A'), ('rare', 'F6A45C'), ('red', 'B8402A'),
                     ('gold', 'E9B44C'), ('blue', '2E7DB5'), ('green', '4C9A52')]),
    ]
    for r, (label, swatches) in enumerate(rows):
        y = 1.6 + r * 1.55
        s.box(0.6, y, 1.5, 0.85, text(label, 17, 'dk2', bold=True), anchor='ctr')
        for n, (name, value) in enumerate(swatches):
            x = 2.2 + n * 1.2
            s.box(x, y, 1.05, 0.85, bg=value, line='D9C3A0', shape='roundRect')
            s.box(x, y + 0.88, 1.05, 0.5,
                  text(name, 11, 'dk1', align='ctr') + text('#' + value, 10, 'accent5', align='ctr'))
    s.card(9.75, 1.6, 3.0, 4.45, 'Зарчим',
           ['Систем, Гэрэл, Харанхуй гэсэн 3 горим; сонголт хадгалагдана',
            'Үсгийн нүд, үндсэн товч хоёр горимд ижил',
            'Бичвэрийн ялгарал 4.5:1-ээс багагүй',
            'Фонт: Roboto'], size=15)
    s.box(0.6, 6.35, 12.13, 0.7,
          text('Өнгө нэг эхээс (theme.dart) апп болон Figma плагин руу ижил нэрээр орно.', 16),
          bg='lt2', shape='roundRect', anchor='ctr', inset=0.2)

    # Screens
    for theme, label in [('light', 'Гэрэл'), ('dark', 'Харанхуй')]:
        for group, what, alt in [
            ('journey', 'нүүр, зам, үлгэр, саад', 'аяллын'),
            ('battle', 'тулаан, төгсгөл, ялалт', 'тулааны'),
            ('results', 'туслах дэлгэцүүд', 'туслах'),
            ('chronicle', 'Нууц товчоо', 'Нууц товчооны'),
        ]:
            s = add(f'{label} горим: {what}')
            width = 5.6 * 3324 / 1704
            s.image(SHOTS / f'{theme}_{group}.png', (SLIDE_W - width) / 2, 1.45, 5.6,
                    f'{label} горимын {alt} дэлгэцүүд')

    # Prototype flow
    s = add('Прототипийн урсгал')

    def node(x, y, label, color='accent3'):
        s.box(x, y, 2.1, 0.8, text(label, 17, 'lt1', bold=True, align='ctr'),
              bg=color, shape='roundRect', anchor='ctr')

    def arrow(x, y, mark='→'):
        s.box(x, y, 0.5, 0.8, text(mark, 26, 'accent5', bold=True, align='ctr'), anchor='ctr')

    for n, (label, color) in enumerate([('Аяллын зам', 'dk2'), ('Үлгэр + саад', 'accent3'), ('Тулаан', 'accent1'), ('Төгсгөл', 'accent4')]):
        node(0.9 + n * 2.9, 1.8, label, color)
        if n:
            arrow(0.9 + n * 2.9 - 0.65, 1.8)
    for x, mark in [(7.45, '↓'), (10.35, '↓')]:
        arrow(x, 2.65, mark)
    node(6.7, 3.5, 'Ялагдал', 'accent5')
    node(9.6, 3.5, 'Ялалт', 'accent4')
    arrow(7.9, 4.35, '↘')
    arrow(9.95, 4.35, '↙')
    node(8.15, 5.2, 'Аяллын зам', 'dk2')
    s.box(0.9, 3.5, 5.3, 2.5,
          text('Тулаанд ялбал төгсгөлийн хуудас, дараа нь Ялалт', 16, space=10) +
          text('Ялагдал → Дахин оролдох (шууд замаас)', 16, space=10) +
          text('Нүүр → Тоглох, Дэлгүүр, Дүрэм, Тохиргоо', 16))
    s.box(0.9, 6.3, 11.6, 0.7,
          text('Figma прототипт 26 дэлгэц × 2 горим; эхлэх цэг горим тус бүрд нэг.', 17, 'dk2', bold=True, align='ctr'),
          bg='lt2', shape='roundRect', anchor='ctr')

    # Figma plugin
    s = add('Figma дизайн: үнэгүй эрхээр импортлох')
    s.card(0.6, 1.55, 6.0, 5.2, 'Алхам',
           ['Figma компьютерийн апп дээр Drafts-д шинэ Design файл нээнэ',
            'Plugins → Development → Import plugin from manifest…',
            'figma_plugin/manifest.json файлыг сонгоно',
            'Плагинийг ажиллуулаад ▶ Present дарж прототипийг үзнэ',
            'Прототипгүй хувилбар: docs/figma_svg доторх SVG-г чирж оруулна'], size=16)
    for n, (big, small) in enumerate([('52', 'дэлгэц'), ('218', 'прототип холбоос'), ('50', 'өнгөний хувьсагч')]):
        s.box(6.95, 1.55 + n * 1.25, 2.2, 1.1,
              text(big, 34, 'accent1', bold=True, align='ctr') + text(small, 12, align='ctr'),
              bg='lt2', shape='roundRect', anchor='ctr')
    s.card(9.35, 1.55, 3.4, 3.6, 'Хэрхэн үүссэн',
           ['Ажиллаж буй апп-ын дэлгэцийн давхаргаас шууд экспортолсон',
            'Тиймээс дизайн, код хоёр таарна'], size=14)
    s.box(6.95, 5.45, 5.8, 1.3,
          text('Өмнөх хувилбар Figma дээр ажилласан.', 16, 'accent1', bold=True) +
          text('52 дэлгэцийн энэ хувилбарыг Figma дээр дахин ажиллуулаагүй.', 14),
          bg='lt1', line='accent1', shape='roundRect', anchor='ctr', inset=0.2)

    # 8
    s = add('Архитектур: дүрэм дэлгэцээс тусдаа')
    layers = [
        ('lib/ui', 'Дэлгэц, компонент, SVG зурагч', 'accent3'),
        ('lib/app_state.dart', 'Ачаалах, ахиц хадгалах', 'accent5'),
        ('lib/game', 'Цэвэр Dart: тавцан, гэмтэл, тулаан, саад, ахиц', 'accent1'),
        ('assets', '68,323 үг, 382 түгээмэл үг, вектор зураг, фонт', 'dk2'),
    ]
    for n, (name, what, col) in enumerate(layers):
        y = 1.6 + n * 1.3
        s.box(0.6, y, 3.4, 1.05, text(name, 18, 'lt1', bold=True, align='ctr'),
              bg=col, shape='roundRect', anchor='ctr')
        s.box(4.2, y, 4.3, 1.05, text(what, 16), bg='lt2', shape='roundRect',
              anchor='ctr', inset=0.15)
    s.card(8.75, 1.6, 4.0, 4.95, 'Зарчим',
           ['Дайсан, үе, хэрэглэлийг data.dart-д, үлгэрийг tales.dart-д',
            'Санамсаргүй эх үүсвэрийг гаднаас өгдөг тул тест давтагдана',
            'Толь бичгийг тусдаа isolate дээр уншина',
            'Үгийн сан: bataak/dict-mn, MPL-2.0'], bg='lt1', size=15)

    # 9
    s = add('Гол алгоритмууд')
    s.card(0.6, 1.55, 6.0, 5.2, 'Гэмтлийн тооцоо',
           ['Суурь = урт × 10 + хүч × 5 + ховор × 15 + алтан × 15',
            'Коэффициентийг бүхэл тоон бутархайгаар үржүүлнэ',
            'Төгсгөлд нэг удаа бүхэлтгэнэ'], size=15)
    s.box(0.85, 4.2, 5.5, 2.3,
          text('Жишээ: ДӨЛ → Хүрэн баавгай', 16, 'dk2', bold=True, align='ctr') +
          text('(30 + 5 + 15) × 1.3 × 1.5 = 97.5', 22, 'dk1', align='ctr') +
          text('98', 54, 'accent1', bold=True, align='ctr'),
          bg='lt1', shape='roundRect', anchor='ctr')
    steps = [
        '1. Түгээмэл үгээс 1–2 үндсэн үг сонгоно',
        '2. Үлдсэн нүдийг давтамжийн жинтэй үсгээр дүүргэнэ',
        '3. Холино',
        '4. Нөхөх бүрд үг бүтэх эсэхийг шалгана',
        '5. 5 удаа бүтэхгүй бол бүх тавцанг үнэгүй шинэчилнэ',
    ]
    s.box(6.95, 1.6, 5.8, 0.5, text('Тоглогч гацахгүй тавцан', 19, 'dk2', bold=True))
    for n, step in enumerate(steps):
        s.box(6.95, 2.25 + n * 0.9, 5.8, 0.75, text(step, 15), bg='lt2',
              shape='roundRect', anchor='ctr', inset=0.15)

    # 10
    s = add('Туршилт ба шалгалт')
    for n, (big, small) in enumerate([
        ('109', 'тест тэнцсэн (flutter test)'),
        ('97.4%', 'кодын мөрийн хамрагдалт'),
        ('17 / 17', 'үеийг iPhone 15 Pro симулятор дээр давсан'),
        ('0', 'flutter analyze-ийн анхааруулга'),
    ]):
        x = 0.6 + n * 3.07
        s.box(x, 1.55, 2.85, 1.9,
              text(big, 48, 'accent1', bold=True, align='ctr') +
              text(small, 13, 'dk1', align='ctr'),
              bg='lt2', shape='roundRect', anchor='ctr', inset=0.1)
    s.table(0.6, 3.75, [3.0, 9.13], [
        ['Хэсэг', 'Юуг шалгасан'],
        ['Үг ба үлгэр', 'Эр, эм үг; саад бүрийн үг толинд ба өгүүлбэрт байгаа эсэх'],
        ['Тавцан', 'Дүрэм бүрээр 1000 шинэ тавцан, 600 нөхөлт ба солилт'],
        ['Тулаан', 'Бамбай, түлэгдэлт, хор, хөлдөлт, цэнэглэлт, хараал, санамж, зоос'],
        ['Дэлгэц', 'Бүтэн тоглолт; 5 хэмжээ (320×568-аас таблет) × 2 горим; ялгарал'],
        ['Төхөөрөмж', 'Бодит ачаалал (≈0.15 с), хадгалалт, 5 үлгэр, 12 бүлэг'],
    ], size=14, row_h=0.48)

    # 11
    s = add('Баланс: симуляцийн ялалтын хувь')
    s.table(0.6, 1.5, [3.4, 2.9, 2.9, 2.93], [
        ['Дайсан', 'Эхлэгч', 'Сайн тоглогч', 'Мэргэжилтэн'],
        ['Мангасын чоно', '100%', '100%', '100%'],
        ['Долоо дахь нар', '88%', '98%', '100%'],
        ['Хүрэн баавгай', '84%', '100%', '100%'],
        ['Атгаа хар мангас', '73%', '94%', '100%'],
        ['Лобсоголдой', '74%', '82%', '98%'],
        ['Хатуу өвөл (1-р бүлэг)', '100%', '100%', '100%'],
        ['2–12-р бүлгийн сорилт', '78–93%', '86–100%', '96–100%'],
    ], size=15, row_h=0.42)
    s.card(0.6, 4.95, 12.13, 1.95, 'Тайлбар',
           ['Эхлэгч: санамсаргүй түгээмэл үг; сайн: хамгийн хүчтэй түгээмэл үг (200 тоглолт). Мэргэжилтэн: бүх толь (50 тоглолт)',
            '2–12-р бүлгийн амь, цохилтыг дарааллаар тоглосон баатарт тааруулсан',
            'Робот боломжтой үгийг бүгдийг хардаг тул бодит тоглогчид үүнээс хэцүү байх магадлалтай'], size=14)

    # 12
    s = add('Туршилтаар олж зассан алдаа')
    s.table(0.6, 1.6, [6.3, 5.83], [
        ['Алдаа', 'Засвар'],
        ['Жижиг дэлгэцэд тулааны хэсэг 17–76 пикселээр хальсан', 'Жижиг хэмжээний горим, тулааны талбарыг багасгадаг болгосон'],
        ['Туршлагын зурвасын хоосон хэсэг харагдахгүй, ялалтын дэлгэцэд нарийссан', 'Өнгийг сольж, бүтэн өргөнтэй болгосон'],
        ['Roboto-д «✓» тэмдэг байхгүй', 'Тэмдгийг хассан'],
        ['Хэрэгслийн дүрс хэт жижиг', 'Дүрсийг хүрээнд нь томруулсан'],
        ['Хар дэвсгэр дээр утасны цагийн мөр харагдахгүй', 'Цайвар статус мөр тохируулсан'],
        ['Дайсан хэт сул; бүлэг ахихад сорилт хэт амархан', 'Симуляцаар тааруулсан'],
    ], size=15, row_h=0.65)

    # 13
    s = add(background='dk2', title=None)
    s.box(0.8, 0.6, 11.7, 0.9, text('Үлдсэн ажил ба дараагийн алхам', 36, 'accent6', bold=True))
    s.card(0.8, 1.9, 5.7, 4.6, 'Шалгаагүй, дутуу',
           ['Шинэ плагинийг Figma дээр ажиллуулж шалгах',
            'Тайланг PowerPoint дээр нээж шалгах',
            'Android болон бодит утсан дээрх туршилт',
            'Хүмүүстэй хийсэн тоглолтын туршилт',
            'Жинхэнэ дууны файл, хөдөлгөөнт эффект алга'], size=17)
    s.card(6.83, 1.9, 5.7, 4.6, 'Дараагийн алхам',
           ['Figma дээрх дизайныг хянаж, засах зүйлийг тэмдэглэх',
            '5–10 хүнээр тоглуулж балансыг тааруулах',
            'Түгээмэл үгийн жагсаалтыг өргөжүүлэх',
            'Нөхцөл, дагавартай үгэнд нэмэлт цохилт'], size=17)
    return slides


# ---- package parts ---------------------------------------------------------

def theme_xml():
    colors = ''.join(f'<a:{k}><a:srgbClr val="{v}"/></a:{k}>' for k, v in THEME.items())
    font = f'<a:latin typeface="{FONT}"/><a:ea typeface=""/><a:cs typeface="{FONT}"/>'
    solid = '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
    line = f'<a:ln w="9525">{solid}</a:ln>'
    effect = '<a:effectStyle><a:effectLst/></a:effectStyle>'
    return (f'{HEAD}<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="Ugiin Baatar">'
            f'<a:themeElements><a:clrScheme name="Ugiin Baatar">{colors}</a:clrScheme>'
            f'<a:fontScheme name="Ugiin Baatar"><a:majorFont>{font}</a:majorFont><a:minorFont>{font}</a:minorFont></a:fontScheme>'
            f'<a:fmtScheme name="Plain"><a:fillStyleLst>{solid * 3}</a:fillStyleLst><a:lnStyleLst>{line * 3}</a:lnStyleLst>'
            f'<a:effectStyleLst>{effect * 3}</a:effectStyleLst><a:bgFillStyleLst>{solid * 3}</a:bgFillStyleLst></a:fmtScheme>'
            '</a:themeElements></a:theme>')


EMPTY_TREE = ('<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr/>')


def title_placeholder(position):
    return ('<p:sp><p:nvSpPr><p:cNvPr id="2" name="Title"/><p:cNvSpPr><a:spLocks noGrp="1"/></p:cNvSpPr>'
            f'<p:nvPr><p:ph type="title"/></p:nvPr></p:nvSpPr><p:spPr>{position}</p:spPr>'
            '<p:txBody><a:bodyPr/><a:lstStyle/><a:p><a:r><a:rPr lang="mn-MN"/><a:t>Гарчиг</a:t></a:r></a:p></p:txBody></p:sp>')


def master_xml():
    position = (f'<a:xfrm><a:off x="{emu(0.6)}" y="{emu(0.35)}"/><a:ext cx="{emu(12.13)}" cy="{emu(0.9)}"/></a:xfrm>'
                '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom>')
    title = title_placeholder(position).replace(
        '<a:bodyPr/>', '<a:bodyPr lIns="0" rIns="0" anchor="ctr"><a:noAutofit/></a:bodyPr>')
    level = ('<a:lvl1pPr algn="l"><a:defRPr sz="{size}" b="{bold}"><a:solidFill><a:schemeClr val="{col}"/></a:solidFill>'
             '<a:latin typeface="+m{font}-lt"/></a:defRPr></a:lvl1pPr>')
    return (f'{HEAD}<p:sldMaster {NS}><p:cSld><p:bg><p:bgPr><a:solidFill><a:schemeClr val="bg1"/></a:solidFill><a:effectLst/></p:bgPr></p:bg>'
            f'<p:spTree>{EMPTY_TREE}{title}</p:spTree></p:cSld>'
            '<p:clrMap bg1="lt1" tx1="dk1" bg2="lt2" tx2="dk2" accent1="accent1" accent2="accent2" accent3="accent3" '
            'accent4="accent4" accent5="accent5" accent6="accent6" hlink="hlink" folHlink="folHlink"/>'
            '<p:sldLayoutIdLst><p:sldLayoutId id="2147483649" r:id="rId1"/></p:sldLayoutIdLst><p:txStyles>'
            f'<p:titleStyle>{level.format(size=3600, bold=1, col="tx2", font="j")}</p:titleStyle>'
            f'<p:bodyStyle>{level.format(size=1600, bold=0, col="tx1", font="n")}</p:bodyStyle>'
            f'<p:otherStyle>{level.format(size=1800, bold=0, col="tx1", font="n")}</p:otherStyle>'
            '</p:txStyles></p:sldMaster>')


def layout_xml():
    return (f'{HEAD}<p:sldLayout {NS} type="titleOnly" preserve="1"><p:cSld name="Title Only"><p:spTree>{EMPTY_TREE}'
            f'{title_placeholder("")}</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>')


def rels(items):
    body = ''.join(f'<Relationship Id="{i}" Type="{REL}{t}" Target="{target}"/>' for i, t, target in items)
    return f'{HEAD}<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">{body}</Relationships>'


def main():
    slides = build_slides()
    parts = {}
    media = {}
    for n, slide in enumerate(slides, 1):
        links = [('rId1', 'slideLayout', '../slideLayouts/slideLayout1.xml')]
        for rid, path in slide.images:
            name = media.setdefault(path, f'image{len(media) + 1}.png')
            links.append((rid, 'image', f'../media/{name}'))
        parts[f'ppt/slides/slide{n}.xml'] = slide.xml()
        parts[f'ppt/slides/_rels/slide{n}.xml.rels'] = rels(links)

    ids = ''.join(f'<p:sldId id="{255 + n}" r:id="rId{n + 2}"/>' for n in range(1, len(slides) + 1))
    parts['ppt/presentation.xml'] = (
        f'{HEAD}<p:presentation {NS}><p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst>'
        f'<p:sldIdLst>{ids}</p:sldIdLst><p:sldSz cx="12192000" cy="6858000"/><p:notesSz cx="6858000" cy="9144000"/></p:presentation>')
    parts['ppt/_rels/presentation.xml.rels'] = rels(
        [('rId1', 'slideMaster', 'slideMasters/slideMaster1.xml'), ('rId2', 'theme', 'theme/theme1.xml')]
        + [(f'rId{n + 2}', 'slide', f'slides/slide{n}.xml') for n in range(1, len(slides) + 1)])
    parts['ppt/theme/theme1.xml'] = theme_xml()
    parts['ppt/slideMasters/slideMaster1.xml'] = master_xml()
    parts['ppt/slideMasters/_rels/slideMaster1.xml.rels'] = rels(
        [('rId1', 'slideLayout', '../slideLayouts/slideLayout1.xml'), ('rId2', 'theme', '../theme/theme1.xml')])
    parts['ppt/slideLayouts/slideLayout1.xml'] = layout_xml()
    parts['ppt/slideLayouts/_rels/slideLayout1.xml.rels'] = rels(
        [('rId1', 'slideMaster', '../slideMasters/slideMaster1.xml')])
    parts['_rels/.rels'] = rels([('rId1', 'officeDocument', 'ppt/presentation.xml')])

    overrides = [('/ppt/presentation.xml', 'presentationml.presentation.main+xml'),
                 ('/ppt/theme/theme1.xml', 'theme+xml'),
                 ('/ppt/slideMasters/slideMaster1.xml', 'presentationml.slideMaster+xml'),
                 ('/ppt/slideLayouts/slideLayout1.xml', 'presentationml.slideLayout+xml')]
    overrides += [(f'/ppt/slides/slide{n}.xml', 'presentationml.slide+xml') for n in range(1, len(slides) + 1)]
    parts['[Content_Types].xml'] = (
        f'{HEAD}<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/>'
        + ''.join(f'<Override PartName="{p}" ContentType="{CT}{t}"/>' for p, t in overrides) + '</Types>')

    with zipfile.ZipFile(OUT, 'w', zipfile.ZIP_DEFLATED) as z:
        for name, content in parts.items():
            z.writestr(name, content)
        for path, name in media.items():
            z.write(path, f'ppt/media/{name}')
    print(f'{len(slides)} slides → {OUT}')


if __name__ == '__main__':
    main()
