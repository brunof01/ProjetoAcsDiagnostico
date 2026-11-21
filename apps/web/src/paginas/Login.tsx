// Tela de login do operador.

import { Alert, Button, Center, Container, Paper, PasswordInput, Stack, Text, TextInput, Title } from '@mantine/core'
import { useState, type FormEvent } from 'react'
import { Navigate } from 'react-router'
import SeletorTema from '../componentes/SeletorTema'
import { entrar, useOperador } from '../lib/conta'

export default function Login() {
  const { operador, carregando } = useOperador()
  const [email, setEmail] = useState('')
  const [senha, setSenha] = useState('')
  const [erro, setErro] = useState<string | null>(null)
  const [enviando, setEnviando] = useState(false)

  if (!carregando && operador) return <Navigate to="/clientes" replace />

  async function enviar(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault()
    setErro(null)
    setEnviando(true)
    try {
      await entrar(email, senha)
    } catch (falha) {
      setErro((falha as Error).message)
    } finally {
      setEnviando(false)
    }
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
        <form onSubmit={enviar}>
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
      <Center mt="md">
        <SeletorTema />
      </Center>
    </Container>
  )
}
