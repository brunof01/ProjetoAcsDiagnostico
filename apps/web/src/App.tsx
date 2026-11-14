// Rotas do painel: o login é aberto; as demais telas ficam dentro do Layout, que exige operador logado.

import { Navigate, createBrowserRouter } from 'react-router'
import { RouterProvider } from 'react-router/dom'
import Layout from './componentes/Layout'
import Clientes from './paginas/Clientes'
import FichaCliente from './paginas/FichaCliente'
import Login from './paginas/Login'

const rotas = createBrowserRouter([
  { path: '/login', element: <Login /> },
  {
    element: <Layout />,
    children: [
      { path: '/clientes', element: <Clientes /> },
      { path: '/clientes/:id', element: <FichaCliente /> },
    ],
  },
  { path: '*', element: <Navigate to="/clientes" replace /> },
])

export default function App() {
  return <RouterProvider router={rotas} />
}
