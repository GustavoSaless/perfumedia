import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/legal_texts.dart';
import '../core/theme.dart';
import 'legal_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _client = Supabase.instance.client;
  bool _busy = false;

  void _snack(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final data = await _client.rpc('export_my_data');
      final text = const JsonEncoder.withIndent('  ').convert(data);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: PdColors.s1,
          title: const Text('Seus dados'),
          content: SizedBox(
            width: 520,
            height: 420,
            child: SingleChildScrollView(child: SelectableText(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
            FilledButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (ctx.mounted) Navigator.pop(ctx);
                _snack('Dados copiados. Cole em um arquivo ou e-mail para guardar.');
              },
              child: const Text('Copiar tudo'),
            ),
          ],
        ),
      );
    } catch (_) {
      _snack('Não foi possível gerar seus dados agora.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: PdColors.s1,
          title: const Text('Excluir minha conta'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Isso apaga para sempre sua conta, sua coleção, suas avaliações, amizades e fotos. Não dá para desfazer.\n\nDigite EXCLUIR para confirmar.'),
            const SizedBox(height: 12),
            TextField(controller: ctrl, autofocus: true, onChanged: (_) => setD(() {})),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB4483A), foregroundColor: Colors.white),
              onPressed: ctrl.text.trim() == 'EXCLUIR' ? () => Navigator.pop(ctx, true) : null,
              child: const Text('Excluir para sempre'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final res = await _client.functions.invoke('delete-account', body: {'confirm': 'EXCLUIR'});
      if (res.data is Map && (res.data as Map)['ok'] == true) {
        await _client.auth.signOut();
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      } else {
        _snack('Não foi possível excluir agora. Tente de novo.');
      }
    } catch (_) {
      _snack('Não foi possível excluir agora. Tente de novo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    await _client.auth.signOut();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _open(String title, String text) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => LegalScreen(title: title, text: text)));

  @override
  Widget build(BuildContext context) {
    final email = _client.auth.currentUser?.email ?? '';
    Widget tile(IconData i, String t, VoidCallback? f, {Color? color}) => ListTile(
          leading: Icon(i, color: color ?? PdColors.gold2),
          title: Text(t, style: TextStyle(color: color)),
          trailing: const Icon(Icons.chevron_right, color: PdColors.mute),
          onTap: _busy ? null : f,
        );
    return Scaffold(
      appBar: AppBar(title: Text('Conta', style: serif(26))),
      body: ListView(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Text(email, style: const TextStyle(color: PdColors.mute)),
        ),
        if (_busy) const LinearProgressIndicator(),
        tile(Icons.description_outlined, 'Termos de Uso', () => _open('Termos de Uso', termsOfUse)),
        tile(Icons.privacy_tip_outlined, 'Política de Privacidade', () => _open('Política de Privacidade', privacyPolicy)),
        tile(Icons.download_outlined, 'Baixar meus dados', _export),
        tile(Icons.logout, 'Sair', _signOut),
        const Divider(color: PdColors.line, height: 32),
        tile(Icons.delete_forever_outlined, 'Excluir minha conta', _delete, color: const Color(0xFFE08A7B)),
      ]),
    );
  }
}
