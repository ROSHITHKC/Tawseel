import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';

/// "Today", "Yesterday", "Wed, 26 Nov", or "26 Nov 2025" in another year.
String dayLabel(DateTime date) {
  final DateTime now = DateTime.now();
  final int days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(date.year, date.month, date.day))
      .inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  return shortDay(date);
}

/// "Wed, 26 Nov", or "26 Nov 2025" in another year.
String shortDay(DateTime date) {
  if (date.year == DateTime.now().year) {
    return DateFormat('EEE, d MMM').format(date);
  }
  return DateFormat('d MMM yyyy').format(date);
}

// Small pieces shared by the redesigned coffee screens (My Vehicle, Fuel,
// Collection, Outstanding, Sales Return): the top row of the header, a
// header pill button, icon tiles and the main button.

/// Back arrow and white title, with an optional widget on the right: the top
/// row of the coffee headers.
class CoffeeHeaderBar extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const CoffeeHeaderBar({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final Widget? end = trailing;
    return Row(
      children: [
        const DocBackButton(),
        const SizedBox(width: 2),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (end != null) end,
      ],
    );
  }
}

/// See-through pill with an icon and a label, for the coffee headers
/// ("History").
class HeaderPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const HeaderPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      shape: StadiumBorder(
        side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 34,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.9)),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The day a list shows, with a calendar icon; opens the date picker.
class HeaderDatePill extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const HeaderDatePill({super.key, required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Pick a date. Showing ${DateFormat('d MMMM yyyy').format(date)}',
      onTap: onTap,
      excludeSemantics: true,
      child: HeaderPillButton(
        icon: Icons.calendar_month_rounded,
        label: dayLabel(date),
        onTap: onTap,
      ),
    );
  }
}

/// White search box with a clear button.
class CoffeeSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const CoffeeSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    // Rebuilt as the text changes, for the clear button
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return TextField(
          controller: controller,
          onChanged: onChanged,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.search,
          cursorColor: AppColors.customClr,
          style: GoogleFonts.inter(
            color: DocColors.ink,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(
              color: DocColors.hint,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: DocColors.hint,
              size: 21,
            ),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(
                      Icons.close_rounded,
                      color: DocColors.hint,
                      size: 20,
                    ),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
            contentPadding: const EdgeInsets.fromLTRB(4, 15, 16, 15),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: DocColors.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: DocColors.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: AppColors.customClr,
                width: 1.5,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Beige rounded tile with a bronze icon, for card and row headings.
class CoffeeIconTile extends StatelessWidget {
  final IconData icon;
  final double size;

  const CoffeeIconTile({super.key, required this.icon, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: DocColors.beige,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.48, color: DocColors.bronze),
    );
  }
}

/// Coffee gradient button with an icon; a spinner and [busyLabel] while
/// [busy], when it can't be tapped. (The sign-in screens use their own
/// CoffeeButton in coffee_button.dart.)
class CoffeeActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? busyLabel;
  final bool busy;
  final VoidCallback? onTap;

  const CoffeeActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.busyLabel,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    // With nothing to do yet (no onTap) it shows faded
    final bool disabled = onTap == null && !busy;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: disabled ? 0.45 : 1,
      child: _gradient(radius, disabled),
    );
  }

  Widget _gradient(BorderRadius radius, bool disabled) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(colors: AppColors.coffeeGradient),
        boxShadow: disabled
            ? null
            : [
                BoxShadow(
                  color: AppColors.customClr.withValues(alpha: 0.30),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: busy ? null : onTap,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (busy)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    else
                      Icon(icon, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        busy ? (busyLabel ?? label) : label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Beige button for the second choice next to a [CoffeeActionButton]
/// ("Cancel"). Faded without [onTap].
class CoffeeSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const CoffeeSecondaryButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    return Material(
      color: DocColors.beige,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: onTap == null ? DocColors.hint : DocColors.text,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// White bar at the bottom of a form screen holding its main button. It
/// stays above the keyboard.
class CoffeeBottomBar extends StatelessWidget {
  final Widget child;

  const CoffeeBottomBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // Only the bottom padding, not every keyboard frame
    final double bottom = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: DocColors.hairline)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottom),
        child: child,
      ),
    );
  }
}
