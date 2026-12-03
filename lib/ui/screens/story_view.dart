// Figma screen «Үлгэр»: the pages before and after a stage.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/models.dart';
import '../battle_hero.dart';
import '../scenes.dart';
import '../theme.dart';
import '../widgets.dart';
import 'reader_screen.dart';

class StoryView extends StatefulWidget {
  const StoryView({
    super.key,
    required this.stage,
    required this.outro,
    required this.onDone,
  });

  final Stage stage;

  /// The closing pages, which end with the moral.
  final bool outro;
  final VoidCallback onDone;

  @override
  State<StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<StoryView> {
  int _page = 0;

  List<String> get _pages =>
      widget.outro ? widget.stage.tale.outro : widget.stage.tale.intro;

  bool get _last => _page == _pages.length - 1;

  @override
  Widget build(BuildContext context) {
    final stage = widget.stage;
    final boss = stage.steps.whereType<BattleStep>().last.enemy;
    return GameScreen(
      header: ScreenHeader(
        title: !widget.outro
            ? stage.label
            : stage.book == Book.tales
            ? 'Үлгэрийн төгсгөл'
            : 'Бүлгийн төгсгөл',
      ),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: isCompact(context) ? 120 : 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SceneBackdrop(stage.scene),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final size = box.maxHeight.clamp(0.0, 190.0);
                      final hero = size * 0.9;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // His square is mostly air beside him: let it hang
                          // over the edge.
                          Positioned(
                            left: -hero * 0.18,
                            bottom: 0,
                            child: BattleHeroPicture(size: hero),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: EnemyPicture(
                              art: boss.art,
                              width: min(box.maxWidth - size * 0.6, size * 1.4),
                              height: size,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(18),
            child: SingleChildScrollView(
              // A new page starts at the top.
              key: ValueKey(_page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    stage.name,
                    style: textStyle(22, weight: FontWeight.w900),
                  ),
                  if (stage.tale.subtitle.isNotEmpty && !widget.outro)
                    Text(
                      stage.tale.subtitle,
                      style: textStyle(13, color: context.colors.textMuted),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    _pages[_page],
                    key: const Key('story-text'),
                    style: textStyle(17, height: 1.45),
                  ),
                  if (widget.outro && _last) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Сургамж: ${stage.tale.moral}',
                      style: textStyle(
                        16,
                        weight: FontWeight.w700,
                        color: context.colors.info,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GameButton(
                      ReaderScreen.buttonLabel(stage.book),
                      key: const Key('read-full'),
                      kind: ButtonKind.gold,
                      height: 44,
                      fontSize: 15,
                      onPressed: () => ReaderScreen.open(context, stage),
                    ),
                    if (stage.source case final url?)
                      _Link('Эхийг унших', url, const Key('copy-source')),
                    if (stage.video case final url?)
                      _Link('Тайлбар үзэх', url, const Key('copy-video')),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${_page + 1} / ${_pages.length}',
          textAlign: TextAlign.center,
          style: textStyle(13, color: context.colors.onBackgroundMuted),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GameButton(
                'Алгасах',
                key: const Key('story-skip'),
                kind: ButtonKind.secondary,
                onPressed: widget.onDone,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: GameButton(
                !_last
                    ? 'Цааш'
                    : widget.outro
                    ? 'Дуусгах'
                    : 'Замд гарах',
                key: const Key('story-next'),
                onPressed: () =>
                    _last ? widget.onDone() : setState(() => _page++),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// An address to continue reading or watching, with a button that copies it.
class _Link extends StatefulWidget {
  const _Link(this.title, this.url, this.copyKey);

  final String title;
  final String url;
  final Key copyKey;

  @override
  State<_Link> createState() => _LinkState();
}

class _LinkState extends State<_Link> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.url));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title, style: textStyle(15, weight: FontWeight.w700)),
              Text(
                // The part that says where it leads.
                widget.url.replaceFirst('https://', '').split('&').first,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textStyle(13, color: context.colors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 96,
          child: GameButton(
            _copied ? 'Хуулсан' : 'Хуулах',
            key: widget.copyKey,
            kind: _copied ? ButtonKind.gold : ButtonKind.secondary,
            height: 40,
            fontSize: 13,
            onPressed: _copy,
          ),
        ),
      ],
    ),
  );
}
