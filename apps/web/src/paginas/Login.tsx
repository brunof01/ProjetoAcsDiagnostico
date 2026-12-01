// Tela de login do operador.

import { Alert, Box, Button, Flex, Paper, PasswordInput, Stack, Text, TextInput, Title } from '@mantine/core'
import { useState, type FormEvent } from 'react'
import { Navigate } from 'react-router'
import Marca from '../componentes/Marca'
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
    <Flex mih="100vh" p={20} gap={20} wrap="wrap" style={{ boxSizing: 'border-box' }}>
      <Box className="acs-destaque" p={48} style={{ flex: '1 1 420px', minHeight: 320 }}>
        <span className="acs-orbita" style={{ width: 520, height: 520, right: -200, top: -160, border: '1px solid rgba(255,255,255,.14)' }} />
        <span className="acs-orbita" style={{ width: 340, height: 340, right: -110, top: -70, border: '1px solid rgba(247,133,30,.55)' }} />
        <span className="acs-orbita" style={{ width: 14, height: 14, right: 216, top: 96, background: '#f7851e' }} />
        <span className="acs-orbita" style={{ width: 180, height: 180, left: -60, bottom: -60, border: '1px solid rgba(76,194,245,.45)' }} />
        <Stack justify="space-between" h="100%" pos="relative" gap="xl">
          <Flex align="center" gap="sm">
            <Marca />
            <Text fw={700} size="lg" c="white">
              ACS Diagnóstico
            </Text>
          </Flex>
          <Stack gap="xs" maw={440}>
            <Title order={1} c="white" fz={46} lh={1.05}>
              Painel do operador
            </Title>
          </Stack>
        </Stack>
      </Box>

      <Flex direction="column" style={{ flex: '1 1 440px' }}>
        <Flex justify="flex-end">
          <SeletorTema />
        </Flex>
        <Flex align="center" justify="center" style={{ flexGrow: 1 }} py="xl">
          <Paper p="xl" w="100%" maw={420}>
            <form onSubmit={enviar}>
              <Stack>
                <Title order={2} fz={26}>
                  Entrar
                </Title>
                <TextInput
                  label="E-mail"
                  type="email"
                  autoComplete="username"
                  required
                  size="md"
                  value={email}
                  onChange={(evento) => setEmail(evento.currentTarget.value)}
                />
                <PasswordInput
                  label="Senha"
                  autoComplete="current-password"
                  required
                  size="md"
                  value={senha}
                  onChange={(evento) => setSenha(evento.currentTarget.value)}
                />
                {erro && <Alert color="red">{erro}</Alert>}
                <Button type="submit" loading={enviando} fullWidth size="md">
                  Entrar
                </Button>
              </Stack>
            </form>
          </Paper>
        </Flex>
      </Flex>
    </Flex>
  )
}
