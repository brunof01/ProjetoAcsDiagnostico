// Formatação do CPF: máscara de digitação e versão parcialmente oculta para exibir.

export function apenasDigitos(valor: string): string {
  return valor.replace(/\D/g, '')
}

export function formatarCpf(valor: string): string {
  const digitos = apenasDigitos(valor).slice(0, 11)
  const grupos = [digitos.slice(0, 3), digitos.slice(3, 6), digitos.slice(6, 9)].filter(Boolean).join('.')
  return digitos.length > 9 ? `${grupos}-${digitos.slice(9)}` : grupos
}

export function mascararCpf(cpf: string): string {
  return `***.${cpf.slice(3, 6)}.${cpf.slice(6, 9)}-**`
}
