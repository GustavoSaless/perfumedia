import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/scento_repository.dart';
import '../widgets/bottle_placeholder.dart';
import 'account_screen.dart';
import 'perfume_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.repo});
  final ScentoRepository repo;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<PerfumeHit> _items = [];
  String? _continuation, _error, _lastQuery;
  bool _loading = false;

  static const _suggestions = ['Aventus', 'Layton', 'Oud Wood', 'Baccarat Rouge 540', 'Santal 33', 'Lattafa'];

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(q));
  }

  Future<void> _search(String q, {bool more = false}) async {
    q = q.trim();
    if (q.length < 2) {
      setState(() { _items = []; _error = null; });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final page = await widget.repo.search(q, continuation: more ? _continuation : null);
      if (!mounted) return;
      setState(() {
        _lastQuery = q;
        _items = more ? [..._items, ...page.items] : page.items;
        _continuation = page.continuation;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Não foi possível buscar agora. Tente de novo.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() { _debounce?.cancel(); _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(children: [
              Expanded(child: Text('PERFUMÉDIA', style: serif(24, color: PdColors.gold2, weight: FontWeight.w700))),
              IconButton(
                tooltip: 'Conta',
                icon: const Icon(Icons.person_outline, color: PdColors.gold2),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountScreen())),
              ),
            ]),
            const SizedBox(height: 18),
            Text('Explorar', style: serif(40)),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              onChanged: _onChanged,
              onSubmitted: _search,
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search, color: PdColors.gold2), hintText: 'Nome do perfume ou marca'),
            ),
            const SizedBox(height: 12),
            if (_items.isEmpty && !_loading)
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final s in _suggestions)
                  ActionChip(
                    label: Text(s),
                    backgroundColor: PdColors.s2,
                    side: const BorderSide(color: PdColors.line),
                    onPressed: () { _ctrl.text = s; _search(s); },
                  ),
              ]),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(_error!, style: const TextStyle(color: Color(0xFFE08A7B)))),
            const SizedBox(height: 8),
            for (final h in _items) _HitTile(hit: h, repo: widget.repo),
            if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            if (!_loading && _items.isEmpty && _lastQuery != null && _error == null)
              const Padding(padding: EdgeInsets.all(24), child: Text('Nada encontrado no catálogo.', textAlign: TextAlign.center, style: TextStyle(color: PdColors.mute))),
            if (_continuation != null && !_loading)
              TextButton(onPressed: () => _search(_lastQuery ?? '', more: true), child: const Text('Carregar mais')),
            const SizedBox(height: 16),
            const Text('Dados de perfumes: Scento Perfume API, scento.com', style: TextStyle(fontSize: 12, color: PdColors.mute)),
          ],
        ),
      ),
    );
  }
}

class _HitTile extends StatelessWidget {
  const _HitTile({required this.hit, required this.repo});
  final PerfumeHit hit;
  final ScentoRepository repo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: PdColors.s1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: PdColors.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => PerfumeScreen(repo: repo, slugOrName: hit.slug ?? hit.name))),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              BottlePlaceholder(seed: hit.name, height: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(hit.name, style: serif(19)),
                  if (hit.house != null) Text(hit.house!, style: const TextStyle(fontSize: 12.5, color: PdColors.mute)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: PdColors.mute),
            ]),
          ),
        ),
      ),
    );
  }
}
