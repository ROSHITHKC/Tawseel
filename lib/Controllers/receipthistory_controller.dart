import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Util/Toast Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart' show kCurrencyKey;
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/receipt_code_sheet.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart' show DocColors;

class ReceiptHistoryScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  final TextEditingController dateController = TextEditingController();
  late TabController viewTabCntlr;
  RxBool isLoadings = false.obs;
  List<dynamic> transHistoryList = [];
  List<dynamic> transHistoryListPending = [];
  double? totalReceipts;
  double? totalReceiptsPending;

  /// The branch currency the home screen saved, for the amounts. Empty
  /// until it's read, or when the home screen never got one.
  String currency = '';

  /// Why the day's receipts couldn't be loaded. Null when the last load
  /// worked; the screen then shows it with Try again.
  String? loadError;

  bool? printReceiptsEnable;
  String? printCompanyName;
  String? printLogoURL;
  String? printAddress;
  String? printPhone;
  String? printVAT;
  String? printCR;

  RxInt selectedTabIndex = 0.obs;

  @override
  void onInit() {
    viewTabCntlr = TabController(vsync: this, length: 2);
    viewTabCntlr.addListener(() {
      selectedTabIndex.value = viewTabCntlr.index;
    });
    dateController.text = DateFormat('dd-MM-yyyy').format(DateTime.now());
    getCashReceiptHistoryLoading();
    super.onInit();
  }

  //--------------------- getCollection loading
  Widget buildLoadingDialog() {
    return const AlertDialog(
      content: Padding(
        padding: EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 10),
            Text("Loading..."),
          ],
        ),
      ),
    );
  }

  //--------------------- getCashReceiptHistory API

  // Each load gets a number. A reply that arrives after a newer load was
  // started (for example, the user picked another date) is ignored.
  int _loadSeq = 0;

  /// Loads the receipts for [selectedDate]. The lists show skeletons while
  /// they load instead of a blocking dialog.
  Future<void> getCashReceiptHistory() => _loadHistory();

