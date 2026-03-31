import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController(); 
  final _passwordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _isLoading = false;
  String _selectedRole = "customer"; 

  // ⭐ TRICHY SPECIFIC AREAS LIST
  final List<String> _trichyAreas = [
    "Trichy City", "Srirangam", "Lalgudi", "Manapparai", "Musiri",
    "Thuraiyur", "Thottiam", "Tiruverumbur", "Mannachanallur",
    "Pullambadi", "Uppiliapuram", "Andanallur", "Manikandam",
    "Vaiyampatti", "Marungapuri"
  ];
  
  String _selectedLocation = "Trichy City"; // Default Selection

  Future<void> _handleRegister() async {
    if (_nameController.text.isEmpty || _emailController.text.isEmpty || _phoneController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (userCredential.user != null) {
        // SAVING LOCATION TO FIRESTORE
        await _db.collection('users').doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'role': _selectedRole,
          'location': _selectedLocation, 
          'created_at': FieldValue.serverTimestamp(),
          'image': "",
        });

        if (mounted) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Account"), backgroundColor: Colors.green),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            child: Column(
              children: [
                TextField(controller: _nameController, decoration: const InputDecoration(labelText: "Full Name", border: OutlineInputBorder(), prefixIcon: Icon(Icons.person))),
                const SizedBox(height: 15),
                TextField(controller: _emailController, decoration: const InputDecoration(labelText: "Email", border: OutlineInputBorder(), prefixIcon: Icon(Icons.email))),
                const SizedBox(height: 15),
                TextField(controller: _phoneController, decoration: const InputDecoration(labelText: "Phone", border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone))),
                const SizedBox(height: 15),
                
                // ⭐ TRICHY LOCATION DROPDOWN
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(" Select Your Location (Trichy)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedLocation,
                      isExpanded: true,
                      items: _trichyAreas.map((String area) {
                        return DropdownMenuItem<String>(
                          value: area,
                          child: Text(area),
                        );
                      }).toList(),
                      onChanged: (v) => setState(() => _selectedLocation = v!),
                    ),
                  ),
                ),
                
                const SizedBox(height: 15),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(" Select Role", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                ),
                Row(
                  children: [
                    Expanded(child: RadioListTile(title: const Text("Customer", style: TextStyle(fontSize: 12)), value: "customer", groupValue: _selectedRole, onChanged: (v) => setState(() => _selectedRole = v!))),
                    Expanded(child: RadioListTile(title: const Text("Farmer", style: TextStyle(fontSize: 12)), value: "farmer", groupValue: _selectedRole, onChanged: (v) => setState(() => _selectedRole = v!))),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: _passwordController, decoration: const InputDecoration(labelText: "Password", border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)), obscureText: true),
                const SizedBox(height: 30),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, minimumSize: const Size(double.infinity, 50)),
                  onPressed: _handleRegister, 
                  child: const Text("Register Now", style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ],
            ),
          ),
      ),
    );
  }
}