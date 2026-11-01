// Lê as variáveis do Supabase definidas em .env.local (ou nas variáveis de ambiente da Cloudflare).

const ehPreenchido = (valor: string) => valor !== '' && !valor.includes('SEU_ID') && !valor.endsWith('...')

export const env = {
  supabaseUrl: import.meta.env.VITE_SUPABASE_URL?.trim() ?? '',
  supabasePublishableKey: import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim() ?? '',
}

export const envPreenchido = {
  supabaseUrl: ehPreenchido(env.supabaseUrl),
  supabasePublishableKey: ehPreenchido(env.supabasePublishableKey),
}
