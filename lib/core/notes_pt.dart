/// Tradução das notas mais comuns (a Scento responde em inglês).
/// Nota sem tradução aparece em inglês mesmo; complete a lista com o tempo.
const _pt = {
  'bergamot': 'Bergamota', 'lemon': 'Limão', 'lime': 'Lima', 'orange': 'Laranja', 'bitter orange': 'Laranja amarga',
  'mandarin': 'Tangerina', 'grapefruit': 'Toranja', 'neroli': 'Neroli', 'orange blossom': 'Flor de laranjeira',
  'petitgrain': 'Petitgrain', 'apple': 'Maçã', 'pear': 'Pera', 'pineapple': 'Abacaxi', 'blackcurrant': 'Cassis',
  'raspberry': 'Framboesa', 'cherry': 'Cereja', 'plum': 'Ameixa', 'fig': 'Figo', 'coconut': 'Coco', 'peach': 'Pêssego',
  'pink pepper': 'Pimenta-rosa', 'black pepper': 'Pimenta-preta', 'cardamom': 'Cardamomo', 'cinnamon': 'Canela',
  'nutmeg': 'Noz-moscada', 'clove': 'Cravo', 'saffron': 'Açafrão', 'ginger': 'Gengibre', 'cumin': 'Cominho',
  'lavender': 'Lavanda', 'sage': 'Sálvia', 'clary sage': 'Sálvia esclareia', 'mint': 'Hortelã', 'basil': 'Manjericão',
  'rosemary': 'Alecrim', 'geranium': 'Gerânio', 'rose': 'Rosa', 'jasmine': 'Jasmim', 'tuberose': 'Tuberosa',
  'iris': 'Íris', 'violet': 'Violeta', 'lily of the valley': 'Lírio-do-vale', 'magnolia': 'Magnólia',
  'ylang-ylang': 'Ylang-ylang', 'vanilla': 'Baunilha', 'tonka bean': 'Fava tonka', 'tonka': 'Fava tonka',
  'praline': 'Praliné', 'caramel': 'Caramelo', 'honey': 'Mel', 'cacao': 'Cacau', 'cocoa': 'Cacau', 'coffee': 'Café',
  'almond': 'Amêndoa', 'amber': 'Âmbar', 'ambroxan': 'Ambroxan', 'ambergris': 'Âmbar-gris', 'benzoin': 'Benjoim',
  'labdanum': 'Láudano', 'incense': 'Incenso', 'frankincense': 'Olíbano', 'myrrh': 'Mirra', 'oud': 'Oud',
  'agarwood': 'Oud', 'cedarwood': 'Cedro', 'cedar': 'Cedro', 'sandalwood': 'Sândalo', 'vetiver': 'Vetiver',
  'patchouli': 'Patchouli', 'oakmoss': 'Musgo de carvalho', 'birch': 'Bétula', 'guaiac wood': 'Madeira de guaiaco',
  'leather': 'Couro', 'tobacco': 'Tabaco', 'musk': 'Almíscar', 'white musk': 'Almíscar branco',
  'sea notes': 'Notas marinhas', 'marine notes': 'Notas marinhas', 'salt': 'Sal', 'tea': 'Chá', 'black tea': 'Chá preto',
};

String notePt(String en) => _pt[en.toLowerCase().trim()] ?? _capitalize(en);

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
