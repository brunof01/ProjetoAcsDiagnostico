// Permissão de localização, que o Android exige para o app ler o nome e o identificador do Wi-Fi.

import 'package:permission_handler/permission_handler.dart';

import 'plataforma.dart';

bool get _sistemaPedePermissao => Plataforma.ehAndroid || Plataforma.ehIos;

Future<void> pedirLocalizacao() async {
  if (!_sistemaPedePermissao) return;
  try {
    await Permission.locationWhenInUse.request();
  } on Exception {
    return;
  }
}

Future<bool> localizacaoVaiSerPedida() async {
  if (!_sistemaPedePermissao) return false;
  try {
    return await Permission.locationWhenInUse.isDenied;
  } on Exception {
    return false;
  }
}

Future<bool> localizacaoPermitida() async {
  if (!_sistemaPedePermissao) return false;
  try {
    return await Permission.locationWhenInUse.isGranted;
  } on Exception {
    return false;
  }
}
