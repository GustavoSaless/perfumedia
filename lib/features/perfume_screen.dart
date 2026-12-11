import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/notes_pt.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/scento_repository.dart';
import '../widgets/bottle_placeholder.dart';

class PerfumeScreen extends StatefulWidget {
  const PerfumeScreen({super.key, required this.repo, required this.slugOrName});
  final ScentoRepository repo;
  final String slugOrName;
  @override
  State<PerfumeScreen> createState() => _PerfumeScreenState();
}

class _PerfumeScreenState extends State<PerfumeScreen> {
  late Future<Perfume> _perfume;
  Future<HitPage>? _neighbours;

  @override
  void initState() {
    super.initState();
    _perfume = widget.repo.perfume(widget.slugOrName);
    _perfume.then((p) {
      if (mounted) setState(() => _neighbours = widget.repo.neighbours(p.slug));
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder<Perfume>(
        future: _perfume,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snap.hasError || !snap.hasData) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Não conseguimos carregar este perfume.', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: () => setState(() => _perfume = widget.repo.perfume(widget.slugOrName)), child: const Text('Tentar de novo')),
              ]),
            ));
          }
          final p = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            children: [
              Center(child: BottlePlaceholder(seed: p.name, height: 220)),
              const SizedBox(height: 12),
              if (p.house != null) Center(child: Text(p.house!.toUpperCase(), style: const TextStyle(letterSpacing: 1.2, fontSize: 12, color: PdColors.mute))),
              Center(child: Text(p.name, textAlign: TextAlign.center, style: serif(38))),
              const SizedBox(height: 10),
              Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
                for (final t in [p.concentration, p.year?.toString(), p.family, p.subfamily].whereType<String>()) _Pill(t),
              ]),
              if (p.perfumers.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 8), child: Text('Perfumista: ${p.perfumers.join(', ')}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: PdColors.mute))),
              if (p.lede != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(p.lede!, style: const TextStyle(height: 1.5))),
              if (p.seasons.isNotEmpty || p.dayNight.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(children: [
                  if (p.seasons.isNotEmpty) Expanded(child: _Tile('Estação', p.seasons.join(', '))),
                  if (p.seasons.isNotEmpty && p.dayNight.isNotEmpty) const SizedBox(width: 8),
                  if (p.dayNight.isNotEmpty) Expanded(child: _Tile('Período', p.dayNight.join(', '))),
                ]),
              ],
              const SizedBox(height: 24),
              Text('Notas', style: serif(28)),
              const SizedBox(height: 8),
              if (p.pyramid.isEmpty)
                const Text('Pirâmide de notas indisponível para este perfume.', style: TextStyle(color: PdColors.mute))
              else ...[
                _Layer('Saída', p.pyramid.top),
                _Layer('Coração', p.pyramid.heart),
                _Layer('Fundo', p.pyramid.base),
              ],
              const SizedBox(height: 24),
              Text('Perfumes parecidos', style: serif(28)),
              const SizedBox(height: 8),
              if (_neighbours == null)
                const SizedBox.shrink()
              else
                FutureBuilder<HitPage>(
                  future: _neighbours,
                  builder: (context, s) {
                    if (s.connectionState != ConnectionState.done) return const LinearProgressIndicator();
                    final items = s.data?.items ?? const <PerfumeHit>[];
                    if (items.isEmpty) return const Text('Sem sugestões por enquanto.', style: TextStyle(color: PdColors.mute));
                    return Column(children: [
                      for (final n in items.take(8))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: BottlePlaceholder(seed: n.name, height: 48),
                          title: Text(n.name, style: serif(18)),
                          subtitle: Text([
                            if (n.house != null) n.house!,
                            if (n.shared.isNotEmpty) 'em comum: ${n.shared.map(notePt).join(', ')}',
                          ].join(' · '), style: const TextStyle(fontSize: 12.5, color: PdColors.mute)),
                          onTap: () => Navigator.push(context, MaterialPageRoute(
                              builder: (_) => PerfumeScreen(repo: widget.repo, slugOrName: n.slug ?? n.name))),
                        ),
                    ]);
                  },
                ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), side: const BorderSide(color: PdColors.gold), foregroundColor: PdColors.gold2),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('Ver no Fragrantica'),
                onPressed: () => launchUrl(
                  Uri.https('www.fragrantica.com', '/search/', {'query': [p.house, p.name].whereType<String>().join(' ')}),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: p.sourceUrl == null ? null : () => launchUrl(Uri.parse(p.sourceUrl!), mode: LaunchMode.externalApplication),
                child: Text('Fonte: ${p.cite}${p.sourceUrl != null ? ' — ver página' : ''}',
                    style: const TextStyle(fontSize: 12, color: PdColors.mute, decoration: TextDecoration.underline)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: PdColors.s2, borderRadius: BorderRadius.circular(99), border: Border.all(color: PdColors.line)),
        child: Text(text, style: const TextStyle(fontSize: 12, color: PdColors.gold2)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: PdColors.s1, borderRadius: BorderRadius.circular(14), border: Border.all(color: PdColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, color: PdColors.mute)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, color: PdColors.gold2)),
        ]),
      );
}

class _Layer extends StatelessWidget {
  const _Layer(this.title, this.notes);
  final String title;
  final List<String> notes;
  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: serif(20)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final n in notes) _Pill(notePt(n))]),
      ]),
    );
  }
}
