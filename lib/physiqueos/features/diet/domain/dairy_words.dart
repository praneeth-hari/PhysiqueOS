// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
//
// Pure Dart: the catalog builder uses it too.

/// Names that say there is no dairy. "Lactose-free" is not one: it is milk.
final _free = RegExp(
  r'\b(vegan|dairy[ -]?free|milk[ -]?free|plant[ -]based)\b',
);

/// Words that look like dairy and are not.
final _notDairy = RegExp(
  r'\b(coconut|soya?|soya?[ -]?beans?|almond|oat|rice|cashew|hazelnut|pea|hemp|peanut'
  r'|groundnut|nut|cocoa|apple|shea|body)[ -](milk|curd|butter|cream'
  r'|yogh?urt|cheese)\b'
  r'|\bbutter[ -]?(beans?|fruit|nut|squash|lettuce)\b|\bbutternut\b'
  r'|\bcream(ed)? of (tartar|wheat|rice)\b|\bcream crackers?\b|\bmilk thistle\b'
  r'|\b(tofu|soya?) paneer\b'
  // Says nothing either way: such creamers often have milk protein.
  r'|\bnon[ -]?dairy \w+',
);

/// English, the usual Indian names, and the most common words of the app's
/// other languages.
final _dairy = RegExp(
  r'\b(milk|milkshake|curds?|dahi|yogh?urts?|paneer|cheeses?|cheesecakes?'
  r'|cheeseburgers?|cheddar|gouda|brie|camembert|mascarpone|halloumi|burrata'
  r'|mozzarella|parmesan|feta|ricotta|ghee|butter|buttermilk|cream'
  r'|custard|ice[ -]?cream|khoa|khoya|mawa|whey|casein|lassi|raita|kheer'
  r'|rabri|rabdi|rasmalai|rasgulla|shrikhand|kulfi|malai|makhani|chaas'
  r'|kadhi|chhena|chenna|makhan|makkhan|chhach|gulab jamuns?|kalakand|sandesh'
  r'|basundi|pedas?|mishti doi|ph?irni|thandai|falooda|dairy whitener|latte'
  r'|cappuccino|milch|käse|sahne|quark|joghurt'
  r'|formaggio|burro|leche|queso|mantequilla|lait|fromage|beurre|mleko'
  r'|mléko|sýr|süt|peynir|molk\w*|vollmilch)\b',
  unicode: true,
);

/// What the words of [name] suggest: true for dairy, false for a name that
/// says there is none, null when it says nothing either way.
bool? dairyFromWords(String name) {
  final text = name.toLowerCase();
  if (_free.hasMatch(text)) return false;
  return _dairy.hasMatch(text.replaceAll(_notDairy, ' ')) ? true : null;
}
