// Janela de cadastro de cliente (CPF e nome); depois de cadastrar, mostra a senha temporária gerada.

import { Alert, Button, Modal, Stack, TextInput } from '@mantine/core'
import { useState, type FormEvent } from 'react'
import { apenasDigitos, formatarCpf } from '../lib/cpf'
import { chamarFuncao } from '../lib/funcoes'
import SenhaTemporaria from './SenhaTemporaria'

type Props = { aberto: boolean; aoFechar: () => void; aoCadastrar: () => void }

export default function CadastroCliente({ aberto, aoFechar, aoCadastrar }: Props) {
  const [cpf, setCpf] = useState('')
  const [nome, setNome] = useState('')
  const [erro, setErro] = useState<string | null>(null)
  const [enviando, setEnviando] = useState(false)
  const [senha, setSenha] = useState<string | null>(null)

  function fechar() {
    setCpf('')
    setNome('')
    setErro(null)
    setSenha(null)
    aoFechar()
  }

  async function cadastrar(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault()
    setErro(null)
    setEnviando(true)
    try {
      const resposta = await chamarFuncao<{ senha_temporaria: string }>('criar-cliente', {
        cpf: apenasDigitos(cpf),
        nome,
      })
      setSenha(resposta.senha_temporaria)
      aoCadastrar()
    } catch (falha) {
      setErro((falha as Error).message)
    } finally {
      setEnviando(false)
    }
  }

  return (
    <Modal
      opened={aberto}
      onClose={fechar}
      title={senha ? 'Cliente cadastrado' : 'Cadastrar cliente'}
      closeOnClickOutside={!senha}
      closeOnEscape={!senha}
    >
      {senha ? (
        <SenhaTemporaria senha={senha} aoConcluir={fechar} />
      ) : (
        <form onSubmit={cadastrar}>
          <Stack>
            <TextInput
              label="CPF"
              placeholder="000.000.000-00"
              inputMode="numeric"
              required
              data-autofocus
              value={cpf}
              onChange={(evento) => setCpf(formatarCpf(evento.currentTarget.value))}
            />
            <TextInput
              label="Nome"
              required
              maxLength={120}
              value={nome}
              onChange={(evento) => setNome(evento.currentTarget.value)}
            />
            {erro && <Alert color="red">{erro}</Alert>}
            <Button type="submit" loading={enviando} disabled={apenasDigitos(cpf).length !== 11 || !nome.trim()}>
              Cadastrar
            </Button>
          </Stack>
        </form>
      )}
    </Modal>
  )
}
