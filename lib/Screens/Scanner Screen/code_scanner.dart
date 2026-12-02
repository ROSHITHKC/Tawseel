import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart'
    show
        Barcode,
        BarcodeCapture,
        BarcodeFormat,
        DetectionSpeed,
        MobileScanner,
        MobileScannerController,
        MobileScannerErrorCode,
        MobileScannerException,
        MobileScannerState,
        TorchState;
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Validation/invoice_input.dart';
import 'package:permission_handler/permission_handler.dart' show openAppSettings;

// The invoice scanner. It uses mobile_scanner: Google ML Kit on Android
// (bundled in the app, so it works at once and offline) and Apple Vision on
// iPhone. It replaced simple_barcode_scanner, whose Android engine (the old
// Google Mobile Vision library) missed codes on some phones.

/// Opens the camera to scan an invoice barcode. Returns the invoice number
/// (digits only), or null when the user goes back without one. "Type
/// number" on the scanner returns a typed number the same way. Never
/// returns "-1" or anything else that isn't an invoice number.
Future<String?> scanInvoiceCode() async {
  final String? code = await Get.to<String>(
    () => const CodeScannerPage(),
    transition: Transition.downToUp,
  );
  return cleanInvoiceNumber(code);
}

// Colours of the scanner page
const Color _gold = Color(0xFFD9B98F); // scan line
const Color _green = Color(0xFF4CC38A); // frame once a code is read
const Color _scrim = Color(0x99000000); // darkens the camera outside the frame

/// Full-screen camera scanner.
///
/// - Reads every barcode and QR format, but only uses a code that is an
///   invoice number: digits only. Other codes (for example the ZATCA tax QR)
///   are skipped, and line barcodes are preferred when both are in view.
/// - A line barcode must read the same twice in a row before it is used, so
///   a misread never goes through. QR codes are used at once.
/// - Tap the screen to focus; the light button turns on the torch.
/// - "Type number" lets the user enter the number when a code won't scan.
class CodeScannerPage extends StatefulWidget {
  final String title;
  final String hint;
  final String manualTitle;
  final TextInputType manualKeyboard;

  const CodeScannerPage({
    super.key,
    this.title = 'Scan invoice',
    this.hint = 'Place the invoice barcode inside the frame',
    this.manualTitle = 'Invoice number',
    this.manualKeyboard = TextInputType.number,
  });

  @override
  State<CodeScannerPage> createState() => _CodeScannerPageState();
}

/// The code chosen from one camera frame.
class _Pick {
  final String value;
  final bool linear;
  const _Pick(this.value, this.linear);
}

