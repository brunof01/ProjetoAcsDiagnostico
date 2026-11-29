// Marca do painel: quadrado laranja com o ícone de Wi-Fi.

import { IconeWifi } from './Icones'

export default function Marca({ tamanho = 44 }: { tamanho?: number }) {
  return (
    <span className="acs-marca" style={{ width: tamanho, height: tamanho }}>
      <IconeWifi tamanho={Math.round(tamanho * 0.55)} />
    </span>
  )
}
