// Lista de clientes com busca por nome ou CPF e o botão de cadastro.

import { Alert, Anchor, Badge, Button, Center, Group, Loader, Stack, Table, Text, TextInput, Title } from '@mantine/core'
import { useDebouncedValue } from '@mantine/hooks'
import { useEffect, useState } from 'react'
import { Link } from 'react-router'
import CadastroCliente from '../componentes/CadastroCliente'
import { LIMITE_LISTA, buscarClientes, situacaoDe, useClientesAoVivo, type Cliente } from '../lib/clientes'
import { mascararCpf } from '../lib/cpf'

export default function Clientes() {
  const [busca, setBusca] = useState('')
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

      {erro && <Alert color="red">{erro}</Alert>}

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
