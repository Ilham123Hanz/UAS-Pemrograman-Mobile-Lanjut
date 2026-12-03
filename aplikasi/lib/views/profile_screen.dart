import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../models/user.dart';

// ============================================================
// ALFAGIFT DESIGN SYSTEM - Color Palette & Shadows
// ============================================================
class AlfagiftColors {
  static const Color primary = Color(0xFFFF5A1A);
  static const Color primaryLight = Color(0xFFFF7A3D);
  static const Color primaryDark = Color(0xFFE04816);
  static const Color primaryContainer = Color(0xFFFFF3F0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF5F5F5);
  static const Color surfaceVariant = Color(0xFFFFF8F6);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF1D1D1F);
  static const Color onSurfaceVariant = Color(0xFF6E6E73);
  static const Color onBackground = Color(0xFF1D1D1F);
  static const Color outline = Color(0xFFE5E5EA);
  static const Color outlineVariant = Color(0xFFF0F0F0);
  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFF9F0A);
  static const Color error = Color(0xFFFF3B30);
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient headerGradient = LinearGradient(
    colors: [Color(0xFFFF5A1A), Color(0xFFFF7A3D), Color(0xFFFF9A5B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.6, 1.0],
  );
}

class AlfagiftShadows {
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 16, offset: Offset(0, 4), spreadRadius: -4),
    BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 2), spreadRadius: 0),
  ];
  static const List<BoxShadow> elevatedShadow = [
    BoxShadow(color: Color(0x14FF5A1A), blurRadius: 24, offset: Offset(0, 8), spreadRadius: -8),
    BoxShadow(color: Color(0x0A000000), blurRadius: 16, offset: Offset(0, 4), spreadRadius: -4),
  ];
  static const List<BoxShadow> avatarShadow = [
    BoxShadow(color: Color(0x33FF5A1A), blurRadius: 20, offset: Offset(0, 8), spreadRadius: -4),
  ];
}

extension AlfagiftStringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }
}

