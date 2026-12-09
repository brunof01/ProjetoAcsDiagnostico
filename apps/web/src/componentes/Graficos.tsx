// Peças do dashboard desenhadas em SVG e HTML, sem biblioteca de gráficos: quadro, indicador, linhas, colunas empilhadas, lista de barras e barra segmentada.

import { Group, Stack, Text } from '@mantine/core'
import { useElementSize } from '@mantine/hooks'
import { useState, type ReactNode } from 'react'
import { numero } from '../lib/formato'
import type { Item } from '../lib/indicadores'
import Barra from './Barra'

export type Serie = { nome: string; cor: string; valores: (number | null)[] }

const ALTURA = 220
const MARGEM = { topo: 26, direita: 14, base: 30, esquerda: 46 }
const MAX_ROTULOS_X = 7

function marcasDoEixo(maximo: number, inteiro = false): number[] {
  if (maximo <= 0) return [0, 1]
  const bruto = maximo / 4
  const potencia = 10 ** Math.floor(Math.log10(bruto))
  const fatores = inteiro ? [1, 2, 5, 10] : [1, 2, 2.5, 5, 10]
  const passo = Math.max(
    inteiro ? 1 : 0,
    fatores.map((fator) => fator * potencia).find((valor) => valor >= bruto) ?? bruto,
  )
  const marcas: number[] = []
  for (let valor = 0; valor < maximo + passo * 0.999; valor += passo) marcas.push(Number(valor.toPrecision(6)))
  return marcas
}

function ancora(posicao: number, largura: number) {
  if (posicao - 36 < MARGEM.esquerda) return 'start'
  return posicao + 36 > largura - MARGEM.direita ? 'end' : 'middle'
}

const temValor = (valor: number | null): valor is number => valor !== null && Number.isFinite(valor)

const comUnidade = (valor: number | null, unidade: string) => (temValor(valor) ? numero(valor, unidade) : 'sem medição')

export function Quadro({
  titulo,
  descricao,
  largo = false,
  children,
}: {
  titulo: string
  descricao?: string
  largo?: boolean
  children: ReactNode
}) {
  return (
    <section className="acs-quadro" data-largo={largo}>
      <Stack gap="md">
        <div>
          <Text fw={700}>{titulo}</Text>
          {descricao && (
            <Text size="sm" c="dimmed">
              {descricao}
            </Text>
          )}
        </div>
        {children}
      </Stack>
    </section>
  )
}

type PropsIndicador = { rotulo: string; valor: string; detalhe?: string; destaque?: boolean }

export function Indicador({ rotulo, valor, detalhe, destaque = false }: PropsIndicador) {
  return (
    <div className="acs-indicador" data-destaque={destaque}>
      <Text size="sm" c="dimmed" fw={500}>
        {rotulo}
      </Text>
      <Text fz={28} fw={800} lh={1.2} mt={4}>
        {valor}
      </Text>
      {detalhe && (
        <Text size="xs" c="dimmed" mt={2}>
          {detalhe}
        </Text>
      )}
    </div>
  )
}

export function Legenda({ itens }: { itens: { nome: string; cor: string }[] }) {
  return (
    <Group gap="md">
      {itens.map((item) => (
        <Group key={item.nome} gap={6} wrap="nowrap">
          <span className="acs-marca-serie" style={{ background: item.cor }} />
          <Text size="sm">{item.nome}</Text>
        </Group>
      ))}
    </Group>
  )
}

function SemDados({ texto }: { texto: string }) {
  return (
    <Text size="sm" c="dimmed" py="xl" ta="center">
      {texto}
    </Text>
  )
}

function Dica({ x, largura, children }: { x: number; largura: number; children: ReactNode }) {
  const aDireita = x < largura / 2
  return (
    <div className="acs-dica" style={aDireita ? { left: x + 12 } : { right: largura - x + 12 }}>
      {children}
    </div>
  )
}

function Eixos({
  largura,
  marcas,
  y,
  unidade,
  rotulos,
  x,
}: {
  largura: number
  marcas: number[]
  y: (valor: number) => number
  unidade: string
  rotulos: string[]
  x: (indice: number) => number
}) {
  const passo = Math.max(1, Math.ceil(rotulos.length / MAX_ROTULOS_X))
  return (
    <g fontSize={11} fill="var(--mantine-color-dimmed)">
      {marcas.map((marca) => (
        <g key={marca}>
          <line x1={MARGEM.esquerda} x2={largura - MARGEM.direita} y1={y(marca)} y2={y(marca)} stroke="var(--acs-grade)" />
          <text x={MARGEM.esquerda - 8} y={y(marca) + 4} textAnchor="end">
            {numero(marca)}
          </text>
        </g>
      ))}
      <text x={MARGEM.esquerda - 8} y={10} textAnchor="end" fontSize={10}>
        {unidade}
      </text>
      {rotulos.map((rotulo, indice) =>
        indice % passo === 0 || indice === rotulos.length - 1 ? (
          <text key={indice} x={x(indice)} y={ALTURA - 8} textAnchor={ancora(x(indice), largura)}>
            {rotulo}
          </text>
        ) : null,
      )}
    </g>
  )
}

