import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:web/web.dart' as web;

import 'package:nasi_kerabu_kachi_pos/models/order.dart' as models;
import 'package:nasi_kerabu_kachi_pos/providers/auth_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/order_provider.dart';
import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/app_scaffold.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/pagination_bar.dart';

class _ReportRow {
  final String formattedOrderId;
  final DateTime date;
  final String menuName;
  final String paymentMethod;
  final int qty;
  final double total;
  final bool isVoided;

  const _ReportRow({
    required this.formattedOrderId,
    required this.date,
    required this.menuName,
    required this.paymentMethod,
    required this.qty,
    required this.total,
    required this.isVoided,
  });
}

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key});

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _currentPage = 0;
  static const int _pageSize = 13;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().loadOrders();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onNavigate(int index) {
    if (index == 3) return;
    const routes = {
      0: '/dashboard',
      1: '/new-order',
      2: '/order-history',
      3: '/sales-report',
      4: '/team',
      5: '/menu-management',
    };
    final route = routes[index];
    if (route != null) Navigator.of(context).pushReplacementNamed(route);
  }

  List<_ReportRow> _buildRows(List<models.Order> orders) {
    final rows = <_ReportRow>[];
    for (final order in orders) {
      for (final item in order.items) {
        rows.add(_ReportRow(
          formattedOrderId: order.formattedOrderNumber,
          date: order.orderDate,
          menuName: item.itemName,
          paymentMethod: order.paymentMethod,
          qty: item.quantity,
          total: item.subtotal,
          isVoided: order.isVoided,
        ));
      }
    }
    return rows;
  }

  List<_ReportRow> _filtered(List<_ReportRow> rows) {
    if (_searchQuery.isEmpty) return rows;
    final q = _searchQuery.toLowerCase();
    return rows
        .where((r) => r.formattedOrderId.toLowerCase().contains(q))
        .toList();
  }

  void _downloadCsv(List<_ReportRow> rows) {
    final sb = StringBuffer();
    sb.writeln('Order ID,Date,Menu Name,Payment Method,QTY,Total (RM)');
    for (final row in rows) {
      final date = DateFormat('dd/MM/yyyy').format(row.date);
      final total = row.total.toStringAsFixed(2);
      sb.writeln(
          '"${row.formattedOrderId}","$date","${row.menuName}","${row.paymentMethod}","${row.qty}","$total"');
    }

    final blob = web.Blob(
      [sb.toString().toJS].toJS,
      web.BlobPropertyBag(type: 'text/csv'),
    );
    final url = web.URL.createObjectURL(blob);
    final filename =
        'report_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';

    final a = web.document.createElement('a') as web.HTMLAnchorElement;
    a.href = url;
    a.setAttribute('download', filename);
    web.document.body!.append(a);
    a.click();
    a.remove();
    web.URL.revokeObjectURL(url);
  }

  void _downloadPdf(List<_ReportRow> rows) {
    final dateStr = DateFormat('dd/MM/yyyy').format(DateTime.now());
    final sb = StringBuffer();
    sb.write('''<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>Report $dateStr</title>
<style>
  body { font-family: Arial, sans-serif; padding: 24px; color: #1a2340; }
  h1 { font-size: 22px; margin-bottom: 4px; }
  p { font-size: 12px; color: #888; margin-top: 0; }
  table { width: 100%; border-collapse: collapse; margin-top: 16px; }
  th { background: #1a2340; color: #fff; padding: 8px 12px; text-align: left; font-size: 12px; }
  td { padding: 8px 12px; font-size: 13px; border-bottom: 1px solid #e0e0e0; }
  tr:nth-child(even) { background: #f9f9f9; }
  .footer { margin-top: 16px; font-size: 12px; color: #888; }
</style>
</head>
<body>
<h1>Sales Report</h1>
<p>Generated: $dateStr</p>
<table>
<thead>
<tr><th>Order ID</th><th>Date</th><th>Menu Name</th><th>Payment Method</th><th>QTY</th><th>Total (RM)</th></tr>
</thead>
<tbody>
''');

    for (final row in rows) {
      final date = DateFormat('dd/MM/yyyy').format(row.date);
      sb.write(
          '<tr><td>${row.formattedOrderId}</td><td>$date</td><td>${row.menuName}</td><td>${row.paymentMethod}</td><td>${row.qty}</td><td>${row.total.toStringAsFixed(2)}</td></tr>\n');
    }

    sb.write('''</tbody>
</table>
<div class="footer">Nasi Kerabu Kachi POS &mdash; $dateStr</div>
<script>window.onload = function(){ window.print(); }</script>
</body>
</html>''');

    final blob = web.Blob(
      [sb.toString().toJS].toJS,
      web.BlobPropertyBag(type: 'text/html'),
    );
    final url = web.URL.createObjectURL(blob);
    web.window.open(url, '_blank');
  }

  Future<void> _closeOrderDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Close Orders',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        content: Text(
          'Download your report before closing. All order data remains saved in Firebase.',
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel',
                style: GoogleFonts.inter(
                    fontSize: 14, color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Close Orders',
                style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.of(context).pushReplacementNamed('/new-order');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AppScaffold(
      currentIndex: 3,
      staffName: auth.currentStaff?.name ?? 'Staff',
      staffRole: auth.currentStaff?.role ?? 'Cashier',
      onNavigate: _onNavigate,
      body: Consumer<OrderProvider>(
        builder: (context, orderProv, _) {
          final allRows = _buildRows(orderProv.orders);
          final filteredRows = _filtered(allRows);
          final totalPages =
              (filteredRows.length / _pageSize).ceil().clamp(1, 9999);
          final safePage = _currentPage.clamp(0, totalPages - 1);
          final start = safePage * _pageSize;
          final end = (start + _pageSize).clamp(0, filteredRows.length);
          final pageRows = filteredRows.sublist(start, end);

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Report',
                          style: GoogleFonts.inter(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        Text(
                          'List of transactions with details on status, payment and customer information',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // Download CSV (xlsx icon shown but generates CSV)
                    OutlinedButton.icon(
                      onPressed: () => _downloadCsv(filteredRows),
                      icon: const Icon(Icons.table_chart_outlined,
                          size: 16, color: Color(0xFF1D6F42)),
                      label: Text(
                        'Download xlsx',
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1D6F42)),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF1D6F42)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Download PDF
                    OutlinedButton.icon(
                      onPressed: () => _downloadPdf(filteredRows),
                      icon: const Icon(Icons.picture_as_pdf_outlined,
                          size: 16, color: AppColors.error),
                      label: Text(
                        'Download PDF',
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.error),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Close Order
                    ElevatedButton(
                      onPressed: () => _closeOrderDialog(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(
                        'Close Order',
                        style: GoogleFonts.inter(
                            fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Search bar
                SizedBox(
                  width: 280,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) {
                      setState(() {
                        _searchQuery = v;
                        _currentPage = 0;
                      });
                    },
                    style: GoogleFonts.inter(
                        fontSize: 13, color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Search Order ID...',
                      hintStyle: GoogleFonts.inter(
                          fontSize: 13, color: AppColors.textMuted),
                      prefixIcon: const Icon(Icons.search,
                          size: 18, color: AppColors.textMuted),
                      filled: true,
                      fillColor: AppColors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: AppColors.navy, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      isDense: true,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Table
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius:
                          BorderRadius.circular(AppSizes.cardBorderRadius),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      children: [
                        _buildTableHeader(),
                        const Divider(height: 1, color: AppColors.divider),
                        Expanded(
                          child: orderProv.isLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                      color: AppColors.gold))
                              : pageRows.isEmpty
                                  ? Center(
                                      child: Text(
                                        'No records found',
                                        style: GoogleFonts.inter(
                                            fontSize: 14,
                                            color: AppColors.textMuted),
                                      ),
                                    )
                                  : ListView.separated(
                                      itemCount: pageRows.length,
                                      separatorBuilder: (_, _) =>
                                          const Divider(
                                              height: 1,
                                              color: AppColors.divider),
                                      itemBuilder: (_, i) =>
                                          _buildRow(pageRows[i]),
                                    ),
                        ),
                        const Divider(height: 1, color: AppColors.divider),
                        PaginationBar(
                          currentPage: safePage,
                          totalPages: totalPages,
                          totalRows: filteredRows.length,
                          onPageChanged: (p) =>
                              setState(() => _currentPage = p),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTableHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          _hCell('Order Id', flex: 2),
          _hCell('Date', flex: 2),
          _hCell('Menu Name', flex: 4),
          _hCell('Payment Method', flex: 2),
          _hCell('QTY', flex: 1),
          _hCell('Total', flex: 2),
        ],
      ),
    );
  }

  Widget _hCell(String text, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildRow(_ReportRow row) {
    final dateStr = DateFormat('dd/MM/yyyy').format(row.date);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              row.formattedOrderId,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(dateStr,
                style: GoogleFonts.inter(
                    fontSize: 12, color: AppColors.textSecondary)),
          ),
          Expanded(
            flex: 4,
            child: Text(
              row.menuName,
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: _paymentBadge(row.paymentMethod, row.isVoided),
          ),
          Expanded(
            flex: 1,
            child: Text('${row.qty}',
                style: GoogleFonts.inter(
                    fontSize: 13, color: AppColors.textPrimary)),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'RM ${row.total.toStringAsFixed(2)}',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: row.isVoided
                    ? AppColors.error
                    : AppColors.textPrimary,
                decoration: row.isVoided
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentBadge(String method, bool isVoided) {
    Color textColor;
    Color bgColor;
    String label;

    if (isVoided) {
      textColor = AppColors.error;
      bgColor = AppColors.error.withValues(alpha: 0.08);
      label = 'Void';
    } else if (method.toUpperCase().contains('QR')) {
      textColor = AppColors.qrBlue;
      bgColor = AppColors.qrBlue.withValues(alpha: 0.08);
      label = 'QR';
    } else {
      textColor = AppColors.success;
      bgColor = AppColors.success.withValues(alpha: 0.08);
      label = 'Cash';
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
