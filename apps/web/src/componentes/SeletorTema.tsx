// Escolha do tema do painel (claro ou escuro); sem escolha, segue o sistema, e o Mantine guarda a escolha no navegador.

import { SegmentedControl, useComputedColorScheme, useMantineColorScheme } from '@mantine/core'

const OPCOES = [
  { value: 'light', label: 'Claro' },
  { value: 'dark', label: 'Escuro' },
]

export default function SeletorTema() {
  const { setColorScheme } = useMantineColorScheme()
  const atual = useComputedColorScheme('light')
  return (
    <SegmentedControl
      size="xs"
      aria-label="Tema"
      data={OPCOES}
      value={atual}
      onChange={(valor) => setColorScheme(valor === 'dark' ? 'dark' : 'light')}
    />
  )
}
