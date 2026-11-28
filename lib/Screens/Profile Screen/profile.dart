import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Screens/Splash%20Screen/splash.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Widgets/initials_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../Controllers/profile_controller.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';

//----------------------------------------------------------- Profile colours

class _P {
  static const Color ink = Color(0xFF100B07); // names and values
  static const Color muted = Color(0xFF5F5A54); // labels
  static const Color hairline = Color(0xFFEBE7E4); // row dividers
  static const Color cardBorder = Color(0xFFEBE7DE);
  static const Color shadow = Color(0xFF342619);
  static const Color iconBg = Color(0xFFF6EFE5); // beige icon tiles
  static const Color icon = Color(0xFF6F5B42);
  static const Color red = Color(0xFFB3261E); // log out
}

// How far the details card sits over the bottom of the header
const double _overlap = 28;

//----------------------------------------------------------- Profile screen

/// The salesman's profile: photo or initials, name and branch in the header,
/// contact details, and log out. Pull down to load the details again.
class ProfileScreen extends StatelessWidget {
  ProfileScreen({super.key});
  final profileCntrl = Get.put(ProfileScreenCntrl());

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the page scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: AppColors.page,
        body: GetBuilder<ProfileScreenCntrl>(builder: (cntrl) {
          final bool loading = cntrl.isLoading.value;
          final String name = (cntrl.employee ?? '').trim();
          // Nothing came back from the server (or it failed)
          final bool notLoaded = !loading && name.isEmpty;
          return RefreshIndicator(
            color: AppColors.customClr,
            edgeOffset: media.padding.top,
            onRefresh: () => cntrl.getProfileData(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              padding: EdgeInsets.only(bottom: media.padding.bottom + 28),
              children: [
                // Header and card are one list item, so the part of the
                // card over the header still gets taps.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileHeader(
                      topInset: media.padding.top,
                      name: name,
                      imageUrl: cntrl.profileImage,
                      branch: cntrl.branchName,
                      loading: loading,
                    ),
                    Transform.translate(
                      offset: const Offset(0, -_overlap),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _DetailsCard(
                              loading: loading,
                              note: notLoaded
                                  ? "Couldn't load your profile. Pull down to "
                                      "try again."
                                  : null,
                              rows: [
                                _Detail(
                                  icon: Icons.call_rounded,
                                  label: 'Mobile',
                                  value: cntrl.mobile,
                                ),
                                _Detail(
                                  icon: Icons.mail_rounded,
                                  label: 'Email',
                                  value: cntrl.email,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _LogoutButton(onTap: () => _confirmLogout(context)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  /// Asks first: after logging out, signing in again needs a new SMS code.
  Future<void> _confirmLogout(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Log out?',
          style: GoogleFonts.inter(
            color: _P.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          "You'll need a new code sent to your mobile to sign in again.",
          style: GoogleFonts.inter(
            color: _P.muted,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: AppColors.customClr,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Log out',
              style: GoogleFonts.inter(
                color: _P.red,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('UserToken');
    await prefs.remove('dashboardUserName');
    Get.offAll(() => SplashScreen(), transition: Transition.cupertinoDialog);
  }
}

//----------------------------------------------------------- Header

class _ProfileHeader extends StatelessWidget {
  final double topInset;
  final String name;
  final String? imageUrl;
  final String branch;
  final bool loading;

  const _ProfileHeader({
    required this.topInset,
    required this.name,
    required this.imageUrl,
    required this.branch,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    const double avatarSize = 92;
    return Stack(
      children: [
        const Positioned.fill(child: CoffeeHeaderBackground()),
        Padding(
          padding: EdgeInsets.fromLTRB(8, topInset + 4, 8, 26 + _overlap),
          child: Column(
            children: [
              // Back button, with the title centred over the page
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Get.back(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Profile',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 10),
              if (loading && name.isEmpty)
                const ShimmerBones(
                  onDark: true,
                  child: Bone.circle(size: avatarSize),
                )
              else
                InitialsAvatar(
                  name: name,
                  imageUrl: imageUrl,
                  size: avatarSize,
                  ringWidth: 3,
                ),
              const SizedBox(height: 14),
              if (loading && name.isEmpty)
                const ShimmerBones(
                  onDark: true,
                  child: Bone(width: 180, height: 22, radius: 8),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    name.isNotEmpty ? name.toUpperCase() : 'Your profile',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                      height: 1.2,
                    ),
                  ),
                ),
              if (branch.isNotEmpty) ...[
                const SizedBox(height: 10),
                _BranchChip(branch: branch),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _BranchChip extends StatelessWidget {
  final String branch;
  const _BranchChip({required this.branch});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.storefront_outlined,
            size: 15,
            color: Colors.white.withValues(alpha: 0.9),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              branch,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Details card

class _Detail {
  final IconData icon;
  final String label;
  final String? value;
  const _Detail({required this.icon, required this.label, this.value});
}

class _DetailsCard extends StatelessWidget {
  final List<_Detail> rows;
  final bool loading;
  final String? note;

  const _DetailsCard({required this.rows, required this.loading, this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _P.cardBorder),
        boxShadow: [
          BoxShadow(
            color: _P.shadow.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Contact details',
            style: GoogleFonts.inter(
              color: _P.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < rows.length; i++)
            _DetailRow(
              detail: rows[i],
              loading: loading,
              divider: i < rows.length - 1,
            ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 16, color: _P.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      note!,
                      style: GoogleFonts.inter(
                        color: _P.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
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

class _DetailRow extends StatelessWidget {
  final _Detail detail;
  final bool loading;
  final bool divider;

  const _DetailRow({
    required this.detail,
    required this.loading,
    required this.divider,
  });

  @override
  Widget build(BuildContext context) {
    final String value = (detail.value ?? '').trim();
    final bool missing = value.isEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: divider
            ? const Border(bottom: BorderSide(color: _P.hairline))
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _P.iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(detail.icon, size: 19, color: _P.icon),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detail.label,
                  style: GoogleFonts.inter(
                    color: _P.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                if (missing && loading)
                  const ShimmerBones(
                    child: Bone(width: 150, height: 14, radius: 7),
                  )
                else
                  Text(
                    missing ? 'Not added' : value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: missing ? _P.muted : _P.ink,
                      fontSize: 14.5,
                      fontWeight: missing ? FontWeight.w500 : FontWeight.w600,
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

//----------------------------------------------------------- Log out

class _LogoutButton extends StatelessWidget {
  final VoidCallback onTap;
  const _LogoutButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: _P.red.withValues(alpha: 0.06),
        highlightColor: _P.red.withValues(alpha: 0.04),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _P.red.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.logout_rounded, color: _P.red, size: 19),
              const SizedBox(width: 8),
              Text(
                'Log out',
                style: GoogleFonts.inter(
                  color: _P.red,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