// ============================================================
// PROFILE SCREEN - Main Entry
// ============================================================
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> 
    with SingleTickerProviderStateMixin {
  bool _isEditing = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleEdit() {
    if (_isEditing) {
      _animationController.reverse().then((_) => setState(() => _isEditing = false));
    } else {
      setState(() => _isEditing = true);
      _animationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AlfagiftColors.background,
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          if (authVM.user == null) {
            return const _LoadingSkeleton();
          }

          final user = authVM.user!;

          return RefreshIndicator(
            onRefresh: () => authVM.refreshProfile(),
            color: AlfagiftColors.primary,
            backgroundColor: AlfagiftColors.surface,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                _buildHeader(authVM, user),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _QuickStatsRow(user: user),
                            const SizedBox(height: 24),
                            _ProfileInfoCard(
                              user: user,
                              isEditing: _isEditing,
                              onEditTap: _toggleEdit,
                            ),
                            const SizedBox(height: 24),
                            _MenuSection(
                              title: 'Akun Saya',
                              icon: Icons.person_outline_rounded,
                              items: [
                                _MenuItem(
                                  icon: Icons.shopping_bag_outlined,
                                  title: 'Pesanan Saya',
                                  subtitle: 'Lacak & kelola pesanan',
                                  badge: '3',
                                  onTap: () => _showComingSoon(context, 'Pesanan Saya'),
                                ),
                                _MenuItem(
                                  icon: Icons.location_on_outlined,
                                  title: 'Alamat Pengiriman',
                                  subtitle: 'Kelola alamat favorit',
                                  onTap: () => _showComingSoon(context, 'Alamat Pengiriman'),
                                ),
                                _MenuItem(
                                  icon: Icons.payment_outlined,
                                  title: 'Metode Pembayaran',
                                  subtitle: 'Kartu, e-wallet, VA',
                                  onTap: () => _showComingSoon(context, 'Metode Pembayaran'),
                                ),
                                _MenuItem(
                                  icon: Icons.card_giftcard_outlined,
                                  title: 'Voucher & Poin',
                                  subtitle: 'Cek voucher & poin Alfagift',
                                  badge: '12',
                                  onTap: () => _showComingSoon(context, 'Voucher & Poin'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _MenuSection(
                              title: 'Bantuan & Lainnya',
                              icon: Icons.support_outlined,
                              items: [
                                _MenuItem(
                                  icon: Icons.notifications_outlined,
                                  title: 'Notifikasi',
                                  subtitle: 'Kelola preferensi notifikasi',
                                  onTap: () => _showComingSoon(context, 'Notifikasi'),
                                ),
                                _MenuItem(
                                  icon: Icons.help_outlined,
                                  title: 'Bantuan & Pusat Layanan',
                                  subtitle: 'FAQ, Live Chat, Kebijakan',
                                  onTap: () => _showComingSoon(context, 'Bantuan'),
                                ),
                                _MenuItem(
                                  icon: Icons.settings_outlined,
                                  title: 'Pengaturan',
                                  subtitle: 'Bahasa, Tema, Keamanan, Privasi',
                                  onTap: () => _showComingSoon(context, 'Pengaturan'),
                                ),
                                _MenuItem(
                                  icon: Icons.info_outlined,
                                  title: 'Tentang Alfagift',
                                  subtitle: 'Versi 2.4.1 \u2022 Syarat & Ketentuan',
                                  onTap: () => _showAboutDialog(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                            _LogoutButton(
                              onPressed: () => _handleLogout(context, authVM),
                              isLoading: authVM.isLoading,
                            ),
                            const SizedBox(height: 24),
                            Center(
                              child: Column(
                                children: [
                                  Text(
                                    'Alfagift v2.4.1',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AlfagiftColors.onSurfaceVariant,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text.rich(
                                    TextSpan(
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AlfagiftColors.onSurfaceVariant.withValues(alpha: 0.7),
                                      ),
                                      children: [
                                        const TextSpan(text: 'PT Sumber Alfaria Trijaya Tbk \u2022 '),
                                        WidgetSpan(
                                          child: GestureDetector(
                                            onTap: () => _showComingSoon(context, 'Syarat & Ketentuan'),
                                            child: Text(
                                              'Syarat & Ketentuan',
                                              style: TextStyle(
                                                color: AlfagiftColors.primary,
                                                fontWeight: FontWeight.w600,
                                                decoration: TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const TextSpan(text: '  \u2022  '),
                                        WidgetSpan(
                                          child: GestureDetector(
                                            onTap: () => _showComingSoon(context, 'Kebijakan Privasi'),
                                            child: Text(
                                              'Kebijakan Privasi',
                                              style: TextStyle(
                                                color: AlfagiftColors.primary,
                                                fontWeight: FontWeight.w600,
                                                decoration: TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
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

  Widget _buildHeader(AuthViewModel authVM, User user) {
    return SliverAppBar(
      expandedHeight: _isEditing ? 360 : 280,
      pinned: true,
      stretch: true,
      backgroundColor: AlfagiftColors.primary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      leadingWidth: 56,
      leading: Padding(
        padding: const EdgeInsets.all(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: _isEditing ? AlfagiftColors.surface : AlfagiftColors.primaryContainer,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AlfagiftColors.primary.withValues(alpha: 0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: _isEditing ? null : () => Navigator.pop(context),
              child: Icon(
                _isEditing ? Icons.check_rounded : Icons.arrow_back_ios_new_rounded,
                color: AlfagiftColors.primary,
                size: 22,
              ),
            ),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: _isEditing ? AlfagiftColors.surface : AlfagiftColors.primaryContainer,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AlfagiftColors.primary.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: _toggleEdit,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) => RotationTransition(
                      turns: animation,
                      child: ScaleTransition(scale: animation, child: child),
                    ),
                    child: Icon(
                      _isEditing ? Icons.check_rounded : Icons.edit_rounded,
                      key: ValueKey(_isEditing),
                      color: AlfagiftColors.primary,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground, StretchMode.fadeTitle],
        background: _ProfileHeader(
          user: user,
          isEditing: _isEditing,
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.schedule_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Text('$feature sedang dikembangkan', style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
        backgroundColor: AlfagiftColors.onSurface,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Alfagift',
      applicationVersion: '2.4.1',
      applicationIcon: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          gradient: AlfagiftColors.headerGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AlfagiftShadows.avatarShadow,
        ),
        child: const Icon(Icons.shopping_basket_rounded, color: Colors.white, size: 32),
      ),
      children: [
        const Text('Toko Alfamart Online - Belanja Groceries Hemat Gratis Ongkir'),
        const SizedBox(height: 16),
        Text(
          'Dikembangkan untuk UAS Pemrograman Mobile Lanjut\nInspired by Alfagift Design System',
          style: TextStyle(color: AlfagiftColors.onSurfaceVariant, fontSize: 13),
        ),
      ],
    );
  }

  Future<void> _handleLogout(BuildContext context, AuthViewModel authVM) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AlfagiftColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.logout_rounded, color: AlfagiftColors.error, size: 22),
            ),
            const SizedBox(width: 12),
            const Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        content: const Text('Apakah Anda yakin ingin keluar? Anda perlu login kembali untuk mengakses akun.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(
              foregroundColor: AlfagiftColors.onSurfaceVariant,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: const Text('Batal', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AlfagiftColors.error,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Keluar', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await authVM.logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    }
  }
}

// ============================================================
// PROFILE HEADER
// ============================================================
class _ProfileHeader extends StatelessWidget {
  final User user;
  final bool isEditing;

  const _ProfileHeader({required this.user, required this.isEditing});

  @override
  Widget build(BuildContext context) {
    final avatarUrl = user.profile?.avatar;

    return Container(
      decoration: BoxDecoration(gradient: AlfagiftColors.headerGradient),
      child: Stack(children: [
        Positioned(top: -80, right: -80, child: Container(width: 240, height: 240, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.08)))),
        Positioned(bottom: -60, left: -60, child: Container(width: 180, height: 180, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05)))),
        Padding(padding: const EdgeInsets.fromLTRB(24, 100, 24, 28), child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          AnimatedSwitcher(duration: const Duration(milliseconds: 300), transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child), child: Stack(key: ValueKey(isEditing), alignment: Alignment.bottomRight, children: [
            Container(decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: AlfagiftShadows.avatarShadow, border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 3)), child: CircleAvatar(key: ValueKey(avatarUrl), radius: 58, backgroundColor: AlfagiftColors.surface, backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null, child: (avatarUrl == null || avatarUrl.isEmpty) ? Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U', style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: AlfagiftColors.primary, letterSpacing: -1)) : null)),
            if (isEditing) Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: AlfagiftColors.headerGradient, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3), boxShadow: [BoxShadow(color: AlfagiftColors.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))]), child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20))
          ])), const SizedBox(height: 18),
          AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 200), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.5, height: 1.2), child: Text(user.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(height: 6),
          Column(children: [Text(user.email, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.9))), if (user.phone != null && user.phone!.isNotEmpty) ...[const SizedBox(height: 4), Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.phone_rounded, size: 13, color: Colors.white.withValues(alpha: 0.8)), const SizedBox(width: 4), Text(user.phone!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.85)))]),]), const SizedBox(height: 16),
          Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.3))), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.verified_rounded, size: 14, color: Colors.white.withValues(alpha: 0.9)), const SizedBox(width: 6), Text(user.role == 'customer' ? 'Member Alfagift' : user.role.capitalize(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.95), letterSpacing: 0.3))])),
          if (isEditing) ...[const SizedBox(height: 20), _EditProfileForm(user: user)]
        ])))));
      }
    }
  }
}

