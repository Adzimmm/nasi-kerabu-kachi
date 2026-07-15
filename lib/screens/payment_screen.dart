import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/providers/cart_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/order_provider.dart';
import 'package:nasi_kerabu_kachi_pos/providers/auth_provider.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/app_scaffold.dart';

/// Payment screen shown after the user proceeds from the New Order screen.
///
/// Displays an order summary, payment method selector (Cash / QR DuitNow),
/// and a confirm button that creates the order in Firestore.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _selectedPayment = 'Cash';
  bool _isProcessing = false;

  // ── Payment method options ──
  static const List<_PaymentOption> _paymentOptions = [
    _PaymentOption(label: 'Cash', icon: Icons.payments_outlined),
    _PaymentOption(label: 'QR / DuitNow', icon: Icons.qr_code_2_rounded),
  ];

  // ── Confirm payment handler ──
  Future<void> _confirmPayment() async {
    final cart = context.read<CartProvider>();
    final orderProvider = context.read<OrderProvider>();
    final auth = context.read<AuthProvider>();

    if (cart.isEmpty) return;

    setState(() => _isProcessing = true);

    try {
      await orderProvider.createOrder(
        items: cart.items,
        paymentMethod: _selectedPayment,
        staffId: auth.currentStaff?.staffId ?? '',
        staffName: auth.currentStaff?.name ?? '',
      );

      // Clear the cart after successful order creation
      cart.clearCart();

      if (!mounted) return;

      // Show success dialog
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _SuccessDialog(paymentMethod: _selectedPayment),
      );

      if (!mounted) return;

      // Navigate back to the new order screen (pop payment screen)
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Payment failed: ${e.toString()}',
            style: GoogleFonts.inter(),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cart = context.watch<CartProvider>();
    final orderProvider = context.watch<OrderProvider>();

    final orderNumber = orderProvider.nextOrderNumber;
    final total = cart.totalPrice;

    return AppScaffold(
      currentIndex: 1,
      staffName: auth.currentStaff?.name ?? '',
      staffRole: auth.currentStaff?.role ?? '',
      onNavigate: (_) {},
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Container(
            width: 500,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 1. Header row ──
                _buildHeader(orderNumber, total),
                const SizedBox(height: 24),

                // ── 2. Order summary box ──
                _buildOrderSummary(cart),
                const SizedBox(height: 24),

                // ── 3. Payment method label ──
                Text(
                  'SELECT PAYMENT METHOD',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 12),

                // ── 4. Payment method buttons ──
                _buildPaymentMethodRow(),
                const SizedBox(height: 28),

                // ── 5. Confirm payment button ──
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed:
                        (_isProcessing || cart.isEmpty) ? null : _confirmPayment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: AppColors.white,
                      disabledBackgroundColor:
                          AppColors.navy.withValues(alpha: 0.5),
                      disabledForegroundColor:
                          AppColors.white.withValues(alpha: 0.7),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(AppColors.white),
                            ),
                          )
                        : Text(
                            'Confirm payment',
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── 6. Back to order link ──
                Center(
                  child: GestureDetector(
                    onTap: _isProcessing ? null : () => Navigator.of(context).pop(),
                    child: Text(
                      '← Back to order',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Header: title + total badge ──
  Widget _buildHeader(int orderNumber, double total) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Payment — Order #$orderNumber',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold, width: 1.5),
          ),
          child: Text(
            'RM ${total.toStringAsFixed(2)}',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.gold,
            ),
          ),
        ),
      ],
    );
  }

  // ── Order summary box ──
  Widget _buildOrderSummary(CartProvider cart) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Item rows
          ...cart.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.itemName} × ${item.quantity}',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    'RM ${item.subtotal.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Divider
          const Divider(height: 20, thickness: 1, color: AppColors.divider),

          // Total row
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Text(
                'RM ${cart.totalPrice.toStringAsFixed(2)}',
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
    );
  }

  // ── Payment method buttons row ──
  Widget _buildPaymentMethodRow() {
    return Row(
      children: _paymentOptions.map((option) {
        final isSelected = _selectedPayment == option.label;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: option == _paymentOptions.first ? 6 : 0,
              left: option == _paymentOptions.last ? 6 : 0,
            ),
            child: GestureDetector(
              onTap: () => setState(() => _selectedPayment = option.label),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                height: 56,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.lightGold
                      : const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.navy : Colors.transparent,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      option.icon,
                      size: 20,
                      color: isSelected
                          ? AppColors.navy
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      option.label,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? AppColors.navy
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Payment option data class ──
class _PaymentOption {
  final String label;
  final IconData icon;

  const _PaymentOption({required this.label, required this.icon});
}

// ── Success dialog ──
class _SuccessDialog extends StatelessWidget {
  final String paymentMethod;

  const _SuccessDialog({required this.paymentMethod});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 360,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Success icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 40,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              'Payment Successful!',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),

            // Subtitle
            Text(
              'Payment via $paymentMethod has been recorded.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 28),

            // Done button
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Done',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
