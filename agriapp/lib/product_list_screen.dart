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

  // ⭐ FIXED ERROR PLACE: logic for Farmer Quick View Card (Popup)
  void _showFarmerQuickView(Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
        content: SizedBox(
          width: 400, // Provides finite width constraint to fix error
          child: SingleChildScrollView( // Provides finite height boundary
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (product.productImage != null && product.productImage!.length > 20)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.memory(
                      base64Decode(product.productImage!), 
                      fit: BoxFit.cover, 
                      height: 150, 
                      width: double.infinity
                    ),
                  ),
                const SizedBox(height: 12),
                Text(product.description ?? "No description provided.", style: const TextStyle(fontSize: 14)),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Price: ₹${product.price}", style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text("Stock: ${product.stockQuantity}", style: const TextStyle(color: Colors.blueGrey)),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
        ],
      ),
    );
  }

  Future<void> _deleteProduct(Product product) async {
    if (product.farmerId != _auth.currentUser?.uid) return;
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
    if (confirm == true) {
      await _apiService.deleteProduct(product.id);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Product Deleted")));
    }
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
                decoration: const InputDecoration(hintText: "Search products...", border: InputBorder.none, hintStyle: TextStyle(color: Colors.white70)),
                style: const TextStyle(color: Colors.white),
                onChanged: (query) => setState(() => _searchQuery = query.toLowerCase()),
              )
            : const Text("Smart Agri Marketplace"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () => setState(() { _isSearching = !_isSearching; if (!_isSearching) _searchQuery = ""; }),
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                      child: Text(userLocation!, style: const TextStyle(fontSize: 10, color: Colors.white)),
                    ),
                ],
              ),
              accountEmail: Text("Role: ${userRole?.toUpperCase() ?? "Fetching..."}"),
              currentAccountPicture: GestureDetector(
                onTap: _pickProfileImage,
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  backgroundImage: (profileImage != null && profileImage!.length > 50)
                      ? MemoryImage(base64Decode(profileImage!))
                      : const NetworkImage("https://cdn-icons-png.flaticon.com/512/149/149071.png") as ImageProvider,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text("Home"),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.smart_toy, color: Colors.blue),
              title: const Text("Agri AI Chatbot"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatBotScreen()));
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
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.green));
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No products available"));
                final products = snapshot.data!.docs
                    .map((doc) => Product.fromJson({...doc.data() as Map<String, dynamic>, "id": doc.id}))
                    .where((p) => (p.name ?? "").toLowerCase().contains(_searchQuery))
                    .toList();
                return GridView.builder(
                  padding: const EdgeInsets.all(10),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final String listImgStr = product.productImage?.toString() ?? "";
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 4,
                      child: InkWell(
                        onTap: () {
                          if (userRole == "farmer") {
                            _showFarmerQuickView(product);
                          } else {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product, userRole: userRole)));
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                                ),
                                child: listImgStr.length > 20
                                    ? ClipRRect(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                                        child: Image.memory(base64Decode(listImgStr), fit: BoxFit.cover),
                                      )
                                    : const Icon(Icons.eco, color: Colors.green, size: 50),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(product.name ?? "Unnamed", style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Text("₹${product.price}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text("Stock: ${product.stockQuantity}", style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                      if (userRole == "farmer" && product.farmerId == _auth.currentUser?.uid)
                                        GestureDetector(onTap: () => _deleteProduct(product), child: const Icon(Icons.delete, color: Colors.red, size: 18)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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
                final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
                if (result == true) _loadUserProfile();
              },
            )
          : null,
    );
  }
}

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final String? userRole;
  const ProductDetailScreen({super.key, required this.product, this.userRole});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  double selectedQty = 1.0;
  final ApiService _apiService = ApiService();

  @override
  Widget build(BuildContext context) {
    double maxStock = widget.product.stockQuantity.toDouble();

    return Scaffold(
      appBar: AppBar(title: Text(widget.product.name), backgroundColor: Colors.green, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(15)),
              child: (widget.product.productImage != null && widget.product.productImage!.length > 20)
                  ? ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.memory(base64Decode(widget.product.productImage!), fit: BoxFit.cover))
                  : const Icon(Icons.image, size: 100, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            Text(widget.product.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            Text("₹${widget.product.price} per ${widget.product.unit}", style: const TextStyle(fontSize: 22, color: Colors.green, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            const Text("Description", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(widget.product.description ?? "No description available."),
            const Divider(height: 40),
            const Text("Select Quantity", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(icon: const Icon(Icons.remove_circle, size: 35, color: Colors.red), onPressed: () { if (selectedQty > 1) setState(() => selectedQty--); }),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text(selectedQty.toInt().toString(), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
                IconButton(icon: const Icon(Icons.add_circle, size: 35, color: Colors.green), onPressed: () { if (selectedQty < maxStock) setState(() => selectedQty++); }),
              ],
            ),
            Slider(
              value: selectedQty,
              min: 1.0,
              max: maxStock > 1 ? maxStock : 1.1,
              divisions: maxStock > 0 ? maxStock.toInt() : 1,
              activeColor: Colors.green,
              onChanged: (v) => setState(() => selectedQty = v),
            ),
            const SizedBox(height: 10),
            Center(child: Text("Total Price: ₹${(widget.product.price * selectedQty).toStringAsFixed(2)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green))),
            const SizedBox(height: 30),
            if (widget.userRole == "customer" && maxStock > 0)
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () async {
                    bool success = await _apiService.placeOrder(widget.product, selectedQty);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? "Order Placed Successfully!" : "Order Failed"), backgroundColor: success ? Colors.green : Colors.red));
                      if (success) Navigator.pop(context);
                    }
                  },
                  child: const Text("ORDER NOW", style: TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            if (maxStock <= 0) const Center(child: Text("OUT OF STOCK", style: TextStyle(color: Colors.red, fontSize: 22, fontWeight: FontWeight.bold))),
          ],
        ),
      ),
    );
  }
}