/// Answers shaped like the live Volt254 API (see digital_agency routers/products.py,
/// routers/brand_profiles.py, routers/whatsapp_orders.py and routers/travel.py).
library;

Map<String, dynamic> listItem({
  String id = 'p1',
  String name = 'Air Runner',
  String slug = 'air-runner',
  Object? price = '4500.00',
  Object? compare = '5200.00',
  bool callToOrder = false,
  bool inStock = true,
  bool isDigital = false,
}) =>
    {
      'id': id,
      'name': name,
      'slug': slug,
      'category': 'Sneakers',
      'call_to_order': callToOrder,
      'price': price,
      'compare_at_price': compare,
      'currency': 'KES',
      'commission_type': 'percentage',
      'commission_rate': '10.00',
      'fixed_commission': null,
      'thumbnail': null,
      'in_stock': inStock,
      'status': 'active',
      'is_digital': isDigital,
      'has_digital_file': false,
      'total_clicks': 3,
      'total_orders': 1,
      'active_affiliates_count': 0,
      'pending_approvals_count': 0,
      'brand_profile_id': 's1',
      'brand_profile_slug': 'drip-emporium',
      'brand_name': 'Drip Emporium',
      'brand_whatsapp_number': '+254727206415',
      'description': 'Light and comfortable.',
    };

Map<String, dynamic> detail({String slug = 'air-runner', List<Map<String, dynamic>> variants = const []}) => {
      ...listItem(slug: slug),
      'images': ['https://img.example/a.jpg', 'https://img.example/b.jpg', 'https://img.example/a.jpg'],
      'thumbnail': null,
      'variants': variants,
      'has_variants': variants.isNotEmpty,
    };

Map<String, dynamic> variant(String id, String name, {Object? price, String status = 'active', int? stock}) => {
      'id': id,
      'product_id': 'p1',
      'name': name,
      'sku': null,
      'price': price,
      'stock_quantity': stock,
      'attributes': {'size': name},
      'image_url': null,
      'status': status,
      'created_at': '2026-12-01T10:00:00',
    };

Map<String, dynamic> storeRow({String id = 's1', String slug = 'drip-emporium', String name = 'Drip Emporium', int count = 222}) => {
      'id': id,
      'slug': slug,
      'brand_id': 'b1',
      'brand_name': name,
      'business_description': 'Affordable sneakers.',
      'business_category': 'Fashion',
      'business_location': 'Ronald Ngala Street',
      'website_url': 'dripemporium.store',
      'instagram_handle': '@emporium_drip',
      'facebook_page': 'Drip Emporium',
      'whatsapp_number': '+254727206415',
      'product_count': count,
    };

Map<String, dynamic> storefront({int total = 2}) => {
      'brand_profile': {...storeRow(), 'business_hours': null},
      'categories': ['Boots', 'Sneakers'],
      'products': [
        {'id': 'p1', 'name': 'Air Runner', 'slug': 'air-runner', 'category': 'Sneakers', 'call_to_order': false, 'price': 4500.0, 'compare_at_price': null, 'currency': 'KES', 'thumbnail': null, 'in_stock': true, 'is_digital': false, 'description': 'x', 'status': 'active'},
        {'id': 'p2', 'name': 'Desert Boot', 'slug': 'desert-boot', 'category': 'Boots', 'call_to_order': true, 'price': null, 'compare_at_price': null, 'currency': 'KES', 'thumbnail': null, 'in_stock': true, 'is_digital': false, 'description': null, 'status': 'active'},
      ],
      'total': total,
      'page': 1,
      'page_size': 24,
      'pages': 1,
    };

Map<String, dynamic> cars() => {
      'ok': true,
      'items': [
        {
          'slug': 'toyota-harrier',
          'title': 'Toyota Harrier 2020',
          'category': 'SUV',
          'year': 2020,
          'transmission': 'Automatic',
          'seats': 5,
          'daily_rate_kes': 9000,
          'daily_rate': 'KES 9,000',
          'out_of_town_rate_kes': 10000,
          'out_of_town_rate': 'KES 10,000',
          'hire_city': 'CBD',
          'driver': 'Self-drive',
          'place': 'CBD, Nairobi',
          'photo': null,
          'operator': 'Gari Hire Ltd',
          'operator_verified': true,
          'book_url': 'https://garime.co.ke/hire/toyota-harrier?utm_source=volt254',
        },
        {'slug': 'broken'}, // missing fields: skipped, not fatal
      ],
      'total': 64,
      'page': 1,
      'pages': 3,
      'filters': {},
      'browse_url': 'https://garime.co.ke/hire',
      'options': {
        'counties': ['Nairobi', 'Mombasa'],
        'categories': [
          {'value': 'SUV', 'label': 'SUV'},
          {'value': 'SALOON', 'label': 'Saloon'},
        ],
        'drivers': [
          {'value': 'SELF_DRIVE', 'label': 'Self-drive'},
        ],
        'sorts': [
          {'value': 'price_asc', 'label': 'Price: low to high'},
        ],
      },
    };

Map<String, dynamic> stays() => {
      'ok': true,
      'items': [
        {
          'slug': 'nyali-beach-apartment',
          'title': 'Nyali Beach Apartment',
          'type': 'Apartment',
          'city': 'Mombasa',
          'area': 'Nyali',
          'nightly_kes': 6500,
          'nightly': 'KES 6,500',
          'guests': 4,
          'bedrooms': 2,
          'bathrooms': 1,
          'rating': {'average': 4.8, 'count': 12},
          'photo': null,
          'book_url': 'https://mahali.co.ke/stays/nyali-beach-apartment?utm_source=volt254',
        },
      ],
      'total': 97,
      'page': 1,
      'pages': 5,
      'options': {
        'destinations': [
          {'name': 'Nairobi', 'count': 40, 'from': 'KES 3,000'},
          {'name': 'Mombasa', 'count': 20, 'from': null},
        ],
        'types': [
          {'value': 'apartment', 'label': 'Apartment'},
        ],
        'sorts': [
          {'value': 'top_rated', 'label': 'Top rated'},
        ],
      },
    };
