class MealCategory {
  final String id;
  final String name;
  final String thumbnail;
  final String description;

  const MealCategory({
    required this.id,
    required this.name,
    required this.thumbnail,
    this.description = '',
  });

  factory MealCategory.fromJson(Map<String, dynamic> json) {
    return MealCategory(
      id: (json['idCategory'] ?? json['id'] ?? '').toString(),
      name: (json['strCategory'] ?? json['name'] ?? '').toString().trim(),
      thumbnail:
          (json['strCategoryThumb'] ?? json['thumbnail'] ?? '').toString().trim(),
      description:
          (json['strCategoryDescription'] ?? json['description'] ?? '')
              .toString()
              .trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'thumbnail': thumbnail,
      'description': description,
    };
  }
}
