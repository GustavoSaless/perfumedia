import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/legal_texts.dart';
import '../core/theme.dart';
import 'legal_screen.dart';

enum _Mode { login, signup, forgot }

/// Endereço para onde os links de e-mail (confirmação e nova senha) voltam.
String? get authRedirect => kIsWeb ? '${Uri.base.origin}${Uri.base.path}' : null;

String authErrorPt(Object e) {
  final m = (e is AuthException ? e.message : e.toString()).toLowerCase();
  if (m.contains('invalid login')) return 'E-mail ou senha incorretos.';
  if (m.contains('email not confirmed')) return 'Confirme seu e-mail pelo link que enviamos antes de entrar.';
  if (m.contains('already registered') || m.contains('already been registered')) return 'Este e-mail já tem conta. Tente entrar.';
  if (m.contains('password')) return 'A senha precisa ter pelo menos 8 caracteres.';
  if (m.contains('rate limit') || m.contains('too many')) return 'Muitas tentativas. Espere alguns minutos.';
  if (m.contains('network') || m.contains('socket') || m.contains('failed host')) return 'Sem conexão. Verifique a internet.';
  return 'Não deu certo agora. Tente de novo.';
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  _Mode _mode = _Mode.login;
  bool _accepted = false, _busy = false, _hide = true;
  String? _error, _info;

  SupabaseClient get _auth => Supabase.instance.client;

  Future<void> _submit() async {
    setState(() { _error = null; _info = null; });
    if (!_form.currentState!.validate()) return;
    if (_mode == _Mode.signup && !_accepted) {
      setState(() => _error = 'Para criar a conta, aceite os Termos de Uso e a Política de Privacidade.');
      return;
    }
    setState(() => _busy = true);
    final email = _email.text.trim();
    try {
      switch (_mode) {
        case _Mode.login:
          await _auth.auth.signInWithPassword(email: email, password: _pass.text);
        case _Mode.signup:
          final res = await _auth.auth.signUp(
            email: email,
            password: _pass.text,
            emailRedirectTo: authRedirect,
            data: {'name': _name.text.trim(), 'terms_version': termsVersion},
          );
          if (res.session == null) {
            setState(() { _info = 'Enviamos um link de confirmação para $email. Abra o e-mail e depois entre aqui.'; _mode = _Mode.login; });
          }
        case _Mode.forgot:
          await _auth.auth.resetPasswordForEmail(email, redirectTo: authRedirect);
          setState(() { _info = 'Se houver conta com $email, você vai receber um link para criar uma nova senha.'; _mode = _Mode.login; });
      }
    } catch (e) {
      setState(() => _error = authErrorPt(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(String title, String text) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => LegalScreen(title: title, text: text)));

  @override
  void dispose() { _name.dispose(); _email.dispose(); _pass.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final title = switch (_mode) { _Mode.login => 'Entrar', _Mode.signup => 'Criar conta', _Mode.forgot => 'Recuperar senha' };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
                shrinkWrap: true,
                children: [
                  Text('PERFUMÉDIA', textAlign: TextAlign.center, style: serif(34, color: PdColors.gold2, weight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text('Sua biblioteca de perfumes', textAlign: TextAlign.center, style: TextStyle(color: PdColors.mute)),
                  const SizedBox(height: 32),
                  Text(title, style: serif(30)),
                  const SizedBox(height: 16),
                  if (_mode == _Mode.signup) ...[
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Nome de exibição'),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Digite seu nome' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                    validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) ? 'E-mail inválido' : null,
                  ),
                  if (_mode != _Mode.forgot) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pass,
                      obscureText: _hide,
                      autofillHints: [_mode == _Mode.signup ? AutofillHints.newPassword : AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Senha',
                        helperText: _mode == _Mode.signup ? 'Mínimo de 8 caracteres' : null,
                        suffixIcon: IconButton(
                          tooltip: _hide ? 'Mostrar senha' : 'Esconder senha',
                          icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 8) ? 'Mínimo de 8 caracteres' : null,
                    ),
                  ],
                  if (_mode == _Mode.signup) ...[
                    const SizedBox(height: 12),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Checkbox(value: _accepted, onChanged: (v) => setState(() => _accepted = v ?? false)),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text.rich(TextSpan(style: const TextStyle(height: 1.4), children: [
                            const TextSpan(text: 'Li e aceito os '),
                            TextSpan(text: 'Termos de Uso', style: const TextStyle(color: PdColors.gold, decoration: TextDecoration.underline),
                                recognizer: TapGestureRecognizer()..onTap = () => _open('Termos de Uso', termsOfUse)),
                            const TextSpan(text: ' e a '),
                            TextSpan(text: 'Política de Privacidade', style: const TextStyle(color: PdColors.gold, decoration: TextDecoration.underline),
                                recognizer: TapGestureRecognizer()..onTap = () => _open('Política de Privacidade', privacyPolicy)),
                            const TextSpan(text: '. Tenho 18 anos ou mais.'),
                          ])),
                        ),
                      ),
                    ]),
                  ],
                  if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Color(0xFFE08A7B)))),
                  if (_info != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_info!, style: const TextStyle(color: Color(0xFF8FC79A)))),
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(switch (_mode) { _Mode.login => 'Entrar', _Mode.signup => 'Criar conta', _Mode.forgot => 'Enviar link' },
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 8),
                  if (_mode == _Mode.login) ...[
                    TextButton(onPressed: () => setState(() { _mode = _Mode.signup; _error = null; }), child: const Text('Não tem conta? Criar conta')),
                    TextButton(onPressed: () => setState(() { _mode = _Mode.forgot; _error = null; }), child: const Text('Esqueci minha senha')),
                  ] else
                    TextButton(onPressed: () => setState(() { _mode = _Mode.login; _error = null; }), child: const Text('Já tenho conta. Entrar')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aberta quando a pessoa volta pelo link "esqueci minha senha".
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    if (_pass.text.length < 8) { setState(() => _error = 'Mínimo de 8 caracteres.'); return; }
    setState(() { _busy = true; _error = null; });
    try {
      await Supabase.instance.client.auth.updateUser(UserAttributes(password: _pass.text));
      widget.onDone();
    } catch (e) {
      setState(() => _error = authErrorPt(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() { _pass.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const SizedBox(height: 40),
            Text('Nova senha', style: serif(32)),
            const SizedBox(height: 16),
            TextField(controller: _pass, obscureText: true, decoration: const InputDecoration(labelText: 'Nova senha (mínimo de 8 caracteres)')),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Color(0xFFE08A7B)))),
            const SizedBox(height: 20),
            FilledButton(onPressed: _busy ? null : _save, child: const Text('Salvar nova senha')),
          ]),
        ),
      );
}
