/// Curated food photography URLs (Unsplash) used across seed data and UI fallbacks.
class FoodImages {
  FoodImages._();

  static const restaurantCover =
      'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=1200&h=600&fit=crop&q=80';
  static const restaurantLogo =
      'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=400&h=400&fit=crop&q=80';

  static const categories = {
    'Starters': 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=600&h=400&fit=crop&q=80',
    'Main Course': 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?w=600&h=400&fit=crop&q=80',
    'Breads': 'https://images.unsplash.com/photo-1628840042765-356cda07504e?w=600&h=400&fit=crop&q=80',
    'Desserts': 'https://images.unsplash.com/photo-1589301760015-d929f3979dbc?w=600&h=400&fit=crop&q=80',
    'Beverages': 'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=600&h=400&fit=crop&q=80',
  };

  static const menuItems = {
    'paneer tikka': 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=800&h=600&fit=crop&q=80',
    'chicken tikka': 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=800&h=600&fit=crop&q=80',
    'butter chicken': 'https://images.unsplash.com/photo-1603894584373-5ac82fdb2a09?w=800&h=600&fit=crop&q=80',
    'dal makhani': 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=800&h=600&fit=crop&q=80',
    'biryani': 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=800&h=600&fit=crop&q=80',
    'naan': 'https://images.unsplash.com/photo-1628840042765-356cda07504e?w=800&h=600&fit=crop&q=80',
    'gulab jamun': 'https://images.unsplash.com/photo-1589301760015-d929f3979dbc?w=800&h=600&fit=crop&q=80',
    'mango lassi': 'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=800&h=600&fit=crop&q=80',
  };

  static const onboarding = [
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=900&h=700&fit=crop&q=80',
    'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=900&h=700&fit=crop&q=80',
    'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=900&h=700&fit=crop&q=80',
  ];

  static String? forMenuItem(String name) =>
      menuItems[name.toLowerCase()];

  /// Unsplash occasionally removes photos; remap known dead URLs from older seeds.
  static String sanitizeUrl(String url) {
    if (url.contains('photo-1606491956689-2ea866880fcc')) {
      return url.replaceAll(
        'photo-1606491956689-2ea866880fcc',
        'photo-1599487488170-d11ec9c172f0',
      );
    }
    return url;
  }
}
