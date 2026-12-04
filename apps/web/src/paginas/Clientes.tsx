// Lista de clientes com busca por nome ou CPF (que pode vir pronta do Início, em ?busca=) e o botão de cadastro.

import { Alert, Badge, Button, Center, Group, Loader, Paper, Stack, Text, TextInput, Title } from '@mantine/core'
import { useDebouncedValue } from '@mantine/hooks'
import { useEffect, useState } from 'react'
import { Link, useSearchParams } from 'react-router'
import CadastroCliente from '../componentes/CadastroCliente'
import { IconeBusca, IconeMais, IconeSeta } from '../componentes/Icones'
import Iniciais from '../componentes/Iniciais'
import { LIMITE_LISTA, buscarClientes, situacaoDe, useClientesAoVivo, type Cliente } from '../lib/clientes'
import { mascararCpf } from '../lib/cpf'

export default function Clientes() {
  const [parametros] = useSearchParams()
  const [busca, setBusca] = useState(() => parametros.get('busca') ?? '')
  const [termo] = useDebouncedValue(busca, 300)
  const [clientes, setClientes] = useState<Cliente[] | null>(null)
  const [erro, setErro] = useState<string | null>(null)
  const [versao, setVersao] = useState(0)
  const [cadastroAberto, setCadastroAberto] = useState(false)

  useEffect(() => {
    let atual = true
    buscarClientes(termo)
      .then((lista) => {
        if (!atual) return
        setErro(null)
        setClientes(lista)
      })
      .catch((falha: Error) => {
        if (!atual) return
        setErro(falha.message)
        setClientes([])
      })
    return () => {
      atual = false
    }
  }, [termo, versao])

  useClientesAoVivo(() => setVersao((atual) => atual + 1))

  return (
    <Stack gap="lg">
      <Group justify="space-between">
        <Title order={1} fz={32}>
          Clientes
        </Title>
        <Button size="md" leftSection={<IconeMais tamanho={16} />} onClick={() => setCadastroAberto(true)}>
          Cadastrar cliente
        </Button>
      </Group>

      <TextInput
        placeholder="Buscar por nome ou CPF"
        aria-label="Buscar por nome ou CPF"
        leftSection={<IconeBusca tamanho={18} />}
        size="md"
        radius="xl"
        maw={520}
        value={busca}
        onChange={(evento) => setBusca(evento.currentTarget.value)}
      />

      {erro && <Alert color="red">{erro}</Alert>}

      {clientes === null ? (
        <Center py="xl">
          <Loader />
        </Center>
      ) : clientes.length === 0 ? (
        <Paper p="xl">
          <Text c="dimmed" ta="center">
            {termo.trim() ? 'Nenhum cliente encontrado.' : 'Nenhum cliente cadastrado ainda.'}
          </Text>
        </Paper>
      ) : (
        <Stack gap={10}>
          {clientes.map((cliente) => {
            const situacao = situacaoDe(cliente)
            return (
              <Link key={cliente.id} to={`/clientes/${cliente.id}`} className="acs-cartao-lista">
                <Iniciais nome={cliente.nome} />
                <Text fw={700} style={{ flex: '1 1 220px' }}>
                  {cliente.nome}
                </Text>
                <Text ff="monospace" c="dimmed" size="sm" style={{ flex: '0 0 150px' }}>
                  {mascararCpf(cliente.cpf)}
                </Text>
                <Badge color={situacao.cor} variant="light">
                  {situacao.texto}
                </Badge>
                <Text c="dimmed" component="span" style={{ display: 'flex' }}>
                  <IconeSeta tamanho={18} />
                </Text>
              </Link>
            )
          })}
        </Stack>
      )}

      {clientes?.length === LIMITE_LISTA && (
        <Text size="sm" c="dimmed">
          Mostrando os {LIMITE_LISTA} primeiros em ordem alfabética. Refine a busca para encontrar outros.
        </Text>
      )}

      <CadastroCliente
        aberto={cadastroAberto}
        aoFechar={() => setCadastroAberto(false)}
        aoCadastrar={() => setVersao((atual) => atual + 1)}
      />
    </Stack>
  )
}