export function GraficoLinhas({
  rotulos,
  series,
  unidade,
  vazio,
}: {
  rotulos: string[]
  series: Serie[]
  unidade: string
  vazio: string
}) {
  const { ref, width } = useElementSize()
  const [foco, setFoco] = useState<number | null>(null)
  const valores = series.flatMap((serie) => serie.valores.filter(temValor))
  if (valores.length === 0) return <SemDados texto={vazio} />

  const marcas = marcasDoEixo(Math.max(...valores))
  const topo = marcas[marcas.length - 1]
  const areaL = Math.max(width - MARGEM.esquerda - MARGEM.direita, 1)
  const areaA = ALTURA - MARGEM.topo - MARGEM.base
  const n = rotulos.length
  const x = (indice: number) => MARGEM.esquerda + (n <= 1 ? areaL / 2 : (indice * areaL) / (n - 1))
  const y = (valor: number) => MARGEM.topo + areaA - (valor / topo) * areaA
  const faixa = n <= 1 ? areaL : areaL / (n - 1)

  function caminho(valoresDaSerie: (number | null)[]) {
    let d = ''
    let anterior = false
    valoresDaSerie.forEach((valor, indice) => {
      if (!temValor(valor)) {
        anterior = false
        return
      }
      d += `${anterior ? 'L' : 'M'}${x(indice).toFixed(1)},${y(valor).toFixed(1)}`
      anterior = true
    })
    return d
  }

  const isolado = (lista: (number | null)[], indice: number) =>
    temValor(lista[indice]) && !temValor(lista[indice - 1] ?? null) && !temValor(lista[indice + 1] ?? null)

  return (
    <Stack gap="sm">
      {series.length > 1 && <Legenda itens={series} />}
      <div ref={ref} className="acs-grafico" onMouseLeave={() => setFoco(null)}>
        {width > 0 && (
          <svg
            width={width}
            height={ALTURA}
            role="img"
            aria-label={`${series.map((serie) => serie.nome).join(' e ')} em ${unidade}`}
          >
            <Eixos largura={width} marcas={marcas} y={y} unidade={unidade} rotulos={rotulos} x={x} />
            {foco !== null && (
              <line
                x1={x(foco)}
                x2={x(foco)}
                y1={MARGEM.topo}
                y2={ALTURA - MARGEM.base}
                stroke="var(--mantine-color-dimmed)"
                strokeDasharray="3 3"
              />
            )}
            {series.map((serie) => (
              <g key={serie.nome}>
                <path d={caminho(serie.valores)} fill="none" stroke={serie.cor} strokeWidth={2} strokeLinejoin="round" />
                {serie.valores.map((valor, indice) =>
                  temValor(valor) && (n <= 16 || isolado(serie.valores, indice) || foco === indice) ? (
                    <circle
                      key={indice}
                      cx={x(indice)}
                      cy={y(valor)}
                      r={4}
                      fill={serie.cor}
                      stroke="var(--acs-cartao)"
                      strokeWidth={2}
                    />
                  ) : null,
                )}
              </g>
            ))}
            {rotulos.map((rotulo, indice) => (
              <rect
                key={rotulo + indice}
                x={x(indice) - faixa / 2}
                y={MARGEM.topo}
                width={faixa}
                height={areaA}
                fill="transparent"
                onMouseEnter={() => setFoco(indice)}
              />
            ))}
          </svg>
        )}
        {foco !== null && (
          <Dica x={x(foco)} largura={width}>
            <strong>{rotulos[foco]}</strong>
            {series.map((serie) => (
              <div key={serie.nome}>
                {serie.nome}:{' '}
                {comUnidade(serie.valores[foco], unidade)}
              </div>
            ))}
          </Dica>
        )}
      </div>
    </Stack>
  )
}

function colunaArredondada(x: number, y: number, largura: number, altura: number, raio: number) {
  const r = Math.min(raio, largura / 2, altura)
  return `M${x},${y + altura}V${y + r}Q${x},${y} ${x + r},${y}H${x + largura - r}Q${x + largura},${y} ${x + largura},${y + r}V${y + altura}Z`
}

