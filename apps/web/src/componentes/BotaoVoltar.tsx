// Seta de voltar das páginas internas: volta para a tela anterior do painel ou, se a página foi aberta direto, para a página de cima.

import { ActionIcon } from '@mantine/core'
import { useLocation, useNavigate } from 'react-router'
import { IconeVoltar } from './Icones'

type Props = {
  /** Destino quando não há tela anterior no painel (página aberta por link ou recarregada). */
  acima: string
}

export default function BotaoVoltar({ acima }: Props) {
  const navegar = useNavigate()
  const { key } = useLocation()

  return (
    <ActionIcon
      size={40}
      variant="default"
      aria-label="Voltar"
      title="Voltar"
      onClick={() => (key === 'default' ? navegar(acima) : navegar(-1))}
    >
      <IconeVoltar tamanho={20} />
    </ActionIcon>
  )
}
