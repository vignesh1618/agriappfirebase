import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart'; 

class ReportHistoryScreen extends StatefulWidget {
  const ReportHistoryScreen({super.key});

  @override
  State<ReportHistoryScreen> createState() => _ReportHistoryScreenState();
}

class _ReportHistoryScreenState extends State<ReportHistoryScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Crop Health History"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('crop_reports')
            .where('farmer_id', isEqualTo: _auth.currentUser?.uid)
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.green));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 80, color: Colors.grey),
                  SizedBox(height: 10),
                  Text("No reports found yet.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final reports = snapshot.data!.docs;

          return ListView.builder(
            itemCount: reports.length,
            padding: const EdgeInsets.all(10),
            itemBuilder: (context, index) {
              final data = reports[index].data() as Map<String, dynamic>;
              
              DateTime? date;
              if (data['timestamp'] != null) {
                date = (data['timestamp'] as Timestamp).toDate();
              }
              String formattedDate = date != null 
                  ? DateFormat('dd MMM yyyy, hh:mm a').format(date) 
                  : "Unknown Date";

              String severity = data['severity']?.toString() ?? "Low";
              Color statusColor = severity.contains("High") ? Colors.red : (severity.contains("Medium") ? Colors.orange : Colors.green);

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: statusColor.withOpacity(0.5), width: 1),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: statusColor.withOpacity(0.1),
                    child: Icon(Icons.eco, color: statusColor),
                  ),
                  title: Text(data['disease'] ?? "Unknown Disease", style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Severity: $severity", style: TextStyle(color: statusColor, fontWeight: FontWeight.w500)),
                      Text(formattedDate, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    _showReportDetail(context, data);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showReportDetail(BuildContext context, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data['disease'], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
              const Divider(),
              Text("Risk Score: ${data['risk_score']}%"),
              const SizedBox(height: 10),
              const Text("AI Recommendation:", style: TextStyle(fontWeight: FontWeight.bold)),
              Text(data['recommendation']),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}