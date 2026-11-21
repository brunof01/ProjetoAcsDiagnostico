// Moldura das telas do operador: exige operador logado e mostra o cabeçalho com o botão Sair.

import { AppShell, Button, Center, Group, Loader, Text } from '@mantine/core'
import { Navigate, Outlet } from 'react-router'
import { sair, useOperador } from '../lib/conta'
import SeletorTema from './SeletorTema'

export default function Layout() {
  const { operador, carregando } = useOperador()

  if (carregando) {
    return (
      <Center h="100vh">
        <Loader />
      </Center>
    )
  }
  if (!operador) return <Navigate to="/login" replace />

  return (
    <AppShell header={{ height: 56 }} padding="md">
      <AppShell.Header>
        <Group h="100%" px="md" justify="space-between">
          <Text fw={700}>ACS Diagnóstico</Text>
          <Group gap="sm">
            <SeletorTema />
            <Text size="sm" c="dimmed" visibleFrom="sm">
              {operador.email}
            </Text>
            <Button variant="subtle" onClick={() => sair()}>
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
