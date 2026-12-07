// Cartão de um teste que ainda não chegou: o que o app está rodando agora aparece carregando, e os outros esperam a vez.

import { Badge, Group, Loader, Skeleton, Stack, Title } from '@mantine/core'

type Props = { rotulo: string; emAndamento: boolean }

export default function CartaoPendente({ rotulo, emAndamento }: Props) {
  return (
    <section className="acs-cartao" aria-label={rotulo} aria-busy="true">
      <Stack gap="md">
        <Group justify="space-between" gap="xs" wrap="nowrap" align="flex-start">
          <Title order={3} fz={17} c={emAndamento ? undefined : 'dimmed'}>
            {rotulo}
          </Title>
          <Badge
            color={emAndamento ? 'oceano' : 'gray'}
            variant="light"
            leftSection={emAndamento ? <Loader size={10} color="oceano" /> : undefined}
            style={{ flexShrink: 0 }}
          >
            {emAndamento ? 'Testando' : 'Na fila'}
          </Badge>
        </Group>
        <Stack gap={10}>
          <Skeleton height={12} radius="xl" animate={emAndamento} />
          <Skeleton height={12} width="70%" radius="xl" animate={emAndamento} />
          <Skeleton height={12} width="45%" radius="xl" animate={emAndamento} />
        </Stack>
      </Stack>
    </section>
  )
}
