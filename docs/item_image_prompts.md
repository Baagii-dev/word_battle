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

These pictures are in: `assets/images/item_<id>.png`, listed in
`paintedItems` (`lib/ui/screens/shop_screen.dart`). They are keyed by item
id, so the amulet and the snuff bottle each have their own.

Tip: ask for a **plain white background**, not a transparent one. Generators
paint a fake checkerboard for "transparent"; `tool/remove_checker.py` can
clear it but leaves crumbs in shadows.

# The hero wearing his gear

The painted hero (`assets/images/hero.png`) already wears a fur hat, armour,
a sabre, a bow and boots. To show what the player has equipped, the game
stacks layers: a **bare hero**, then one **worn picture** per equipped item.
Every layer must be the same frame, so make them with an image **editor**
(ChatGPT image edit, Photoshop Generative Fill, Leonardo Canvas, …), not by
generating from scratch.

Today's layers are made by `python tool/place_worn.py` from the paintings in
`tool/art/`: `hero_bare.png` (the base), `hero_deel.png` (the deel),
`hero_geared.png` (fur hat, bow, armour), `hero_boots.png` (the leather boots).
A painting that is not quite in the same place is lined up by its face
(`REGISTER` in that script). The steps below are how to make new ones.

## 1. The bare hero → `assets/images/hero_base.png`

Edit `hero.png` with:

> Edit this exact picture. Keep the man's face, hair, pose, body proportions,
> framing, lighting and painting style exactly the same, and keep the
> transparent background. Remove the fur hat (show his black hair and braids),
> the lamellar armour, the orange sash, the sabre, the bow and quiver, the
> bracers and the leather boots. Instead he wears only a plain, undecorated
> dark-grey linen tunic and trousers and simple soft grey felt boots. His right
> hand stays in the same place, loosely closed and empty.

Check it lines up: open `hero.png` and the result on top of each other; the
face, hands and feet should not move.

## 2. One worn picture per item

Edit `hero_base.png` once per item, giving the editor the item picture
(`assets/images/item_<id>.png`) as a reference:

> Edit this exact picture. Put the item from the reference image on the man as
> described below. Change nothing else: same face, pose, framing, lighting,
> background and style. Only add the item.

| Item | Where |
|---|---|
| `cap` | on his head |
| `helmet` | on his head |
| `deel` | he wears it as a robe over the tunic, sash tied at the waist |
| `mail` | he wears it over the tunic, on his chest and shoulders |
| `boots` | on his feet, replacing the felt boots |
| `axe` | held in his right hand, blade up |
| `bow` | slung on his back, the top of the bow showing over his left shoulder |
| `sword` | held in his right hand, blade pointing down and forward |
| `amulet` | hanging on his chest from its cord |
| `snuff` | its pouch hanging from his belt on the left hip |

Then cut the item out of each edit:

```powershell
python tool/extract_worn.py assets/images/worn_cap.png assets/images/hero_base.png path\to\hero_with_cap.png
```

It keeps only what changed and refuses an edit that redrew the whole hero
(then edit again). Add each finished id to `wornPaintings` in
`lib/ui/battle_hero.dart`. As soon as that set is not empty the game shows
`hero_base.png` with the worn layers instead of `hero.png`, so add the bare
hero first, and preferably all items in one go.
