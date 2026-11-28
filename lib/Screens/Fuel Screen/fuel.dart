import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/fuel_controller.dart';
import '../Fuel History Screen/fuelhistory.dart';
import 'package:nahlatawsil/Util/Validation/amount_input.dart';

// A new fuel entry: the amount, the station and a note, then Save. History
// (top right) opens the past entries.

/// How far the amount card sits over the bottom of the header.
const double _overlap = 40;

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

TextStyle _inter(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  double? letterSpacing,
  List<FontFeature>? features,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    fontFeatures: features,
  );
}

/// One station button: [value] is what gets saved (the same values as
/// before).
class _Station {
  final int id;
  final String value;
  final String label;
  final IconData icon;

  const _Station(this.id, this.value, this.label, this.icon);
}

const List<_Station> _stations = [
  _Station(1, 'SASCO', 'SASCO', Icons.local_gas_station_rounded),
  _Station(2, 'SAHEL', 'SAHEL', Icons.local_gas_station_rounded),
  _Station(3, 'ALDREES', 'ALDREES', Icons.local_gas_station_rounded),
  _Station(4, 'NAFT', 'NAFT', Icons.local_gas_station_rounded),
  _Station(5, 'OTHER', 'Other', Icons.more_horiz_rounded),
];

class FuelScreen extends StatelessWidget {
  final String? currencY;
  FuelScreen({super.key, this.currencY});
  final fuelCntrl = Get.put(FuelScreenCntrl());

  @override
  Widget build(BuildContext context) {
    // Only the status bar and home indicator: with MediaQuery.of the screen
    // would rebuild on every frame of the keyboard sliding in and out.
    final double topInset = MediaQuery.viewPaddingOf(context).top;
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the form scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<FuelScreenCntrl>(builder: (_) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  physics: const ClampingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: 20),
                  children: [
                    // Header and amount card are one list item: the card's
                    // top sits over the header and still gets taps.
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DocHeader(
                          topInset: topInset,
                          overlap: _overlap,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CoffeeHeaderBar(
                                  title: 'Fuel',
                                  trailing: HeaderPillButton(
                                    icon: Icons.receipt_long_rounded,
                                    label: 'History',
                                    onTap: _openHistory,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(left: 14),
                                  child: Text(
                                    'New fuel entry',
                                    style: _inter(13, FontWeight.w400,
                                        Colors.white.withValues(alpha: 0.75)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _AmountCard(
                            controller: fuelCntrl.amountController,
                            currency: (currencY ?? '').trim().toUpperCase(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _StationCard(
                        selected: fuelCntrl.stationNameController.text,
                        onSelect: fuelCntrl.selectStation,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _NotesCard(controller: fuelCntrl.notesController),
                    ),
                  ],
                ),
              ),
              CoffeeBottomBar(
                child: Obx(
                  () => CoffeeActionButton(
                    icon: Icons.check_rounded,
                    label: 'Save fuel entry',
                    busyLabel: 'Saving…',
                    busy: fuelCntrl.isLoading.value,
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      fuelCntrl.postFuelTransaction(currencY: currencY);
                    },
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  void _openHistory() {
    Get.to(() => FuelHistoryScreen(currencY: currencY),
        transition: Transition.cupertinoDialog);
  }
}

//----------------------------------------------------------- Amount

/// The amount, large, with the riyal symbol (or the currency code).
class _AmountCard extends StatelessWidget {
  final TextEditingController controller;
  final String currency;

  const _AmountCard({required this.controller, required this.currency});

  @override
  Widget build(BuildContext context) {
    final Widget? mark = currency.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(right: 10),
            child: currency == 'SAR'
                ? Image.asset(
                    'assets/images/SAR.png',
                    height: 24,
                    color: DocColors.ink,
                    colorBlendMode: BlendMode.srcIn,
                    semanticLabel: 'SAR',
                  )
                : Text(
                    currency,
                    style: _inter(18, FontWeight.w600, DocColors.muted),
                  ),
          );
    const UnderlineInputBorder line = UnderlineInputBorder(
      borderSide: BorderSide(color: DocColors.chipBorder, width: 1.5),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Amount',
            style: _inter(12.5, FontWeight.w600, DocColors.muted),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            // Decimal keypad, so halalas can be entered.
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [AmountInputFormatter()],
            textInputAction: TextInputAction.next,
            cursorColor: AppColors.customClr,
            style: _inter(32, FontWeight.w700, DocColors.ink,
                letterSpacing: -0.3, features: _tabular),
            decoration: InputDecoration(
              isDense: true,
              hintText: '0.00',
              hintStyle: _inter(32, FontWeight.w700, const Color(0xFFD5CCC1),
                  letterSpacing: -0.3),
              prefixIcon: mark,
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 0, minHeight: 0),
              contentPadding: const EdgeInsets.only(top: 6, bottom: 10),
              border: line,
              enabledBorder: line,
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.customClr, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'As on the station receipt',
            style: _inter(12, FontWeight.w400, DocColors.muted),
          ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Station

class _StationCard extends StatelessWidget {
  final String selected;
  final void Function(int id, String value) onSelect;

  const _StationCard({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Fuel station',
            style: _inter(14.5, FontWeight.w700, DocColors.ink),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const double gap = 10;
              // Three buttons a row
              final double width =
                  ((constraints.maxWidth - gap * 2) / 3).floorToDouble();
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final _Station station in _stations)
                    SizedBox(
                      width: width,
                      child: _StationButton(
                        station: station,
                        selected: station.value == selected,
                        onTap: () => onSelect(station.id, station.value),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StationButton extends StatelessWidget {
  final _Station station;
  final bool selected;
  final VoidCallback onTap;

  const _StationButton({
    required this.station,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? DocColors.selected : DocColors.chipBorder,
      ),
    );
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? DocColors.selected : Colors.white,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  station.icon,
                  size: 20,
                  color: selected ? const Color(0xFFE3C9A3) : DocColors.bronze,
                ),
                const SizedBox(height: 5),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    station.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(12.5, FontWeight.w700,
                        selected ? Colors.white : DocColors.text,
                        letterSpacing: 0.3),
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

//----------------------------------------------------------- Notes

class _NotesCard extends StatelessWidget {
  final TextEditingController controller;

  const _NotesCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(14);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Saving needs a note ("Type a note."), so the label says so
          Text.rich(
            TextSpan(
              text: 'Notes',
              style: _inter(14.5, FontWeight.w700, DocColors.ink),
              children: [
                TextSpan(
                  text: '  required',
                  style: _inter(12, FontWeight.w600, DocColors.bronze),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            minLines: 2,
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            cursorColor: AppColors.customClr,
            style: _inter(14, FontWeight.w500, DocColors.ink, height: 1.4),
            decoration: InputDecoration(
              filled: true,
              fillColor: DocColors.beige,
              hintText: 'Type notes, e.g. full tank',
              hintStyle: _inter(14, FontWeight.w400, DocColors.hint),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: const BorderSide(
                  color: AppColors.customClr,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
