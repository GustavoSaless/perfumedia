import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/legal_texts.dart';
import 'core/theme.dart';
import 'data/scento_repository.dart';
import 'features/auth_screen.dart';
import 'features/legal_screen.dart';
import 'features/search_screen.dart';

// Rode com:
// flutter run --dart-define=SUPABASE_URL=https://SEU-PROJETO.supabase.co --dart-define=SUPABASE_ANON_KEY=SUA_ANON_KEY
const _url = String.fromEnvironment('SUPABASE_URL');
const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: _url, anonKey: _anonKey);
  runApp(const PerfumediaApp());
}

class PerfumediaApp extends StatelessWidget {
  const PerfumediaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'PERFUMÉDIA',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AuthGate(),
      );
}

/// Decide a tela: login, nova senha, novo aceite dos termos ou o app.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _client = Supabase.instance.client;
  late final StreamSubscription<AuthState> _sub;
  bool _recovery = false;
  bool? _termsOk;

  @override
  void initState() {
    super.initState();
    _sub = _client.auth.onAuthStateChange.listen((s) {
      if (!mounted) return;
      setState(() {
        if (s.event == AuthChangeEvent.passwordRecovery) _recovery = true;
        if (s.event == AuthChangeEvent.signedOut) { _recovery = false; _termsOk = null; }
      });
      if (s.session != null) _checkTerms();
    });
    if (_client.auth.currentSession != null) _checkTerms();
  }

  Future<void> _checkTerms() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final row = await _client.from('profiles').select('terms_version').eq('id', uid).maybeSingle();
      if (mounted) setState(() => _termsOk = row?['terms_version'] == termsVersion);
    } catch (_) {
      if (mounted) setState(() => _termsOk = true); // sem conexão: não bloqueia o app
    }
  }

  Future<void> _acceptTerms() async {
    final uid = _client.auth.currentUser!.id;
    await _client.from('profiles').update({
      'terms_version': termsVersion,
      'terms_accepted_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', uid);
    if (mounted) setState(() => _termsOk = true);
  }

  @override
  void dispose() { _sub.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final session = _client.auth.currentSession;
    if (session == null) return const AuthScreen();
    if (_recovery) return NewPasswordScreen(onDone: () => setState(() => _recovery = false));
    if (_termsOk == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_termsOk == false) return _ReconsentScreen(onAccept: _acceptTerms);
    return SearchScreen(repo: ScentoRepository(_client));
  }
}

class _ReconsentScreen extends StatelessWidget {
  const _ReconsentScreen({required this.onAccept});
  final Future<void> Function() onAccept;

  @override
  Widget build(BuildContext context) {
    void open(String t, String x) => Navigator.push(context, MaterialPageRoute(builder: (_) => LegalScreen(title: t, text: x)));
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 40),
          Text('Atualizamos nossos termos', style: serif(32)),
          const SizedBox(height: 12),
          const Text('Para continuar usando o PERFUMÉDIA, leia e aceite a versão atual.', style: TextStyle(color: PdColors.mute)),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: () => open('Termos de Uso', termsOfUse), child: const Text('Ler os Termos de Uso')),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => open('Política de Privacidade', privacyPolicy), child: const Text('Ler a Política de Privacidade')),
          const SizedBox(height: 20),
          FilledButton(onPressed: onAccept, child: const Text('Li e aceito')),
          TextButton(onPressed: () => Supabase.instance.client.auth.signOut(), child: const Text('Sair')),
        ]),
      ),
    );
  }
}
