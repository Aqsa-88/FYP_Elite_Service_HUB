import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/provider_trust_service.dart';
import '../theme/app_theme.dart';
import '../utils/image_utils.dart';

/// Displays Provider KYC & Gold Pro / Rising Star tier badge (GAP 9 & 12).
class ProviderTierBadge extends StatelessWidget {
  final double rating;
  final bool kycVerified;
  final String? skillTitle;

  const ProviderTierBadge({
    super.key,
    required this.rating,
    required this.kycVerified,
    this.skillTitle,
  });

  @override
  Widget build(BuildContext context) {
    final tier = ProviderTrustService.computeProviderTier(
      rating: rating,
      kycVerified: kycVerified,
    );
    final bgColor = tier.isGold
        ? AppTheme.warningSurfaceColor(context)
        : (kycVerified
            ? AppTheme.successSurfaceColor(context)
            : AppTheme.chipBgColor(context));
    final fgColor = tier.isGold
        ? AppTheme.warningTextColor(context)
        : (kycVerified
            ? AppTheme.successTextColor(context)
            : AppTheme.mutedTextColor(context));

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                tier.isGold
                    ? Icons.workspace_premium_rounded
                    : (kycVerified ? Icons.verified_rounded : Icons.person_outline_rounded),
                size: 13,
                color: fgColor,
              ),
              const SizedBox(width: 4),
              Text(
                tier.label,
                style: GoogleFonts.poppins(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
        if (skillTitle != null && skillTitle!.trim().isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.mintSurfaceColor(context),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              skillTitle!,
              style: GoogleFonts.poppins(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.accentColor(context),
              ),
            ),
          ),
      ],
    );
  }
}

/// Customer-facing Work Portfolio Gallery with tap-to-zoom preview (GAP 10).
class ProviderPortfolioGallery extends StatelessWidget {
  final List<String> images;

  const ProviderPortfolioGallery({super.key, required this.images});

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          'Past Work Portfolio',
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.textColor(context),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => _showZoom(context, images[i]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ImageUtils.buildImage(
                  images[i],
                  width: 96,
                  height: 82,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showZoom(BuildContext context, String src) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: ImageUtils.buildImage(src, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

/// Provider Profile card to submit CNIC/Skill KYC and manage up to 3 portfolio photos (GAP 9 & 10).
class ProviderTrustSetupCard extends StatefulWidget {
  final String kycStatus;
  final String? initialSkill;
  final List<String> initialPortfolio;
  final ProviderTrustService trustService;
  final VoidCallback onUpdated;

  const ProviderTrustSetupCard({
    super.key,
    required this.kycStatus,
    this.initialSkill,
    required this.initialPortfolio,
    required this.trustService,
    required this.onUpdated,
  });

  @override
  State<ProviderTrustSetupCard> createState() => _ProviderTrustSetupCardState();
}

class _ProviderTrustSetupCardState extends State<ProviderTrustSetupCard> {
  final _cnicCtrl = TextEditingController();
  late final TextEditingController _skillCtrl;
  String _docBase64 = '';
  bool _busy = false;
  late List<String> _portfolio;

  @override
  void initState() {
    super.initState();
    _skillCtrl = TextEditingController(text: widget.initialSkill ?? '');
    _portfolio = List<String>.from(widget.initialPortfolio);
  }

  @override
  void dispose() {
    _cnicCtrl.dispose();
    _skillCtrl.dispose();
    super.dispose();
  }

  Future<String?> _pickCompressedBase64() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 700,
      maxHeight: 700,
      imageQuality: 65,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    return base64Encode(bytes);
  }

  Future<void> _submitKyc() async {
    setState(() => _busy = true);
    try {
      await widget.trustService.submitKyc(
        cnicLast4: _cnicCtrl.text,
        skillTitle: _skillCtrl.text,
        docBase64: _docBase64,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('KYC submitted for Admin verification!'), backgroundColor: Colors.green),
        );
      }
      widget.onUpdated();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'.replaceAll('Exception: ', '')), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addWorkPhoto() async {
    final b64 = await _pickCompressedBase64();
    if (b64 == null) return;
    setState(() => _busy = true);
    try {
      final updated = await widget.trustService.addPortfolioPhoto(b64, _portfolio);
      if (mounted) setState(() => _portfolio = updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'.replaceAll('Exception: ', '')), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final verified = widget.kycStatus.toLowerCase() == 'verified';
    final pending = widget.kycStatus.toLowerCase() == 'pending';

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.canvasColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'KYC Verification & Work Portfolio',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textColor(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: verified
                      ? AppTheme.successSurfaceColor(context)
                      : (pending ? AppTheme.warningSurfaceColor(context) : AppTheme.chipBgColor(context)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.kycStatus == 'None' ? 'Unverified' : widget.kycStatus,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: verified
                        ? AppTheme.successTextColor(context)
                        : (pending ? AppTheme.warningTextColor(context) : AppTheme.mutedTextColor(context)),
                  ),
                ),
              ),
            ],
          ),
          if (!verified) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _skillCtrl,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Primary Skill (e.g. Certified Electrician)',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cnicCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    decoration: const InputDecoration(
                      isDense: true,
                      counterText: '',
                      labelText: 'CNIC Last 4 Digits',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () async {
                          final b64 = await _pickCompressedBase64();
                          if (b64 != null && mounted) setState(() => _docBase64 = b64);
                        },
                  icon: Icon(_docBase64.isEmpty ? Icons.upload_file : Icons.check_circle, size: 16),
                  label: Text(_docBase64.isEmpty ? 'ID Photo' : 'Selected'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: _busy ? null : _submitKyc,
                child: Text(_busy ? 'Saving...' : (pending ? 'Resubmit KYC' : 'Submit KYC')),
              ),
            ),
          ],
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Past Work Photos (${_portfolio.length}/${ProviderTrustService.maxPortfolioPhotos})',
                style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textColor(context)),
              ),
              if (_portfolio.length < ProviderTrustService.maxPortfolioPhotos)
                TextButton.icon(
                  onPressed: _busy ? null : _addWorkPhoto,
                  icon: const Icon(Icons.add_a_photo_outlined, size: 16),
                  label: const Text('Add Photo'),
                ),
            ],
          ),
          if (_portfolio.isNotEmpty)
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _portfolio.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ImageUtils.buildImage(_portfolio[i], width: 84, height: 76, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: GestureDetector(
                        onTap: _busy
                            ? null
                            : () async {
                                setState(() => _busy = true);
                                try {
                                  final updated = await widget.trustService
                                      .removePortfolioPhoto(i, _portfolio);
                                  if (mounted) setState(() => _portfolio = updated);
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '$e'.replaceAll('Exception: ', ''),
                                        ),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                } finally {
                                  if (mounted) setState(() => _busy = false);
                                }
                              },
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 14, color: Colors.white),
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
}