//----------------------------getCashReceiptHistoryLoading
  /// Loads the receipts for [selectedDate] without a blocking dialog.
  Future<void> getCashReceiptHistoryLoading() => _loadHistory();

  /// Clears everything that belongs to the date shown before.
  void _clearHistory() {
    transHistoryList = [];
    transHistoryListPending = [];
    totalReceipts = null;
    totalReceiptsPending = null;
    printReceiptsEnable = null;
    printCompanyName = null;
    printLogoURL = null;
    printAddress = null;
    printPhone = null;
    printVAT = null;
    printCR = null;
  }

  static double? _toDouble(dynamic v) =>
      v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));

  Future<void> _loadHistory() async {
    final seq = ++_loadSeq;
    isLoadings.value = true;
    // Never show the previous date's receipts under the newly picked date.
    _clearHistory();
    loadError = null;
    update();

    try {
      final prefs = await SharedPreferences.getInstance();
      currency = (prefs.getString(kCurrencyKey) ?? '').trim();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final dateFormatter = DateFormat('MM-dd-yyyy');
      final formattedDate = dateFormatter.format(selectedDate.value);
      final url = apiUri(apiUrl, 'getCashReceiptHistory');
      final headers = {'Content-Type': 'application/json'};
      final body = {'UserToken': token, 'Date': formattedDate};

      final response = await http
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(kApiTimeout);
      if (seq != _loadSeq) return;

      final jsonResponse =
          response.statusCode == 200 ? jsonDecode(response.body) : null;
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return;
      }
      if (response.statusCode != 200) {
        loadError = serverErrorMessage(response.statusCode);
      } else if (jsonResponse['error'] == false) {
        transHistoryList = (jsonResponse['Receipts'] as List?) ?? [];
        transHistoryListPending =
            (jsonResponse['ReceiptsPending'] as List?) ?? [];
        totalReceipts = _toDouble(jsonResponse['TotalRecipts']);
        totalReceiptsPending = _toDouble(jsonResponse['TotalReciptsPending']);
        printReceiptsEnable = jsonResponse['PrintEnabled'] == true;
        printCompanyName = jsonResponse['CompanyName']?.toString();
        printLogoURL = jsonResponse['LogoURL']?.toString();
        printAddress = jsonResponse['Address']?.toString();
        printPhone = jsonResponse['Phone']?.toString();
        printVAT = jsonResponse['VAT']?.toString();
        printCR = jsonResponse['CR']?.toString();
      }
    } catch (e) {
      if (seq == _loadSeq) {
        _clearHistory();
        loadError = friendlyErrorMessage(e);
      }
    } finally {
      if (seq == _loadSeq) {
        isLoadings.value = false;
        update();
      }
    }
  }

  //--------------------- Calendar Picker
  var selectedDate = DateTime.now().obs;
  var fromDate = DateTime.now().obs;

  /// Shows the date picker. Returns true when a date was picked (the screen
  /// then reloads), false when the picker was cancelled.
  Future<bool> chooseDate(BuildContext context) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      // Opens on the day being shown
      initialDate: selectedDate.value,
      firstDate: DateTime(1970),
      lastDate: DateTime(2050),
      initialDatePickerMode: DatePickerMode.day,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2B2117),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.black,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (pickedDate == null) return false;
    selectedDate.value = pickedDate;
    dateController.text = DateFormat('dd-MM-yyyy').format(pickedDate);
    return true;
  }

  //---------------- The customer's code (OTP) for a pending receipt

  /// Asks for the code of the pending receipt [transactionID] (with "Send a
  /// new code"). Once it is accepted the lists load again, so the receipt
  /// moves to Verified.
  Future<void> askForCode(dynamic transactionID) async {
    final BuildContext? context = Get.context;
    if (context == null) return;
    final String? verified = await showReceiptCodeSheet(
      context,
      verify: (code) => verifyReceiptCode(transactionID, code),
      resend: () => resendReceiptCode(transactionID),
    );
    if (verified == null) return;
    toastMessage(verified.isEmpty ? 'Receipt verified.' : verified);
    getCashReceiptHistoryLoading();
  }

  /// Checks [code] for receipt [transactionID]. The sheet shows the message
  /// of a failed check.
  Future<CodeSheetReply> verifyReceiptCode(
      dynamic transactionID, String code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final Uri url = apiUri(apiUrl, 'postCashReceiptVerification');
      final Map<String, String> headers = {'Content-Type': 'application/json'};
      final body = {
        'UserToken': token,
        'TransactionID': transactionID,
        'OTP': code,
      };
      final http.Response response = await http
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(kApiTimeout);
      final dynamic jsonResponse = response.statusCode == 200
          ? jsonDecode(response.body)
          : tryDecodeJson(response.body);
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return const CodeSheetReply.failed(
            'Your session has expired. Please log in again.');
      }
      if (response.statusCode != 200) {
        return CodeSheetReply.failed(serverMessage(
            jsonResponse, serverErrorMessage(response.statusCode)));
      }
      if (jsonResponse is Map && jsonResponse['error'] == false) {
        return CodeSheetReply.ok(
            serverMessage(jsonResponse, 'Receipt verified.'));
      }
      return CodeSheetReply.failed(serverMessage(
          jsonResponse, 'That code is not right. Please check it and try again.'));
    } catch (e) {
      return CodeSheetReply.failed(friendlyErrorMessage(e));
    }
  }

  /// Asks the server to send the customer a new code for [transactionID].
  /// The sheet shows the reply.
  Future<CodeSheetReply> resendReceiptCode(dynamic transactionID) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final Uri url = apiUri(apiUrl, 'postCashReceiptReSendOTP');
      final Map<String, String> headers = {'Content-Type': 'application/json'};
      final body = {
        'UserToken': token,
        'TransactionID': transactionID,
      };
      final http.Response response = await http
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(kApiTimeout);
      final dynamic jsonResponse = response.statusCode == 200
          ? jsonDecode(response.body)
          : tryDecodeJson(response.body);
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return const CodeSheetReply.failed(
            'Your session has expired. Please log in again.');
      }
      if (response.statusCode != 200) {
        return CodeSheetReply.failed(serverMessage(
            jsonResponse, serverErrorMessage(response.statusCode)));
      }
      if (jsonResponse is Map && jsonResponse['error'] == false) {
        return CodeSheetReply.ok(serverMessage(
            jsonResponse, 'A new code was sent to the customer.'));
      }
      return CodeSheetReply.failed(serverMessage(
          jsonResponse, "Couldn't send a new code. Please try again."));
    } catch (e) {
      return CodeSheetReply.failed(friendlyErrorMessage(e));
    }
  }

