import { Button, Popover, Select, Stack, Text } from '@mantine/core'
import { useState } from 'react'
import type { OpcaoCliente } from '../lib/dashboard'
import { VALOR_DIAS, escreverData, formatarData, opcoesDePeriodo } from '../lib/periodo'
import Calendario, { type Intervalo } from './Calendario'
import { IconeFiltro } from './Icones'
import type { EstadoDoFiltro } from './useFiltro'

type Props = { filtro: EstadoDoFiltro; clientes: OpcaoCliente[]; comHoje?: boolean }

export default function Filtro({ filtro, clientes, comHoje = false }: Props) {
  const { periodo, valor, padrao, trocar } = filtro
  const [aberto, setAberto] = useState(false)
  const [escolha, setEscolha] = useState(valor)
  const [intervalo, setIntervalo] = useState<Intervalo>({ de: null, ate: null })
  const [hoje, setHoje] = useState(() => new Date())

  function abrir() {
    setEscolha(valor === VALOR_DIAS && periodo.tipo !== 'intervalo' ? padrao : valor)
    setIntervalo(periodo.tipo === 'intervalo' ? { de: periodo.de, ate: periodo.ate } : { de: null, ate: null })
    setHoje(new Date())
    setAberto(true)
  }
  
  function escolherPeriodo(novo: string | null) {
    if (!novo) return
    setEscolha(novo)
    if (novo !== VALOR_DIAS) trocar({ periodo: novo === padrao ? null : novo, de: null, ate: null })
  }

  function aplicarDias() {
    if (!intervalo.de || !intervalo.ate) return
    trocar({ periodo: VALOR_DIAS, de: escreverData(intervalo.de), ate: escreverData(intervalo.ate) })
    setAberto(false)
  }

  return (
    <Popover opened={aberto} onChange={setAberto} position="bottom-end" width={320} radius="lg">
      <Popover.Target>
        <Button
          className="acs-botao-filtro"
          leftSection={<IconeFiltro tamanho={18} />}
          onClick={() => (aberto ? setAberto(false) : abrir())}
        >
          Filtro
        </Button>
      </Popover.Target>
      <Popover.Dropdown p="md">
        <Stack gap="sm">
          <Select
            label="Período"
            data={opcoesDePeriodo(comHoje)}
            value={escolha}
            onChange={escolherPeriodo}
            allowDeselect={false}
            comboboxProps={{ withinPortal: false }}
          />
          {escolha === VALOR_DIAS && (
            <Stack gap="xs">
              <Calendario valor={intervalo} onChange={setIntervalo} maximo={hoje} />
              <Text size="sm" c="dimmed" ta="center">
                {!intervalo.de
                  ? 'Escolha o dia inicial'
                  : !intervalo.ate
                    ? `De ${formatarData(intervalo.de)}: escolha o dia final`
                    : `De ${formatarData(intervalo.de)} até ${formatarData(intervalo.ate)}`}
              </Text>
              <Button onClick={aplicarDias} disabled={!intervalo.de || !intervalo.ate} fullWidth>
                Mostrar esses dias
              </Button>
            </Stack>
          )}
          <Select
            label="Cliente"
            placeholder="Todos os clientes"
            data={clientes.map((cliente) => ({ value: cliente.id, label: cliente.nome }))}
            value={filtro.clienteId}
            onChange={(cliente) => trocar({ cliente })}
            searchable
            clearable
            nothingFoundMessage="Nenhum cliente encontrado"
            comboboxProps={{ withinPortal: false }}
          />
        </Stack>
      </Popover.Dropdown>
    </Popover>
  )
}