// ============================================================
// QUICK STATS ROW
// ============================================================
class _QuickStatsRow extends StatelessWidget { 
  final User user; 
  const _QuickStatsRow({required this.user}); 
  @override 
  Widget build(BuildContext context) { 
    return LayoutBuilder(builder: (context, constraints) { 
      final isDesktop = constraints.maxWidth >= 600; 
      return Row(children: [
        Expanded(child: _StatCard(icon: Icons.stars_rounded, label: 'Poin Alfagift', value: '1,250', subtitle: 'Rp 1.250 nilai tukar', gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)], begin: Alignment.topLeft, end: Alignment.bottomRight), iconColor: Colors.white, iconBg: Colors.white.withValues(alpha: 0.2))),
        const SizedBox(width: 12),
        Expanded(child: _StatCard(icon: Icons.card_giftcard_rounded, label: 'Voucher Aktif', value: '12', subtitle: 'Siap digunakan', gradient: LinearGradient(colors: [AlfagiftColors.primary, AlfagiftColors.primaryLight], begin: Alignment.topLeft, end: Alignment.bottomRight), iconColor: Colors.white, iconBg: Colors.white.withValues(alpha: 0.2))),
        if (isDesktop) ...[const SizedBox(width: 12), Expanded(child: _StatCard(icon: Icons.account_balance_wallet_rounded, label: 'Saldo Alfagift', value: 'Rp 0', subtitle: 'Isi saldo untuk bayar cepat', gradient: const LinearGradient(colors: [Color(0xFF34C759), Color(0xFF30D158)], begin: Alignment.topLeft, end: Alignment.bottomRight), iconColor: Colors.white, iconBg: Colors.white.withValues(alpha: 0.2)))],
      ]); 
    }); 
  } 
}

