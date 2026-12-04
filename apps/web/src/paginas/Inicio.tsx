// Tela inicial do operador: a busca de cliente; é onde vão entrar os dashboards.

import { Stack, TextInput, Title } from '@mantine/core'
import { useState, type FormEvent } from 'react'
import { useNavigate } from 'react-router'
import { IconeBusca } from '../componentes/Icones'

export default function Inicio() {
  const navegar = useNavigate()
  const [busca, setBusca] = useState('')

  function buscar(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault()
    const texto = busca.trim()
    navegar(texto ? `/clientes?busca=${encodeURIComponent(texto)}` : '/clientes')
  }

  return (
    <Stack gap="lg">
      <Title order={1} fz={32}>
        Início
      </Title>

      <form onSubmit={buscar}>
        <TextInput
          placeholder="Buscar cliente por nome ou CPF"
          aria-label="Buscar cliente por nome ou CPF"
          leftSection={<IconeBusca tamanho={18} />}
          size="md"
          radius="xl"
          maw={520}
          value={busca}
          onChange={(evento) => setBusca(evento.currentTarget.value)}
        />
      </form>
    </Stack>
  )
}
