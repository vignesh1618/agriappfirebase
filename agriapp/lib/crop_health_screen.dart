import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'api_service.dart';

class CropHealthScreen extends StatefulWidget {
  const CropHealthScreen({super.key});

  @override
  State<CropHealthScreen> createState() => _CropHealthScreenState();
}

class _CropHealthScreenState extends State<CropHealthScreen> {
  Uint8List? _webImage; 
  XFile? _pickedFile;   
  bool _isAnalyzing = false;
  Map<String, dynamic>? _analysisResult;

  final ImagePicker _picker = ImagePicker();
  final ApiService _apiService = ApiService();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(source: source, imageQuality: 70);
      if (photo != null) {
        var f = await photo.readAsBytes();
        setState(() {
          _webImage = f;
          _pickedFile = photo;
          _analysisResult = null; 
        });
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  Future<void> _analyzeCrop() async {
    if (_pickedFile == null) return;

    setState(() {
      _isAnalyzing = true;
      _analysisResult = null;
    });

    final result = await _apiService.analyzeCropHealthByXFile(_pickedFile!);

    if (!mounted) return;

    setState(() {
      _isAnalyzing = false;
      if (result != null) {
        _analysisResult = result;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("AI Diagnosis Failed. Try a clearer photo."),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("AI Crop Doctor"), 
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildImagePickerArea(),
            const SizedBox(height: 20),
            _buildActionButtons(),
            const SizedBox(height: 20),
            if (_webImage != null) _buildStartButton(),
            if (_isAnalyzing) _buildAnalyzingState(),
            if (_analysisResult != null) _buildResultCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePickerArea() {
    return Container(
      width: double.infinity,
      height: 250,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.shade100, width: 2),
      ),
      child: _webImage != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.memory(_webImage!, fit: BoxFit.cover),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_a_photo_outlined, size: 60, color: Colors.green.shade200),
                const SizedBox(height: 10),
                Text("Select a leaf to scan", style: TextStyle(color: Colors.green.shade300, fontWeight: FontWeight.w500)),
              ],
            ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _actionBtn(Icons.camera_alt, "Camera", Colors.green, () => _pickImage(ImageSource.camera)),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: _actionBtn(Icons.photo_library, "Gallery", Colors.orange, () => _pickImage(ImageSource.gallery)),
        ),
      ],
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }

  Widget _buildStartButton() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isAnalyzing ? null : _analyzeCrop,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue.shade700,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Text("Start AI Diagnosis", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildAnalyzingState() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: const [
          CircularProgressIndicator(strokeWidth: 3),
          SizedBox(width: 20),
          Text("AI is analyzing the leaf...", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final disease = _analysisResult?['disease']?.toString() ?? "Unknown";
    final risk = _analysisResult?['risk_score']?.toString() ?? "0";
    final severity = _analysisResult?['severity']?.toString() ?? "Low";
    final recommendation = _analysisResult?['recommendation']?.toString() ?? "Please consult an expert.";

    Color statusColor = severity.contains("High") ? Colors.red : (severity.contains("Medium") ? Colors.orange : Colors.green);

    return Card(
      margin: const EdgeInsets.only(top: 10),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: statusColor, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics_outlined, color: statusColor),
                const SizedBox(width: 10),
                Text("Scan Results", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: statusColor)),
              ],
            ),
            const Divider(height: 25),
            _resultRow(Icons.bug_report, "Detected", disease),
            _resultRow(Icons.assessment, "Confidence", "$risk%"),
            _resultRow(Icons.warning, "Severity", severity),
            const SizedBox(height: 15),
            const Text("Recommendation:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
            const SizedBox(height: 8),
            Text(recommendation, style: const TextStyle(fontSize: 14, height: 1.4)),
          ],
        ),
      ),
    );
  }

  Widget _resultRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}