class _StatCard extends StatelessWidget { 
  final IconData icon; 
  final String label; 
  final String value; 
  final String subtitle; 
  final Gradient gradient; 
  final Color iconColor; 
  final Color iconBg; 
  const _StatCard({required this.icon, required this.label, required this.value, required this.subtitle, required this.gradient, required this.iconColor, required this.iconBg}); 
  @override 
  Widget build(BuildContext context) { 
    return Container(
      padding: const EdgeInsets.all(18), 
      decoration: BoxDecoration(
        gradient: gradient, 
        borderRadius: BorderRadius.circular(20), 
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 16, offset: const Offset(0, 6), spreadRadius: -4)], 
        border: Border.all(color: Colors.white.withValues(alpha: 0.2))
      ), 
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconColor, size: 22)),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)), child: const Text('NEW', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.5))),
        ]),
        const SizedBox(height: 16), 
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.9), letterSpacing: 0.2)), 
        const SizedBox(height: 4), 
        Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5)), 
        const SizedBox(height: 2), 
        Text(subtitle, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.8)))
      ])); 
  } 
}

// ============================================================
// PROFILE INFO CARD
// ============================================================
class _ProfileInfoCard extends StatefulWidget { 
  final User user; 
  final bool isEditing; 
  final VoidCallback onEditTap; 
  const _ProfileInfoCard({required this.user, required this.isEditing, required this.onEditTap}); 
  @override 
  State<_ProfileInfoCard> createState() => _ProfileInfoCardState(); 
}

class _ProfileInfoCardState extends State<_ProfileInfoCard> with SingleTickerProviderStateMixin { 
  late AnimationController _controller; 
  late Animation<double> _heightAnimation; 
  late Animation<double> _fadeAnimation; 

