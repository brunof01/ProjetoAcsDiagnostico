// Círculo com borda laranja e as iniciais do primeiro e do último nome do cliente.

type Props = { nome: string; tamanho?: number }

function iniciaisDe(nome: string): string {
  const partes = nome.trim().split(/\s+/).filter(Boolean)
  if (partes.length === 0) return '?'
  const primeira = partes[0][0]
  const ultima = partes.length > 1 ? partes[partes.length - 1][0] : ''
  return (primeira + ultima).toUpperCase()
}

export default function Iniciais({ nome, tamanho = 46 }: Props) {
  return (
    <span
      className="acs-iniciais"
      aria-hidden="true"
      style={{ width: tamanho, height: tamanho, fontSize: Math.round(tamanho * 0.32) }}
    >
      {iniciaisDe(nome)}
    </span>
  )
}
