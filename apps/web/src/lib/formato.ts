// Números e datas dos resultados no formato brasileiro (vírgula decimal, dia/mês e hora).

const umaCasa = new Intl.NumberFormat('pt-BR', { maximumFractionDigits: 1 })
const inteiro = new Intl.NumberFormat('pt-BR', { maximumFractionDigits: 0 })
const horaMinuto = new Intl.DateTimeFormat('pt-BR', { hour: '2-digit', minute: '2-digit' })
const diaMes = new Intl.DateTimeFormat('pt-BR', { day: '2-digit', month: '2-digit' })

export function numero(valor: number | undefined, unidade = ''): string {
  if (valor === undefined) return '—'
  const texto = Math.abs(valor) >= 100 ? inteiro.format(valor) : umaCasa.format(valor)
  return unidade ? `${texto} ${unidade}` : texto
}

export function megabytes(bytes: number | undefined): string {
  return bytes === undefined ? '—' : `${inteiro.format(bytes / 1e6)} MB`
}

export function quando(iso: string): string {
  const data = new Date(iso)
  const hoje = new Date()
  const mesmoDia = data.toDateString() === hoje.toDateString()
  return `${mesmoDia ? 'Hoje' : diaMes.format(data)} às ${horaMinuto.format(data)}`
}

export function hora(iso: string): string {
  return horaMinuto.format(new Date(iso))
}
