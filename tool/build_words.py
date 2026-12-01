#!/usr/bin/env python3
"""Builds the game's word lists.

Usage:
  python3 tool/build_words.py <source words.txt>

<source words.txt> is a base-form list filtered from bataak/dict-mn
(mn_MN.dic, MPL-2.0). Output:
  assets/data/words.txt   all accepted words of 3-8 letters (source + verbs
                          and a few nouns listed in tool/extra_words.txt)
  assets/data/common.txt  tool/common_words.txt, checked against words.txt
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ALPHABET = set('абвгдеёжзийклмноөпрстуүфхцчшщъыьэюя')
MIN_LEN, MAX_LEN = 3, 8
HEADER = """\
# Монгол үгийн жагсаалт (мөр бүрт нэг үг).
# Эх сурвалж: bataak/dict-mn — mn_MN.dic (https://github.com/bataak/dict-mn)
# Copyright 2020-2026, Batmunkh Dorjgotov
# Лиценз: Mozilla Public License 2.0 — assets/data/LICENSE-mn_MN-MPL-2.0.txt
# Өөрчлөлт: 3-8 үсэгтэй үгийг шүүж, tool/extra_words.txt-ийн үгсийг нэмсэн.
"""


def read(path: Path):
    for line in path.read_text(encoding='utf-8').splitlines():
        if line.startswith('#'):
            continue
        yield from line.split()


def ok(word: str) -> bool:
    return MIN_LEN <= len(word) <= MAX_LEN and set(word) <= ALPHABET


def main() -> None:
    source = Path(sys.argv[1])
    words = {w for w in read(source) if ok(w)}
    base_count = len(words)
    extra = {w for w in read(ROOT / 'tool' / 'extra_words.txt') if ok(w)}
    words |= extra
    out = ROOT / 'assets' / 'data'
    (out / 'words.txt').write_text(HEADER + '\n'.join(sorted(words)) + '\n', encoding='utf-8')

    common, missing = [], []
    for w in read(ROOT / 'tool' / 'common_words.txt'):
        (common if ok(w) and w in words else missing).append(w)
    common = sorted(set(common))
    (out / 'common.txt').write_text('\n'.join(common) + '\n', encoding='utf-8')
    print(f'words: {len(words)} ({base_count} from source, {len(words) - base_count} extra)')
    print(f'common: {len(common)}; dropped: {" ".join(sorted(set(missing)))}')


if __name__ == '__main__':
    main()
