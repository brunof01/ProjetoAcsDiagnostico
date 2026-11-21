// Lista de clientes com busca por nome ou CPF e o botão de cadastro.

import { Alert, Anchor, Badge, Button, Center, Group, Loader, Stack, Table, Text, TextInput, Title } from '@mantine/core'
import { useDebouncedValue } from '@mantine/hooks'
import { useEffect, useState } from 'react'
import { Link } from 'react-router'
import CadastroCliente from '../componentes/CadastroCliente'
import { COLUNAS_CLIENTE, situacaoDe, type Cliente } from '../lib/clientes'
import { apenasDigitos, mascararCpf } from '../lib/cpf'
import { supabase } from '../lib/supabase'
import { useTempoReal } from '../lib/useTempoReal'

const LIMITE = 100

function buscarClientes(termo: string) {
  const consulta = supabase.from('clientes').select(COLUNAS_CLIENTE).order('nome').limit(LIMITE)
  const texto = termo.trim()
  if (!texto) return consulta
  return /^[\d.\-\s]+$/.test(texto)
    ? consulta.like('cpf', `%${apenasDigitos(texto)}%`)
    : consulta.ilike('nome', `%${texto}%`)
}

export default function Clientes() {
  const [busca, setBusca] = useState('')
  const [termo] = useDebouncedValue(busca, 300)
  const [clientes, setClientes] = useState<Cliente[] | null>(null)
  const [falhou, setFalhou] = useState(false)
  const [versao, setVersao] = useState(0)
  const [cadastroAberto, setCadastroAberto] = useState(false)

  useEffect(() => {
    let atual = true
    buscarClientes(termo).then(({ data, error }) => {
      if (!atual) return
      setFalhou(Boolean(error))
      setClientes((data ?? []) as Cliente[])
    })
    return () => {
      atual = false
    }
  }, [termo, versao])

  useTempoReal('clientes', undefined, () => setVersao((atual) => atual + 1))

  return (
    <Stack>
      <Group justify="space-between">
        <Title order={2}>Clientes</Title>
        <Button onClick={() => setCadastroAberto(true)}>Cadastrar cliente</Button>
      </Group>

      <TextInput
        placeholder="Buscar por nome ou CPF"
        value={busca}
        onChange={(evento) => setBusca(evento.currentTarget.value)}
      />

      {falhou && <Alert color="red">Não foi possível carregar os clientes. Tente recarregar a página.</Alert>}

      {clientes === null ? (
        <Center py="xl">
          <Loader />
        </Center>
      ) : clientes.length === 0 ? (
        <Text c="dimmed">{termo.trim() ? 'Nenhum cliente encontrado.' : 'Nenhum cliente cadastrado ainda.'}</Text>
      ) : (
        <Table.ScrollContainer minWidth={520}>
          <Table striped highlightOnHover>
            <Table.Thead>
              <Table.Tr>
                <Table.Th>Nome</Table.Th>
                <Table.Th>CPF</Table.Th>
                <Table.Th>Situação</Table.Th>
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {clientes.map((cliente) => {
                const situacao = situacaoDe(cliente)
                return (
                  <Table.Tr key={cliente.id}>
                    <Table.Td>
                      <Anchor component={Link} to={`/clientes/${cliente.id}`}>
                        {cliente.nome}
                      </Anchor>
                    </Table.Td>
                    <Table.Td ff="monospace">{mascararCpf(cliente.cpf)}</Table.Td>
                    <Table.Td>
                      <Badge color={situacao.cor} variant="light">
                        {situacao.texto}
                      </Badge>
                    </Table.Td>
                  </Table.Tr>
                )
              })}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}

      {clientes?.length === LIMITE && (
        <Text size="sm" c="dimmed">
          Mostrando os {LIMITE} primeiros em ordem alfabética. Refine a busca para encontrar outros.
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
