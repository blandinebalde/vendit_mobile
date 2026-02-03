class Annonce {
  final int id;
  final String code;
  final String title;
  final String? description;
  final double price;
  final int? categoryId;
  final String? categoryName;
  final String? publicationType;
  final String? condition;
  final String? size;
  final String? brand;
  final String? location;
  final List<String>? images;
  final int? sellerId;
  final String? sellerName;
  final String status; // PENDING, APPROVED, REJECTED, SOLD, EXPIRED
  final int viewCount;
  final int contactCount;
  final String? createdAt;
  final String? publishedAt;
  final String? expiresAt;
  final bool toutDoitPartir;
  final double? originalPrice;
  final String? sellerPhone;
  final String? sellerWhatsapp;

  Annonce({
    required this.id,
    required this.code,
    required this.title,
    this.description,
    required this.price,
    this.categoryId,
    this.categoryName,
    this.publicationType,
    this.condition,
    this.size,
    this.brand,
    this.location,
    this.images,
    this.sellerId,
    this.sellerName,
    required this.status,
    this.viewCount = 0,
    this.contactCount = 0,
    this.createdAt,
    this.publishedAt,
    this.expiresAt,
    this.toutDoitPartir = false,
    this.originalPrice,
    this.sellerPhone,
    this.sellerWhatsapp,
  });

  factory Annonce.fromJson(Map<String, dynamic> json) {
    List<String>? imgs;
    if (json['images'] != null) {
      imgs = (json['images'] as List).map((e) => e.toString()).toList();
    }
    return Annonce(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      price: (json['price'] as num).toDouble(),
      categoryId: (json['categoryId'] as num?)?.toInt(),
      categoryName: json['categoryName'] as String?,
      publicationType: json['publicationType'] as String?,
      condition: _stringFromJson(json['condition']),
      size: json['size'] as String?,
      brand: json['brand'] as String?,
      location: json['location'] as String?,
      images: imgs,
      sellerId: (json['sellerId'] as num?)?.toInt(),
      sellerName: json['sellerName'] as String?,
      status: _statusFromJson(json['status']),
      viewCount: (json['viewCount'] as num?)?.toInt() ?? 0,
      contactCount: (json['contactCount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] as String?,
      publishedAt: json['publishedAt'] as String?,
      expiresAt: json['expiresAt'] as String?,
      toutDoitPartir: json['toutDoitPartir'] as bool? ?? false,
      originalPrice: (json['originalPrice'] as num?)?.toDouble(),
      sellerPhone: json['sellerPhone'] as String?,
      sellerWhatsapp: json['sellerWhatsapp'] as String?,
    );
  }

  String? get firstImage => (images != null && images!.isNotEmpty) ? images!.first : null;
  bool get isPending => status.toUpperCase() == 'PENDING';

  static String? _stringFromJson(dynamic v) {
    if (v == null) return null;
    if (v is String) return v;
    if (v is Map && v['name'] != null) return v['name'] as String;
    return v.toString();
  }

  static String _statusFromJson(dynamic v) {
    if (v == null) return 'PENDING';
    if (v is String) return v;
    if (v is Map && v['name'] != null) return v['name'] as String;
    return v.toString().toUpperCase();
  }
}
