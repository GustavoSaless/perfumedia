import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

/// Fala só com a Edge Function "scento"; nunca com a Scento direto.
class ScentoRepository {
  ScentoRepository(this._client);
  final SupabaseClient _client;

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    final res = await _client.functions.invoke('scento', body: body);
    final data = res.data;
    if (data is! Map<String, dynamic>) throw Exception('Resposta inesperada do servidor');
    if (data['error'] != null) throw Exception(data['error']);
    return data;
  }

  HitPage _page(Map<String, dynamic> d) => HitPage(
        ((d['items'] as List?) ?? const [])
            .map((e) => PerfumeHit.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        d['continuation'] as String?,
        d['lede'] as String?,
        (d['cite'] as String?) ?? 'Scento Perfume API, scento.com',
      );

  Future<HitPage> search(String q, {String? continuation}) async =>
      _page(await _call({'action': 'search', 'q': q, if (continuation != null) 'continuation': continuation}));

  Future<Perfume> perfume(String slugOrName) async {
    final d = await _call({'action': 'perfume', 'perfume': slugOrName});
    return Perfume.fromJson(Map<String, dynamic>.from(d['perfume'] as Map), cite: d['cite'] as String?);
  }

  Future<HitPage> neighbours(String slug, {bool sameHouse = false}) async =>
      _page(await _call({'action': 'neighbours', 'perfume': slug, 'same_house': sameHouse}));

  /// occasion: office, date-night, night-out, everyday, summer-days, cold-weather,
  /// workout, wedding, weekend, first-impressions, long-lasting, under-the-radar, gym, sport
  Future<HitPage> occasion(String occasion, {String? genderLean}) async =>
      _page(await _call({'action': 'occasion', 'occasion': occasion, if (genderLean != null) 'gender_lean': genderLean}));

  Future<HitPage> byNotes(List<String> materials) async =>
      _page(await _call({'action': 'match', 'materials': materials}));
}
