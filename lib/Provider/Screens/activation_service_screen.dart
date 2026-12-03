import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/theme/app_theme.dart';

class ActivationServiceScreen extends StatefulWidget {
  final ServiceModel? service;
  const ActivationServiceScreen({super.key, this.service});

  @override
  State<ActivationServiceScreen> createState() => _ActivationServiceScreenState();
}

class _ActivationServiceScreenState extends State<ActivationServiceScreen> {
  final Color primaryColor = const Color(0xFF00675B);
  final Color lightGreenBg = const Color(0xFFE0F2F1);
  bool _sending = false;
  bool _sent = false;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please Login")));
    }

    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    final argService = widget.service ?? (rawArgs is ServiceModel ? rawArgs : null);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(context, title: "Activation Service"),
      body: StreamBuilder<List<ServiceModel>>(
        stream: FirestoreService().getProviderServices(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && argService == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final services = snapshot.data ?? [];
          final target = argService ??
              services.firstWhere(
                (s) => !s.isActive && (s.approvedStatus ?? '').trim().toLowerCase() != 'approved',
                orElse: () => ServiceModel(
                        id: '',
                        title: '',
                        description: '',
                        price: '0',
                        location: '',
                        categoryId: '',
                        providerId: user.uid,
                      ),
              );

          if (target.id.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  "All of your services are already active and approved!",
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _HoverWrapper(child: _buildActivationAlertCard(target)),
                const SizedBox(height: 20),
                _HoverWrapper(child: _buildServiceDetailsCard(context, target, user.displayName ?? 'Provider')),
                const SizedBox(height: 36),
                AnimatedButton(
                  onPressed: _sending
                      ? null
                      : () async {
                          setState(() => _sending = true);
                          try {
                            await FirestoreService().requestServiceActivation(target);
                            if (mounted) {
                              setState(() {
                                _sending = false;
                                _sent = true;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Activation request sent to Admin!"),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              setState(() => _sending = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
                              );
                            }
                          }
                        },
                  text: _sending ? "Sending Request..." : "Request Admin Permission",
                  color: primaryColor,
                ),
                const SizedBox(height: 16),
                if (_sent)
                  Text(
                    "Your request has been sent to Admin.\nPlease wait for approval.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildActivationAlertCard(ServiceModel target) {
    final statusLabel = target.isActive ? "Active (${target.approvedStatus ?? 'Approved'})" : "Inactive (${target.approvedStatus ?? 'Pending'})";
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Activation Status", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(height: 10),
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: lightGreenBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: primaryColor, width: 1.5),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: primaryColor, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    target.isActive
                        ? "Status: $statusLabel. This service is currently visible to customers."
                        : "Status: $statusLabel. Request Admin review to activate and make this service live.",
                    style: const TextStyle(color: Color(0xFF006666), fontSize: 14, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceDetailsCard(BuildContext context, ServiceModel data, String providerName) {
    final dateStr = data.createdDate != null
        ? DateFormat('dd MMM yyyy').format(data.createdDate!)
        : 'Recent';
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Service Info:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/add_services', arguments: data),
                icon: Icon(Icons.edit, size: 18, color: primaryColor),
                label: Text("Edit", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  backgroundColor: primaryColor.withValues(alpha: 0.1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          _buildDetailRow("Service Name:", data.title),
          _buildDetailRow("Provider:", providerName),
          _buildDetailRow("Price:", "PKR ${data.price}"),
          _buildDetailRow("Status:", data.approvedStatus ?? 'Pending'),
          _buildDetailRow("Location:", data.location, icon: Icons.location_on),
          _buildDetailRow("Created:", dateStr),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: TextStyle(fontWeight: FontWeight.w500, color: AppTheme.mutedTextColor(context)))),
          const Text(": "),
          Expanded(
            child: Row(
              children: [
                if (icon != null) Icon(icon, size: 16, color: primaryColor),
                if (icon != null) const SizedBox(width: 4),
                Expanded(child: Text(value, style: TextStyle(color: AppTheme.textColor(context)))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HoverWrapper extends StatefulWidget {
  final Widget child;
  const _HoverWrapper({required this.child});

  @override
  State<_HoverWrapper> createState() => _HoverWrapperState();
}

class _HoverWrapperState extends State<_HoverWrapper> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: _isHovered ? (Matrix4.identity()..scale(1.02)..translate(0, -3)) : Matrix4.identity(),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: _isHovered ? Colors.black12 : Colors.black.withValues(alpha: 0.05),
              blurRadius: _isHovered ? 12 : 6,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}
