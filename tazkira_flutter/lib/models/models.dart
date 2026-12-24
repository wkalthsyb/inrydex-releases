class Ev {
  final int id;
  final String title;
  final String category;
  final String cover;
  final String venue;
  final String city;
  final String area;
  final String address;
  final String startsAt;
  final String startsAtAr;
  final String mode;
  final int capacity;
  final String company;
  final double? lat;
  final double? lon;
  final double? minPrice;
  final String venueLine;
  final String dirsUrl;
  final String slug;
  final String url;

  Ev({
    required this.id,
    required this.title,
    required this.category,
    required this.cover,
    required this.venue,
    required this.city,
    required this.area,
    required this.address,
    required this.startsAt,
    required this.startsAtAr,
    required this.mode,
    required this.capacity,
    required this.company,
    this.lat,
    this.lon,
    this.minPrice,
    required this.venueLine,
    this.dirsUrl = '',
    this.slug = '',
    this.url = '',
  });

  factory Ev.fromJson(Map<String, dynamic> j) => Ev(
        id: j['id'] as int? ?? 0,
        title: (j['title'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        cover: (j['cover'] ?? '').toString(),
        venue: (j['venue'] ?? '').toString(),
        city: (j['city'] ?? '').toString(),
        area: (j['area'] ?? '').toString(),
        address: (j['address'] ?? '').toString(),
        startsAt: (j['starts_at'] ?? '').toString(),
        startsAtAr: (j['starts_at_ar'] ?? '').toString(),
        mode: (j['mode'] ?? '').toString(),
        capacity: j['capacity'] as int? ?? 0,
        company: (j['company'] ?? '').toString(),
        lat: (j['lat'] as num?)?.toDouble(),
        lon: (j['lon'] as num?)?.toDouble(),
        minPrice: (j['min_price'] as num?)?.toDouble(),
        venueLine: (j['venue_line'] ?? '').toString(),
        dirsUrl: (j['dirs_url'] ?? '').toString(),
        slug: (j['slug'] ?? '').toString(),
        url: (j['url'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'cover': cover,
        'venue': venue,
        'city': city,
        'area': area,
        'address': address,
        'starts_at': startsAt,
        'starts_at_ar': startsAtAr,
        'mode': mode,
        'capacity': capacity,
        'company': company,
        'lat': lat,
        'lon': lon,
        'min_price': minPrice,
        'venue_line': venueLine,
        'dirs_url': dirsUrl,
        'slug': slug,
        'url': url,
      };

  factory Ev.fromMap(Map<String, dynamic> m) => Ev.fromJson(m);
}

class TicketItem {
  final String code;
  final String? seat;
  final String type;
  final double price;
  final String status;
  final String verifyUrl;

  TicketItem({
    required this.code,
    this.seat,
    required this.type,
    required this.price,
    required this.status,
    required this.verifyUrl,
  });

  factory TicketItem.fromJson(Map<String, dynamic> j) => TicketItem(
        code: (j['code'] ?? '').toString(),
        seat: (j['seat'] == null || j['seat'].toString().isEmpty) ? null : j['seat'].toString(),
        type: (j['type'] ?? '').toString(),
        price: (j['price'] as num?)?.toDouble() ?? 0,
        status: (j['status'] ?? '').toString(),
        verifyUrl: (j['verify_url'] ?? '').toString(),
      );
}

class OrderItem {
  final String code;
  final String status;
  final double total;
  final int qty;
  final String createdAt;
  final String paidAt;
  final Ev event;
  final List<TicketItem> tickets;

  OrderItem({
    required this.code,
    required this.status,
    required this.total,
    required this.qty,
    required this.createdAt,
    required this.paidAt,
    required this.event,
    required this.tickets,
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        code: (j['code'] ?? '').toString(),
        status: (j['status'] ?? '').toString(),
        total: (j['total'] as num?)?.toDouble() ?? 0,
        qty: j['qty'] as int? ?? 0,
        createdAt: (j['created_at'] ?? '').toString(),
        paidAt: (j['paid_at'] ?? '').toString(),
        event: Ev.fromJson((j['event'] as Map?)?.cast<String, dynamic>() ?? {}),
        tickets: ((j['tickets'] as List?) ?? [])
            .map((t) => TicketItem.fromJson((t as Map).cast<String, dynamic>()))
            .toList(),
      );
}

class EvType {
  final int id;
  final String name;
  final double price;
  EvType({required this.id, required this.name, required this.price});
  factory EvType.fromJson(Map<String, dynamic> j) => EvType(
        id: j['id'] as int? ?? 0,
        name: (j['name'] ?? '').toString(),
        price: (j['price'] as num?)?.toDouble() ?? 0,
      );
}

class EvDetail {
  final Ev event;
  final List<String> images;
  final List<EvType> types;
  final bool hasLayout;
  final int seatsTotal;
  final int seatsSold;
  final String description;
  final String? mapEmbed;
  final String dirsUrl;

  EvDetail({
    required this.event,
    required this.images,
    required this.types,
    required this.hasLayout,
    required this.seatsTotal,
    required this.seatsSold,
    required this.description,
    required this.mapEmbed,
    required this.dirsUrl,
  });

  factory EvDetail.fromJson(Map<String, dynamic> j) {
    final seats = (j['seats'] as Map?)?.cast<String, dynamic>() ?? {};
    return EvDetail(
      event: Ev.fromJson((j['event'] as Map?)?.cast<String, dynamic>() ?? {}),
      images: ((j['images'] as List?) ?? []).map((e) => e.toString()).toList(),
      types: ((j['types'] as List?) ?? [])
          .map((t) => EvType.fromJson((t as Map).cast<String, dynamic>()))
          .toList(),
      hasLayout: j['has_layout'] == true,
      seatsTotal: seats['total'] as int? ?? 0,
      seatsSold: seats['sold'] as int? ?? 0,
      description: (j['description'] ?? '').toString(),
      mapEmbed: (j['map_embed'] as String?),
      dirsUrl: (j['dirs_url'] ?? '').toString(),
    );
  }
}
