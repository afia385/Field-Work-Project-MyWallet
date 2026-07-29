import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editingName = false;
  bool _savingName = false;
  bool _savingPhoto = false;
  late TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ExpenseProvider>();
    _nameCtrl = TextEditingController(
        text: provider.currentUser?.displayName ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String get _name =>
      context.read<ExpenseProvider>().currentUser?.displayName ?? 'User';
  String? get _photoUrl =>
      context.read<ExpenseProvider>().currentUser?.photoURL;
  String? get _email =>
      context.read<ExpenseProvider>().currentUser?.email;

  // ─── Save Name ────────────────────────────────────────────────────────────────

  Future<void> _saveName() async {
    final newName = _nameCtrl.text.trim();
    if (newName.isEmpty) return;
    setState(() => _savingName = true);
    final provider = context.read<ExpenseProvider>();
    final ok = await provider.updateDisplayName(newName);
    if (mounted) {
      setState(() {
        _savingName = false;
        _editingName = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Name updated successfully' : 'Failed to update name'),
        backgroundColor: ok ? AppTheme.income : AppTheme.expense,
      ));
    }
  }

  // ─── Photo URL Dialog ─────────────────────────────────────────────────────────

  void _showPhotoUrlDialog() {
    final urlCtrl = TextEditingController(text: _photoUrl ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Set Profile Photo',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Paste a direct image URL (ending in .jpg / .png)',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Image URL',
                hintText: 'https://example.com/photo.jpg',
                labelStyle: TextStyle(color: AppTheme.textSecondary),
                hintStyle: TextStyle(color: Colors.white24),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              final url = urlCtrl.text.trim();
              Navigator.pop(ctx);
              if (url.isEmpty) return;
              setState(() => _savingPhoto = true);
              final provider = context.read<ExpenseProvider>();
              final ok = await provider.updatePhotoURL(url);
              if (mounted) {
                setState(() => _savingPhoto = false);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok
                      ? 'Photo updated successfully'
                      : 'Failed to update photo'),
                  backgroundColor: ok ? AppTheme.income : AppTheme.expense,
                ));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ─── Logout Confirm Dialog ────────────────────────────────────────────────────

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Logout?',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
          'Are you sure you want to log out of your account?',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.expense),
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = context.read<ExpenseProvider>();
              await provider.signOut();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  // ─── Delete Account Dialog ────────────────────────────────────────────────────

  void _showDeleteAccountDialog() {
    final passCtrl = TextEditingController();
    bool obscure = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Delete Account',
              style: TextStyle(color: Colors.red)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This will permanently delete your account and ALL your data. This cannot be undone.',
                style:
                    TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  labelStyle:
                      const TextStyle(color: AppTheme.textSecondary),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppTheme.textSecondary,
                    ),
                    onPressed: () => setS(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red),
              onPressed: () async {
                final pass = passCtrl.text;
                if (pass.isEmpty) return;
                Navigator.pop(ctx);
                final provider = context.read<ExpenseProvider>();
                final ok = await provider.deleteAccount(pass);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(provider.errorMessage ??
                        'Failed to delete account'),
                    backgroundColor: AppTheme.expense,
                  ));
                }
              },
              child: const Text('Delete Account'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // watch so UI refreshes after name/photo update
    final provider = context.watch<ExpenseProvider>();
    final name = provider.currentUser?.displayName ?? 'User';
    final photoUrl = provider.currentUser?.photoURL;
    final email = provider.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 12),

            // ── Avatar ────────────────────────────────────────────────────────
            Stack(
              children: [
                _savingPhoto
                    ? Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                            child: CircularProgressIndicator()),
                      )
                    : CircleAvatar(
                        radius: 48,
                        backgroundColor:
                            AppTheme.primary.withOpacity(0.2),
                        backgroundImage:
                            (photoUrl != null && photoUrl.isNotEmpty)
                                ? NetworkImage(photoUrl)
                                : null,
                        child:
                            (photoUrl == null || photoUrl.isEmpty)
                                ? Text(
                                    name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : 'U',
                                    style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 36,
                                    ),
                                  )
                                : null,
                      ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: _showPhotoUrlDialog,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppTheme.bgDark, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 15, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Name ──────────────────────────────────────────────────────────
            _editingName
                ? Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameCtrl,
                          autofocus: true,
                          style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w600),
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            border: UnderlineInputBorder(),
                            contentPadding:
                                EdgeInsets.symmetric(horizontal: 8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      _savingName
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2))
                          : IconButton(
                              icon: const Icon(Icons.check_rounded,
                                  color: AppTheme.income),
                              onPressed: _saveName,
                            ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded,
                            color: AppTheme.textSecondary),
                        onPressed: () => setState(() {
                          _editingName = false;
                          _nameCtrl.text = name;
                        }),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() {
                          _editingName = true;
                          _nameCtrl.text = name;
                        }),
                        child: const Icon(Icons.edit_rounded,
                            size: 17,
                            color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
            const SizedBox(height: 6),

            // ── Email ─────────────────────────────────────────────────────────
            Text(
              email,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 32),

            // ── Stats summary ─────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: Colors.white.withOpacity(0.06)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _statItem(
                      label: 'Transactions',
                      value:
                          provider.transactions.length.toString(),
                      icon: Icons.swap_horiz_rounded,
                      color: AppTheme.accent,
                    ),
                  ),
                  Container(
                      width: 1,
                      height: 40,
                      color: Colors.white.withOpacity(0.08)),
                  Expanded(
                    child: _statItem(
                      label: 'Budgets',
                      value: provider.budgets.length.toString(),
                      icon: Icons.pie_chart_outline_rounded,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // ── Options ───────────────────────────────────────────────────────
            _sectionLabel('Account'),
            const SizedBox(height: 10),

            _optionTile(
              icon: Icons.logout_rounded,
              iconColor: AppTheme.expense,
              title: 'Logout',
              subtitle: 'Sign out of your account',
              onTap: _showLogoutDialog,
            ),
            const SizedBox(height: 8),
            _optionTile(
              icon: Icons.delete_forever_rounded,
              iconColor: Colors.red,
              title: 'Delete Account',
              subtitle: 'Permanently remove all data',
              onTap: _showDeleteAccountDialog,
              titleColor: Colors.red,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ─── Helper Widgets ───────────────────────────────────────────────────────────

  Widget _statItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 12)),
      ],
    );
  }

  Widget _sectionLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _optionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: titleColor ?? AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}