  @override 
  void initState() { 
    super.initState(); 
    _controller = AnimationController(duration: const Duration(milliseconds: 300), vsync: this); 
    _heightAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic); 
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: const Interval(0.3, 1.0, curve: Curves.easeOut)); 
    if (widget.isEditing) _controller.forward(); 
  } 

  @override 
  void didUpdateWidget(covariant _ProfileInfoCard oldWidget) { 
    super.didUpdateWidget(oldWidget); 
    if (widget.isEditing != oldWidget.isEditing) { 
      if (widget.isEditing) _controller.forward(); 
      else _controller.reverse(); 
    } 
  } 

  @override 
  void dispose() { 
    _controller.dispose(); 
    super.dispose(); 
  } 

  @override 
  Widget build(BuildContext context) { 
    return LayoutBuilder(builder: (context, constraints) { 
      final isDesktop = constraints.maxWidth >= 600; 
      return AnimatedBuilder(animation: _controller, builder: (context, child) { 
        return Container(
          decoration: BoxDecoration(
            color: AlfagiftColors.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AlfagiftShadows.cardShadow,
            border: Border.all(color: AlfagiftColors.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AlfagiftColors.primaryContainer, AlfagiftColors.surface],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border(
                      bottom: BorderSide(color: AlfagiftColors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AlfagiftColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Icon(Icons.person_rounded, color: AlfagiftColors.primary, size: 20)),
                          const SizedBox(width: 12),
                          Text('Informasi Pribadi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AlfagiftColors.onSurface, letterSpacing: -0.3)),
                        ],
                      ),
                      if (!widget.isEditing)
                        TextButton.icon(
                          onPressed: widget.onEditTap,
                          icon: Icon(Icons.edit_rounded, size: 18, color: AlfagiftColors.primary),
                          label: Text('Edit', style: TextStyle(color: AlfagiftColors.primary, fontWeight: FontWeight.w600, fontSize: 14)),
                          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), backgroundColor: AlfagiftColors.primaryContainer, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: SizeTransition(
                    sizeFactor: _heightAnimation,
                    axisAlignment: -1.0,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        children: [
                          if (isDesktop) _buildDesktopFields() else _buildMobileFields(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMobileFields() {
    return Column(
      children: [
        _InfoField(label: 'Nama Lengkap', value: widget.user.name, icon: Icons.person_rounded, isEditing: widget.isEditing),
        const SizedBox(height: 16),
        _InfoField(label: 'Email', value: widget.user.email, icon: Icons.email_rounded, isEditing: false),
        const SizedBox(height: 16),
        _InfoField(label: 'Nomor Telepon', value: widget.user.phone ?? '-', icon: Icons.phone_rounded, isEditing: widget.isEditing),
        if (widget.user.profile != null) ...[
          const SizedBox(height: 16),
          _InfoField(label: 'Nama Panggilan', value: widget.user.profile!.fullName, icon: Icons.badge_rounded, isEditing: widget.isEditing),
          const SizedBox(height: 16),
          _InfoField(label: 'Jenis Kelamin', value: _formatGender(widget.user.profile!.gender), icon: Icons.wc_rounded, isEditing: widget.isEditing),
          if (widget.user.profile!.birthDate != null && widget.user.profile!.birthDate!.isNotEmpty) ...[const SizedBox(height: 16), _InfoField(label: 'Tanggal Lahir', value: widget.user.profile!.birthDate!, icon: Icons.cake_rounded, isEditing: widget.isEditing)],
          if (widget.user.profile!.address != null && widget.user.profile!.address!.isNotEmpty) ...[const SizedBox(height: 16), _InfoField(label: 'Alamat', value: widget.user.profile!.address!, icon: Icons.home_rounded, isEditing: widget.isEditing, maxLines: 2)],
        ],
      ],
    );
  }

  Widget _buildDesktopFields() {
    return Column(
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _InfoField(label: 'Nama Lengkap', value: widget.user.name, icon: Icons.person_rounded, isEditing: widget.isEditing)),
          const SizedBox(width: 16),
          Expanded(child: _InfoField(label: 'Email', value: widget.user.email, icon: Icons.email_rounded, isEditing: false)),
        ]),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _InfoField(label: 'Nomor Telepon', value: widget.user.phone ?? '-', icon: Icons.phone_rounded, isEditing: widget.isEditing)),
          const SizedBox(width: 16),
          Expanded(child: _InfoField(label: 'Jenis Kelamin', value: _formatGender(widget.user.profile?.gender), icon: Icons.wc_rounded, isEditing: widget.isEditing)),
        ]),
        if (widget.user.profile != null) ...[
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _InfoField(label: 'Nama Panggilan', value: widget.user.profile!.fullName, icon: Icons.badge_rounded, isEditing: widget.isEditing)),
            const SizedBox(width: 16),
            Expanded(child: _InfoField(label: 'Tanggal Lahir', value: widget.user.profile!.birthDate ?? '-', icon: Icons.cake_rounded, isEditing: widget.isEditing)),
          ]),
          if (widget.user.profile!.address != null && widget.user.profile!.address!.isNotEmpty) ...[const SizedBox(height: 16), _InfoField(label: 'Alamat', value: widget.user.profile!.address!, icon: Icons.home_rounded, isEditing: widget.isEditing, maxLines: 2)],
        ],
      ],
    );
  }

  String _formatGender(String? gender) {
    if (gender == null || gender.isEmpty) return '-';
    return gender == 'male' ? 'Laki-laki' : gender == 'female' ? 'Perempuan' : gender.capitalize();
  }
}

