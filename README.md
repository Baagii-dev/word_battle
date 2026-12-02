# Үгийн Домог

Монгол ардын үлгэрээр аялах үгийн тулаант тоглоом (Flutter). Үлгэрийн замд
сэжүүр үгээр саад давж, үсгийн нүднүүдээс үг бүтээн дайсантай тулалдана.
Гэрэл ба харанхуй горимтой. Хоёр номтой: монгол үлгэр ба «Монголын нууц
товчоо» (12 бүлэг, § 1–282, `lib/game/chronicle.dart`).

## Ажиллуулах

```bash
flutter pub get
flutter run
```

## Бүртгэл ба Firebase

Имэйлээр нэвтэрч, онцгой хэрэглэлийг нээнэ; ахиц нь Cloud Firestore-д
хадгалагдана (дэлгэрэнгүй: [docs/togloomiin_durem.md § 10a](docs/togloomiin_durem.md)).
Firebase төсөл: `word-battle-b52f1`. Дүрмийг шинэчлэх:

```bash
firebase deploy --only firestore
```

**Анх удаа ажиллуулахад:** Firebase-ийн тохиргооны файлууд
(`lib/firebase_options.dart`, `android/app/google-services.json`,
`ios/Runner/GoogleService-Info.plist`) repo-д **байхгүй** (`.gitignore`-д). Эдгээргүйгээр
`flutter run`, `flutter analyze` алдаа өгнө. Нэг удаа үүсгэнэ (Firebase төслийн
гишүүн байх шаардлагатай):

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=word-battle-b52f1 --platforms=android,ios --android-package-name=com.example.word_game --ios-bundle-id=com.example.wordGame --yes
```

Төсөлд хүрэлгүй локал emulator-оор туршихад:

```bash
firebase emulators:start --only auth,firestore
flutter run --dart-define=FIREBASE_EMULATOR=localhost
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
| `lib/app_state.dart` | Ачаалах, ахиц ба горим хадгалах, бүртгэл ба онлайн синк |
| `lib/account/` | Нэвтрэх (`AuthService`), онлайн хадгалалт (`ProgressCloud`); Firebase хэрэгжилт `firebase_account.dart`-д |
| `assets/` | Үгийн сан, зураг, фонт |
| `tool/` | Үгийн сан, зураг, апп-ын дүрс, Figma плагин, тайлан үүсгэх скрипт |

## Лиценз

Үгийн сан: [bataak/dict-mn](https://github.com/bataak/dict-mn), Mozilla Public
License 2.0, © Batmunkh Dorjgotov (`assets/data/LICENSE-mn_MN-MPL-2.0.txt`).
Roboto фонт: Apache License 2.0 (`assets/fonts/Roboto_LICENSE.txt`).
# word_battle
