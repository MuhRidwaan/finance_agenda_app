import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/utils/formatters.dart';
import '../../main.dart' show kBorderRadius;

class ReportSummary {
  const ReportSummary({
    required this.startDate,
    required this.endDate,
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
    required this.breakdown,
    required this.transactionCount,
  });

  final String startDate;
  final String endDate;
  final double totalIncome;
  final double totalExpense;
  final double netBalance;
  final List<CategoryBreakdown> breakdown;
  final int transactionCount;

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    var rawList = json['breakdown'] as List<dynamic>? ?? [];
    return ReportSummary(
      startDate: json['start_date'] as String? ?? '',
      endDate: json['end_date'] as String? ?? '',
      totalIncome: (json['total_income'] as num?)?.toDouble() ?? 0,
      totalExpense: (json['total_expense'] as num?)?.toDouble() ?? 0,
      netBalance: (json['net_balance'] as num?)?.toDouble() ?? 0,
      breakdown: rawList.map((e) => CategoryBreakdown.fromJson(e as Map<String, dynamic>)).toList(),
      transactionCount: json['transaction_count'] as int? ?? 0,
    );
  }
}

class CategoryBreakdown {
  const CategoryBreakdown({
    required this.categoryName,
    required this.categoryType,
    required this.totalAmount,
    required this.percentage,
  });

  final String categoryName;
  final String categoryType;
  final double totalAmount;
  final double percentage;

  factory CategoryBreakdown.fromJson(Map<String, dynamic> json) {
    return CategoryBreakdown(
      categoryName: json['category_name'] as String? ?? 'Kategori',
      categoryType: json['category_type'] as String? ?? 'expense',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0,
    );
  }
}

final reportProvider = FutureProvider.family<ReportSummary, ({DateTime start, DateTime end})>((ref, arg) async {
  final dio = ref.watch(dioProvider);
  final startStr = arg.start.toString().substring(0, 10);
  final endStr = arg.end.toString().substring(0, 10);

  final response = await dio.get('/api/transactions/report', queryParameters: {
    'start_date': startStr,
    'end_date': endStr,
  });

  return ReportSummary.fromJson(response.data['data'] as Map<String, dynamic>);
});

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  bool _isExporting = false;

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  Future<void> _exportCSV() async {
    setState(() => _isExporting = true);
    try {
      final dio = ref.read(dioProvider);
      final startStr = _startDate.toString().substring(0, 10);
      final endStr = _endDate.toString().substring(0, 10);

      final response = await dio.get('/api/transactions/export',
          queryParameters: {'start_date': startStr, 'end_date': endStr},
          options: Options(responseType: ResponseType.bytes));

      if (!mounted) return;
      setState(() => _isExporting = false);

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Laporan CSV berhasil diunduh! (${response.data.length} bytes)'),
        backgroundColor: const Color(0xFF00897B),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal mengekspor laporan: $e'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(reportProvider((start: _startDate, end: _endDate)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Keuangan'),
        actions: [
          IconButton(
            icon: _isExporting ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download),
            onPressed: _isExporting ? null : _exportCSV,
            tooltip: 'Export CSV',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Filter Date Range Bar ────────────────────────────────
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBorderRadius)),
              child: ListTile(
                leading: const Icon(Icons.date_range, color: Color(0xFF00897B)),
                title: const Text('Rentang Tanggal Laporan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text('${formatTanggal(_startDate)} - ${formatTanggal(_endDate)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickDateRange,
              ),
            ),
            const SizedBox(height: 16),

            reportAsync.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
              error: (e, _) => Center(child: Text('Gagal memuat laporan: $e', style: const TextStyle(color: Colors.red))),
              data: (summary) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Summary Cards ────────────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            title: 'Pemasukan',
                            amount: summary.totalIncome,
                            color: Colors.green,
                            icon: Icons.arrow_downward,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            title: 'Pengeluaran',
                            amount: summary.totalExpense,
                            color: Colors.red,
                            icon: Icons.arrow_upward,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _StatCard(
                      title: 'Saldo Bersih (Net)',
                      amount: summary.netBalance,
                      color: summary.netBalance >= 0 ? const Color(0xFF00897B) : Colors.red,
                      icon: Icons.account_balance_wallet,
                    ),
                    const SizedBox(height: 24),

                    // ── Category Breakdown ───────────────────────────
                    Text(
                      'Breakdown Kategori (${summary.transactionCount} Transaksi)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),

                    if (summary.breakdown.isEmpty)
                      const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Tidak ada transaksi pada rentang tanggal ini.')))
                    else
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBorderRadius)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: summary.breakdown.map((item) {
                              final isIncome = item.categoryType == 'income';
                              final color = isIncome ? Colors.green : Colors.red;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(item.categoryName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Text(formatRupiah(item.totalAmount), style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: (item.percentage / 100).clamp(0.0, 1.0),
                                        minHeight: 6,
                                        backgroundColor: Colors.grey.shade200,
                                        valueColor: AlwaysStoppedAnimation<Color>(color),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text('${item.percentage.toStringAsFixed(1)}% dari total ${isIncome ? "pemasukan" : "pengeluaran"}',
                                        style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String title;
  final double amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kBorderRadius)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 2),
                  Text(formatRupiah(amount), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
