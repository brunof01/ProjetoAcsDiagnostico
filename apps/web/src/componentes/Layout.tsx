// Moldura das telas do operador: exige operador logado e mostra o cabeçalho com o botão Sair.

import { AppShell, Button, Center, Group, Loader, Text } from '@mantine/core'
import { Navigate, Outlet } from 'react-router'
import { supabase } from '../lib/supabase'
import { ehOperador, useSessao } from '../lib/useSessao'

export default function Layout() {
  const { sessao, carregando } = useSessao()

  if (carregando) {
    return (
      <Center h="100vh">
        <Loader />
      </Center>
    )
  }
  if (!ehOperador(sessao)) return <Navigate to="/login" replace />

  return (
    <AppShell header={{ height: 56 }} padding="md">
      <AppShell.Header>
        <Group h="100%" px="md" justify="space-between">
          <Text fw={700}>ACS Diagnóstico</Text>
          <Group gap="sm">
            <Text size="sm" c="dimmed" visibleFrom="sm">
              {sessao?.user.email}
            </Text>
            <Button variant="subtle" onClick={() => supabase.auth.signOut({ scope: 'local' })}>
              Sair
            </Button>
          </Group>
        </Group>
      </AppShell.Header>
      <AppShell.Main>
        <Outlet />
      </AppShell.Main>
    </AppShell>
  )
}
