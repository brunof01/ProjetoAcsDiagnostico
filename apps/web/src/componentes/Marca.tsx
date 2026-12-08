// Marca do painel: quadrado com o ícone de Wi-Fi, branco no tema claro e em degradê azul e turquesa no escuro.

import { IconeWifi } from './Icones'

export default function Marca({ tamanho = 44 }: { tamanho?: number }) {
  return (
    <span className="acs-marca" style={{ width: tamanho, height: tamanho }}>
      <IconeWifi tamanho={Math.round(tamanho * 0.55)} />
    </span>
  )
}
