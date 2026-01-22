class Category {
  final String id;
  final String categoryName;

  Category({
    required this.id,
    required this.categoryName,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['category_id']?.toString() ?? json['id']?.toString() ?? '',
      categoryName: json['category_name'] ?? json['categoryName'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'category_id': id,
    'category_name': categoryName,
  };
}