export function GraficoColunas({
  rotulos,
  series,
  unidade,
  vazio,
}: {
  rotulos: string[]
  series: Serie[]
  unidade: string
  vazio: string
}) {
  const { ref, width } = useElementSize()
  const [foco, setFoco] = useState<number | null>(null)
  const totais = rotulos.map((_, indice) =>
    series.reduce((soma, serie) => soma + (temValor(serie.valores[indice]) ? serie.valores[indice]! : 0), 0),
  )
  if (totais.every((total) => total === 0)) return <SemDados texto={vazio} />

  const marcas = marcasDoEixo(Math.max(...totais), true)
  const topo = marcas[marcas.length - 1]
  const areaL = Math.max(width - MARGEM.esquerda - MARGEM.direita, 1)
  const areaA = ALTURA - MARGEM.topo - MARGEM.base
  const banda = areaL / rotulos.length
  const larguraColuna = Math.max(2, Math.min(banda * 0.62, 28))
  const x = (indice: number) => MARGEM.esquerda + banda * indice + banda / 2
  const y = (valor: number) => MARGEM.topo + areaA - (valor / topo) * areaA

  return (
    <Stack gap="sm">
      {series.length > 1 && <Legenda itens={series} />}
      <div ref={ref} className="acs-grafico" onMouseLeave={() => setFoco(null)}>
        {width > 0 && (
          <svg width={width} height={ALTURA} role="img" aria-label={`${series.map((s) => s.nome).join(' e ')} por dia`}>
            <Eixos largura={width} marcas={marcas} y={y} unidade={unidade} rotulos={rotulos} x={x} />
            {rotulos.map((rotulo, indice) => {
              let base = 0
              const partes = series
                .map((serie) => ({ serie, valor: temValor(serie.valores[indice]) ? serie.valores[indice]! : 0 }))
                .filter((parte) => parte.valor > 0)
              return (
                <g key={rotulo + indice} opacity={foco === null || foco === indice ? 1 : 0.55}>
                  {partes.map((parte, posicao) => {
                    const yBase = y(base)
                    base += parte.valor
                    const yTopo = y(base)
                    const altura = Math.max(yBase - yTopo - (posicao > 0 ? 2 : 0), 1)
                    const xInicio = x(indice) - larguraColuna / 2
                    return posicao === partes.length - 1 ? (
                      <path
                        key={parte.serie.nome}
                        d={colunaArredondada(xInicio, yTopo, larguraColuna, altura, 4)}
                        fill={parte.serie.cor}
                      />
                    ) : (
                      <rect
                        key={parte.serie.nome}
                        x={xInicio}
                        y={yTopo}
                        width={larguraColuna}
                        height={altura}
                        fill={parte.serie.cor}
                      />
                    )
                  })}
                  <rect
                    x={x(indice) - banda / 2}
                    y={MARGEM.topo}
                    width={banda}
                    height={areaA}
                    fill="transparent"
                    onMouseEnter={() => setFoco(indice)}
                  />
                </g>
              )
            })}
          </svg>
        )}
        {foco !== null && (
          <Dica x={x(foco)} largura={width}>
            <strong>{rotulos[foco]}</strong>
            {series.map((serie) => (
              <div key={serie.nome}>
                {serie.nome}: {numero(serie.valores[foco] ?? 0)}
              </div>
            ))}
            {series.length > 1 && <div>Total: {numero(totais[foco])}</div>}
          </Dica>
        )}
      </div>
    </Stack>
  )
}

export function ListaDeBarras({ itens, vazio }: { itens: Item[]; vazio: string }) {
  const maximo = Math.max(0, ...itens.map((item) => item.valor))
  if (itens.length === 0 || maximo === 0) return <SemDados texto={vazio} />
  return (
    <Stack gap={12}>
      {itens.map((item) => (
        <Barra key={item.rotulo} rotulo={item.rotulo} valor={item.valor} maximo={maximo} texto={numero(item.valor)} destaque />
      ))}
    </Stack>
  )
}

export function BarraSegmentada({
  itens,
  vazio,
}: {
  itens: (Item & { cor: string })[]
  vazio: string
}) {
  const total = itens.reduce((soma, item) => soma + item.valor, 0)
  if (total === 0) return <SemDados texto={vazio} />
  const visiveis = itens.filter((item) => item.valor > 0)
  return (
    <Stack gap="sm">
      <div className="acs-segmentos" role="img" aria-label={visiveis.map((i) => `${i.rotulo}: ${i.valor}`).join(', ')}>
        {visiveis.map((item) => (
          <span
            key={item.rotulo}
            title={`${item.rotulo}: ${item.valor}`}
            style={{ flexGrow: item.valor, background: item.cor }}
          />
        ))}
      </div>
      <Stack gap={4}>
        {itens.map((item) => (
          <Group key={item.rotulo} justify="space-between" wrap="nowrap">
            <Group gap={8} wrap="nowrap">
              <span className="acs-marca-serie" style={{ background: item.cor }} />
              <Text size="sm">{item.rotulo}</Text>
            </Group>
            <Text size="sm" fw={600}>
              {item.valor} · {Math.round((item.valor / total) * 100)}%
            </Text>
          </Group>
        ))}
      </Stack>
    </Stack>
  )
}
