import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:nasi_kerabu_kachi_pos/models/order.dart' as models;
import 'package:nasi_kerabu_kachi_pos/providers/auth_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/order_provider.dart';
import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/app_scaffold.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/pagination_bar.dart';

/// Flat view-model for one line in the History table (one order item).
class _HistoryRow {
  final String formattedOrderId;
  final String rawOrderId;
  final DateTime date;
  final String menuName;
  final String paymentMethod;
  final int qty;
  final double total;
  final bool isVoided;
  final models.Order order;

  const _HistoryRow({
    required this.formattedOrderId,
    required this.rawOrderId,
    required this.date,
    required this.menuName,
    required this.paymentMethod,
    required this.qty,
    required this.total,
    required this.isVoided,
    required this.order,
  });
}

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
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
    if (index == 2) return;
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

  List<_HistoryRow> _buildRows(List<models.Order> orders) {
    final rows = <_HistoryRow>[];
    for (final order in orders) {
      for (final item in order.items) {
        rows.add(_HistoryRow(
          formattedOrderId: order.formattedOrderNumber,
          rawOrderId: order.orderId,
          date: order.orderDate,
          menuName: item.itemName,
          paymentMethod: order.paymentMethod,
          qty: item.quantity,
          total: item.subtotal,
          isVoided: order.isVoided,
          order: order,
        ));
      }
    }
    return rows;
  }

  List<_HistoryRow> _filtered(List<_HistoryRow> rows) {
    if (_searchQuery.isEmpty) return rows;
    final q = _searchQuery.toLowerCase();
    return rows
        .where((r) => r.formattedOrderId.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _confirmDelete(
      BuildContext context, models.Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Delete Order',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        content: Text(
          'Delete order ${order.formattedOrderNumber}? This cannot be undone.',
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.navy),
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
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Delete',
                style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<OrderProvider>().deleteOrder(order.orderId);
      setState(() => _currentPage = 0);
    }
  }

  void _showOrderDetail(BuildContext context, models.Order order) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Text(
              'Order ${order.formattedOrderNumber}',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            const Spacer(),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: order.isVoided
                    ? AppColors.error.withValues(alpha: 0.1)
                    : AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                order.status,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      order.isVoided ? AppColors.error : AppColors.success,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow(
                  'Date',
                  DateFormat('dd/MM/yyyy HH:mm')
                      .format(order.orderDate)),
              _detailRow('Payment', order.paymentMethod),
              const Divider(height: 20),
              Text(
                'Items',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              ...order.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.itemName} × ${item.quantity}',
                          style:
                              GoogleFonts.inter(fontSize: 13, color: AppColors.navy),
                        ),
                      ),
                      Text(
                        'RM ${item.subtotal.toStringAsFixed(2)}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  Text(
                    order.formattedTotalPrice,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Close',
                style: GoogleFonts.inter(
                    fontSize: 14, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AppScaffold(
      currentIndex: 2,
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'History',
                          style: GoogleFonts.inter(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        Text(
                          'List of transactions with status, payment details',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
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
                            borderSide: const BorderSide(
                                color: AppColors.cardBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                                color: AppColors.cardBorder),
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
                  ],
                ),

                const SizedBox(height: 20),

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
                                      itemBuilder: (context, i) =>
                                          _buildRow(context, pageRows[i]),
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
          _headerCell('Order Id', flex: 2),
          _headerCell('Date', flex: 2),
          _headerCell('Menu Name', flex: 4),
          _headerCell('Payment Method', flex: 2),
          _headerCell('QTY', flex: 1),
          _headerCell('Total', flex: 2),
          _headerCell('Action', flex: 2, align: TextAlign.center),
        ],
      ),
    );
  }

  Widget _headerCell(String text,
      {int flex = 1, TextAlign align = TextAlign.left}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: align,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, _HistoryRow row) {
    final dateStr = DateFormat('dd/MM/yyyy').format(row.date);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          // Order ID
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
          // Date
          Expanded(
            flex: 2,
            child: Text(
              dateStr,
              style: GoogleFonts.inter(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          // Menu Name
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
          // Payment Method badge
          Expanded(
            flex: 2,
            child: _paymentBadge(row.paymentMethod, row.isVoided),
          ),
          // QTY
          Expanded(
            flex: 1,
            child: Text(
              '${row.qty}',
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppColors.textPrimary),
            ),
          ),
          // Total
          Expanded(
            flex: 2,
            child: Text(
              'RM ${row.total.toStringAsFixed(2)}',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: row.isVoided ? AppColors.error : AppColors.textPrimary,
                decoration: row.isVoided
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
              ),
            ),
          ),
          // Action
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ActionButton(
                  icon: Icons.visibility_outlined,
                  color: AppColors.navy,
                  onTap: () => _showOrderDetail(context, row.order),
                ),
                const SizedBox(width: 8),
                _ActionButton(
                  icon: Icons.delete_outline,
                  color: AppColors.error,
                  onTap: () => _confirmDelete(context, row.order),
                ),
              ],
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

// =============================================================================
// Action button
// =============================================================================

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}

