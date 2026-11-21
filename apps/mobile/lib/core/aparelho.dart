// Resumo do celular enviado ao resgatar o código, com os nomes de campo do contrato.

import 'package:device_info_plus/device_info_plus.dart';

import 'plataforma.dart';

Future<Map<String, String>> resumoDoAparelho() async {
  final info = DeviceInfoPlugin();
  try {
    if (Plataforma.ehAndroid) {
      final android = await info.androidInfo;
      return {
        'fabricante': android.manufacturer,
        'modelo': android.model,
        'sistema': 'android',
        'versao_sistema': android.version.release,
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
