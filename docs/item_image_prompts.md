# Item image prompts

Prompts for an image generator, to make realistic PNG art for the items in
`lib/game/data.dart`, in the same painted style as `assets/images/hero.png`.

Save each result as `assets/images/<file>.png`: transparent background,
square, 640×640.

## Shared style (put at the end of every prompt)

> realistic digital painting, game item icon, single object centered, three-quarter view,
> 13th-century Mongol Empire, detailed textures (worn leather, hammered iron, brass rivets,
> gold ornament), warm soft studio light from upper left, subtle shadow, isolated on a
> transparent background, no text, no hands, no person

## Items

| File | Item | Prompt |
|---|---|---|
| `item_axe.png` | Сүх | A Mongol battle axe: short curved iron blade with hammered edge, long dark wooden haft wrapped in leather near the grip, brass collar |
| `item_bow.png` | Нум | A Mongol composite recurve bow of horn, wood and sinew, lacquered dark brown with ornamented ears, taut string, one arrow with feather fletching laid across |
| `item_sword.png` | Илд | A Mongol sabre: slightly curved polished steel blade, brass crossguard, leather-wrapped grip, brass pommel, engraved pattern near the hilt |
| `item_cap.png` | Арьсан малгай | A Mongol winter hat: thick brown fox-fur brim, deep blue silk crown with stitched panels, small gold knob on top with red tassel |
| `item_helmet.png` | Төмөр дуулга | A Mongol iron helmet: tall riveted conical bowl, gold-trimmed brim band, short spike with a small red plume, leather and lamellar neck guard flaps |
| `item_deel.png` | Дээл | A Mongol deel robe laid flat: deep blue-red silk, diagonal right-side closure with gold buttons, gold patterned trim on collar, cuffs and hem, orange silk sash |
| `item_mail.png` | Хөө хуяг | Mongol lamellar armour vest: rows of dark iron plates laced with leather, brass rivets, leather shoulder guards, gold-bordered edges, round brass chest disc |
| `item_boots.png` | Монгол гутал | A pair of Mongol gutal boots: brown leather, upturned pointed toes, thick stitched soles, gold embroidered patterns on the shaft |
| `item_amulet.png` | Сахиус | A Mongol amulet: round silver pendant with an endless-knot pattern and a turquoise stone, on a braided leather cord |
| `item_snuff.png` | Хөөрөг | A Mongol snuff bottle: small rounded agate bottle in banded red-orange stone, coral stopper set in silver, silver spoon, in an embroidered silk pouch |

Note: amulet and snuff bottle both use `gear_charm` in `data.dart` today.
Each needs its own `art` value before the two can show different pictures.
