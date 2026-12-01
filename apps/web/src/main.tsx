import '@mantine/core/styles.css'
import '@mantine/notifications/styles.css'
import './tema.css'

import { Alert, Code, Container, MantineProvider } from '@mantine/core'
import { Notifications } from '@mantine/notifications'
import { StrictMode, type ReactNode } from 'react'
import { createRoot } from 'react-dom/client'
import { envPreenchido } from './lib/env'
import { tema } from './tema'

function renderizar(conteudo: ReactNode) {
  createRoot(document.getElementById('root')!).render(
    <StrictMode>
      <MantineProvider defaultColorScheme="auto" theme={tema}>
        <Notifications />
        {conteudo}
      </MantineProvider>
    </StrictMode>,
  )
}

if (envPreenchido.supabaseUrl && envPreenchido.supabasePublishableKey) {
  import('./App').then(({ default: App }) => renderizar(<App />))
} else {
  renderizar(
    <Container size="sm" py="xl">
      <Alert color="red" title="Painel sem configuração">
        Preencha <Code>VITE_SUPABASE_URL</Code> e <Code>VITE_SUPABASE_PUBLISHABLE_KEY</Code> em{' '}
        <Code>apps/web/.env.local</Code> e reinicie o <Code>npm run dev</Code>.
      </Alert>
    </Container>,
  )
}
