// Janela que pede confirmação antes de encerrar a sessão do operador; com Sim, a conta sai e o painel volta para o login.

import { Alert, Button, Group, Modal, Stack, Text } from '@mantine/core'
import { useState } from 'react'
import { sair } from '../lib/conta'
import { IconeSair } from './Icones'

type Props = { aberto: boolean; aoFechar: () => void }

export default function ConfirmarSaida({ aberto, aoFechar }: Props) {
  const [saindo, setSaindo] = useState(false)
  const [erro, setErro] = useState<string | null>(null)

  function fechar() {
    setErro(null)
    aoFechar()
  }

  async function confirmar() {
    setErro(null)
    setSaindo(true)
    try {
      await sair()
    } catch {
      setErro('Não foi possível sair. Tente de novo.')
      setSaindo(false)
    }
  }

  return (
    <Modal opened={aberto} onClose={fechar} centered withCloseButton={false} size={380} padding="xl">
      <Stack align="center" gap="lg" ta="center">
        <span className="acs-saida-icone">
          <IconeSair tamanho={28} />
        </span>
        <Text fw={800} fz={22} lh={1.2}>
          Deseja sair do sistema?
        </Text>
        {erro && (
          <Alert color="red" w="100%">
            {erro}
          </Alert>
        )}
        <Group grow gap="sm" w="100%">
          <Button variant="default" size="md" onClick={fechar} disabled={saindo} data-autofocus>
            Não
          </Button>
          <Button size="md" onClick={confirmar} loading={saindo}>
            Sim
          </Button>
        </Group>
      </Stack>
    </Modal>
  )
}
