// An address to continue reading or listening, with buttons to open and copy it.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../links.dart';
import 'theme.dart';
import 'widgets.dart';

class LinkRow extends StatefulWidget {
  /// The buttons are keyed `open-[id]` and `copy-[id]`.
  const LinkRow({
    super.key,
    required this.id,
    required this.title,
    required this.url,
    this.note,
  });

  final String id;
  final String title;
  final String url;

  /// Says more about where the address leads.
  final String? note;

  @override
  State<LinkRow> createState() => _LinkRowState();
}

class _LinkRowState extends State<LinkRow> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.url));
    if (mounted) setState(() => _copied = true);
  }

  /// When nothing can open the address, the player at least gets it copied.
  Future<void> _open() async {
    if (!await openLink(widget.url)) await _copy();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.title, style: textStyle(15, weight: FontWeight.w700)),
        if (widget.note case final note?)
          Text(note, style: textStyle(13, color: context.colors.textMuted)),
        Text(
          // The part that says where it leads.
          widget.url.replaceFirst('https://', '').split('&').first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle(13, color: context.colors.textMuted),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GameButton(
                'Нээх',
                key: Key('open-${widget.id}'),
                kind: ButtonKind.gold,
                height: 40,
                fontSize: 13,
                onPressed: _open,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GameButton(
                _copied ? 'Хуулсан' : 'Хуулах',
                key: Key('copy-${widget.id}'),
                kind: _copied ? ButtonKind.gold : ButtonKind.secondary,
                height: 40,
                fontSize: 13,
                onPressed: _copy,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
