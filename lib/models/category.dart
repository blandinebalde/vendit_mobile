class Category {
  final int id;
  final String name;
  final String? description;
  final String? icon;
  final bool active;

  Category({
    required this.id,
    required this.name,
    this.description,
    this.icon,
    this.active = true,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      icon: json['icon'] as String?,
      active: json['active'] as bool? ?? true,
    );
  }
}
