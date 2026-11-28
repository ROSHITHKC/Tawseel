import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Controllers/mydelivery_controller.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Validation/invoice_input.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';

// Confirms the delivery of an invoice: its number (typed or scanned) and
// how it was paid, then "Save delivery" at the bottom. After saving, the
// Invoices tab opens.

/// How far the invoice card sits over the bottom of the header.
const double _overlap = 34;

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

class MyDeliveryScreen extends StatelessWidget {
  MyDeliveryScreen({super.key});
  final mydeliveryCntrl = Get.put(MyDeliveryScreenCntrl());

  @override
  Widget build(BuildContext context) {
    // Only the status bar height: with MediaQuery.of the form would rebuild
    // on every frame of the keyboard sliding in and out.
    final double topInset = MediaQuery.viewPaddingOf(context).top;
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the form scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                physics: const ClampingScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(bottom: 20),
                children: [
                  // Header and invoice card are one list item: the card's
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
                              const CoffeeHeaderBar(title: 'My Delivery'),
                              Padding(
                                padding: const EdgeInsets.only(left: 14),
                                child: Text(
                                  'Confirm an invoice was delivered',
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
                        child: _InvoiceCard(
                          controller: mydeliveryCntrl.myDeliveryBarcodeCntlr,
                          onScan: mydeliveryCntrl.scanQRMyDelivery,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Obx(() {
                      // "Other" until another type is picked
                      final String value =
                          mydeliveryCntrl.radioButtonItem.value.isNotEmpty
                              ? mydeliveryCntrl.radioButtonItem.value
                              : 'Other';
                      return _PaymentTypeCard(
                        selected: value,
                        onSelect: (type) =>
                            mydeliveryCntrl.updateSelectedValue(type, type),
                      );
                    }),
                  ),
                ],
              ),
            ),
            CoffeeBottomBar(
              child: Obx(
                () => CoffeeActionButton(
                  icon: Icons.local_shipping_rounded,
                  label: 'Save delivery',
                  busyLabel: 'Saving…',
                  busy: mydeliveryCntrl.isLoading.value,
                  onTap: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    if (!mydeliveryCntrl.isLoading.value) {
                      mydeliveryCntrl.postDeliveryInvoices();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Invoice number

/// The invoice number, large, with the scan button beside it.
class _InvoiceCard extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onScan;

  const _InvoiceCard({required this.controller, required this.onScan});

  @override
  Widget build(BuildContext context) {
    const UnderlineInputBorder line = UnderlineInputBorder(
      borderSide: BorderSide(color: DocColors.chipBorder, width: 1.5),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Invoice number',
            style: _inter(12.5, FontWeight.w600, DocColors.muted),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  // Digits only; a minus sign or letters can't be typed
                  inputFormatters: const [InvoiceNumberInputFormatter()],
                  textInputAction: TextInputAction.done,
                  cursorColor: AppColors.customClr,
                  style: _inter(28, FontWeight.w700, DocColors.ink,
                      letterSpacing: 0.5, features: _tabular),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Type or scan',
                    hintStyle: _inter(22, FontWeight.w600,
                        const Color(0xFFD5CCC1)),
                    contentPadding: const EdgeInsets.only(top: 6, bottom: 10),
                    border: line,
                    enabledBorder: line,
                    focusedBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: AppColors.customClr, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _ScanButton(onTap: onScan),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'As printed on the invoice, or scan its code',
            style: _inter(12, FontWeight.w400, DocColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Dark square button that opens the scanner.
class _ScanButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ScanButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(14);
    return Tooltip(
      message: 'Scan the invoice code',
      child: Material(
        color: DocColors.selected,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: const SizedBox(
            width: 52,
            height: 52,
            child: Icon(
              Icons.qr_code_scanner_rounded,
              color: Color(0xFFE3C9A3),
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Payment type

/// How the invoice was paid: "Other" or "Paid at shop" (sent as "Shop").
class _PaymentTypeCard extends StatelessWidget {
  final String selected;
  final void Function(String type) onSelect;

  const _PaymentTypeCard({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Payment type',
            style: _inter(14.5, FontWeight.w700, DocColors.ink),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TypeButton(
                  label: 'Other',
                  icon: Icons.more_horiz_rounded,
                  selected: selected == 'Other',
                  onTap: () => onSelect('Other'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TypeButton(
                  label: 'Paid at shop',
                  icon: Icons.storefront_rounded,
                  selected: selected == 'Shop',
                  onTap: () => onSelect('Shop'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label,
    required this.icon,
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
      button: true,
      child: Material(
        color: selected ? DocColors.selected : Colors.white,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox(
            height: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? const Color(0xFFE3C9A3) : DocColors.bronze,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(
                    13,
                    FontWeight.w600,
                    selected ? Colors.white : DocColors.text,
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
