// Which drawing or painting shows each tale's setting.
import 'package:flutter/material.dart';

import '../game/models.dart';

/// The painted picture of a setting.
String backdropAsset(Scene scene) => 'assets/images/battle_${scene.name}.jpg';

/// The painting behind a battle, a story picture or an obstacle. The steppe
/// turns darker in the dark theme.
class SceneBackdrop extends StatelessWidget {
  const SceneBackdrop(this.scene, {super.key});

  final Scene scene;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(
        backdropAsset(scene),
        fit: BoxFit.cover,
        // Keeps the moon of the steppe in the picture on a narrow screen.
        alignment: scene == Scene.steppe
            ? const Alignment(0.45, 0)
            : Alignment.center,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
      if (scene == Scene.steppe &&
          Theme.of(context).brightness == Brightness.dark)
        const ColoredBox(color: Color(0x59040816)),
    ],
  );
}

/// The steppe turns to night in the dark theme.
String sceneArt(BuildContext context, Scene scene) =>
    scene == Scene.steppe && Theme.of(context).brightness == Brightness.dark
    ? 'scene_night'
    : 'scene_${scene.name}';
