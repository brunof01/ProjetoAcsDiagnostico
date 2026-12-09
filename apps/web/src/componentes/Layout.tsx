// Moldura das telas do operador: exige operador logado e mostra a doca (marca, Início, Diagnósticos, Clientes, tema e Sair, que pede confirmação) e o painel do conteúdo.

import { Center, Loader } from '@mantine/core'
import { useState } from 'react'
import { Link, Navigate, Outlet, useLocation } from 'react-router'
import { useOperador } from '../lib/conta'
import ConfirmarSaida from './ConfirmarSaida'
import { IconeClientes, IconeDiagnosticos, IconeInicio, IconeSair } from './Icones'
import Marca from './Marca'
import SeletorTema from './SeletorTema'

export default function Layout() {
  const { operador, carregando } = useOperador()
  const { pathname } = useLocation()
  const [confirmarSaida, setConfirmarSaida] = useState(false)

  if (carregando) {
    return (
      <Center h="100vh">
        <Loader />
      </Center>
    )
  }
  if (!operador) return <Navigate to="/login" replace />

  return (
    <div className="acs-moldura">
      <nav className="acs-doca" aria-label="Menu">
        <Link to="/" className="acs-doca-marca" aria-label="Ir para o início" title="Início">
          <Marca />
        </Link>
        <Link
          to="/"
          className="acs-doca-item"
          data-ativo={pathname === '/'}
          aria-label="Início"
          title="Início"
        >
          <IconeInicio tamanho={22} />
        </Link>
        <Link
          to="/diagnosticos"
          className="acs-doca-item"
          data-ativo={pathname.startsWith('/diagnosticos')}
          aria-label="Diagnósticos"
          title="Diagnósticos"
        >
          <IconeDiagnosticos tamanho={22} />
        </Link>
        <Link
          to="/clientes"
          className="acs-doca-item"
          data-ativo={pathname.startsWith('/clientes')}
          aria-label="Clientes"
          title="Clientes"
        >
          <IconeClientes tamanho={22} />
        </Link>
        <span className="acs-doca-espaco" />
        <SeletorTema naDoca />
        <button
          type="button"
          className="acs-doca-item"
          aria-label={`Sair (${operador.email})`}
          title={`Sair (${operador.email})`}
          onClick={() => setConfirmarSaida(true)}
          style={{ border: 'none', background: 'transparent', cursor: 'pointer' }}
        >
          <IconeSair tamanho={22} />
        </button>
      </nav>
      <main className="acs-painel">
        <Outlet />
      </main>
      <ConfirmarSaida aberto={confirmarSaida} email={operador.email} aoFechar={() => setConfirmarSaida(false)} />
    </div>
  )
}
