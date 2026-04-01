import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'api_service.dart';

class AnalyticsDashboard extends StatefulWidget {
  const AnalyticsDashboard({super.key});

  @override
  State<AnalyticsDashboard> createState() => _AnalyticsDashboardState();
}

class _AnalyticsDashboardState extends State<AnalyticsDashboard> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  double _totalRevenue = 0;
  int _totalOrders = 0;
  Map<String, double> _monthlyData = {};

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics() async {
    final orders = await _apiService.getFarmerSalesData();
    final stats = await _apiService.getMonthlySalesStats();

    double revenue = 0;
    if (orders != null && orders is List) {
      for (var order in orders) {
        // Assuming each order quantity is multiplied by a base price for analytics
        revenue += (order['quantity'] ?? 0) * 100; 
      }
    }

    setState(() {
      _totalOrders = (orders as List?)?.length ?? 0;
      _totalRevenue = revenue;
      _monthlyData = (stats as Map<String, double>?) ?? {};
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Decision Intelligence"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Business Overview", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  
                  // Stat Cards
                  Row(
                    children: [
                      _buildStatCard("Total Revenue", "₹${_totalRevenue.toStringAsFixed(0)}", Colors.blue, Icons.payments),
                      const SizedBox(width: 15),
                      _buildStatCard("Total Orders", "$_totalOrders", Colors.orange, Icons.shopping_cart),
                    ],
                  ),
                  
                  const SizedBox(height: 30),
                  const Text("Sales Performance (Monthly)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  
                  // Sales Chart
                  _buildLineChart(),

                  const SizedBox(height: 30),
                  _buildDecisionCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 10),
            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildLineChart() {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 1),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return const Text("Trend", style: TextStyle(fontSize: 10));
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: _getSpots(),
              isCurved: true,
              color: Colors.green,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(show: true, color: Colors.green.withValues(alpha: 0.1)),
            ),
          ],
        ),
      ),
    );
  }

  List<FlSpot> _getSpots() {
    if (_monthlyData.isEmpty) return [const FlSpot(0, 0)];
    List<FlSpot> spots = [];
    int index = 0;
    _monthlyData.forEach((key, value) {
      spots.add(FlSpot(index.toDouble(), value));
      index++;
    });
    return spots;
  }

  Widget _buildDecisionCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.green.shade700, Colors.green.shade400]),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        children: [
          Icon(Icons.lightbulb, color: Colors.yellow, size: 40),
          SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Decision Insight", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  "Based on your sales trend, consumer demand for Vegetables is increasing. Consider increasing stock for next month.",
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}