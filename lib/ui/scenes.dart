// Which drawing shows each tale's setting.
import 'package:flutter/material.dart';

import '../game/models.dart';

/// The steppe turns to night in the dark theme.
String sceneArt(BuildContext context, Scene scene) =>
    scene == Scene.steppe && Theme.of(context).brightness == Brightness.dark
    ? 'scene_night'
    : 'scene_${scene.name}';
