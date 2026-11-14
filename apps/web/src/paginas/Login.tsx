// Login do operador. Qualquer recusa, inclusive de conta que não é de operador, mostra a mesma mensagem.

import { Alert, Button, Container, Paper, PasswordInput, Stack, Text, TextInput, Title } from '@mantine/core'
import { useState, type FormEvent } from 'react'
import { Navigate } from 'react-router'
import { supabase } from '../lib/supabase'
import { ehOperador, useSessao } from '../lib/useSessao'

const CREDENCIAIS_INVALIDAS = 'E-mail ou senha incorretos.'

export default function Login() {
  const { sessao, carregando } = useSessao()
  const [email, setEmail] = useState('')
  const [senha, setSenha] = useState('')
  const [erro, setErro] = useState<string | null>(null)
  const [enviando, setEnviando] = useState(false)

  if (!carregando && ehOperador(sessao)) return <Navigate to="/clientes" replace />

  async function entrar(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault()
    setErro(null)
    setEnviando(true)

    const { data, error } = await supabase.auth.signInWithPassword({ email: email.trim(), password: senha })
    if (error) {
      setErro(
        error.status === 429
          ? 'Muitas tentativas. Aguarde alguns minutos e tente de novo.'
          : error.status && error.status < 500
            ? CREDENCIAIS_INVALIDAS
            : 'Não foi possível entrar. Tente de novo em instantes.',
      )
    } else if (!ehOperador(data.session)) {
      await supabase.auth.signOut({ scope: 'local' })
      setErro(CREDENCIAIS_INVALIDAS)
    }
    setEnviando(false)
  }

  return (
    <Container size={420} py={80}>
      <Title order={2} ta="center">
        ACS Diagnóstico
      </Title>
      <Text c="dimmed" ta="center">
        Painel do operador
      </Text>
      <Paper withBorder shadow="sm" p="xl" mt="lg" radius="md">
        <form onSubmit={entrar}>
          <Stack>
            <TextInput
              label="E-mail"
              type="email"
              autoComplete="username"
              required
              value={email}
              onChange={(evento) => setEmail(evento.currentTarget.value)}
            />
            <PasswordInput
              label="Senha"
              autoComplete="current-password"
              required
              value={senha}
              onChange={(evento) => setSenha(evento.currentTarget.value)}
            />
            {erro && <Alert color="red">{erro}</Alert>}
            <Button type="submit" loading={enviando} fullWidth>
              Entrar
            </Button>
          </Stack>
        </form>
      </Paper>
    </Container>
  )
}
