/// Modelos simples, sem geração de código, para o MVP.

List<String> _list(dynamic v) => v is List ? v.map((e) => e.toString()).toList() : const [];

class Pyramid {
  final List<String> top, heart, base;
  const Pyramid(this.top, this.heart, this.base);
  factory Pyramid.fromJson(Map<String, dynamic>? j) =>
      Pyramid(_list(j?['top']), _list(j?['heart']), _list(j?['base']));
  bool get isEmpty => top.isEmpty && heart.isEmpty && base.isEmpty;
}

class Perfume {
  final String id, name, slug;
  final String? house, concentration, family, subfamily, lede, sourceUrl;
  final int? year;
  final List<String> perfumers, seasons, dayNight, character;
  final Pyramid pyramid;
  final String cite;

  const Perfume({
    required this.id, required this.name, required this.slug, this.house, this.concentration,
    this.family, this.subfamily, this.lede, this.sourceUrl, this.year,
    this.perfumers = const [], this.seasons = const [], this.dayNight = const [],
    this.character = const [], this.pyramid = const Pyramid([], [], []), required this.cite,
  });

  factory Perfume.fromJson(Map<String, dynamic> j, {String? cite}) => Perfume(
        id: j['id'] as String,
        name: j['name'] as String,
        slug: j['slug'] as String,
        house: j['house'] as String?,
        concentration: j['concentration'] as String?,
        family: j['family'] as String?,
        subfamily: j['subfamily'] as String?,
        lede: j['lede'] as String?,
        sourceUrl: j['url'] as String?,
        year: (j['year'] as num?)?.toInt(),
        perfumers: _list(j['perfumers']),
        seasons: _list(j['seasons']),
        dayNight: _list(j['dayNight']),
        character: _list(j['character']),
        pyramid: Pyramid.fromJson(j['pyramid'] as Map<String, dynamic>?),
        cite: cite ?? j['cite'] as String? ?? 'Scento Perfume API, scento.com',
      );
}

/// Item de lista: resultado de busca, vizinho olfativo ou sugestão por ocasião.
class PerfumeHit {
  final String name;
  final String? house, slug, why, url;
  final List<String> shared;
  const PerfumeHit({required this.name, this.house, this.slug, this.why, this.url, this.shared = const []});
  factory PerfumeHit.fromJson(Map<String, dynamic> j) => PerfumeHit(
        name: j['name'] as String,
        house: j['house'] as String?,
        slug: j['slug'] as String?,
        why: j['why'] as String?,
        url: j['url'] as String?,
        shared: _list(j['shared']),
      );
}

class HitPage {
  final List<PerfumeHit> items;
  final String? continuation, lede;
  final String cite;
  const HitPage(this.items, this.continuation, this.lede, this.cite);
}
