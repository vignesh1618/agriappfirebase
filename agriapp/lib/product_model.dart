class Product {
  final String id;
  final String name;
  final double price;
  final String category;
  final String farmerId;
  final double stockQuantity;
  final String unit;
  final String description; 
  final String? productImage; 
  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.farmerId,
    required this.stockQuantity,
    required this.unit,
    required this.description,
    this.productImage,
  });

  // 🔹 Convert Firestore JSON → Product Object
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      // Firestore document ID
      id: json['id']?.toString() ?? "",
      
      name: json['name']?.toString() ?? "Unknown",
      
      // Safety calculation for numbers
      price: (json['price'] ?? 0).toDouble(),
      
      category: json['category']?.toString() ?? "General",
      
      farmerId: json['farmer_id']?.toString() ?? "",
      
      stockQuantity: (json['stock'] ?? 0).toDouble(),
      
      unit: json['unit']?.toString() ?? "kg",
      
      description: json['description']?.toString() ?? "No description",
      
      productImage: json['product_image']?.toString() ?? "",
    );
  }

  Null get farmerName => null;

  // 🔹 Convert Product Object → JSON (Firestore save)
  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "price": price,
      "category": category,
      "farmer_id": farmerId,
      "stock": stockQuantity,
      "unit": unit,
      "description": description,
      "product_image": productImage,
    };
  }
}