// Rotas do painel: o login é aberto; as demais telas ficam dentro do Layout, que exige operador logado.

import { Navigate, createBrowserRouter } from 'react-router'
import { RouterProvider } from 'react-router/dom'
import Layout from './componentes/Layout'
import Clientes from './paginas/Clientes'
import Diagnostico from './paginas/Diagnostico'
import Diagnosticos from './paginas/Diagnosticos'
import FichaCliente from './paginas/FichaCliente'
import Inicio from './paginas/Inicio'
import Login from './paginas/Login'

const rotas = createBrowserRouter([
  { path: '/login', element: <Login /> },
  {
    element: <Layout />,
    children: [
      { path: '/', element: <Inicio /> },
      { path: '/clientes', element: <Clientes /> },
      { path: '/clientes/:id', element: <FichaCliente /> },
      { path: '/diagnosticos', element: <Diagnosticos /> },
      { path: '/diagnosticos/:id', element: <Diagnostico /> },
    ],
  },
  { path: '*', element: <Navigate to="/" replace /> },
])

export default function App() {
  return <RouterProvider router={rotas} />
}
