import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FarmerOrdersScreen extends StatefulWidget {
  const FarmerOrdersScreen({super.key});

  @override
  State<FarmerOrdersScreen> createState() => _FarmerOrdersScreenState();
}

class _FarmerOrdersScreenState extends State<FarmerOrdersScreen> {

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ignore: unused_element
  Stream<QuerySnapshot> _fetchOrders() {

    String? farmerId = _auth.currentUser?.uid;

    return _db
        .collection('products')
        .where('farmer_id', isEqualTo: farmerId)
        .snapshots();
  }

  Future<void> _updateStatus(String orderId, String newStatus) async {

    await _db.collection("orders").doc(orderId).update({
      "status": newStatus
    });

    if (mounted) {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Status updated to $newStatus"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {

    String? farmerId = _auth.currentUser?.uid;

    return Scaffold(

      appBar: AppBar(
        title: const Text("Incoming Orders"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),

      body: StreamBuilder<QuerySnapshot>(

        stream: _db
            .collection('orders')
            .orderBy('created_at', descending: true)
            .snapshots(),

        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator());
          }

          final orders = snapshot.data!.docs;

          if (orders.isEmpty) {
            return const Center(
              child: Text("No incoming orders"),
            );
          }

          return ListView.builder(

            padding: const EdgeInsets.all(10),

            itemCount: orders.length,

            itemBuilder: (context, index) {

              final order = orders[index];
              final data = order.data() as Map<String, dynamic>;

              final productId = data["product_id"];
              final quantity = data["quantity"];
              final status = data["status"] ?? "Pending";

              return FutureBuilder<DocumentSnapshot>(

                future: _db.collection("products").doc(productId).get(),

                builder: (context, productSnap) {

                  if (!productSnap.hasData) {
                    return const SizedBox();
                  }

                  final product =
                      productSnap.data!.data() as Map<String, dynamic>;

                  if (product["farmer_id"] != farmerId) {
                    return const SizedBox();
                  }

                  String name = product["name"];
                  double price = (product["price"] ?? 0).toDouble();
                  String unit = product["unit"] ?? "kg";

                  double total = price * quantity;

                  return Card(

                    margin:
                        const EdgeInsets.symmetric(vertical: 6),

                    child: Padding(
                      padding: const EdgeInsets.all(14),

                      child: Column(

                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [

                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,

                            children: [

                              Text(
                                "Order #${order.id.substring(0, 6)}",
                                style: const TextStyle(
                                    fontWeight:
                                        FontWeight.bold),
                              ),

                              _statusChip(status),
                            ],
                          ),

                          const Divider(),

                          Text(
                            name,
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight:
                                    FontWeight.bold),
                          ),

                          const SizedBox(height: 5),

                          Text("Quantity: $quantity $unit"),

                          Text(
                            "Earnings: ₹$total",
                            style: const TextStyle(
                                color: Colors.green,
                                fontWeight:
                                    FontWeight.bold),
                          ),

                          const SizedBox(height: 10),

                          PopupMenuButton<String>(

                            onSelected: (value) =>
                                _updateStatus(order.id, value),

                            itemBuilder: (context) => const [

                              PopupMenuItem(
                                value: "Pending",
                                child: Text("Pending"),
                              ),

                              PopupMenuItem(
                                value: "Shipped",
                                child: Text("Shipped"),
                              ),

                              PopupMenuItem(
                                value: "Delivered",
                                child: Text("Delivered"),
                              ),

                              PopupMenuItem(
                                value: "Cancelled",
                                child: Text("Cancelled"),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _statusChip(String status) {

    Color color;

    switch (status) {

      case "Shipped":
        color = Colors.blue;
        break;

      case "Delivered":
        color = Colors.green;
        break;

      case "Cancelled":
        color = Colors.red;
        break;

      default:
        color = Colors.orange;
    }

    return Container(

      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),

      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}