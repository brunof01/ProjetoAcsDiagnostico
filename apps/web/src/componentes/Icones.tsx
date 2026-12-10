// Ícones de traço usados no painel, desenhados em SVG para não depender de biblioteca.

import type { ReactNode } from 'react'

type Props = { tamanho?: number }

function Icone({ tamanho = 20, children }: Props & { children: ReactNode }) {
  return (
    <svg
      width={tamanho}
      height={tamanho}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={2}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      {children}
    </svg>
  )
}

export function IconeWifi(props: Props) {
  return (
    <Icone {...props}>
      <path d="M2 8.8a15 15 0 0 1 20 0" />
      <path d="M5 12.5a10 10 0 0 1 14 0" />
      <path d="M8.5 16a5 5 0 0 1 7 0" />
      <path d="M12 19.5h.01" />
    </Icone>
  )
}

export function IconeInicio(props: Props) {
  return (
    <Icone {...props}>
      <path d="M3 10.5 12 3l9 7.5" />
      <path d="M5 9v10a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V9" />
      <path d="M10 21v-6h4v6" />
    </Icone>
  )
}

export function IconeDiagnosticos(props: Props) {
  return (
    <Icone {...props}>
      <path d="M3 12h4l3-8 4 16 3-8h4" />
    </Icone>
  )
}

export function IconeClientes(props: Props) {
  return (
    <Icone {...props}>
      <circle cx="9" cy="8" r="3.5" />
      <path d="M2.5 20a6.5 6.5 0 0 1 13 0" />
      <path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.3a6.5 6.5 0 0 1 3.5 5.7" />
    </Icone>
  )
}

export function IconeBusca(props: Props) {
  return (
    <Icone {...props}>
      <circle cx="11" cy="11" r="7" />
      <path d="m20 20-3.5-3.5" />
    </Icone>
  )
}

export function IconeFiltro(props: Props) {
  return (
    <Icone {...props}>
      <path d="M3 5h18l-7 8.5V19l-4 2v-7.5z" />
    </Icone>
  )
}

export function IconeSair(props: Props) {
  return (
    <Icone {...props}>
      <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4" />
      <path d="m16 17 5-5-5-5M21 12H9" />
    </Icone>
  )
}

export function IconeMais(props: Props) {
  return (
    <Icone {...props}>
      <path d="M12 5v14M5 12h14" />
    </Icone>
  )
}

export function IconeSeta(props: Props) {
  return (
    <Icone {...props}>
      <path d="m9 6 6 6-6 6" />
    </Icone>
  )
}

export function IconeSetaBaixo(props: Props) {
  return (
    <Icone {...props}>
      <path d="m6 9 6 6 6-6" />
    </Icone>
  )
}

export function IconeAnterior(props: Props) {
  return (
    <Icone {...props}>
      <path d="m15 6-6 6 6 6" />
    </Icone>
  )
}

export function IconeVoltar(props: Props) {
  return (
    <Icone {...props}>
      <path d="M19 12H5" />
      <path d="m12 19-7-7 7-7" />
    </Icone>
  )
}

export function IconeSol(props: Props) {
  return (
    <Icone {...props}>
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" />
    </Icone>
  )
}

export function IconeLua(props: Props) {
  return (
    <Icone {...props}>
      <path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z" />
    </Icone>
  )
}
