class Watch {
  final String id;
  final String name;
  final String brand;
  final String type; // e.g. Analog, Smart, Chronograph
  final double price;
  final String imageUrl;
  final List<String> gallery;
  final String description;
  final Map<String, String> specifications;
  final int stock;
  final double rating;
  final int reviewCount;
  final bool isFeatured;

  Watch({
    required this.id,
    required this.name,
    required this.brand,
    required this.type,
    required this.price,
    required this.imageUrl,
    required this.gallery,
    required this.description,
    required this.specifications,
    required this.stock,
    required this.rating,
    required this.reviewCount,
    this.isFeatured = false,
  });

  bool get inStock => stock > 0;
}