class _CodeScannerPageState extends State<CodeScannerPage>
    with SingleTickerProviderStateMixin {
  final MobileScannerController _controller = MobileScannerController(
    // Results come every 200 ms while a code is in view, which the
    // read-twice check needs
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 200,
    // Android: twice the default 640x480, for thin barcode lines
    cameraResolution: const Size(1280, 720),
    // Android: zooms in by itself when the code is small or far away
    autoZoom: true,
  );

  late final AnimationController _line = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  // 2D codes have error correction; everything else is a line barcode
  static final Set<BarcodeFormat> _twoD = {
    BarcodeFormat.qrCode,
    BarcodeFormat.microQrCode,
    BarcodeFormat.dataMatrix,
    BarcodeFormat.pdf417,
    BarcodeFormat.aztec,
    BarcodeFormat.maxiCode,
  };

  String? _found; // the number, once read
  bool _typing = false; // the Type number dialog is open
  String? _pending; // a line barcode read once, waiting for a second read
  DateTime _pendingAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _notice; // short-lived help, e.g. for a wrong code
  Timer? _noticeTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Moving scan line, unless the phone asks for less motion
    if (MediaQuery.of(context).disableAnimations) {
      _line.stop();
      _line.value = 0.5;
    } else if (!_line.isAnimating) {
      _line.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _line.dispose();
    unawaited(_controller.dispose());
    super.dispose();
  }

  //--------------------------------------------------------- Reading codes

  /// Removes control characters and spaces around the value.
  static String _clean(String value) {
    return value.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), '').trim();
  }

  /// The best code in a frame: line barcodes first, then the one nearest the
  /// middle of the picture (where the frame is). Null when none is usable.
  _Pick? _pick(BarcodeCapture capture) {
    _Pick? best;
    double bestScore = double.infinity;
    final Size size = capture.size;
    for (final Barcode barcode in capture.barcodes) {
      // Only invoice numbers: digits only (the tax QR and other codes fail)
      final String? value =
          cleanInvoiceNumber(_clean(barcode.rawValue ?? barcode.displayValue ?? ''));
      if (value == null) continue;
      final bool linear = !_twoD.contains(barcode.format);
      double score = linear ? 0 : 1e9;
      final List<Offset> corners = barcode.corners;
      if (corners.isNotEmpty && size.width > 0 && size.height > 0) {
        double x = 0;
        double y = 0;
        for (final Offset corner in corners) {
          x += corner.dx;
          y += corner.dy;
        }
        final Offset middle = Offset(x / corners.length, y / corners.length);
        score += (middle - Offset(size.width / 2, size.height / 2)).distance;
      }
      if (score < bestScore) {
        bestScore = score;
        best = _Pick(value, linear);
      }
    }
    return best;
  }

  void _onDetect(BarcodeCapture capture) {
    if (_found != null || _typing) return;
    final _Pick? pick = _pick(capture);
    if (pick == null) {
      if (capture.barcodes.isNotEmpty) {
        _showNotice("That code isn't an invoice number. "
            'Aim at the invoice barcode.');
      }
      return;
    }
    final DateTime now = DateTime.now();
    final bool confirmed = !pick.linear ||
        (pick.value == _pending &&
            now.difference(_pendingAt) < const Duration(milliseconds: 1500));
    if (confirmed) {
      _finish(pick.value);
    } else {
      _pending = pick.value;
      _pendingAt = now;
    }
  }

  /// Shows the number in a green frame for a moment, then goes back with it.
  void _finish(String value, {bool scanned = true}) {
    if (_found != null) return;
    if (scanned) unawaited(HapticFeedback.mediumImpact());
    setState(() => _found = value);
    Future<void>.delayed(Duration(milliseconds: scanned ? 300 : 0), () {
      if (!mounted) return;
      final ModalRoute<Object?>? route = ModalRoute.of(context);
      if (route != null && route.isCurrent) {
        Navigator.of(context).pop(value);
      }
    });
  }

  void _showNotice(String text) {
    _noticeTimer?.cancel();
    if (_notice != text) setState(() => _notice = text);
    _noticeTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  Future<void> _typeNumber() async {
    if (_found != null || _typing) return;
    setState(() => _typing = true);
    final String? typed = await showDialog<String>(
      context: context,
      builder: (context) => _ManualEntryDialog(
        title: widget.manualTitle,
        keyboard: widget.manualKeyboard,
      ),
    );
    if (!mounted) return;
    setState(() => _typing = false);
    final String value = (typed ?? '').trim();
    if (value.isNotEmpty) _finish(value, scanned: false);
  }

  Future<void> _retry() async {
    try {
      await _controller.start();
    } catch (_) {
      // The page shows the error from the controller's state
    }
  }

  //--------------------------------------------------------- Layout

  /// The frame: wide enough for an invoice barcode, a little above centre to
  /// leave room for the help text.
  Rect _windowFor(Size size, EdgeInsets padding) {
    final double width = math.min(size.width - 64, 340);
    final double height = width * 0.6;
    final double top =
        math.max(padding.top + 96, (size.height - height) / 2 - 48);
    return Rect.fromLTWH((size.width - width) / 2, top, width, height);
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    return CoffeeStatusBar(
      strip: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(
          builder: (context, box) {
            final Rect window = _windowFor(box.biggest, media.padding);
            return Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                  fit: BoxFit.cover,
                  tapToFocus: true,
                  placeholderBuilder: (context) =>
                      const ColoredBox(color: Colors.black),
                  // The message is drawn by _overlay, over this black box
                  errorBuilder: (context, error) =>
                      const ColoredBox(color: Colors.black),
                ),
                ValueListenableBuilder<MobileScannerState>(
                  valueListenable: _controller,
                  builder: (context, state, child) =>
                      _overlay(state, window, media),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Everything over the camera. Empty areas let taps through to the
  /// camera, for tap to focus.
  Widget _overlay(MobileScannerState state, Rect window, MediaQueryData media) {
    final MobileScannerException? error = state.error;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (error == null) ...[
          IgnorePointer(
            child: CustomPaint(
              painter: _ViewfinderPainter(
                window: window,
                found: _found != null,
                line: _line,
              ),
            ),
          ),
          if (_found != null)
            Positioned.fromRect(
              rect: window,
              child: const IgnorePointer(
                child: Center(
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: _green,
                    size: 56,
                  ),
                ),
              ),
            ),
          Positioned(
            left: 32,
            right: 32,
            top: window.bottom + 22,
            child: IgnorePointer(
              child: _HelpText(
                title: _notice ??
                    (state.isRunning || _found != null
                        ? widget.hint
                        : 'Starting camera\u2026'),
                warning: _notice != null,
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: media.padding.bottom + 24,
            child: Center(
              child: _PillButton(
                icon: Icons.keyboard_rounded,
                label: 'Type number',
                onTap: _typeNumber,
              ),
            ),
          ),
        ] else
          _ScannerError(
            error: error,
            onRetry: _retry,
            onType: _typeNumber,
          ),
        // Top bar: close, title and the light
        Positioned(
          left: 4,
          right: 4,
          top: media.padding.top + 4,
          child: Row(
            children: [
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              Expanded(
                child: Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _TorchButton(
                state: state,
                onTap: () => _controller.toggleTorch(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

//----------------------------------------------------------- Overlay pieces

/// Dims the camera outside the frame and draws the frame's corners and the
/// moving scan line. Turns green once a code is read.
class _ViewfinderPainter extends CustomPainter {
  final Rect window;
  final bool found;
  final Animation<double> line;

  _ViewfinderPainter({
    required this.window,
    required this.found,
    required this.line,
  }) : super(repaint: line);

  static const double _radius = 20;
  static const double _arm = 36; // corner length

  @override
  void paint(Canvas canvas, Size size) {
    final RRect hole =
        RRect.fromRectAndRadius(window, const Radius.circular(_radius));

    final Path scrim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(hole);
    canvas.drawPath(scrim, Paint()..color = _scrim);

    if (found) {
      canvas.drawRRect(hole, Paint()..color = _green.withValues(alpha: 0.18));
    }

    final double l = window.left;
    final double t = window.top;
    final double r = window.right;
    final double b = window.bottom;
    const Radius corner = Radius.circular(_radius);
    final Path corners = Path()
      // top left
      ..moveTo(l, t + _arm)
      ..lineTo(l, t + _radius)
      ..arcToPoint(Offset(l + _radius, t), radius: corner)
      ..lineTo(l + _arm, t)
      // top right
      ..moveTo(r - _arm, t)
      ..lineTo(r - _radius, t)
      ..arcToPoint(Offset(r, t + _radius), radius: corner)
      ..lineTo(r, t + _arm)
      // bottom right
      ..moveTo(r, b - _arm)
      ..lineTo(r, b - _radius)
      ..arcToPoint(Offset(r - _radius, b), radius: corner)
      ..lineTo(r - _arm, b)
      // bottom left
      ..moveTo(l + _arm, b)
      ..lineTo(l + _radius, b)
      ..arcToPoint(Offset(l, b - _radius), radius: corner)
      ..lineTo(l, b - _arm);
    canvas.drawPath(
      corners,
      Paint()
        ..color = found ? _green : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    if (!found) {
      final double y = t + 18 + (window.height - 36) * line.value;
      final Rect band = Rect.fromLTWH(l + 18, y - 1.25, window.width - 36, 2.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(band, const Radius.circular(2)),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00D9B98F), _gold, Color(0x00D9B98F)],
          ).createShader(band),
      );
    }
  }

  @override
  bool shouldRepaint(_ViewfinderPainter old) {
    return old.window != window || old.found != found || old.line != line;
  }
}

class _HelpText extends StatelessWidget {
  final String title;
  final bool warning;

  const _HelpText({required this.title, required this.warning});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            color: warning ? _gold : Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Hold the phone steady. Tap the screen to focus.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 12.5,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

/// Torch on/off. Hidden when the camera has no light.
class _TorchButton extends StatelessWidget {
  final MobileScannerState state;
  final VoidCallback onTap;

  const _TorchButton({required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final TorchState torch = state.torchState;
    if (!state.isRunning || torch == TorchState.unavailable) {
      return const SizedBox(width: 48, height: 48);
    }
    final bool on = torch == TorchState.on;
    return IconButton(
      tooltip: on ? 'Turn off the light' : 'Turn on the light',
      onPressed: onTap,
      icon: Icon(
        on ? Icons.flashlight_on_rounded : Icons.flashlight_off_rounded,
        color: on ? _gold : Colors.white,
        size: 24,
      ),
    );
  }
}

/// Rounded button on the dark camera page.
class _PillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color text = filled ? AppColors.espresso : Colors.white;
    return Material(
      color: filled ? Colors.white : Colors.white.withValues(alpha: 0.14),
      shape: StadiumBorder(
        side: BorderSide(
          color: filled ? Colors.white : Colors.white.withValues(alpha: 0.28),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: text),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.inter(
                  color: text,
                  fontSize: 14.5,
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

/// Shown instead of the camera when it can't start: camera access is off,
/// or the camera failed.
class _ScannerError extends StatelessWidget {
  final MobileScannerException error;
  final VoidCallback onRetry;
  final VoidCallback onType;

  const _ScannerError({
    required this.error,
    required this.onRetry,
    required this.onType,
  });

  @override
  Widget build(BuildContext context) {
    final bool denied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 96, 32, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                denied
                    ? Icons.no_photography_rounded
                    : Icons.videocam_off_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              denied ? 'Camera access is off' : "The camera didn't start",
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              denied
                  ? 'Allow camera access for Nahla Tawseel in Settings, then '
                      'tap Try again. Or type the invoice number.'
                  : 'Close other apps that use the camera and try again, or '
                      'type the invoice number.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 14,
                fontWeight: FontWeight.w400,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),
            if (denied) ...[
              _PillButton(
                icon: Icons.settings_rounded,
                label: 'Open settings',
                onTap: () => openAppSettings(),
                filled: true,
              ),
              const SizedBox(height: 12),
            ],
            _PillButton(
              icon: Icons.refresh_rounded,
              label: 'Try again',
              onTap: onRetry,
              filled: !denied,
            ),
            const SizedBox(height: 12),
            _PillButton(
              icon: Icons.keyboard_rounded,
              label: 'Type number',
              onTap: onType,
            ),
          ],
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Type number

class _ManualEntryDialog extends StatefulWidget {
  final String title;
  final TextInputType keyboard;

  const _ManualEntryDialog({required this.title, required this.keyboard});

  @override
  State<_ManualEntryDialog> createState() => _ManualEntryDialogState();
}

class _ManualEntryDialogState extends State<_ManualEntryDialog> {
  final TextEditingController _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final String? problem = validateInvoiceNumber(_text.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    Navigator.of(context).pop(normalizeInvoiceNumber(_text.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.title,
        style: GoogleFonts.inter(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: TextField(
        controller: _text,
        autofocus: true,
        keyboardType: widget.keyboard,
        inputFormatters: const [InvoiceNumberInputFormatter()],
        textInputAction: TextInputAction.done,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
        cursorColor: AppColors.customClr,
        style: GoogleFonts.inter(
          color: AppColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: 'Type the number',
          errorText: _error,
          hintStyle: GoogleFonts.inter(
            color: const Color(0xFF7D746B),
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          filled: true,
          fillColor: AppColors.beige,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.customClr),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFAE2A22)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFAE2A22)),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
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
          onPressed: _submit,
          child: Text(
            'Use number',
            style: GoogleFonts.inter(
              color: AppColors.espresso,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
