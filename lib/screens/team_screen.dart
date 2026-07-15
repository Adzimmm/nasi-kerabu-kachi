import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:nasi_kerabu_kachi_pos/models/staff.dart';
import 'package:nasi_kerabu_kachi_pos/providers/auth_provider.dart';
import 'package:nasi_kerabu_kachi_pos/services/firestore_service.dart';
import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/app_scaffold.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  List<Staff> _staffList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    setState(() => _isLoading = true);
    try {
      final list = await _firestoreService.getAllStaff();
      setState(() => _staffList = list);
    } catch (e) {
      debugPrint('Error loading staff: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onNavigate(int index) {
    if (index == 4) return;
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

  /// Returns the next auto-generated Staff ID for [role].
  /// Scans [_staffList] for existing IDs with the matching prefix
  /// (MGR / CSH) and increments the highest number found.
  String _nextStaffId(String role) {
    final prefix = role == 'Manager' ? 'MGR' : 'CSH';
    var max = 0;
    for (final s in _staffList) {
      if (s.staffId.startsWith(prefix)) {
        final num = int.tryParse(s.staffId.substring(3)) ?? 0;
        if (num > max) max = num;
      }
    }
    return '$prefix${(max + 1).toString().padLeft(3, '0')}';
  }

  Future<void> _showStaffDialog({Staff? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final passwordCtrl =
        TextEditingController(text: existing?.password ?? '');
    String role = existing?.role ?? 'Cashier';
    bool obscure = true;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          // Preview the ID that will be assigned (only relevant for new staff).
          final previewId =
              existing != null ? existing.staffId : _nextStaffId(role);

          return AlertDialog(
            backgroundColor: AppColors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              existing == null ? 'Add Staff' : 'Edit Staff',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            content: SizedBox(
              width: 360,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Staff ID preview (read-only) ──
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Staff ID',
                            style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.textSecondary),
                          ),
                          const Spacer(),
                          Text(
                            previewId,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                          if (existing == null) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.auto_awesome_rounded,
                                size: 14, color: AppColors.gold),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── Full Name ──
                    _field(
                      controller: nameCtrl,
                      label: 'Full Name',
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),

                    // ── Password ──
                    TextFormField(
                      controller: passwordCtrl,
                      obscureText: obscure,
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppColors.textPrimary),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                      decoration: _inputDeco('Password').copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () =>
                              setDialogState(() => obscure = !obscure),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── Role ──
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration: _inputDeco('Role'),
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppColors.textPrimary),
                      items: const [
                        DropdownMenuItem(
                            value: 'Cashier', child: Text('Cashier')),
                        DropdownMenuItem(
                            value: 'Manager', child: Text('Manager')),
                      ],
                      onChanged: existing != null
                          ? null // lock role field when editing
                          : (v) {
                              if (v != null) setDialogState(() => role = v);
                            },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Cancel',
                    style: GoogleFonts.inter(
                        fontSize: 14, color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;

                  final isNew = existing == null;
                  final id = existing?.staffId ?? _nextStaffId(role);

                  final staff = Staff(
                    staffId: id,
                    name: nameCtrl.text.trim(),
                    username: id, // keep username = staffId for compatibility
                    password: passwordCtrl.text.trim(),
                    role: role,
                  );

                  try {
                    if (isNew) {
                      await _firestoreService.addStaff(staff);
                    } else {
                      await _firestoreService.updateStaff(staff);
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    await _loadStaff();
                  } catch (e) {
                    debugPrint('Error saving staff: $e');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(
                  existing == null ? 'Add' : 'Save',
                  style: GoogleFonts.inter(
                      fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          );
        },
      ),
    );

    nameCtrl.dispose();
    passwordCtrl.dispose();
  }

  Future<void> _confirmDelete(Staff staff) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Remove Staff',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        content: Text(
          'Remove "${staff.name}" from the team? This cannot be undone.',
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
            child: Text('Remove',
                style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _firestoreService.deleteStaff(staff.staffId);
      await _loadStaff();
    }
  }

  InputDecoration _inputDeco(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle:
          GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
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
        borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      style: GoogleFonts.inter(fontSize: 14, color: AppColors.textPrimary),
      decoration: _inputDeco(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AppScaffold(
      currentIndex: 4,
      staffName: auth.currentStaff?.name ?? 'Manager',
      staffRole: auth.currentStaff?.role ?? 'Manager',
      onNavigate: _onNavigate,
      body: Padding(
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
                      'Team',
                      style: GoogleFonts.inter(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    Text(
                      'Manage cashiers and set their credentials',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showStaffDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(
                    'Add Cashier',
                    style: GoogleFonts.inter(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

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
                    // Table header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
                      child: Row(
                        children: [
                          _hCell('Name', flex: 3),
                          _hCell('Staff ID', flex: 3),
                          _hCell('Role', flex: 2),
                          _hCell('Actions', flex: 2, center: true),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),

                    // Table body
                    Expanded(
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                  color: AppColors.gold))
                          : _staffList.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.people_outline,
                                          size: 48,
                                          color: Colors.grey.shade300),
                                      const SizedBox(height: 12),
                                      Text(
                                        'No staff found',
                                        style: GoogleFonts.inter(
                                            fontSize: 14,
                                            color: AppColors.textMuted),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Add a cashier to get started',
                                        style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: _staffList.length,
                                  separatorBuilder: (_, _) => const Divider(
                                      height: 1, color: AppColors.divider),
                                  itemBuilder: (_, i) =>
                                      _buildRow(_staffList[i]),
                                ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hCell(String text, {int flex = 1, bool center = false}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: center ? TextAlign.center : TextAlign.left,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildRow(Staff staff) {
    final isManager = staff.role == 'Manager';
    final isOwner = staff.staffId == 'MGR001';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          // Name + avatar
          Expanded(
            flex: 3,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: isManager
                      ? AppColors.gold.withValues(alpha: 0.2)
                      : AppColors.navy.withValues(alpha: 0.1),
                  child: Text(
                    staff.name.isNotEmpty
                        ? staff.name[0].toUpperCase()
                        : '?',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isManager ? AppColors.gold : AppColors.navy,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        staff.name,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (isOwner)
                        Container(
                          margin: const EdgeInsets.only(top: 3),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Owner',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.gold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Staff ID
          Expanded(
            flex: 3,
            child: Text(
              staff.staffId,
              style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary),
            ),
          ),

          // Role badge
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isManager
                      ? AppColors.gold.withValues(alpha: 0.15)
                      : AppColors.navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  staff.role,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isManager ? AppColors.gold : AppColors.navy,
                  ),
                ),
              ),
            ),
          ),

          // Actions — locked for MGR001 owner
          Expanded(
            flex: 2,
            child: isOwner
                ? Center(
                    child: Tooltip(
                      message: 'Owner account cannot be modified',
                      child: Icon(Icons.lock_outline_rounded,
                          size: 18,
                          color: AppColors.textMuted.withValues(alpha: 0.6)),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _actionBtn(
                        icon: Icons.edit_outlined,
                        color: AppColors.navy,
                        onTap: () => _showStaffDialog(existing: staff),
                      ),
                      const SizedBox(width: 8),
                      _actionBtn(
                        icon: Icons.delete_outline,
                        color: AppColors.error,
                        onTap: () => _confirmDelete(staff),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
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