// ============================================================
// INFO FIELD
// ============================================================
class _InfoField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isEditing;
  final int maxLines;

  const _InfoField({
    required this.label,
    required this.value,
    required this.icon,
    required this.isEditing,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AlfagiftColors.onSurfaceVariant,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isEditing ? AlfagiftColors.primaryContainer : AlfagiftColors.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isEditing 
                  ? AlfagiftColors.primary.withValues(alpha: 0.3)
                  : AlfagiftColors.outlineVariant,
              width: isEditing ? 1.5 : 1,
            ),
            boxShadow: isEditing
                ? [
                    BoxShadow(
                      color: AlfagiftColors.primary.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AlfagiftColors.primary.withValues(alpha: isEditing ? 0.15 : 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AlfagiftColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value.isEmpty ? '-' : value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: value.isEmpty || value == '-'
                        ? AlfagiftColors.onSurfaceVariant
                        : AlfagiftColors.onSurface,
                  ),
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// MENU SECTION
// ============================================================
class _MenuSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_MenuItem> items;

  const _MenuSection({
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 600;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AlfagiftColors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AlfagiftColors.primary, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AlfagiftColors.onSurfaceVariant,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isDesktop && items.length > 2)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 3.4,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) => _MenuTile(item: items[index]),
              )
            else
              Column(
                children: items.map((item) => _MenuTile(item: item)).toList(),
              ),
          ],
        );
      },
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.onTap,
  });
}

class _MenuTile extends StatefulWidget {
  final _MenuItem item;

  const _MenuTile({required this.item});

  @override
  State<_MenuTile> createState() => _MenuTileState();
}

class _MenuTileState extends State<_MenuTile> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(_) => _controller.forward();
  void _onTapUp(_) {
    _controller.reverse();
    widget.item.onTap();
  }
  void _onTapCancel() => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.item.onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: AlfagiftColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AlfagiftColors.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AlfagiftColors.primary, AlfagiftColors.primaryLight],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AlfagiftColors.primary.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(widget.item.icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.item.title,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AlfagiftColors.onSurface,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            if (widget.item.badge != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AlfagiftColors.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  widget.item.badge!,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.item.subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AlfagiftColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AlfagiftColors.onSurfaceVariant.withValues(alpha: 0.5),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LOGOUT BUTTON
// ============================================================
class _LogoutButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;

  const _LogoutButton({
    required this.onPressed,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: isLoading ? null : onPressed,
        icon: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AlfagiftColors.error),
                ),
              )
            : Icon(Icons.logout_rounded, color: AlfagiftColors.error, size: 22),
        label: Text(
          isLoading ? 'Keluar...' : 'Keluar dari Akun',
          style: TextStyle(
            color: AlfagiftColors.error,
            fontWeight: FontWeight.w600,
            fontSize: 16,
            letterSpacing: 0.2,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          side: BorderSide(color: AlfagiftColors.error, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          backgroundColor: AlfagiftColors.error.withValues(alpha: 0.05),
          foregroundColor: AlfagiftColors.error,
        ),
      ),
    );
  }
}

