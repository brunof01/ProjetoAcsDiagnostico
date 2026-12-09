// Calendário para escolher um intervalo de dias: o primeiro clique marca o dia inicial e o segundo, o dia final.

import { ActionIcon, Group, Text } from '@mantine/core'
import { useState } from 'react'
import { IconeAnterior, IconeSeta } from './Icones'

export type Intervalo = { de: Date | null; ate: Date | null }

const DIAS_DA_SEMANA = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S']
const MES_E_ANO = new Intl.DateTimeFormat('pt-BR', { month: 'long', year: 'numeric' })
const DIA_COMPLETO = new Intl.DateTimeFormat('pt-BR', { day: 'numeric', month: 'long', year: 'numeric' })

const meiaNoite = (data: Date) => new Date(data.getFullYear(), data.getMonth(), data.getDate())
const primeiroDoMes = (data: Date) => new Date(data.getFullYear(), data.getMonth(), 1)
const mesmoDia = (a: Date | null, b: Date | null) => !!a && !!b && a.getTime() === b.getTime()

type Props = {
  valor: Intervalo
  onChange: (intervalo: Intervalo) => void
  /** Último dia que pode ser escolhido; os depois dele ficam desativados. */
  maximo: Date
}

export default function Calendario({ valor, onChange, maximo }: Props) {
  const ultimo = meiaNoite(maximo)
  const [mes, setMes] = useState(() => primeiroDoMes(valor.ate ?? valor.de ?? ultimo))
  const [sobre, setSobre] = useState<Date | null>(null)

  const vazios = mes.getDay()
  const quantos = new Date(mes.getFullYear(), mes.getMonth() + 1, 0).getDate()
  const dias = Array.from({ length: quantos }, (_, indice) => new Date(mes.getFullYear(), mes.getMonth(), indice + 1))
  const temProximo = primeiroDoMes(ultimo) > mes

  // Enquanto falta o dia final, o intervalo acompanha o mouse para mostrar como vai ficar.
  const fimVisto = valor.ate ?? (valor.de && sobre ? sobre : null)
  const [inicio, fim] =
    valor.de && fimVisto && fimVisto < valor.de ? [fimVisto, valor.de] : [valor.de, fimVisto ?? valor.de]

  function escolher(dia: Date) {
    if (!valor.de || valor.ate) onChange({ de: dia, ate: null })
    else if (dia < valor.de) onChange({ de: dia, ate: valor.de })
    else onChange({ de: valor.de, ate: dia })
  }

  function mudarMes(passo: number) {
    setMes(new Date(mes.getFullYear(), mes.getMonth() + passo, 1))
  }

  const titulo = MES_E_ANO.format(mes).replace(/^./, (letra) => letra.toUpperCase())

  return (
    <div className="acs-calendario" onMouseLeave={() => setSobre(null)}>
      <Group justify="space-between" wrap="nowrap" mb={8}>
        <ActionIcon variant="subtle" color="gray" radius="xl" onClick={() => mudarMes(-1)} aria-label="Mês anterior">
          <IconeAnterior tamanho={18} />
        </ActionIcon>
        <Text fw={700} size="sm" aria-live="polite">
          {titulo}
        </Text>
        <ActionIcon
          variant="subtle"
          color="gray"
          radius="xl"
          onClick={() => mudarMes(1)}
          disabled={!temProximo}
          aria-label="Próximo mês"
        >
          <IconeSeta tamanho={18} />
        </ActionIcon>
      </Group>
      <div className="acs-calendario-grade" role="grid" aria-label={titulo}>
        {DIAS_DA_SEMANA.map((letra, indice) => (
          <span key={indice} className="acs-calendario-semana" aria-hidden="true">
            {letra}
          </span>
        ))}
        {Array.from({ length: vazios }, (_, indice) => (
          <span key={`vazio${indice}`} />
        ))}
        {dias.map((dia) => {
          const ehInicio = mesmoDia(dia, inicio)
          const ehFim = mesmoDia(dia, fim)
          const dentro = !!inicio && !!fim && dia > inicio && dia < fim
          return (
            <button
              key={dia.getDate()}
              type="button"
              className="acs-dia"
              data-inicio={ehInicio || undefined}
              data-fim={ehFim || undefined}
              data-dentro={dentro || undefined}
              data-hoje={mesmoDia(dia, ultimo) || undefined}
              disabled={dia > ultimo}
              aria-pressed={ehInicio || ehFim || dentro}
              aria-label={DIA_COMPLETO.format(dia)}
              onClick={() => escolher(dia)}
              onMouseEnter={() => setSobre(dia)}
            >
              {dia.getDate()}
            </button>
          )
        })}
      </div>
    </div>
  )
}
