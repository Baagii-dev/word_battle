// Sound and vibration: the system's own, so no audio files are needed.
import 'package:flutter/services.dart';

import 'game/progress.dart';

enum Sfx { hit, hurt, invalid, solved, victory, defeat }

/// Plays what the player has switched on in the settings.
void playFeedback(Progress settings, Sfx sfx) {
  if (settings.sound) {
    SystemSound.play(switch (sfx) {
      Sfx.hit || Sfx.solved || Sfx.victory => SystemSoundType.click,
      Sfx.hurt || Sfx.invalid || Sfx.defeat => SystemSoundType.alert,
    });
  }
  if (settings.haptics) {
    switch (sfx) {
      case Sfx.invalid:
        HapticFeedback.lightImpact();
      case Sfx.hit || Sfx.solved || Sfx.victory:
        HapticFeedback.mediumImpact();
      case Sfx.hurt || Sfx.defeat:
        HapticFeedback.heavyImpact();
    }
  }
}
