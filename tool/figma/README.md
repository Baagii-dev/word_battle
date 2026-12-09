# Дэлгэцүүдийг Figma руу оруулах

App-ийн бодит дэлгэцүүдийг Figma-д засварлах боломжтой давхарга (бичвэр, хайрцаг, дүрс тэмдэг) болгон угсарна. Уран зураг, зурсан чимэглэлүүд PNG зураг болно.

Хэрэгтэй зүйл: Flutter, `curl`, Python (`pip install fonttools`), Figma MCP холболттой Claude Code (`upload_assets`, `use_figma` хэрэгслүүд). Хамгийн амархан нь Claude Code-д Figma файлын линк өгөөд «tool/figma/README.md-ийн дагуу шинэчил» гэх.

## Алхмууд

Бүх командыг төслийн үндсэн хавтсаас ажиллуулна.

1. Дэлгэцүүдийг экспортлоно. `design.json`, `pictures/`, `docs/screenshots/` бичигдэнэ.

   ```bash
   flutter test tool/export_screens_test.dart
   ```

2. Дэлгэцийг байрлуулах хуудсаа сонгоно (одоо `Assignment`). Өөр хуудас бол `build.js`, `finish.js`-ийн `PAGE`-ийг солино.

3. Байршуулах зургийн тоог харна.

   ```bash
   python3 tool/figma/to_figma.py pending
   ```

4. `upload_assets`-аас тэр тооны URL авна (нэг удаад 60 хүртэл, `currentPageId` нь дээрх хуудас). URL-уудыг `tool/figma/urls.txt`-д мөр мөрөөр нь бичээд байршуулна. Үлдэгдэл 0 болтол давтана.

   ```bash
   python3 tool/figma/to_figma.py upload tool/figma/urls.txt
   ```

5. Дэлгэцийн өгөгдлийг багцална.

   ```bash
   python3 tool/figma/to_figma.py pack
   ```

6. `upload_assets`-аас дахин нэг URL авч, `screendata.svg`-г тэр хуудас руу илгээнэ (`URL`-ийн оронд авсан хаягаа тавина).

   ```bash
   curl -X POST -F "file=@tool/figma/screendata.svg;type=image/svg+xml" "URL"
   ```

7. [build.js](build.js)-ийн кодыг `use_figma`-аар ажиллуулна. Нэг удаад бүгдийг хийвэл хугацаа хэтэрч болох тул эхний мөрүүдийн `FROM`, `TO`-г 0–20, 20–40, 40–60 болгож гурван удаа ажиллуулна. Дэлгэцийн тоог хариуны `total` хэлнэ.

8. [finish.js](finish.js)-ийг нэг удаа ажиллуулна: түр байршуулсан хайрцгуудыг цэвэрлэж, дарж үздэг прототипийн холбоосыг хийнэ. Хариуны `missing` хоосон байх ёстой.

## Анхаарах зүйл

- Дэлгэцүүд мод хэлбэрээр байрлана: `build.js`-ийн `KIDS` нь дэлгэц бүрийн дараагийн дэлгэцийг заана. Гэрэл, харанхуй хоёр төрөл тус тусдаа сугалаа дээр босно. Сум, тайлбарыг дараа нь гараар эсвэл `use_figma`-аар нэмнэ.
- `build.js` ижил нэртэй дэлгэцийг устгаад шинээр үүсгэнэ. Тэдгээрт **Figma дээр гараар хийсэн засвар алга болно**. Туршихдаа `build.js`, `finish.js` хоёулангийн `PAGE`-ийг өөр нэр болго.
- `hashes.json` нь зөвхөн нэг Figma файлд хүчинтэй. Өөр файл руу оруулах бол эхлээд устга.
- Шинэ дэлгэц нэмбэл: `export_screens_test.dart`-д `capture`, `finish.js`-ийн `LINKS`, дээд хэсэг нь харанхуй бол `build.js`-ийн `DARK_TOP`.
- `assets/art`-ийн SVG зурагтай дэлгэц гарвал `build.js` тэр зургийг орхиод `problems`-д мэдэгдэнэ.
