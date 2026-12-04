// Barra horizontal dos gráficos simples: rótulo, valor escrito e preenchimento proporcional ao maior valor do grupo.

import { Group, Stack, Text } from '@mantine/core'

type Props = { rotulo: string; valor: number; maximo: number; texto: string; destaque?: boolean }

export default function Barra({ rotulo, valor, maximo, texto, destaque = false }: Props) {
  const largura = maximo > 0 ? Math.max(2, Math.min(100, (valor / maximo) * 100)) : 0
  return (
    <Stack gap={6}>
      <Group justify="space-between" gap="xs" wrap="nowrap">
        <Text size="sm">{rotulo}</Text>
        <Text size="sm" fw={700}>
          {texto}
        </Text>
      </Group>
      <div className="acs-barra" data-destaque={destaque} aria-hidden="true">
        <span style={{ width: `${largura}%` }} />
      </div>
    </Stack>
  )
}
