import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elite_services_hub/services/auth_service.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/widgets/app_dialogs.dart';

/// Shared dialogs for Change Password and Account Deletion with full controller lifecycle cleanup.
class ProfileSecurityDialogs {
  static Future<void> showChangePassword(
    BuildContext context, {
    required AuthService authService,
    required Color primaryColor,
  }) {
    return AppDialogs.showAnimated(
      context: context,
      builder: (_) => _ChangePasswordDialog(
        authService: authService,
        primaryColor: primaryColor,
      ),
    );
  }

  static Future<void> showDeleteAccount(
    BuildContext context, {
    required AuthService authService,
  }) {
    return AppDialogs.showAnimated(
      context: context,
      builder: (_) => _DeleteAccountDialog(authService: authService),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  final AuthService authService;
  final Color primaryColor;

  const _ChangePasswordDialog({
    required this.authService,
    required this.primaryColor,
  });

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _submitting = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: AppColors.mintSurface, shape: BoxShape.circle),
            child: Icon(Icons.lock_reset_rounded, color: widget.primaryColor, size: 22),
          ),
          const SizedBox(width: 10),
          Text("Change Password", style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _currentCtrl,
            obscureText: _obscureCurrent,
            decoration: InputDecoration(
              labelText: "Current Password",
              suffixIcon: IconButton(
                icon: Icon(_obscureCurrent ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _newCtrl,
            obscureText: _obscureNew,
            decoration: InputDecoration(
              labelText: "New Password (8+ chars, letters & numbers)",
              suffixIcon: IconButton(
                icon: Icon(_obscureNew ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _confirmCtrl,
            obscureText: _obscureConfirm,
            decoration: InputDecoration(
              labelText: "Confirm New Password",
              suffixIcon: IconButton(
                icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: widget.primaryColor),
          onPressed: _submitting
              ? null
              : () async {
                  final cur = _currentCtrl.text.trim();
                  final next = _newCtrl.text.trim();
                  final conf = _confirmCtrl.text.trim();
                  if (cur.isEmpty || !AppValidators.isStrongPassword(next) || next != conf) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Password must be 8+ chars with letters & numbers, and match confirmation."),
                      ),
                    );
                    return;
                  }
                  setState(() => _submitting = true);
                  try {
                    await widget.authService.changePassword(currentPassword: cur, newPassword: next);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Password updated successfully!"),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      setState(() => _submitting = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
                      );
                    }
                  }
                },
          child: Text(_submitting ? "Updating..." : "Update", style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  final AuthService authService;

  const _DeleteAccountDialog({required this.authService});

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _deleting = false;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: const Icon(Icons.delete_forever_rounded, color: AppColors.danger, size: 22),
          ),
          const SizedBox(width: 10),
          Text(
            "Delete Account",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.danger),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Enter your current password to permanently delete your account and active listings. This cannot be undone.",
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _passCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: "Current Password",
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: _deleting
              ? null
              : () async {
                  final pwd = _passCtrl.text.trim();
                  if (pwd.isEmpty) return;
                  setState(() => _deleting = true);
                  try {
                    await widget.authService.deleteAccount(currentPassword: pwd);
                    if (context.mounted) {
                      Navigator.pop(context);
                      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                    }
                  } catch (e) {
                    if (context.mounted) {
                      setState(() => _deleting = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Delete failed: $e"), backgroundColor: Colors.red),
                      );
                    }
                  }
                },
          child: Text(
            _deleting ? "Deleting..." : "Delete Permanently",
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