// ============================================================
// EDIT PROFILE FORM
// ============================================================
class _EditProfileForm extends StatefulWidget {
  final User user;

  const _EditProfileForm({required this.user});

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _phoneController = TextEditingController(text: widget.user.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Nama Lengkap',
              hintText: 'Masukkan nama lengkap',
              prefixIcon: Icon(Icons.person_rounded, color: Colors.white.withValues(alpha: 0.8)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
            ),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
            validator: (value) {
              if (value == null || value.trim().isEmpty) return 'Nama tidak boleh kosong';
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            decoration: InputDecoration(
              labelText: 'Nomor Telepon',
              hintText: 'Masukkan nomor telepon',
              prefixIcon: Icon(Icons.phone_rounded, color: Colors.white.withValues(alpha: 0.8)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
            ),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value == null || value.trim().isEmpty) return 'Nomor telepon tidak boleh kosong';
              return null;
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Profil berhasil diperbarui'),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.all(16),
                      backgroundColor: AlfagiftColors.success,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AlfagiftColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
                shadowColor: Colors.white.withValues(alpha: 0.3),
              ),
              child: const Text(
                'Simpan Perubahan',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 0.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LOADING SKELETON
// ============================================================
class _LoadingSkeleton extends StatefulWidget {
  const _LoadingSkeleton();

  @override
  State<_LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<_LoadingSkeleton> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: -1, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AlfagiftColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AlfagiftColors.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: AlfagiftColors.headerGradient,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 80),
                    _SkeletonBox(width: 100, height: 100, borderRadius: 50),
                    const SizedBox(height: 16),
                    _SkeletonBox(width: 180, height: 24, borderRadius: 12),
                    const SizedBox(height: 8),
                    _SkeletonBox(width: 220, height: 16, borderRadius: 8),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _SkeletonCard()),
                      const SizedBox(width: 12),
                      Expanded(child: _SkeletonCard()),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _SkeletonCard(),
                  const SizedBox(height: 16),
                  _SkeletonCard(),
                  const SizedBox(height: 16),
                  _SkeletonCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) => _ShimmerContainer(
    width: width,
    height: height,
    borderRadius: borderRadius,
  );
}

class _SkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AlfagiftColors.surface,
      borderRadius: BorderRadius.circular(20),
      boxShadow: AlfagiftShadows.cardShadow,
      border: Border.all(color: AlfagiftColors.outlineVariant),
    ),
    child: _ShimmerColumn(),
  );
}

class _ShimmerColumn extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _ShimmerContainer(width: 120, height: 16, borderRadius: 8),
      const SizedBox(height: 16),
      _ShimmerContainer(width: double.infinity, height: 56, borderRadius: 14),
      const SizedBox(height: 12),
      _ShimmerContainer(width: double.infinity, height: 56, borderRadius: 14),
      const SizedBox(height: 12),
      _ShimmerContainer(width: double.infinity, height: 56, borderRadius: 14),
    ],
  );
}

class _ShimmerContainer extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const _ShimmerContainer({
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  @override
  State<_ShimmerContainer> createState() => _ShimmerContainerState();
}

class _ShimmerContainerState extends State<_ShimmerContainer> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: -1, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                AlfagiftColors.outlineVariant,
                AlfagiftColors.background,
                AlfagiftColors.outlineVariant,
              ],
              stops: [
                (_animation.value - 0.3).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 0.3).clamp(0.0, 1.0),
              ],
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          color: AlfagiftColors.outlineVariant,
        ),
      ),
    );
  }
}