// Dados do celular e do app, com os nomes de campo do contrato: vão no resgate do código e no teste aparelho.

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'plataforma.dart';

Future<Map<String, Object>> dadosDoAparelho() async =>
    {...await _sistema(), ...await _app()}..removeWhere((_, valor) => valor == '');

Future<Map<String, Object>> _sistema() async {
  final info = DeviceInfoPlugin();
  try {
    if (Plataforma.ehAndroid) {
      final android = await info.androidInfo;
      return {
        'fabricante': android.manufacturer,
        'modelo': android.model,
        'sistema': 'android',
        'versao_sistema': android.version.release,
        'sdk_int': android.version.sdkInt,
      };
    }
    if (Plataforma.ehIos) {
      final ios = await info.iosInfo;
      return {
        'fabricante': 'Apple',
        'modelo': ios.modelName,
        'sistema': 'ios',
        'versao_sistema': ios.systemVersion,
      };
    }
  } on Exception {
    return const {};
  }
  return const {};
}

Future<Map<String, Object>> _app() async {
  try {
    final app = await PackageInfo.fromPlatform();
    return {'versao_app': '${app.version}+${app.buildNumber}'};
  } on Exception {
    return const {};
  }
}
