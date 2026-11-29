// Lê do Android os detalhes do Wi-Fi atual que os pacotes do Flutter não entregam: sinal, frequência, velocidade de link e suporte a 5 GHz.

package com.example.acsmobile

import android.content.Context
import android.net.ConnectivityManager
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

object WifiDetalhes {
    private const val CANAL = "acs/wifi_detalhes"

    fun registrar(mensageiro: BinaryMessenger, contexto: Context) {
        val aplicativo = contexto.applicationContext
        MethodChannel(mensageiro, CANAL).setMethodCallHandler { chamada, resposta ->
            if (chamada.method == "ler") resposta.success(ler(aplicativo)) else resposta.notImplemented()
        }
    }

    private fun ler(contexto: Context): Map<String, Any> {
        val wifi = contexto.getSystemService(WifiManager::class.java)
        val detalhes = mutableMapOf<String, Any>("suporta_5ghz" to wifi.is5GHzBandSupported)
        val info = redeAtual(contexto, wifi) ?: return detalhes
        if (info.rssi in -126..0) detalhes["rssi_dbm"] = info.rssi
        if (info.frequency > 0) detalhes["frequencia_mhz"] = info.frequency
        if (info.linkSpeed > 0) detalhes["link_mbps"] = info.linkSpeed
        return detalhes
    }

    private fun redeAtual(contexto: Context, wifi: WifiManager): WifiInfo? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val conexoes = contexto.getSystemService(ConnectivityManager::class.java)
            val info = conexoes.getNetworkCapabilities(conexoes.activeNetwork)?.transportInfo as? WifiInfo
            if (info != null) return info
        }
        @Suppress("DEPRECATION")
        return wifi.connectionInfo
    }
}
