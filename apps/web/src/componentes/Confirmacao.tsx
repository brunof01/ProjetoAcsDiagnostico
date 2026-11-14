// Janela de confirmação de uma ação; se a ação falhar, o erro aparece na própria janela.

import { Alert, Button, Group, Modal, Stack, Text } from '@mantine/core'
import { useState } from 'react'

type Props = {
  aberto: boolean
  titulo: string
  texto: string
  rotulo: string
  cor?: string
  aoFechar: () => void
  aoConfirmar: () => Promise<void>
}

export default function Confirmacao({ aberto, titulo, texto, rotulo, cor, aoFechar, aoConfirmar }: Props) {
  const [enviando, setEnviando] = useState(false)
  const [erro, setErro] = useState<string | null>(null)

  function fechar() {
    setErro(null)
    aoFechar()
  }

  async function confirmar() {
    setErro(null)
    setEnviando(true)
    try {
      await aoConfirmar()
    } catch (falha) {
      setErro((falha as Error).message)
    } finally {
      setEnviando(false)
    }
  }

  return (
    <Modal opened={aberto} onClose={fechar} title={titulo}>
      <Stack>
        <Text>{texto}</Text>
        {erro && <Alert color="red">{erro}</Alert>}
        <Group justify="flex-end">
          <Button variant="default" onClick={fechar} disabled={enviando}>
            Cancelar
          </Button>
          <Button color={cor} onClick={confirmar} loading={enviando}>
            {rotulo}
          </Button>
        </Group>
      </Stack>
    </Modal>
  )
}
