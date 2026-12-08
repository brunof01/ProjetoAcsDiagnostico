// Seta de voltar das páginas do painel: volta para a tela anterior ou, se a página foi aberta direto, para a página de cima (sem página de cima, fica desativada).

import { ActionIcon } from '@mantine/core'
import { useLocation, useNavigate } from 'react-router'
import { IconeVoltar } from './Icones'

type Props = {
  /** Destino quando não há tela anterior no painel (página aberta por link ou recarregada). */
  acima?: string
}

export default function BotaoVoltar({ acima }: Props) {
  const navegar = useNavigate()
  const { key } = useLocation()
  const semAnterior = key === 'default'

  return (
    <ActionIcon
      size={40}
      variant="default"
      aria-label="Voltar"
      title="Voltar"
      disabled={semAnterior && !acima}
      onClick={() => (semAnterior ? acima && navegar(acima) : navegar(-1))}
    >
      <IconeVoltar tamanho={20} />
    </ActionIcon>
  )
}
