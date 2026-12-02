# Үгийн Баатар

Монгол ардын үлгэрээр аялах үгийн тулаант тоглоом (Flutter). Үлгэрийн замд
сэжүүр үгээр саад давж, үсгийн нүднүүдээс үг бүтээн дайсантай тулалдана.
Гэрэл ба харанхуй горимтой. Хоёр номтой: монгол үлгэр ба «Монголын нууц
товчоо» (12 бүлэг, § 1–282, `lib/game/chronicle.dart`).

## Ажиллуулах

```bash
flutter pub get
flutter run
```

## Шалгах

```bash
flutter analyze
flutter test
flutter test integration_test -d <төхөөрөмжийн id>
```

`test/balance_test.dart` дайсан бүртэй олон тулаан симуляц хийж, ялалтын хувийг
хэвлэнэ.

## Баримт ба дизайн

| Файл | Агуулга |
|---|---|
| [docs/togloomiin_durem.md](docs/togloomiin_durem.md) | Тоглоомын дүрэм (код үүнийг дагана) |
| [docs/ugiin_baatar_tailan.pptx](docs/ugiin_baatar_tailan.pptx) | Төслийн тайлан |
| [figma_plugin/README.md](figma_plugin/README.md) | Figma дизайн, прототип импортлох заавар |
| [figma_slides_plugin/README.md](figma_slides_plugin/README.md) | Бие даалтын илтгэлийг Figma дээр үүсгэх заавар (`tool/make_slides.py`) |

Апп өөрчлөгдсөний дараа дизайн, тайланг дахин үүсгэнэ:

```bash
flutter test tool/export_screens_test.dart
python3 tool/make_figma_plugin.py
node tool/figma/smoke_test.js
python3 tool/make_report.py
```

Үлгэрийн бичвэр багийн өмнөх `word_battle` туршилтаас гаралтай. Дахин оруулах:

```bash
python3 tool/import_tales.py ../word_battle/assets/data/stories.json
```

## Кодын бүтэц

| Хавтас | Үүрэг |
|---|---|
| `lib/game/` | Цэвэр Dart дүрэм: тавцан, гэмтэл, тулаан, саад, ахиц. Дайсан, үе, хэрэглэл `data.dart`-д, үлгэр `tales.dart`-д |
| `lib/ui/` | Дэлгэц, компонент, өнгө (`theme.dart`), SVG зурагч |
| `lib/app_state.dart` | Ачаалах, ахиц ба горим хадгалах |
| `assets/` | Үгийн сан, зураг, фонт |
| `tool/` | Үгийн сан, зураг, апп-ын дүрс, Figma плагин, тайлан үүсгэх скрипт |

## Лиценз

Үгийн сан: [bataak/dict-mn](https://github.com/bataak/dict-mn), Mozilla Public
License 2.0, © Batmunkh Dorjgotov (`assets/data/LICENSE-mn_MN-MPL-2.0.txt`).
Roboto фонт: Apache License 2.0 (`assets/fonts/Roboto_LICENSE.txt`).
# word_battle
