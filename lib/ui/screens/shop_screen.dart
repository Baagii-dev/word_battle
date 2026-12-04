// Figma screen «05 Хэрэглэл». Painted like the battles: a mountain camp at
// night with dark glass cards, the same in both themes.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_state.dart';
import '../../game/data.dart';
import '../../game/models.dart';
import '../battle_hero.dart';
import '../home_art.dart' show homeNight;
import '../scenes.dart';
import '../svg_art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth_screen.dart';

const _glass = Color(0xD90B0F22);
const _edge = Color(0xB3E9B44C);
const _cream = Color(0xFFFFF1D0);
const _creamMuted = Color(0xFFCDBB90);

/// The light slot a drawn item is shown on, so its dark outline reads on the
/// night picture.
const _slot = Color(0xFFF4E4C1);

/// Items with a painted picture at `assets/images/item_<id>.png`, shown
/// instead of their drawing. Keyed by id, not art: the amulet and the snuff
/// bottle share one drawing but have their own paintings. The hero still
/// wears the drawings. Add an item's id here once its painting is in.
const paintedItems = <String>{
  'axe',
  'bow',
  'sword',
  'cap',
  'helmet',
  'deel',
  'mail',
  'boots',
  'amulet',
  'snuff',
};

String itemPaintingAsset(Item item) => 'assets/images/item_${item.id}.png';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  Slot _tab = Slot.weapon;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final progress = state.progress;
    final stats = progress.stats;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: homeNight,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const SceneBackdrop(Scene.mountain),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xE6070A1C),
                    Color(0x80070A1C),
                    Color(0xCC070A1C),
                  ],
                  stops: [0, 0.35, 1],
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ScreenHeader(
                          title: 'Хэрэглэл',
                          gold: progress.gold,
                          onArt: true,
                        ),
                        const SizedBox(height: 10),
                        _Card(
                          padding: const EdgeInsets.fromLTRB(4, 8, 12, 10),
                          child: Row(
                            children: [
                              // The painted hero of the battles, lit warmly.
                              const SizedBox(
                                width: 112,
                                height: 150,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      center: Alignment(0, 0.2),
                                      radius: 0.7,
                                      colors: [
                                        Color(0x66FFB02E),
                                        Color(0x00FFB02E),
                                      ],
                                    ),
                                  ),
                                  child: OverflowBox(
                                    maxWidth: 150,
                                    child: BattleHeroPicture(size: 150),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  children: [
                                    _stat('Амь', stats.maxHp),
                                    _stat('Хүч', stats.strength),
                                    _stat('Хамгаалалт', stats.defense),
                                    _stat('Аз', stats.luck),
                                    const SizedBox(height: 8),
                                    _Worn(progress.equipped),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (final slot in Slot.values)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: GameButton(
                                    slot.label,
                                    key: Key('slot-${slot.name}'),
                                    kind: slot == _tab
                                        ? ButtonKind.gold
                                        : ButtonKind.glass,
                                    height: 40,
                                    fontSize: 12,
                                    onPressed: () =>
                                        setState(() => _tab = slot),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView(
                            children: [
                              for (final item in items.where(
                                (i) => i.slot == _tab && state.canSee(i),
                              ))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _itemCard(state, item),
                                ),
                              // Guests are not told what is there, only that
                              // something is.
                              if (state.hidesPremium(_tab)) _signInBanner(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(AppState state, Item item) {
    final progress = state.progress;
    final owned = progress.owned.contains(item.id);
    final worn = progress.equipped[item.slot] == item.id;
    return _Card(
      edge: worn
          ? AppColors.green
          : item.premium
          ? AppColors.gold
          : _edge,
      edgeWidth: worn || item.premium ? 2.5 : 1.5,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          ItemPicture(item, size: 64),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        overflow: TextOverflow.ellipsis,
                        style: textStyle(
                          16,
                          weight: FontWeight.w800,
                          color: _cream,
                        ),
                      ),
                    ),
                    if (item.premium) ...[
                      const SizedBox(width: 6),
                      const StatusBadge('Онцгой', AppColors.red),
                    ],
                  ],
                ),
                Text(
                  worn ? '${item.bonusText} · өмссөн' : item.bonusText,
                  style: textStyle(
                    13,
                    color: worn ? const Color(0xFF8FDB97) : _creamMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 104,
            child: GameButton(
              worn
                  ? 'Тайлах'
                  : owned
                  ? 'Өмсөх'
                  : 'Авах ${item.price}',
              key: Key('item-${item.id}'),
              height: 44,
              fontSize: 14,
              kind: owned ? ButtonKind.glass : ButtonKind.primary,
              onPressed: !owned && !state.canBuy(item)
                  ? null
                  : () {
                      if (worn) {
                        progress.unequip(item.slot);
                      } else if (owned) {
                        progress.equip(item);
                      } else if (state.canBuy(item)) {
                        progress.buy(item);
                      }
                      state.commit();
                    },
            ),
          ),
        ],
      ),
    );
  }

  Widget _signInBanner() => _Card(
    key: const Key('premium-locked'),
    edge: AppColors.gold,
    edgeWidth: 2.5,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.lock, size: 20, color: AppColors.goldLight),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Илүү хүчтэй хэрэглэл',
                style: textStyle(16, weight: FontWeight.w800, color: _cream),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Нэвтэрсэн хэрэглэгчдэд л харагдана.',
          style: textStyle(13, color: _creamMuted),
        ),
        const SizedBox(height: 10),
        GameButton(
          'Нэвтрэх',
          key: const Key('shop-sign-in'),
          kind: ButtonKind.gold,
          height: 44,
          fontSize: 14,
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const AuthScreen())),
        ),
      ],
    ),
  );

  Widget _stat(String label, int value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: textStyle(14, color: _creamMuted)),
        Text(
          '$value',
          key: Key('stat-$label'),
          style: textStyle(
            16,
            weight: FontWeight.w900,
            color: AppColors.goldLight,
          ),
        ),
      ],
    ),
  );
}

/// An item: its painting on dark glass if there is one, else its drawing on
/// a light slot.
class ItemPicture extends StatelessWidget {
  const ItemPicture(this.item, {super.key, required this.size});

  final Item item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final painted = paintedItems.contains(item.id);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: painted ? const Color(0xFF151A30) : _slot,
        borderRadius: BorderRadius.circular(size * 0.19),
        border: Border.all(color: const Color(0xFF9C6422), width: 1.5),
      ),
      alignment: Alignment.center,
      child: painted
          ? Image.asset(
              itemPaintingAsset(item),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            )
          : ArtView(item.art, size: size * 0.86, zoom: true),
    );
  }
}

/// What the hero has on, one small slot per kind of item.
class _Worn extends StatelessWidget {
  const _Worn(this.equipped);

  final Map<Slot, String> equipped;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Smaller on a narrow phone, so that all fit with a gap between them.
      final size = min(30.0, box.maxWidth / Slot.values.length - 3);
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final slot in Slot.values)
            Semantics(
              label: slot.label,
              child: switch (equipped[slot]) {
                final id? => ItemPicture(itemById(id), size: size),
                null => Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: const Color(0x33FFF1D0),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0x66E9B44C)),
                  ),
                ),
              },
            ),
        ],
      );
    },
  );
}

/// Dark glass with a gold edge, like the battle's health cards.
class _Card extends StatelessWidget {
  const _Card({
    super.key,
    required this.child,
    this.edge = _edge,
    this.edgeWidth = 1.5,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final Color edge;
  final double edgeWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: _glass,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: edge, width: edgeWidth),
    ),
    child: child,
  );
}
