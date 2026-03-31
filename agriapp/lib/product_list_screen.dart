import 'dart:convert'; 
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart'; 
import 'api_service.dart';
import 'product_model.dart';
import 'login_screen.dart';
import 'add_product_screen.dart';
import 'my_orders_screen.dart';
import 'farmer_orders_screen.dart';
import 'crop_health_screen.dart'; 
import 'report_history_screen.dart';
import 'analytics_dashboard.dart';

import 'chat_bot_screen.dart'; 

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ApiService _apiService = ApiService();

  String _searchQuery = "";
  bool _isSearching = false;
  String _selectedCategory = "All";

  final List<String> _categories = ["All", "Vegetables", "Fruits", "Grains"];

  String? userName;
  String? userRole;
  String? profileImage;
  String? userLocation; 

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return;

      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get();

      if (!doc.exists) return;
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      if (!mounted) return;
      setState(() {
        userName = data["name"];
        userRole = data["role"]; 
        profileImage = data["image"];
        userLocation = data["location"]; 
      });
    } catch (e) {
      debugPrint("Profile Load Error: $e");
    }
  }

  Future<void> _pickProfileImage() async {
    final ImagePicker picker = ImagePicker();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            const Padding(
              padding: EdgeInsets.all(15.0),
              child: Text("Update Profile Picture", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.green),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
                if (image != null) _uploadProfileImage(image);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.green),
              title: const Text('Take a Photo'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? image = await picker.pickImage(source: ImageSource.camera, imageQuality: 50);
                if (image != null) _uploadProfileImage(image);
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadProfileImage(XFile file) async {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Uploading image...")));
    bool success = await _apiService.updateUserProfileImage(file);
    if (success) {
      _loadUserProfile(); 
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile updated!"), backgroundColor: Colors.green));
    }
  }

  void _showProductDetails(Product product) {
    final String imgStr = product.productImage?.toString() ?? "";
    final bool hasValidImage = imgStr.length > 20;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        // ignore: dead_code, dead_null_aware_expression
        title: Text(product.name ?? "Product Details", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: hasValidImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.memory(base64Decode(imgStr), fit: BoxFit.cover),
                      )
                    : const Icon(Icons.image, size: 80, color: Colors.grey),
              ),
              const SizedBox(height: 15),
              Align(
                alignment: Alignment.centerLeft,
                child: Text("Description:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade700)),
              ),
              // ignore: unnecessary_null_comparison, unnecessary_non_null_assertion
              Text(product.description == null || product.description!.isEmpty 
                  ? "No description provided." 
                  // ignore: unnecessary_non_null_assertion
                  : product.description!),
              const Divider(height: 25),
              _detailRow(Icons.payments, "Price:", "₹${product.price} / ${product.unit}"),
              _detailRow(Icons.inventory_2, "Stock Left:", "${product.stockQuantity} ${product.unit}"),
              // ignore: dead_null_aware_expression
              _detailRow(Icons.category, "Category:", product.category ?? "General"),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
          if (userRole == "customer" && product.stockQuantity > 0)
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () {
                Navigator.pop(context);
                _handlePlaceOrder(product);
              },
              child: const Text("Order Now", style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 5),
          Text(value),
        ],
      ),
    );
  }

  Future<void> _handlePlaceOrder(Product product) async {
    bool success = await _apiService.placeOrder(product, 1.0); 
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? "Order Placed Successfully!" : "Order Failed"),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _deleteProduct(Product product) async {
    if (product.farmerId != _auth.currentUser?.uid) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("You can only delete your own products")));
      return;
    }

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Product"),
        content: const Text("Are you sure you want to delete this product?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm != true) return;

    bool success = await _apiService.deleteProduct(product.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? "Product Deleted" : "Delete Failed")));
  }

  Stream<QuerySnapshot> _productStream() {
    if (_selectedCategory == "All") {
      return FirebaseFirestore.instance.collection("products").snapshots();
    }
    return FirebaseFirestore.instance
        .collection("products")
        .where("category", isEqualTo: _selectedCategory)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: "Search products...",
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.white70),
                ),
                style: const TextStyle(color: Colors.white),
                onChanged: (query) => setState(() => _searchQuery = query.toLowerCase()),
              )
            : const Text("Smart Agri Marketplace"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _isSearching = !_isSearching;
              if (!_isSearching) _searchQuery = "";
            }),
          )
        ],
      ),

      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Colors.green),
              accountName: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(userName ?? "Loading..."),
                  if (userLocation != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 12.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on, size: 12, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(userLocation!, style: const TextStyle(fontSize: 10, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              accountEmail: Text("Role: ${userRole?.toUpperCase() ?? "Fetching..."}"),
              currentAccountPicture: GestureDetector(
                onTap: _pickProfileImage,
                child: Stack(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      backgroundImage: (profileImage != null && profileImage!.length > 50)
                          ? MemoryImage(base64Decode(profileImage!))
                          : const NetworkImage("https://cdn-icons-png.flaticon.com/512/149/149071.png") as ImageProvider,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                        child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text("Home"),
              onTap: () => Navigator.pop(context),
            ),
            
            // ⭐ STEP 2: NAVIGATION (const keyword removed for dynamic screen)
            ListTile(
              leading: const Icon(Icons.smart_toy, color: Colors.blue),
              title: const Text("Agri AI Chatbot"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => ChatBotScreen()));
              },
            ),

            if (userRole == "customer")
              ListTile(
                leading: const Icon(Icons.shopping_bag),
                title: const Text("My Orders"),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersScreen())),
              ),

            if (userRole == "farmer") ...[
              ListTile(
                leading: const Icon(Icons.list_alt),
                title: const Text("My Listed Products"),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FarmerOrdersScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.insights, color: Colors.purple),
                title: const Text("Decision Intelligence"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AnalyticsDashboard()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.psychology, color: Colors.green),
                title: const Text("AI Crop Doctor"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const CropHealthScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.history, color: Colors.blue),
                title: const Text("Crop Health History"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportHistoryScreen()));
                },
              ),
            ],

            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("Logout"),
              onTap: () async {
                await _auth.signOut();
                if (!mounted) return;
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
              },
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: _categories.map((cat) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                    selectedColor: Colors.green.shade200,
                  ),
                );
              }).toList(),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _productStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.green));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("No products available"));
                }

                final products = snapshot.data!.docs
                    .map((doc) => Product.fromJson({...doc.data() as Map<String, dynamic>, "id": doc.id}))
                    // ignore: dead_code, dead_null_aware_expression
                    .where((p) => (p.name ?? "").toLowerCase().contains(_searchQuery))
                    .toList();

                return ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final String listImgStr = product.productImage?.toString() ?? "";
                    final bool hasImage = listImgStr.isNotEmpty && listImgStr.length > 15;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      child: ListTile(
                        onTap: () => _showProductDetails(product), 
                        leading: CircleAvatar(
                          backgroundColor: Colors.green.shade100,
                          backgroundImage: hasImage
                              ? MemoryImage(base64Decode(listImgStr))
                              : null,
                          child: !hasImage
                              ? const Icon(Icons.eco, color: Colors.green)
                              : null,
                        ),
                        // ignore: dead_null_aware_expression, dead_code
                        title: Text(product.name ?? "Unnamed Product", style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text("₹${product.price} | Stock: ${product.stockQuantity} ${product.unit}"),
                        trailing: userRole == "customer"
                            ? const Icon(Icons.info_outline, color: Colors.green)
                            : (userRole == "farmer" && product.farmerId == _auth.currentUser?.uid)
                                ? IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _deleteProduct(product),
                                  )
                                : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: userRole == "farmer"
          ? FloatingActionButton(
              backgroundColor: Colors.green,
              child: const Icon(Icons.add, color: Colors.white),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddProductScreen()),
                );
                if (result == true) _loadUserProfile();
              },
            )
          : null,
    );
  }
}