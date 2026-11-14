// Conexão única do painel com o Supabase.

import { createClient } from '@supabase/supabase-js'
import { env } from './env'

export const supabase = createClient(env.supabaseUrl, env.supabasePublishableKey)
