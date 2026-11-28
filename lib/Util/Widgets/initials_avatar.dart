import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Gold of the Nahla Tawseel logo's icon tile, used for the avatar.
const Color _gold = Color(0xFFC49A6C);
const Color _goldLight = Color(0xFFD9B98F);
const Color _ink = Color(0xFF1E150E);

/// "Ahmed Al Rashid" -> "AR", "Ahmed" -> "A". Words that don't start with a
/// letter are skipped; empty when there is no usable name.
String initialsOf(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => RegExp(r'^\p{L}', unicode: true).hasMatch(w))
      .toList();
  if (words.isEmpty) return '';
  String firstLetter(String word) =>
      String.fromCharCode(word.runes.first).toUpperCase();
  return words.length == 1
      ? firstLetter(words.first)
      : firstLetter(words.first) + firstLetter(words.last);
}

/// Round avatar used on the dashboard header and the profile.
///
/// Shows the photo at [imageUrl] when there is one, otherwise a gold circle
/// with the person's initials (a person icon until the name has loaded).
/// The photo also falls back to the initials while it loads or if it fails.
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  final String? imageUrl;
  final double ringWidth;

  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 43,
    this.imageUrl,
    this.ringWidth = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    final String url = (imageUrl ?? '').trim();
    final Widget initials = _InitialsFace(name: name, size: size);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_goldLight, _gold],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35),
          width: ringWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: size * 0.19,
            offset: Offset(0, size * 0.07),
          ),
        ],
      ),
      child: ClipOval(
        child: url.isEmpty
            ? initials
            : Image.network(
                url,
                fit: BoxFit.cover,
                width: size,
                height: size,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : initials,
                errorBuilder: (context, error, stackTrace) => initials,
              ),
      ),
    );
  }
}

class _InitialsFace extends StatelessWidget {
  final String name;
  final double size;

  const _InitialsFace({required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final String initials = initialsOf(name);
    return Center(
      child: initials.isEmpty
          ? Icon(Icons.person_rounded, color: _ink, size: size * 0.53)
          : Text(
              initials,
              maxLines: 1,
              style: GoogleFonts.inter(
                color: _ink,
                fontSize: size * 0.35,
                fontWeight: FontWeight.w700,
                letterSpacing: size * 0.012,
                height: 1.0,
              ),
            ),
    );
  }
}
