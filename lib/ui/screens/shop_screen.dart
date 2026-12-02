// Figma screen «05 Хэрэглэл».
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../game/data.dart';
import '../../game/models.dart';
import '../svg_art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth_screen.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  Slot _slot = Slot.weapon;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final progress = state.progress;
    final stats = progress.stats;
    return GameScreen(
      header: ScreenHeader(title: 'Хэрэглэл', gold: progress.gold),
      children: [
        Panel(
          child: Row(
            children: [
              const HeroView(size: 130),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _stat('Амь', stats.maxHp),
                    _stat('Хүч', stats.strength),
                    _stat('Хамгаалалт', stats.defense),
                    _stat('Аз', stats.luck),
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
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: GameButton(
                    slot.label,
                    key: Key('slot-${slot.name}'),
                    kind: slot == _slot
                        ? ButtonKind.gold
                        : ButtonKind.secondary,
                    height: 40,
                    fontSize: 12,
                    onPressed: () => setState(() => _slot = slot),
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
                (i) => i.slot == _slot && state.canSee(i),
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _itemCard(state, item),
                ),
              // Guests are not told what is there, only that something is.
              if (state.hidesPremium(_slot)) _signInBanner(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _itemCard(AppState state, Item item) {
    final progress = state.progress;
    final owned = progress.owned.contains(item.id);
    final worn = progress.equipped[item.slot] == item.id;
    return Panel(
      border: worn
          ? AppColors.green
          : item.premium
          ? AppColors.gold
          : context.colors.panelBorder,
      borderWidth: worn || item.premium ? 3 : 1.5,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          ArtView(item.art, size: 60, zoom: true),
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
                        style: textStyle(16, weight: FontWeight.w700),
                      ),
                    ),
                    if (item.premium) ...[
                      const SizedBox(width: 6),
                      const StatusBadge('Онцгой', AppColors.red),
                    ],
                  ],
                ),
                Text(
                  item.bonusText,
                  style: textStyle(13, color: context.colors.textMuted),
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
              kind: owned ? ButtonKind.secondary : ButtonKind.primary,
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

  Widget _signInBanner() => Panel(
    key: const Key('premium-locked'),
    border: AppColors.gold,
    borderWidth: 3,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.lock, size: 20, color: context.colors.deepAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Илүү хүчтэй хэрэглэл',
                style: textStyle(16, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Нэвтэрсэн хэрэглэгчдэд л харагдана.',
          style: textStyle(13, color: context.colors.textMuted),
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
        Text(label, style: textStyle(14, color: context.colors.textMuted)),
        Text(
          '$value',
          key: Key('stat-$label'),
          style: textStyle(16, weight: FontWeight.w900),
        ),
      ],
    ),
  );
}
