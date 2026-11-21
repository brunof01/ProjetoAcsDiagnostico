// Conexão única do app com o Supabase, aberta ao iniciar o app.

import 'package:supabase_flutter/supabase_flutter.dart';

import 'env.dart';

Future<void> conectarSupabase() =>
    Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabasePublishableKey);
