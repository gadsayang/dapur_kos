/// Kamus statis terjemahan label kategori dan area TheMealDB ke Bahasa Indonesia.
/// Nilai yang tidak terdaftar dikembalikan apa adanya.
class IdLabels {
  IdLabels._();

  static const Map<String, String> _categoryMap = {
    'Beef': 'Daging Sapi',
    'Chicken': 'Ayam',
    'Dessert': 'Pencuci Mulut',
    'Lamb': 'Domba',
    'Pasta': 'Pasta',
    'Pork': 'Babi',
    'Seafood': 'Makanan Laut',
    'Side': 'Pendamping',
    'Starter': 'Hidangan Pembuka',
    'Vegan': 'Vegan',
    'Vegetarian': 'Vegetarian',
    'Breakfast': 'Sarapan',
    'Goat': 'Kambing',
    'Miscellaneous': 'Lainnya',
    'Hemat': 'Hemat',
    'Semua': 'Semua',
    'Umum': 'Umum',
  };

  static const Map<String, String> _areaMap = {
    'French': 'Prancis',
    'Italian': 'Italia',
    'British': 'Inggris',
    'American': 'Amerika',
    'Indian': 'India',
    'Japanese': 'Jepang',
    'Chinese': 'Tiongkok',
    'Thai': 'Thailand',
    'Mexican': 'Meksiko',
    'Spanish': 'Spanyol',
    'Greek': 'Yunani',
    'Turkish': 'Turki',
    'Moroccan': 'Maroko',
    'Indonesian': 'Indonesia',
    'Canadian': 'Kanada',
    'Croatian': 'Kroasia',
    'Dutch': 'Belanda',
    'Egyptian': 'Mesir',
    'Filipino': 'Filipina',
    'Irish': 'Irlandia',
    'Jamaican': 'Jamaika',
    'Kenyan': 'Kenya',
    'Malaysian': 'Malaysia',
    'Norwegian': 'Norwegia',
    'Polish': 'Polandia',
    'Portuguese': 'Portugis',
    'Russian': 'Rusia',
    'Tunisian': 'Tunisia',
    'Ukrainian': 'Ukraina',
    'Vietnamese': 'Vietnam',
    'Australian': 'Australia',
    'Saudi Arabian': 'Arab Saudi',
    'Syrian': 'Suriah',
    'Algerian': 'Aljazair',
    'Argentinian': 'Argentina',
    'Venezuelan': 'Venezuela',
    'Uruguayan': 'Uruguay',
    'Semua': 'Semua',
  };

  /// Menerjemahkan label kategori dari TheMealDB ke Bahasa Indonesia.
  static String category(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return raw;
    final direct = _categoryMap[trimmed];
    if (direct != null) return direct;
    final lower = trimmed.toLowerCase();
    for (final entry in _categoryMap.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return raw;
  }

  /// Menerjemahkan label asal masakan (area) dari TheMealDB ke Bahasa Indonesia.
  static String area(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return raw;
    final direct = _areaMap[trimmed];
    if (direct != null) return direct;
    final lower = trimmed.toLowerCase();
    for (final entry in _areaMap.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return raw;
  }
}
