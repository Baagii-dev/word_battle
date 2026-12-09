// Opening a web address outside the game.
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] in the browser or the app that handles it, and says whether
/// something took it. Tests replace this, so no browser is needed.
Future<bool> Function(String url) openLink = _launch;

Future<bool> _launch(String url) async {
  try {
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on PlatformException {
    return false;
  }
}
