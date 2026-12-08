// Botão de tema do painel: mostra o sol no claro e a lua no escuro; um clique troca. Sem escolha, segue o sistema, e o Mantine guarda a escolha no navegador.

import { ActionIcon, useComputedColorScheme, useMantineColorScheme } from '@mantine/core'
import { IconeLua, IconeSol } from './Icones'

type Props = { naDoca?: boolean }

export default function SeletorTema({ naDoca = false }: Props) {
  const { setColorScheme } = useMantineColorScheme()
  const atual = useComputedColorScheme('light')
  const escuro = atual === 'dark'
  const rotulo = escuro ? 'Usar tema claro' : 'Usar tema escuro'

  return (
    <ActionIcon
      size={48}
      variant={naDoca ? 'subtle' : 'default'}
      color={naDoca ? 'gray' : undefined}
      aria-label={rotulo}
      title={rotulo}
      onClick={() => setColorScheme(escuro ? 'light' : 'dark')}
      style={naDoca ? { color: 'var(--acs-doca-icone)', background: 'rgb(255 255 255 / 14%)' } : undefined}
    >
      {escuro ? <IconeLua tamanho={22} /> : <IconeSol tamanho={22} />}
    </ActionIcon>
  )
}
