import { envPreenchido } from './lib/env'

const itens = [
  { nome: 'VITE_SUPABASE_URL', preenchido: envPreenchido.supabaseUrl },
  { nome: 'VITE_SUPABASE_PUBLISHABLE_KEY', preenchido: envPreenchido.supabasePublishableKey },
]

export default function App() {
  const tudoPreenchido = itens.every((item) => item.preenchido)

  return (
    <main className="pagina">
      <header>
        <p className="marca">ACS Diagnóstico</p>
        <h1>Painel do operador</h1>
        <p className="subtitulo">O login e as telas do painel chegam na Etapa 1.</p>
      </header>

      <section className="cartao" aria-labelledby="titulo-supabase">
        <h2 id="titulo-supabase">Conexão com o Supabase</h2>
        <ul>
          {itens.map((item) => (
            <li key={item.nome}>
              <code>{item.nome}</code>
              <span className={item.preenchido ? 'estado ok' : 'estado pendente'}>
                {item.preenchido ? 'configurada' : 'não configurada'}
              </span>
            </li>
          ))}
        </ul>
        {!tudoPreenchido && (
          <p className="dica">
            Preencha <code>apps/web/.env.local</code> com os valores do Supabase e reinicie o <code>npm run dev</code>.
          </p>
        )}
      </section>
    </main>
  )
}
