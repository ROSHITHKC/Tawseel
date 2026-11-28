import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';

/// Why a search box's list couldn't load. Throw it from a TypeAhead
/// suggestionsCallback: flutter_typeahead only shows errors that are
/// [Exception]s (in its errorBuilder). Anything else, such as a plain String,
/// isn't caught and leaves the list loading for good.
class SearchListException implements Exception {
  final String message;
  const SearchListException(this.message);

  /// The text to show for [error] from a TypeAhead errorBuilder.
  static String messageOf(Object error) => error is SearchListException
      ? error.message
      : "Couldn't load the list. Please try again.";

  @override
  String toString() => message;
}

/// A message inside a search box's list, such as why the customer list
/// couldn't load, with an optional Try again button.
class SearchListMessage extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const SearchListMessage({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final VoidCallback? retry = onRetry;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFAE2A22),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
          if (retry != null)
            TextButton(
              onPressed: retry,
              child: Text(
                'Try again',
                style: GoogleFonts.inter(
                  color: AppColors.customClr,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
