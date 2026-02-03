/// Type de publication (tarif) pour créer une annonce.
class Tarif {
  final int id;
  final String typeName;
  final double price;
  final int? durationDays;
  final bool active;

  Tarif({
    required this.id,
    required this.typeName,
    required this.price,
    this.durationDays,
    this.active = true,
  });

  factory Tarif.fromJson(Map<String, dynamic> json) {
    return Tarif(
      id: (json['id'] as num).toInt(),
      typeName: json['typeName'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      durationDays: (json['durationDays'] as num?)?.toInt(),
      active: json['active'] as bool? ?? true,
    );
  }
}
