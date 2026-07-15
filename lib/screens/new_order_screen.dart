import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:nasi_kerabu_kachi_pos/models/menu_item.dart';
import 'package:nasi_kerabu_kachi_pos/providers/auth_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/cart_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/menu_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/order_provider.dart';
import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/app_scaffold.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/web_network_image.dart';

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  static const List<String> _categoryTabs = [
    'All Items',
    'Nasi',
    'Lauk',
    'Minuman',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final menuProvider = context.read<MenuProvider>();
      if (menuProvider.allMenuItems.isEmpty && !menuProvider.isLoading) {
        menuProvider.loadMenuItems();
      }
    });
  }

  String _categoryKeyFromTab(String tab) {
    if (tab == 'All Items') return 'All';
    return tab;
  }

  String _formattedOrderNumber(int number) =>
      '#${number.toString().padLeft(3, '0')}';

  void _onNavigate(int index) {
    if (index == 1) return;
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

  void _proceedToPayment() {
    Navigator.of(context).pushNamed('/payment');
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final staff = authProvider.currentStaff;

    return AppScaffold(
      currentIndex: 1,
      staffName: staff?.name ?? 'Staff',
      staffRole: staff?.role ?? 'Cashier',
      onNavigate: _onNavigate,
      body: Row(
        children: [
          Expanded(
            flex: 7,
            child: _LeftMenuPanel(
              categoryTabs: _categoryTabs,
              categoryKeyFromTab: _categoryKeyFromTab,
              formattedOrderNumber: _formattedOrderNumber,
            ),
          ),
          SizedBox(
            width: MediaQuery.of(context).size.width * 0.28,
            child: _RightCartPanel(onProceedToPayment: _proceedToPayment),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// LEFT PANEL
// =============================================================================

class _LeftMenuPanel extends StatelessWidget {
  const _LeftMenuPanel({
    required this.categoryTabs,
    required this.categoryKeyFromTab,
    required this.formattedOrderNumber,
  });

  final List<String> categoryTabs;
  final String Function(String) categoryKeyFromTab;
  final String Function(int) formattedOrderNumber;

  @override
  Widget build(BuildContext context) {
    final menuProvider = context.watch<MenuProvider>();
    final cartProvider = context.watch<CartProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final selectedCategory = menuProvider.selectedCategory;
    final menuItems = menuProvider.menuItems;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Cashier',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Order ${formattedOrderNumber(orderProvider.nextOrderNumber)}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Category filter tabs
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categoryTabs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 24),
              itemBuilder: (context, index) {
                final tab = categoryTabs[index];
                final key = categoryKeyFromTab(tab);
                final isActive = selectedCategory == key;

                return GestureDetector(
                  onTap: () => menuProvider.setCategory(key),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        tab,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight:
                              isActive ? FontWeight.w600 : FontWeight.w400,
                          color: isActive
                              ? AppColors.navy
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 2,
                        width: 30,
                        decoration: BoxDecoration(
                          color:
                              isActive ? AppColors.navy : Colors.transparent,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          Expanded(
            child: menuProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : menuItems.isEmpty
                    ? Center(
                        child: Text(
                          'No items found',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.72,
                        ),
                        itemCount: menuItems.length,
                        itemBuilder: (context, index) {
                          final item = menuItems[index];
                          final inCart = cartProvider.isInCart(item.itemId);
                          final qty = cartProvider.getQuantity(item.itemId);

                          return _MenuItemCard(
                            item: item,
                            inCart: inCart,
                            quantity: qty,
                            onAdd: () => cartProvider.addItem(item),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// MENU ITEM CARD
// =============================================================================

class _MenuItemCard extends StatelessWidget {
  const _MenuItemCard({
    required this.item,
    required this.inCart,
    required this.quantity,
    required this.onAdd,
  });

  final MenuItem item;
  final bool inCart;
  final int quantity;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppSizes.cardBorderRadius),
        border: Border.all(
          color: inCart ? AppColors.navy : AppColors.cardBorder,
          width: inCart ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppSizes.cardBorderRadius - 1),
                      topRight: Radius.circular(AppSizes.cardBorderRadius - 1),
                    ),
                  ),
                  child: item.imageUrl.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(
                                AppSizes.cardBorderRadius - 1),
                            topRight: Radius.circular(
                                AppSizes.cardBorderRadius - 1),
                          ),
                          child: WebNetworkImage(
                            key: ValueKey(item.imageUrl),
                            url: item.imageUrl,
                            fit: BoxFit.cover,
                            fallback: _imagePlaceholder(),
                          ),
                        )
                      : _imagePlaceholder(),
                ),
                if (inCart)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: AppColors.navy,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$quantity',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.itemName,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.category,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.formattedPrice,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gold,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: inCart
                        ? ElevatedButton(
                            onPressed: onAdd,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.navy,
                              foregroundColor: AppColors.white,
                              elevation: 0,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    AppSizes.buttonBorderRadius),
                              ),
                            ),
                            child: Text(
                              'Added',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : OutlinedButton(
                            onPressed: onAdd,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.navy,
                              side: const BorderSide(
                                  color: AppColors.navy, width: 1.5),
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    AppSizes.buttonBorderRadius),
                              ),
                            ),
                            child: Text(
                              'Add',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 32, color: Colors.grey.shade400),
          const SizedBox(height: 4),
          Text(
            'No image',
            style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// RIGHT PANEL – Cart
// =============================================================================

class _RightCartPanel extends StatelessWidget {
  const _RightCartPanel({required this.onProceedToPayment});

  final VoidCallback onProceedToPayment;

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final items = cartProvider.items;
    final orderNum =
        '#${orderProvider.nextOrderNumber.toString().padLeft(3, '0')}';

    return Container(
      color: AppColors.white,
      child: Column(
        children: [
          // Cart header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Row(
              children: [
                Text(
                  'Order ID',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.lightGold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    orderNum,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap:
                      items.isEmpty ? null : () => cartProvider.clearCart(),
                  child: Text(
                    'Clear all',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: items.isEmpty
                          ? AppColors.textMuted
                          : AppColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Cart items
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 48,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No items yet',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add items from the menu',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      return _CartItemTile(cartItem: items[index]);
                    },
                  ),
          ),

          _CartBottomSection(
            itemCount: cartProvider.itemCount,
            totalPrice: cartProvider.totalPrice,
            isEmpty: cartProvider.isEmpty,
            onProceed: onProceedToPayment,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// CART ITEM TILE  (with Edit button for special instructions)
// =============================================================================

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({required this.cartItem});

  final dynamic cartItem;

  Future<void> _showEditDialog(BuildContext context) async {
    final controller =
        TextEditingController(text: cartItem.specialInstructions as String);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Special Instructions',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              cartItem.itemName as String,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              style: GoogleFonts.inter(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'e.g. no vegetables, less sugar...',
                hintStyle: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: AppColors.navy, width: 1.5),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                  fontSize: 14, color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<CartProvider>().updateSpecialInstructions(
                    cartItem.itemId as String,
                    controller.text.trim(),
                  );
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Save',
                style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.read<CartProvider>();
    final hasNote = (cartItem.specialInstructions as String).isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item name + remove button
          Row(
            children: [
              Expanded(
                child: Text(
                  cartItem.itemName as String,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () =>
                    cartProvider.removeItem(cartItem.itemId as String),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.close,
                      size: 16, color: AppColors.error),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Quantity controls + subtotal
          Row(
            children: [
              _QuantityButton(
                icon: Icons.remove,
                onTap: () => cartProvider
                    .decrementQuantity(cartItem.itemId as String),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '${cartItem.quantity}',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
              _QuantityButton(
                icon: Icons.add,
                onTap: () => cartProvider
                    .incrementQuantity(cartItem.itemId as String),
              ),
              const Spacer(),
              Text(
                'RM ${(cartItem.subtotal as double).toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Edit button + note preview
          GestureDetector(
            onTap: () => _showEditDialog(context),
            child: Row(
              children: [
                Icon(
                  hasNote ? Icons.edit_note : Icons.edit_outlined,
                  size: 14,
                  color: hasNote ? AppColors.navy : AppColors.textMuted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    hasNote
                        ? cartItem.specialInstructions as String
                        : 'Add note...',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: hasNote
                          ? AppColors.navy
                          : AppColors.textMuted,
                      fontStyle: hasNote
                          ? FontStyle.normal
                          : FontStyle.italic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// QUANTITY BUTTON
// =============================================================================

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Icon(icon, size: 16, color: AppColors.navy),
      ),
    );
  }
}

// =============================================================================
// CART BOTTOM SECTION
// =============================================================================

class _CartBottomSection extends StatelessWidget {
  const _CartBottomSection({
    required this.itemCount,
    required this.totalPrice,
    required this.isEmpty,
    required this.onProceed,
  });

  final int itemCount;
  final double totalPrice;
  final bool isEmpty;
  final VoidCallback onProceed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider, width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subtotal ($itemCount items)',
                style: GoogleFonts.inter(
                    fontSize: 13, color: AppColors.textSecondary),
              ),
              Text(
                'RM ${totalPrice.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                    fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              Text(
                'RM ${totalPrice.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: isEmpty ? null : onProceed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: AppColors.white,
                disabledBackgroundColor:
                    AppColors.navy.withValues(alpha: 0.4),
                disabledForegroundColor:
                    AppColors.white.withValues(alpha: 0.5),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AppSizes.buttonBorderRadius),
                ),
              ),
              child: Text(
                'Proceed to payment',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
