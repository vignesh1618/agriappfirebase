import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'dart:convert'; 
import 'product_model.dart'; 

class ApiService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<bool> updateUserProfileImage(XFile imageFile) async {
    try {
      String? uid = _auth.currentUser?.uid;
      if (uid == null) return false;
      final Uint8List bytes = await imageFile.readAsBytes();
      String base64Image = base64Encode(bytes);
      await _db.collection('users').doc(uid).update({
        "image": base64Image,
      });
      return true;
    } catch (e) {
      print("Profile Image Update Error: $e");
      return false;
    }
  }

  Future<String> getAiResponse(String message, List<Content> chatHistory) async {
    try {
      final model = GenerativeModel(
        model: 'gemini-3-flash-preview', 
        apiKey: 'AIzaSyD2J5JPidgkes75-aexXHigkLBs02l18WE', 
      );
      final chat = model.startChat(history: chatHistory);
      final prompt = "Role: Agri Expert. Query: $message. Instruction: Answer only Agri-Marketing/Pricing related topics professionally.";
      final response = await chat.sendMessage(Content.text(prompt));
      return response.text ?? "I couldn't process that.";
    } catch (e) {
      print("Gemini Chat Error: $e");
      return "AI Service is busy. Try again.";
    }
  }

  Future<void> saveChatMessage(String role, String msg) async {
    String? uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).collection('ai_chats').add({
      'role': role, 
      'message': msg,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<bool> addProduct({
    required String name,
    required double price,
    required String category,
    required String description,
    required String unit,
    required double stock,
    XFile? imageFile,
  }) async {
    try {
      String? base64Image;
      if (imageFile != null) {
        final Uint8List bytes = await imageFile.readAsBytes();
        base64Image = base64Encode(bytes);
      }
      await _db.collection('products').add({
        "name": name,
        "price": price,
        "category": category,
        "description": description,
        "unit": unit,
        "stock": stock,
        "product_image": base64Image,
        "farmer_id": _auth.currentUser?.uid,
        "created_at": FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> placeOrder(Product product, double qty) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) return false;
      String uid = user.uid;

      DocumentReference productRef = _db.collection("products").doc(product.id);
      DocumentSnapshot productSnap = await productRef.get();
      if (!productSnap.exists) return false;

      Map<String, dynamic> productData = productSnap.data() as Map<String, dynamic>;
      double currentStock = (productData["stock"] ?? 0).toDouble();

      if (currentStock < qty) return false;

      await _db.collection('orders').add({
        'customer_id': uid,
        'product_id': product.id,
        'product_name': product.name,      
        'price': product.price,            
        'product_image': product.productImage, 
        'farmer_id': product.farmerId,
        'quantity': qty,
        'total_amount': product.price * qty,
        'status': 'Pending',
        'created_at': FieldValue.serverTimestamp(),
      });

      await productRef.update({"stock": FieldValue.increment(-qty)});
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getFarmerSalesData() async {
    try {
      String uid = _auth.currentUser?.uid ?? "";
      QuerySnapshot snapshot = await _db
          .collection('orders')
          .where('farmer_id', isEqualTo: uid)
          .orderBy('created_at', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, double>> getMonthlySalesStats() async {
    List<Map<String, dynamic>> orders = await getFarmerSalesData();
    Map<String, double> monthlyStats = {};
    for (var order in orders) {
      if (order['created_at'] != null) {
        DateTime date = (order['created_at'] as Timestamp).toDate();
        String month = "${date.year}-${date.month.toString().padLeft(2, '0')}";
        double qty = (order['quantity'] ?? 0).toDouble();
        monthlyStats[month] = (monthlyStats[month] ?? 0) + qty;
      }
    }
    return monthlyStats;
  }

  // --- 🌟 GEMINI AI: CROP HEALTH MODULE (FIXED FOR CROPHEALTH.DART) ---
  Future<Map<String, dynamic>?> analyzeCropHealthByXFile(XFile pickedFile) async {
    try {
      final model = GenerativeModel(model: 'gemini-3-flash-preview', apiKey: 'AIzaSyCHhuFnNkJB5b9q1Ti5aS0M8_xIYe565zk');
      final Uint8List imageBytes = await pickedFile.readAsBytes();
      
      // ⭐ LOGIC: Strong Instruction to avoid N/A
      final prompt = TextPart(
        "Analyze this plant leaf image. Provide details strictly in this format: "
        "Disease Name: [Name of the disease or Healthy], "
        "Risk Score: [Number between 0-100], "
        "Severity: [Low, Medium, or High], "
        "Recommendation: [Short farming advice]"
      );

      final content = [Content.multi([prompt, DataPart('image/jpeg', imageBytes)])];
      final response = await model.generateContent(content);
      final text = response.text;

      if (text == null || text.isEmpty) return null;

      Map<String, dynamic> analysis = {
        "disease": _extractValue(text, "Disease Name:"),
        "risk_score": _extractValue(text, "Risk Score:"),
        "severity": _extractValue(text, "Severity:"),
        "recommendation": _extractValue(text, "Recommendation:"),
      };

      await saveCropReport(analysis);
      return analysis;
    } catch (e) {
      print("Crop Analysis Error: $e");
      return null;
    }
  }

  Future<void> saveCropReport(Map<String, dynamic> reportData) async {
    try {
      String? uid = _auth.currentUser?.uid;
      if (uid == null) return;
      await _db.collection('crop_reports').add({
        ...reportData,
        'farmer_id': uid,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) { print("Firestore Save Error: $e"); }
  }

  String _extractValue(String text, String key) {
    if (!text.contains(key)) return "N/A";
    try {
      final startIndex = text.indexOf(key) + key.length;
      String remainingText = text.substring(startIndex);
      final endIndex = remainingText.indexOf('\n');
      String result = endIndex == -1 ? remainingText.trim() : remainingText.substring(0, endIndex).trim();
      
      result = result.replaceAll(RegExp(r'[\*\[\]]'), '').trim();
      
      return result.isEmpty ? "N/A" : result;
    } catch (e) {
      return "N/A";
    }
  }

  Future<bool> register(String name, String email, String phone, String password, String role, String location) async {
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      await _db.collection('users').doc(userCredential.user!.uid).set({
        'name': name, 'email': email, 'phone': phone, 'role': role, 'location': location, 'uid': userCredential.user!.uid, 'image': "",
      });
      return true;
    } catch (e) { return false; }
  }

  Future<bool> deleteProduct(String id) async {
    try {
      await _db.collection('products').doc(id).delete();
      return true;
    } catch (e) { return false; }
  }

  Future<Object?> getCurrentWeather(String s) async {}
}