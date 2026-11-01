// Único ponto do app que verifica em qual sistema ele está rodando.

import 'package:flutter/foundation.dart';

abstract final class Plataforma {
  static bool get ehAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static bool get ehIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
}
