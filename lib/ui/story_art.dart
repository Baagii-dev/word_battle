// Pictures painted for single pages of a story, showing what happens on that
// page: assets/images/story/story_«stage»_«i|o»«page».jpg (i for the opening
// pages, o for the closing ones, pages counted from 1). Pages without one show
// the hero and the stage's enemy.

import 'package:flutter/painting.dart';

/// How many opening and closing pages of each painted stage have pictures.
const paintedStories = {
  1: (intro: 4, outro: 5),
  2: (intro: 5, outro: 4),
  3: (intro: 5, outro: 4),
  4: (intro: 5, outro: 3),
  5: (intro: 5, outro: 4),
  // The chronicle's chapters are counted from 101.
  101: (intro: 4, outro: 3),
  102: (intro: 3, outro: 2),
  103: (intro: 2, outro: 2),
  104: (intro: 2, outro: 2),
  105: (intro: 3, outro: 2),
  106: (intro: 2, outro: 2),
  107: (intro: 2, outro: 2),
  108: (intro: 2, outro: 2),
  109: (intro: 2, outro: 2),
  110: (intro: 2, outro: 2),
  111: (intro: 2, outro: 2),
  112: (intro: 2, outro: 2),
};

/// Pages on which the player's hero stands in the picture.
const _withHero = {
  '1_i4',
  '1_o4',
  '2_i1',
  '2_i5',
  '3_i1',
  '3_i5',
  '3_o1',
  '3_o4',
  '4_i1',
  '4_i5',
  '5_i4',
  '5_o1',
  '101_i1',
  '102_i3',
  '112_o2',
};

/// Words that glow over a picture, on the blank page or plaque painted for
/// them. The paintings themselves hold no letters.
const _glowing = {
  '1_o4': [GlowingWord('УХААН', at: Alignment(0.56, -0.31), size: 64)],
  '2_o4': [GlowingWord('ҮГ', at: Alignment(0.43, -0.17), size: 110)],
  '3_o4': [GlowingWord('ҮНЭН', at: Alignment(0.66, -0.09), size: 56)],
  '4_o3': [GlowingWord('ЗОРИГ', at: Alignment(0.56, 0.05), size: 48)],
  // The four words, on the four plaques of the book's cover.
  '5_o2': [
    GlowingWord('УХААН', at: Alignment(-0.36, -0.34), size: 46),
    GlowingWord('ҮГ', at: Alignment(0.07, -0.35), size: 46),
    GlowingWord('ҮНЭН', at: Alignment(-0.34, 0.34), size: 46),
    GlowingWord('ЗОРИГ', at: Alignment(0.07, 0.33), size: 46),
  ],
};

/// The pictures are this wide for each unit of height.
const storyPictureAspect = 1.5;

class GlowingWord {
  const GlowingWord(this.text, {required this.at, required this.size});

  final String text;

  /// Where on the picture it glows.
  final Alignment at;
  final double size;
}

class StoryPicture {
  const StoryPicture(this.asset, {required this.hero, this.words = const []});

  final String asset;
  final bool hero;
  final List<GlowingWord> words;
}

/// The picture of page [page] (from 0), or null if it has none.
StoryPicture? storyPicture(
  int stage, {
  required bool outro,
  required int page,
}) {
  final painted = paintedStories[stage];
  if (painted == null) return null;
  final count = outro ? painted.outro : painted.intro;
  if (page < 0 || page >= count) return null;
  final name = '${stage}_${outro ? 'o' : 'i'}${page + 1}';
  return StoryPicture(
    'assets/images/story/story_$name.jpg',
    hero: _withHero.contains(name),
    words: _glowing[name] ?? const [],
  );
}
