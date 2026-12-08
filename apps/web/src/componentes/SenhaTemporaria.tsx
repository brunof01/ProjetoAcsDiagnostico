// Senha temporária mostrada uma única vez, com botão de copiar, para o operador passar ao cliente.

import { Alert, Button, CopyButton, Group, Stack, Text } from '@mantine/core'

type Props = { senha: string; aoConcluir: () => void }

export default function SenhaTemporaria({ senha, aoConcluir }: Props) {
  return (
    <Stack>
      <Alert color="yellow" title="Anote ou copie agora">
        Esta senha não será mostrada de novo. Ela vale por 72 horas, e o cliente cria a senha definitiva no primeiro
        acesso ao app.
      </Alert>
      <Group
        justify="space-between"
        py={14}
        pl={20}
        pr={14}
        style={{ borderRadius: 20, background: 'var(--acs-degrade-forte)' }}
      >
        <Text ff="monospace" fz={26} fw={700} lts={2} c="white">
          {senha}
        </Text>
        <CopyButton value={senha}>
          {({ copied, copy }) => (
            <Button variant={copied ? 'filled' : 'light'} onClick={copy}>
              {copied ? 'Copiada' : 'Copiar'}
            </Button>
          )}
        </CopyButton>
      </Group>
      <Button onClick={aoConcluir}>Concluir</Button>
    </Stack>
  )
}