//----------------------------Printer---------------
  /// Asks before printing a receipt; [onYes] prints it.
  void showPrintConfirmDialog({required VoidCallback onYes}) {
    // A second tap while the dialog is closing does nothing.
    var answered = false;
    void answer(bool print) {
      if (answered) return;
      answered = true;
      Get.back();
      if (print) onYes();
    }

    Get.dialog(
      Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: DocColors.beige,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.print_rounded,
                    size: 26,
                    color: DocColors.bronze,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Print this receipt?',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: DocColors.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'It prints on the 80 mm receipt printer.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: DocColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: CoffeeSecondaryButton(
                      label: 'Cancel',
                      onTap: () => answer(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CoffeeActionButton(
                      icon: Icons.print_rounded,
                      label: 'Print',
                      onTap: () => answer(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  ///----------------------------Printer---------------

  // Future<void> printReceipt(
  //   Map<String, dynamic> receiptData,
  //   Map<String, dynamic> companyData,
  // ) async {
  //   final pdf = pw.Document();

  //   // ---------------- SAFE PARSING ----------------
  //   final int transactionId = receiptData["TransactionID"] ?? 0;
  //   final int invoiceNumber = receiptData["InvoiceNumber"] ?? 0;
  //   final String customerName = receiptData["CustomerName"] ?? "";
  //   final double amount = (receiptData["Amount"] as num?)?.toDouble() ?? 0.0;
  //   final String createdDate = receiptData["CreatedDate"] ?? "";
  //   final String narration = receiptData["Narration"] ?? "";
  //   final String invoiceType = receiptData["InvoiceType"] ?? "";

  //   // ---------------- COMPANY INFO ----------------
  //   final String companyName = companyData["CompanyName"] ?? "";
  //   final String logoUrl = companyData["LogoURL"] ?? "";
  //   final String address = companyData["Address"] ?? "";
  //   final String phone = companyData["Phone"] ?? "";
  //   final String vat = companyData["VAT"] ?? "";
  //   final String cr = companyData["CR"] ?? "";

  //   // Define Page Format (110mm x 250mm)
  //   const double width = 110 * PdfPageFormat.mm;
  //   const double height = 250 * PdfPageFormat.mm;
  //   const PdfPageFormat customFormat =
  //       PdfPageFormat(width, height, marginAll: 8);

  //   // Load SAR Icon
  //   final Uint8List sarImageBytes =
  //       (await rootBundle.load('assets/images/SAR.png')).buffer.asUint8List();
  //   final pw.ImageProvider sarImage = pw.MemoryImage(sarImageBytes);

  //   // Logo from URL
  //   pw.ImageProvider? logoImage;
  //   try {
  //     final res = await http.get(Uri.parse(logoUrl));
  //     if (res.statusCode == 200) {
  //       logoImage = pw.MemoryImage(res.bodyBytes);
  //     }
  //   } catch (_) {}

  //   pdf.addPage(
  //     pw.Page(
  //       pageFormat: customFormat,
  //       build: (context) {
  //         return pw.Column(
  //           crossAxisAlignment:
  //               pw.CrossAxisAlignment.center, // Center children globally
  //           children: [
  //             /// LOGO
  //             if (logoImage != null)
  //               pw.Container(
  //                 height: 60,
  //                 child: pw.Image(logoImage, fit: pw.BoxFit.contain),
  //               ),

  //             pw.SizedBox(height: 10),

  //             /// COMPANY INFO (Centered)
  //             pw.Text(
  //               companyName,
  //               textAlign: pw.TextAlign.center,
  //               style:
  //                   pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
  //             ),
  //             pw.Text(address,
  //                 textAlign: pw.TextAlign.center,
  //                 style: const pw.TextStyle(fontSize: 9)),
  //             pw.Text("Phone: $phone", style: const pw.TextStyle(fontSize: 9)),
  //             pw.Text("VAT: $vat | CR: $cr",
  //                 style: const pw.TextStyle(fontSize: 9)),

  //             pw.Padding(
  //               padding: const pw.EdgeInsets.symmetric(vertical: 8),
  //               child: pw.Divider(thickness: 1),
  //             ),

  //             /// TITLE
  //             pw.Text(
  //               "CASH RECEIPT",
  //               style:
  //                   pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
  //             ),

  //             pw.Padding(
  //               padding: const pw.EdgeInsets.symmetric(vertical: 8),
  //               child: pw.Divider(thickness: 1),
  //             ),

  //             /// INVOICE INFO
  //             _rowText("Invoice No", invoiceNumber.toString()),
  //             _rowText("Transaction ID", transactionId.toString()),
  //             _rowText("Date", createdDate),
  //             _rowText("Type", invoiceType),

  //             pw.Divider(),

  //             /// CUSTOMER
  //             pw.Align(
  //               alignment: pw.Alignment.centerLeft,
  //               child: pw.Text("Customer Details",
  //                   style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
  //             ),
  //             pw.Align(
  //               alignment: pw.Alignment.centerLeft,
  //               child: pw.Text(customerName),
  //             ),

  //             pw.Divider(),

  //             /// TOTAL AMOUNT
  //             pw.Row(
  //               mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  //               children: [
  //                 pw.Text("Total Amount",
  //                     style: pw.TextStyle(
  //                         fontSize: 14, fontWeight: pw.FontWeight.bold)),
  //                 pw.Row(
  //                   children: [
  //                     pw.Image(sarImage, width: 12, height: 12),
  //                     pw.SizedBox(width: 4),
  //                     pw.Text(
  //                       amount.toStringAsFixed(2),
  //                       style: pw.TextStyle(
  //                           fontSize: 16, fontWeight: pw.FontWeight.bold),
  //                     ),
  //                   ],
  //                 ),
  //               ],
  //             ),

  //             pw.Divider(),

  //             /// NARRATION
  //             pw.Align(
  //               alignment: pw.Alignment.centerLeft,
  //               child: pw.Text("Narration",
  //                   style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
  //             ),
  //             pw.Align(
  //               alignment: pw.Alignment.centerLeft,
  //               child:
  //                   pw.Text(narration, style: const pw.TextStyle(fontSize: 9)),
  //             ),

  //             pw.Spacer(),
  //             pw.Divider(),

  //             /// FOOTER
  //             pw.Text(
  //               "Thank You!",
  //               style:
  //                   pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
  //             ),
  //             pw.SizedBox(height: 10),
  //           ],
  //         );
  //       },
  //     ),
  //   );

  //   await Printing.layoutPdf(
  //     format: customFormat,
  //     onLayout: (PdfPageFormat format) async => pdf.save(),
  //   );
  // }

  // /// Helper for key-value pairs
  // pw.Widget _rowText(String title, String value) {
  //   return pw.Padding(
  //     padding: const pw.EdgeInsets.symmetric(vertical: 2),
  //     child: pw.Row(
  //       mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  //       children: [
  //         pw.Text(title, style: const pw.TextStyle(fontSize: 10)),
  //         pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
  //       ],
  //     ),
  //   );
  // }

  // Future<void> printReceipt(
  //   Map<String, dynamic> receiptData,
  //   Map<String, dynamic> companyData, // <-- add this
  // ) async {
  //   final pdf = pw.Document();

  //   // ---------------- SAFE PARSING ----------------
  //   final int transactionId = receiptData["TransactionID"];
  //   final int invoiceNumber = receiptData["InvoiceNumber"];
  //   final String customerName = receiptData["CustomerName"] ?? "";
  //   final double amount = (receiptData["Amount"] as num?)?.toDouble() ?? 0.0;
  //   final String createdDate = receiptData["CreatedDate"] ?? "";
  //   final String narration = receiptData["Narration"] ?? "";
  //   final String invoiceType = receiptData["InvoiceType"] ?? "";

  //   // ---------------- COMPANY INFO ----------------
  //   final String companyName = companyData["CompanyName"] ?? "";
  //   final String logoUrl = companyData["LogoURL"] ?? "";
  //   final String address = companyData["Address"] ?? "";
  //   final String phone = companyData["Phone"] ?? "";
  //   final String vat = companyData["VAT"] ?? "";
  //   final String cr = companyData["CR"] ?? "";

  //   log("companyName : $companyName");
  //   log("logoUrl : $logoUrl");
  //   log("address : $address");
  //   log("phone : $phone");
  //   log("vat : $vat");
  //   log("cr : $cr");

  //   // ---------------- SAR ICON ----------------
  //   final Uint8List sarImageBytes =
  //       (await rootBundle.load('assets/images/SAR.png')).buffer.asUint8List();
  //   final pw.ImageProvider sarImage = pw.MemoryImage(sarImageBytes);

  //   // ---------------- LOGO FROM URL ----------------
  //   pw.ImageProvider? logoImage;
  //   try {
  //     final res = await http.get(Uri.parse(logoUrl));
  //     if (res.statusCode == 200) {
  //       logoImage = pw.MemoryImage(res.bodyBytes);
  //     }
  //   } catch (_) {}

  //   pdf.addPage(
  //     pw.Page(
  //       pageFormat: PdfPageFormat(
  //         110 / 25.4 * 72, // 110mm width
  //         250 / 25.4 * 72, // 250mm height (adjust as needed)
  //         marginAll: 8,
  //       ),
  //       build: (context) {
  //         return pw.Column(
  //           crossAxisAlignment: pw.CrossAxisAlignment.start,
  //           children: [
  //             /// LOGO
  //             if (logoImage != null)
  //               pw.Center(
  //                 child: pw.Image(
  //                   logoImage,
  //                   width: 280,
  //                   height: 100,
  //                   fit: pw.BoxFit.contain,
  //                 ),
  //               ),

  //             pw.SizedBox(height: 15),

  //             /// COMPANY NAME & ADDRESS
  //             pw.Center(
  //               child: pw.Column(
  //                 children: [
  //                   pw.Text(
  //                     companyName,
  //                     style: pw.TextStyle(
  //                       fontSize: 16,
  //                       fontWeight: pw.FontWeight.bold,
  //                     ),
  //                   ),
  //                   pw.Text(address),
  //                   pw.Text("Phone: $phone"),
  //                   pw.Text("VAT: $vat   |  CR: $cr"),
  //                 ],
  //               ),
  //             ),

  //             pw.SizedBox(height: 10),
  //             pw.Divider(),

  //             /// TITLE
  //             pw.Center(
  //               child: pw.Text(
  //                 "CASH RECEIPT",
  //                 style: pw.TextStyle(
  //                   fontSize: 22,
  //                   fontWeight: pw.FontWeight.bold,
  //                 ),
  //               ),
  //             ),

  //             pw.SizedBox(height: 8),
  //             pw.Divider(),

  //             /// INVOICE INFO
  //             _rowText("Invoice No", invoiceNumber.toString()),
  //             _rowText("Transaction ID", transactionId.toString()),
  //             _rowText("Date", createdDate),
  //             _rowText("Type", invoiceType),

  //             pw.Divider(),

  //             /// CUSTOMER
  //             pw.Text(
  //               "Customer Details",
  //               style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
  //             ),
  //             pw.SizedBox(height: 6),
  //             pw.Text(customerName),

  //             pw.SizedBox(height: 10),
  //             pw.Divider(),

  //             /// TOTAL AMOUNT
  //             pw.Row(
  //               mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  //               children: [
  //                 pw.Text(
  //                   "Total Amount",
  //                   style: pw.TextStyle(
  //                     fontSize: 14,
  //                     fontWeight: pw.FontWeight.bold,
  //                   ),
  //                 ),
  //                 pw.Row(
  //                   children: [
  //                     pw.Image(sarImage, width: 14, height: 14),
  //                     pw.SizedBox(width: 4),
  //                     pw.Text(
  //                       amount.toStringAsFixed(2),
  //                       style: pw.TextStyle(
  //                         fontSize: 16,
  //                         fontWeight: pw.FontWeight.bold,
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //               ],
  //             ),

  //             pw.SizedBox(height: 10),
  //             pw.Divider(),

  //             /// NARRATION
  //             pw.Text(
  //               "Narration",
  //               style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
  //             ),
  //             pw.SizedBox(height: 4),
  //             pw.Text(narration),

  //             pw.Spacer(),
  //             pw.Divider(),

  //             /// FOOTER
  //             pw.Center(
  //               child: pw.Text(
  //                 "Thank You!",
  //                 style: pw.TextStyle(
  //                   fontSize: 12,
  //                   fontWeight: pw.FontWeight.bold,
  //                 ),
  //               ),
  //             ),
  //           ],
  //         );
  //       },
  //     ),
  //   );

  //   await Printing.layoutPdf(
  //     format: PdfPageFormat(
  //       110 / 25.4 * 72, // 110mm width
  //       250 / 25.4 * 72, // 250mm height (adjust as needed)
  //       marginAll: 8,
  //     ),
  //     onLayout: (PdfPageFormat format) async => pdf.save(),
  //   );
  // }

  // /// ---------------- HELPER ----------------
  // pw.Widget _rowText(String title, String value) {
  //   return pw.Padding(
  //     padding: const pw.EdgeInsets.symmetric(vertical: 2),
  //     child: pw.Row(
  //       mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  //       children: [
  //         pw.Text(title),
  //         pw.Text(value),
  //       ],
  //     ),
  //   );
  // }
//----------------------------Printer Ends---------------
}

class PDFGenerator80mm {
  static Future<void> generateReceipt(Map<String, dynamic> receiptData,
      Map<String, String?> companyData) async {
    final pdf = pw.Document();

    // ---------------- COMPANY INFO ----------------
    final String companyName = companyData["CompanyName"] ?? "";
    final String logoUrl = companyData["LogoURL"] ?? "";
    final String address = companyData["Address"] ?? "";
    final String phone = companyData["Phone"] ?? "";
    final String vat = companyData["VAT"] ?? "";
    final String cr = companyData["CR"] ?? "";

    // ---------------- RECEIPT INFO ----------------
    final int transactionId = receiptData["TransactionID"];
    final int invoiceNumber = receiptData["InvoiceNumber"];
    final String customerName = receiptData["CustomerName"] ?? "";
    final double amount = (receiptData["Amount"] as num?)?.toDouble() ?? 0.0;
    final String createdDate = receiptData["CreatedDate"] ?? "";
    final String narration = receiptData["Narration"] ?? "";
    final String invoiceType = receiptData["InvoiceType"] ?? "";

    // ---------------- LOGO ----------------
    pw.ImageProvider? logoImage;
    final logoClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final bytes = await () async {
        final res = await logoClient.getUrl(Uri.parse(logoUrl));
        final response = await res.close();
        return consolidateHttpClientResponseBytes(response);
      }()
          .timeout(kApiTimeout);
      logoImage = pw.MemoryImage(bytes);
    } catch (_) {
      // The logo is optional: the receipt prints without it.
    } finally {
      logoClient.close(force: true);
    }

    // ---------------- SAR ICON ----------------
    final Uint8List sarImageBytes =
        (await rootBundle.load('assets/images/SAR.png')).buffer.asUint8List();
    final pw.ImageProvider sarImage = pw.MemoryImage(sarImageBytes);

    // ---------------- BUILD HEADER ----------------
    pw.Widget buildHeader() {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logoImage != null)
            pw.Center(
              child: pw.Image(logoImage,
                  width: 180, height: 40, fit: pw.BoxFit.contain),
            ),
          pw.SizedBox(height: 15),
          pw.Text(companyName,
              style:
                  pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.Text(address, style: pw.TextStyle(fontSize: 8)),
          pw.Text("Phone: $phone", style: pw.TextStyle(fontSize: 8)),
          pw.Text("VAT: $vat | CR: $cr", style: pw.TextStyle(fontSize: 8)),
          pw.Divider(),
          pw.Center(
              child: pw.Text("CASH RECEIPT",
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold))),
          pw.Divider(),
          _rowText("Invoice No", invoiceNumber.toString(), boldValue: true),
          _rowText("Transaction ID", transactionId.toString(),
              boldValue: false),
          _rowText("Date", createdDate, boldValue: false),
          _rowText("Type", invoiceType, boldValue: false),
          pw.Divider(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.start,
            children: [
              pw.Text("Customer", style: pw.TextStyle(fontSize: 8)),
              pw.SizedBox(width: 2),
              pw.Text(customerName, style: pw.TextStyle(fontSize: 8)),
            ],
          ),
          pw.Divider(),
        ],
      );
    }

    // ---------------- BUILD FOOTER ----------------
    pw.Widget buildFooter() {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text("Total Amount",
                  style: pw.TextStyle(
                      fontSize: 8, fontWeight: pw.FontWeight.bold)),
              pw.Row(
                children: [
                  pw.Image(sarImage, width: 6, height: 6),
                  pw.SizedBox(width: 2),
                  pw.Text(amount.toStringAsFixed(2),
                      style: pw.TextStyle(
                          fontSize: 9, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ],
          ),
          pw.Divider(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.start,
            children: [
              pw.Text("Narration :", style: pw.TextStyle(fontSize: 8)),
              pw.SizedBox(width: 2),
              pw.Expanded(
                child: pw.Text(narration, style: pw.TextStyle(fontSize: 8)),
              ),
            ],
          ),
        ],
      );
    }

    // ---------------- COMBINE ----------------
    final pageWidth = 110 / 25.4 * 72; // 80mm in points
    final pageHeight = 400.toDouble(); // finite height to allow Spacer

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(pageWidth, pageHeight, marginAll: 8),
        build: (context) => pw.Container(
          height: pageHeight,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              buildHeader(),
              buildFooter(),
              pw.Spacer(), // pushes THANK YOU to bottom
              pw.Divider(color: PdfColors.grey400),
              pw.Center(
                child: pw.Text(
                  "THANK YOU FOR YOUR BUSINESS",
                  style: pw.TextStyle(fontSize: 8),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // ---------------- PRINT ----------------
    await Printing.layoutPdf(
      format: PdfPageFormat(pageWidth, pageHeight, marginAll: 4),
      onLayout: (format) async => pdf.save(),
    );
  }

  static pw.Widget _rowText(String title, String value,
      {bool boldValue = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(title,
            style: pw.TextStyle(
                fontSize: 8,
                fontWeight:
                    boldValue ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(value,
            style: pw.TextStyle(
                fontSize: 8,
                fontWeight:
                    boldValue ? pw.FontWeight.bold : pw.FontWeight.normal)),
      ],
    );
  }
}

// class PDFGenerator80mm {
//   static Future<void> generateReceipt(Map<String, dynamic> receiptData,
//       Map<String, String?> companyData) async {
//     final pdf = pw.Document();

//     // ---------------- COMPANY INFO ----------------
//     final String companyName = companyData["CompanyName"] ?? "";
//     final String logoUrl = companyData["LogoURL"] ?? "";
//     final String address = companyData["Address"] ?? "";
//     final String phone = companyData["Phone"] ?? "";
//     final String vat = companyData["VAT"] ?? "";
//     final String cr = companyData["CR"] ?? "";

//     // ---------------- RECEIPT INFO ----------------
//     final int transactionId = receiptData["TransactionID"];
//     final int invoiceNumber = receiptData["InvoiceNumber"];
//     final String customerName = receiptData["CustomerName"] ?? "";
//     final double amount = (receiptData["Amount"] as num?)?.toDouble() ?? 0.0;
//     final String createdDate = receiptData["CreatedDate"] ?? "";
//     final String narration = receiptData["Narration"] ?? "";
//     final String invoiceType = receiptData["InvoiceType"] ?? "";

//     // ---------------- LOGO ----------------
//     pw.ImageProvider? logoImage;
//     try {
//       final res = await HttpClient().getUrl(Uri.parse(logoUrl));
//       final response = await res.close();
//       final bytes = await consolidateHttpClientResponseBytes(response);
//       logoImage = pw.MemoryImage(bytes);
//     } catch (_) {}

//     // ---------------- SAR ICON ----------------
//     final Uint8List sarImageBytes =
//         (await rootBundle.load('assets/images/SAR.png')).buffer.asUint8List();
//     final pw.ImageProvider sarImage = pw.MemoryImage(sarImageBytes);

//     // ---------------- BUILD HEADER ----------------
//     pw.Widget buildHeader() {
//       return pw.Column(
//         crossAxisAlignment: pw.CrossAxisAlignment.center,
//         children: [
//           if (logoImage != null)
//             pw.Center(
//               child: pw.Image(logoImage,
//                   width: 100, height: 40, fit: pw.BoxFit.contain),
//             ),
//           pw.SizedBox(height: 8),
//           pw.Text(companyName,
//               style:
//                   pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
//           pw.Text(address, style: pw.TextStyle(fontSize: 8)),
//           pw.Text("Phone: $phone", style: pw.TextStyle(fontSize: 8)),
//           pw.Text("VAT: $vat | CR: $cr", style: pw.TextStyle(fontSize: 8)),
//           pw.Divider(),
//           pw.Center(
//               child: pw.Text("CASH RECEIPT",
//                   style: pw.TextStyle(
//                       fontSize: 9, fontWeight: pw.FontWeight.bold))),
//           pw.Divider(),
//           _rowText("Invoice No", invoiceNumber.toString()),
//           _rowText("Transaction ID", transactionId.toString()),
//           _rowText("Date", createdDate),
//           _rowText("Type", invoiceType),
//           pw.Divider(),
//           pw.Row(
//             mainAxisAlignment: pw.MainAxisAlignment.start,
//             children: [
//               pw.Text("Customer",
//                   style: pw.TextStyle(
//                       fontSize: 8, fontWeight: pw.FontWeight.bold)),
//               pw.SizedBox(width: 2),
//               pw.Text(customerName,
//                   style: pw.TextStyle(
//                       fontSize: 8, fontWeight: pw.FontWeight.bold)),
//             ],
//           ),
//           pw.Divider(),
//         ],
//       );
//     }

//     // ---------------- BUILD FOOTER ----------------
//     pw.Widget buildFooter() {
//       return pw.Column(
//         crossAxisAlignment: pw.CrossAxisAlignment.end,
//         children: [
//           pw.Row(
//             mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//             children: [
//               pw.Text("Total Amount",
//                   style: pw.TextStyle(
//                       fontSize: 8, fontWeight: pw.FontWeight.bold)),
//               pw.Row(
//                 children: [
//                   pw.Image(sarImage, width: 6, height: 6),
//                   pw.SizedBox(width: 2),
//                   pw.Text(amount.toStringAsFixed(2),
//                       style: pw.TextStyle(
//                           fontSize: 9, fontWeight: pw.FontWeight.bold)),
//                 ],
//               ),
//             ],
//           ),
//           pw.Divider(),
//           pw.Row(
//             mainAxisAlignment: pw.MainAxisAlignment.start,
//             children: [
//               pw.Text("Narration :",
//                   style: pw.TextStyle(
//                       fontSize: 8, fontWeight: pw.FontWeight.bold)),
//               pw.SizedBox(width: 2),
//               pw.Expanded(
//                 child: pw.Text(narration,
//                     style: pw.TextStyle(
//                         fontSize: 8, fontWeight: pw.FontWeight.bold)),
//               ),
//             ],
//           ),
//         ],
//       );
//     }

//     // ---------------- COMBINE ----------------
//     final pageWidth = 110 / 25.4 * 72; // 80mm in points
//     pdf.addPage(
//       pw.Page(
//         pageFormat: PdfPageFormat(pageWidth, double.infinity, marginAll: 6),
//         build: (context) => pw.Column(
//           crossAxisAlignment: pw.CrossAxisAlignment.start,
//           mainAxisSize: pw.MainAxisSize.min,
//           children: [
//             buildHeader(),
//             buildFooter(),
//             pw.SizedBox(height: 4),
//             pw.Divider(color: PdfColors.grey400),
//             pw.Center(
//               child: pw.Text(
//                 "THANK YOU FOR YOUR BUSINESS",
//                 style: pw.TextStyle(fontSize: 8),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );

//     // ---------------- PRINT ----------------
//     await Printing.layoutPdf(
//       format: PdfPageFormat(pageWidth, double.infinity, marginAll: 4),
//       onLayout: (format) async => pdf.save(),
//     );
//   }

//   static pw.Widget _rowText(String title, String value) {
//     return pw.Row(
//       mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//       children: [
//         pw.Text(title, style: pw.TextStyle(fontSize: 8)),
//         pw.Text(value, style: pw.TextStyle(fontSize: 8)),
//       ],
//     );
//   }
// }
