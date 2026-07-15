import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:nasi_kerabu_kachi_pos/providers/auth_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/menu_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/order_provider.dart';
import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/app_scaffold.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/web_network_image.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedDayIndex = DateTime.now().weekday - 1; // 0=Mon … 6=Sun
  String _selectedCategory = 'All';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final op = context.read<OrderProvider>();
      op.loadTodayOrders();
      op.loadTopItems(DateTime.now(), 10);
      op.loadDailySales(7);
      context.read<MenuProvider>().loadMenuItems();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onNavigate(int index) {
    const routes = {
      1: '/new-order',
      2: '/order-history',
      3: '/sales-report',
      4: '/team',
      5: '/menu-management',
    };
    final route = routes[index];
    if (route != null) Navigator.of(context).pushReplacementNamed(route);
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AppScaffold(
      currentIndex: 0,
      staffName: auth.currentStaff?.name ?? 'Staff',
      staffRole: auth.currentStaff?.role ?? 'Cashier',
      onNavigate: _onNavigate,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 20),
            _buildStatCards(),
            const SizedBox(height: 20),
            SizedBox(
              height: 460,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 3, child: _buildReportAnalytics()),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: _buildFavoriteProducts()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Stat cards
  // ---------------------------------------------------------------------------

  Widget _buildStatCards() {
    return Consumer<OrderProvider>(
      builder: (context, op, _) {
        final totalSales = op.todayTotalSales;
        final orderCount = op.todayOrderCount;
        final avgOrder = op.averageOrderValue;

        // Total items sold today
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        var totalItems = 0;
        for (final order in op.orders) {
          final d = DateTime(
              order.orderDate.year, order.orderDate.month, order.orderDate.day);
          if (d.isAtSameMomentAs(today) && order.isDone) {
            totalItems +=
                order.items.fold(0, (s, i) => s + i.quantity);
          }
        }

        return Row(
          children: [
            Expanded(
              child: _statCard(
                label: 'Total Sales',
                value: 'RM ${totalSales.toStringAsFixed(2)}',
                unit: '',
                delta: avgOrder > 0
                    ? '+RM ${avgOrder.toStringAsFixed(2)}'
                    : 'RM 0.00',
                deltaDetail:
                    orderCount > 0 ? '$orderCount orders' : 'No sales',
                positive: true,
                icon: Icons.attach_money_rounded,
                iconColor: const Color(0xFF3B82F6),
                onTap: () {},
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _statCard(
                label: 'Total Product Sales',
                value: '$totalItems',
                unit: 'Items',
                delta: '+$totalItems',
                deltaDetail: 'today',
                positive: true,
                icon: Icons.shopping_bag_rounded,
                iconColor: const Color(0xFF10B981),
                onTap: () =>
                    Navigator.of(context).pushReplacementNamed('/sales-report'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _statCard(
                label: 'Total Orders',
                value: '$orderCount',
                unit: 'Orders',
                delta: '+$orderCount',
                deltaDetail: op.todayVoidedCount > 0
                    ? '${op.todayVoidedCount} voided'
                    : 'All completed',
                positive: op.todayVoidedCount == 0,
                icon: Icons.receipt_long_rounded,
                iconColor: const Color(0xFFF59E0B),
                onTap: () => Navigator.of(context)
                    .pushReplacementNamed('/order-history'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _statCard(
                label: 'Net Profit',
                value: 'RM ${(totalSales * 0.9).toStringAsFixed(2)}',
                unit: '',
                delta: avgOrder > 0
                    ? '+RM ${(avgOrder * 0.9).toStringAsFixed(2)}'
                    : 'RM 0.00',
                deltaDetail: '+12%',
                positive: true,
                icon: Icons.show_chart_rounded,
                iconColor: const Color(0xFF06B6D4),
                onTap: () =>
                    Navigator.of(context).pushReplacementNamed('/sales-report'),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required String unit,
    required String delta,
    required String deltaDetail,
    required bool positive,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    const green = Color(0xFF10B981);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppSizes.cardBorderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_outward_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1,
                  ),
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    unit,
                    style: GoogleFonts.inter(
                        fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                delta,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: positive ? green : AppColors.error,
                ),
              ),
              const Spacer(),
              Icon(
                positive
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 12,
                color: positive ? green : AppColors.error,
              ),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  deltaDetail,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: positive ? green : AppColors.error,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Report Analytics panel
  // ---------------------------------------------------------------------------

  Widget _buildReportAnalytics() {
    return Consumer2<OrderProvider, MenuProvider>(
      builder: (context, op, mp, _) {
        // Build Mon-Sun sales for current week from dailySales
        final now = DateTime.now();
        final monday =
            DateTime(now.year, now.month, now.day - (now.weekday - 1));
        final weekSales = List.filled(7, 0.0);
        for (final entry in op.dailySales) {
          final date = entry['date'] as DateTime;
          final total = (entry['total'] as num).toDouble();
          final diff = date
              .difference(
                  DateTime(monday.year, monday.month, monday.day))
              .inDays;
          if (diff >= 0 && diff < 7) weekSales[diff] = total;
        }

        final weekTotal = weekSales.fold(0.0, (s, v) => s + v);
        final todayTotal = op.todayTotalSales;
        final growthPct =
            weekTotal > 0 ? (todayTotal / weekTotal * 100) : 0.0;
        final maxVal = weekSales.fold(0.0, math.max);
        final avgVal = weekTotal / 7;

        // Category chips from menu
        final categories = <String>['All'];
        for (final m in mp.allMenuItems) {
          if (!categories.contains(m.category)) categories.add(m.category);
        }

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppSizes.cardBorderRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.show_chart_rounded,
                        color: Color(0xFF3B82F6), size: 18),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Report Analytics',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () => Navigator.of(context)
                        .pushReplacementNamed('/sales-report'),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_outward_rounded,
                          size: 16, color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF3B82F6)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Weekly',
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              color: const Color(0xFF3B82F6),
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.keyboard_arrow_down_rounded,
                            size: 16, color: Color(0xFF3B82F6)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Category chips ──
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final cat = categories[i];
                    final isActive = cat == _selectedCategory;
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _selectedCategory = cat),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.navy
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isActive
                                ? AppColors.navy
                                : AppColors.divider,
                          ),
                        ),
                        child: Text(
                          cat,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isActive
                                ? AppColors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // ── Bar chart ──
              Expanded(
                child: _WeeklyBarChart(
                  weekSales: weekSales,
                  maxVal: maxVal,
                  avgVal: avgVal,
                  selectedDayIndex: _selectedDayIndex,
                  onDaySelected: (i) =>
                      setState(() => _selectedDayIndex = i),
                ),
              ),
              const SizedBox(height: 12),

              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: 12),

              // ── Bottom stats ──
              Row(
                children: [
                  Expanded(
                      child: _bottomStat(
                          'Amount',
                          'RM ${weekTotal.toStringAsFixed(2)}')),
                  Container(
                      width: 1,
                      height: 36,
                      color: AppColors.divider,
                      margin: const EdgeInsets.symmetric(horizontal: 12)),
                  Expanded(
                      child: _bottomStat(
                          'Growth',
                          '+RM ${todayTotal.toStringAsFixed(2)}')),
                  Container(
                      width: 1,
                      height: 36,
                      color: AppColors.divider,
                      margin: const EdgeInsets.symmetric(horizontal: 12)),
                  Expanded(
                      child: _bottomStat('Growth Percentage',
                          '${growthPct.toStringAsFixed(2)}%')),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bottomStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 10, color: AppColors.textMuted)),
        const SizedBox(height: 4),
        Text(value,
            style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Favorite Products panel
  // ---------------------------------------------------------------------------

  Widget _buildFavoriteProducts() {
    return Consumer2<OrderProvider, MenuProvider>(
      builder: (context, op, mp, _) {
        final menuItems = mp.allMenuItems;

        // Enrich top items with image + category from menu
        final enriched = op.topItems.map((item) {
          final name = item['item_name'] as String? ?? '';
          final count = item['total_quantity'] as int? ?? 0;
          final menu =
              menuItems.where((m) => m.itemName == name).firstOrNull;
          return {
            'name': name,
            'count': count,
            'category': menu?.category ?? '',
            'imageUrl': menu?.imageUrl ?? '',
          };
        }).toList();

        // Filter by selected category
        final filtered = _selectedCategory == 'All'
            ? enriched
            : enriched
                .where((e) => e['category'] == _selectedCategory)
                .toList();

        // Filter by search
        final search = _searchController.text.toLowerCase();
        final displayed = search.isEmpty
            ? filtered
            : filtered
                .where((e) =>
                    (e['name'] as String).toLowerCase().contains(search))
                .toList();

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppSizes.cardBorderRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF8E1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.star_rounded,
                        color: Color(0xFFF59E0B), size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Favorite Product',
                    style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                  const Spacer(),
                  // Search
                  SizedBox(
                    width: 120,
                    height: 34,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      style: GoogleFonts.inter(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'Search',
                        hintStyle: GoogleFonts.inter(
                            fontSize: 12, color: AppColors.textMuted),
                        prefixIcon: const Icon(Icons.search,
                            size: 16, color: AppColors.textMuted),
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Column headers ──
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Product Name',
                      style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.3),
                    ),
                  ),
                  Text(
                    'Total Orders',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.3),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 1, color: AppColors.divider),

              // ── List ──
              Expanded(
                child: displayed.isEmpty
                    ? Center(
                        child: Text(
                          'No data for today',
                          style: GoogleFonts.inter(
                              fontSize: 13, color: AppColors.textMuted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: displayed.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.divider),
                        itemBuilder: (_, i) {
                          final item = displayed[i];
                          return _favoriteRow(
                            item['name'] as String,
                            item['category'] as String,
                            item['count'] as int,
                            item['imageUrl'] as String,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _favoriteRow(
      String name, String category, int count, String imageUrl) {
    final catColor = _categoryColor(category);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 42,
              height: 42,
              child: imageUrl.isNotEmpty
                  ? WebNetworkImage(
                      key: ValueKey(imageUrl),
                      url: imageUrl,
                      fit: BoxFit.cover)
                  : Container(
                      color: AppColors.background,
                      child: const Icon(Icons.fastfood_rounded,
                          size: 20, color: AppColors.textMuted),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (category.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      category,
                      style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: catColor),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            '$count Times',
            style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'nasi':
        return const Color(0xFF3B82F6);
      case 'lauk':
        return const Color(0xFF10B981);
      case 'minuman':
        return const Color(0xFF8B5CF6);
      case 'dessert':
      case 'pencuci mulut':
        return const Color(0xFFEC4899);
      default:
        return AppColors.gold;
    }
  }
}

// =============================================================================
// Weekly Bar Chart
// =============================================================================

class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({
    required this.weekSales,
    required this.maxVal,
    required this.avgVal,
    required this.selectedDayIndex,
    required this.onDaySelected,
  });

  final List<double> weekSales;
  final double maxVal;
  final double avgVal;
  final int selectedDayIndex;
  final ValueChanged<int> onDaySelected;

  @override
  Widget build(BuildContext context) {
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const chartHeight = 160.0;
    const barWidth = 26.0;

    final yLabels = _yAxisLabels(maxVal);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Y-axis
        SizedBox(
          width: 40,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: yLabels
                .map((label) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(label,
                          style: GoogleFonts.inter(
                              fontSize: 9, color: AppColors.textMuted)),
                    ))
                .toList(),
          ),
        ),

        // Chart
        Expanded(
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Avg dotted line
                  if (maxVal > 0 && avgVal > 0)
                    Positioned(
                      bottom: 28 +
                          math.min(1.0, avgVal / maxVal) * chartHeight,
                      left: 0,
                      right: 0,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.navy,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Avg RM ${avgVal.toStringAsFixed(0)}',
                              style: GoogleFonts.inter(
                                  fontSize: 8,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                          Expanded(
                            child: CustomPaint(
                              painter: _DottedLinePainter(),
                              child: const SizedBox(height: 1),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Bars
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(7, (i) {
                        final isSelected = i == selectedDayIndex;
                        final ratio = maxVal > 0
                            ? weekSales[i] / maxVal
                            : 0.0;
                        final barH =
                            math.max(8.0, ratio * chartHeight);

                        return GestureDetector(
                          onTap: () => onDaySelected(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isSelected && weekSales[i] > 0)
                                Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 2),
                                    decoration: BoxDecoration(
                                      color:
                                          const Color(0xFF3B82F6),
                                      borderRadius:
                                          BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'RM ${weekSales[i].toStringAsFixed(0)}',
                                      style: GoogleFonts.inter(
                                          fontSize: 8,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                              Container(
                                width: barWidth,
                                height: barH,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF3B82F6)
                                      : const Color(0xFFE2E8F0),
                                  borderRadius:
                                      BorderRadius.circular(barWidth / 2),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 2),
                                decoration: isSelected
                                    ? BoxDecoration(
                                        color: const Color(0xFFEFF6FF),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      )
                                    : null,
                                child: Text(
                                  dayLabels[i],
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    color: isSelected
                                        ? const Color(0xFF3B82F6)
                                        : AppColors.textMuted,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  static List<String> _yAxisLabels(double maxVal) {
    if (maxVal <= 0) return ['100', '75', '50', '25', '0'];
    final top = _roundUp(maxVal);
    return [
      _fmt(top),
      _fmt(top * 0.75),
      _fmt(top * 0.5),
      _fmt(top * 0.25),
      '0',
    ];
  }

  static double _roundUp(double val) {
    if (val <= 0) return 100;
    final mag = math.pow(10, (math.log(val) / math.ln10).floor()).toDouble();
    return (val / mag).ceil() * mag;
  }

  static String _fmt(double val) {
    if (val >= 1000) return '${(val / 1000).toStringAsFixed(0)}k';
    return val.toStringAsFixed(0);
  }
}

// =============================================================================
// Dotted line painter
// =============================================================================

class _DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const dashWidth = 4.0;
    const dashSpace = 4.0;
    final paint = Paint()
      ..color = AppColors.textMuted.withValues(alpha: 0.4)
      ..strokeWidth = 1;

    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + dashWidth, size.width), 0),
        paint,
      );
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
