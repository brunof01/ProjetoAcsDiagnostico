// Mantém a tela do celular acesa durante o diagnóstico, para o Android não pausar o app no meio dos testes.

import 'package:wakelock_plus/wakelock_plus.dart';

void manterTelaAcesa(bool acesa) => WakelockPlus.toggle(enable: acesa).ignore();
