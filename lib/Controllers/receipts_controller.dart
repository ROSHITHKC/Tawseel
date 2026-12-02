import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Model%20Class/ReceiptModel/pending_invoice.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Screens/Scanner%20Screen/code_scanner.dart'
    show scanInvoiceCode;
import '../Screens/Receipt History Screen/receipthistory.dart';
import 'package:nahlatawsil/Util/Loading/loading_dialog.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Validation/amount_input.dart';
import 'package:nahlatawsil/Util/Validation/invoice_input.dart';
import 'package:nahlatawsil/Util/Widgets/receipt_code_sheet.dart';

/// A value from the server as text ('' for null).
String _text(dynamic value) => value == null ? '' : value.toString().trim();

class ReceiptScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  ///
  final TextEditingController customerNameController = TextEditingController();
  final TextEditingController balanceController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController mobNoController = TextEditingController();
  final TextEditingController remarksController = TextEditingController();
  RxBool isLoading = false.obs;
  String? responseMsg;
  int? transactionID;
  List<Map<String, dynamic>> filteredCustomers = [];
  String? billingName;
  double? balance;

  /// The picked customer's ledger, sent with the receipt.
  var ledgerIdSuggestion;

  /// The invoice number Find by invoice put in Remarks, so it can be taken
  /// out again when the customer changes. Null when Remarks wasn't filled
  /// that way.
  String? _remarkFromInvoice;

  /// Takes out the invoice number Find by invoice put in Remarks (unless it
  /// was edited since): it belongs to the customer that is being replaced.
  void _dropInvoiceRemark() {
    final String? remark = _remarkFromInvoice;
    if (remark != null && remarksController.text.trim() == remark) {
      remarksController.clear();
    }
    _remarkFromInvoice = null;
  }

  /// The invoice number the customer was found by (Find by invoice), until
  /// the customer changes. Null when they were picked in the search.
  String? get foundInvoice => _remarkFromInvoice;

  //------------------------ Pending invoices (a receipt against invoices)

  /// The picked customer's unpaid invoices (getCashReceiptPendings). Empty
  /// when they have none: the receipt is then an ordinary one, as before.
  List<PendingInvoice> pendingInvoices = const [];

  /// True while the picked customer's pending invoices are loading.
  bool pendingsLoading = false;

  /// Why the pending invoices couldn't be loaded; null when they could.
  String? pendingsError;

  /// The invoices this receipt settles, with the amount for each. Empty for
  /// an ordinary receipt.
  List<InvoiceAllocation> allocations = const [];

  bool get hasAllocations => allocations.isNotEmpty;

  /// The receipt's amount when it settles invoices: their total, in halalas.
  int get allocatedCents => allocationTotal(allocations);

  // Counts the loads, so a reply that comes after the customer changed is
  // ignored.
  int _pendingsRequest = 0;

  /// Forgets the pending invoices and the chosen ones: the customer changed.
  void _resetInvoices() {
    _pendingsRequest++;
    pendingInvoices = const [];
    pendingsLoading = false;
    pendingsError = null;
    allocations = const [];
  }

  /// Sets the invoices this receipt settles (empty: an ordinary receipt).
  void setAllocations(List<InvoiceAllocation> chosen) {
    allocations = List<InvoiceAllocation>.unmodifiable(chosen);
    update();
  }

  /// Loads the picked customer's pending invoices. True when they have some
  /// and are still the picked customer: the screen then shows them to
  /// choose from. None in the reply (null or empty), or a refusal, means an
  /// ordinary receipt, as before. A network error shows on the customer card
  /// with Try again.
  Future<bool> loadPendingInvoices() async {
    final int request = ++_pendingsRequest;
    final String ledgerId = _text(ledgerIdSuggestion);
    pendingInvoices = const [];
    allocations = const [];
    pendingsError = null;
    pendingsLoading = ledgerId.isNotEmpty;
    update();
    if (ledgerId.isEmpty) return false;
    List<PendingInvoice> found = const [];
    String? problem;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final body = {
        'UserToken': token,
        // A number, as the server expects ("ledgerID": 5604)
        'ledgerID': int.tryParse(ledgerId) ?? ledgerId,
      };
      final http.Response response = await http
          .post(
            apiUri(apiUrl, 'getCashReceiptPendings'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(kApiTimeout);
      if (request != _pendingsRequest) return false;
      final dynamic jsonResponse = response.statusCode == 200
          ? jsonDecode(response.body)
          : tryDecodeJson(response.body);
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        pendingsLoading = false;
        await handleSessionExpired();
        return false;
      }
      if (response.statusCode != 200) {
        problem = serverMessage(
            jsonResponse, serverErrorMessage(response.statusCode));
      } else {
        final dynamic rows =
            jsonResponse is Map ? jsonResponse['Pendings'] : null;
        if (rows is List) {
          found = rows
              .map(PendingInvoice.fromJson)
              .whereType<PendingInvoice>()
              .toList();
        }
      }
    } catch (e) {
      if (request != _pendingsRequest) return false;
      problem = friendlyErrorMessage(e);
    }
    pendingsLoading = false;
    pendingInvoices = List<PendingInvoice>.unmodifiable(found);
    pendingsError = problem;
    update();
    return found.isNotEmpty;
  }

  final List<String> payMethods = ["Cash", "Card", "Bank Transfer"];
  String selectedMethod = "Cash"; // Default selected

  @override
  void onInit() {
    loadCustomers(announce: true);
    super.onInit();
  }

  //------------------ Function to update the selected value
  void updatePayMethods(value) {
    selectedMethod = value;
    update();
  }

  //------------------------ The picked customer

  /// True when a customer was picked (from the search or an invoice).
  bool get hasCustomer => customerNameController.text.trim().isNotEmpty;

  /// Shows [customer] (a row of the search list) as the receipt's customer.
  /// The screen then loads their pending invoices ([loadPendingInvoices]).
  void selectCustomer(Map<String, dynamic> customer) {
    _dropInvoiceRemark();
    _resetInvoices();
    customerNameController.text = _text(customer['NAME']);
    balanceController.text = _text(customer['Balance']);
    ledgerIdSuggestion = _text(customer['LedgerID']);
    mobNoController.text = _text(customer['Mobile']);
    update();
  }

  /// Clears the picked customer.
  void clearCustomer() {
    _dropInvoiceRemark();
    _resetInvoices();
    customerNameController.clear();
    balanceController.clear();
    mobNoController.clear();
    ledgerIdSuggestion = null;
    update();
  }

  //------------------------ Customers for the search box

  // getCustomersList sends the customers nearest to the phone, so the list is
  // loaded fresh (with the phone's position) every time the screen opens.
  // It loads once per opening; a search waits for that load instead of
  // showing "No customers found" while the list is still empty.
  Future<void>? _customersLoad;
  bool _customersLoaded = false;
  DateTime _customersFailedAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Why the customers couldn't be loaded, shown in the search list. Null
  /// when the last load worked.
  String? customersError;

  /// True while the customer list is being loaded (position + server).
  bool get customersLoading => _customersLoad != null;

  /// Loads the customers unless they are loaded already. A call while a load
  /// is running waits for that load. [force] loads them again; [announce]
  /// also shows a failure on the screen (the search list shows it anyway).
  Future<void> loadCustomers({bool force = false, bool announce = false}) {
    final Future<void>? running = _customersLoad;
    if (running != null) return running;
    if (!force) {
      if (_customersLoaded) return Future<void>.value();
      // Right after a failure, typing doesn't retry on every key; the list's
      // Try again does.
      final bool justFailed = customersError != null &&
          DateTime.now().difference(_customersFailedAt) <
              const Duration(seconds: 5);
      if (justFailed) return Future<void>.value();
    }
    final Future<void> load = _fetchCustomers(announce: announce);
    _customersLoad = load;
    return load.whenComplete(() => _customersLoad = null);
  }

  /// Loads the customer list again (used by Retry).
  Future<void> fetchCustomersList() =>
      loadCustomers(force: true, announce: true);

  /// The customers whose name, mobile or code contains [query], best
  /// matches first: starting with it, then a word in the name starting with
  /// it, then the rest. All of them (nearest first, as the server sends
  /// them) when [query] is empty.
  List<Map<String, dynamic>> searchCustomers(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return List<Map<String, dynamic>>.of(filteredCustomers);
    final List<Map<String, dynamic>> starts = [];
    final List<Map<String, dynamic>> wordStarts = [];
    final List<Map<String, dynamic>> contains = [];
    for (final Map<String, dynamic> customer in filteredCustomers) {
      // Lower-case copies made once when the list loaded, so a search
      // doesn't redo them for every customer on every key
      final String name = (customer['_name'] as String?) ?? '';
      final String mobile = (customer['_mobile'] as String?) ?? '';
      final String code = (customer['_code'] as String?) ?? '';
      if (name.startsWith(q) || mobile.startsWith(q) || code.startsWith(q)) {
        starts.add(customer);
      } else if (name.contains(' $q')) {
        wordStarts.add(customer);
      } else if (name.contains(q) || mobile.contains(q) || code.contains(q)) {
        contains.add(customer);
      }
    }
    return [...starts, ...wordStarts, ...contains];
  }

  Future<void> _fetchCustomers({required bool announce}) async {
    String? problem;
    var canRetry = true; // network errors get a Retry button
    try {
      // The saved login is read while the phone finds its position
      final Future<SharedPreferences> prefsLoad =
          SharedPreferences.getInstance();
      final Position position = await _positionForCustomers();
      final prefs = await prefsLoad;
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final url = apiUri(apiUrl, 'getCustomersList');
      final headers = {'Content-Type': 'application/json'};
      // Form, Latitude and Longitude are required: the server sends the
      // Cash Receipts ("CR") customers nearest to this position.
      final body = {
        'UserToken': token,
        'Form': 'CR',
        'Latitude': position.latitude,
        'Longitude': position.longitude,
      };
      final response = await http
          .post(
            url,
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(kApiTimeout);
      // The full customer list can be large: parse it off the main thread.
      // Other replies are read only for the server's message.
      final dynamic jsonResponse = response.statusCode == 200
          ? await decodeJsonInBackground(response.body)
          : tryDecodeJson(response.body);
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return;
      }
      final dynamic customersData =
          jsonResponse is Map ? jsonResponse['Customers'] : null;
      if (response.statusCode != 200) {
        problem = serverMessage(
            jsonResponse, serverErrorMessage(response.statusCode));
      } else if (customersData is! List ||
          (jsonResponse is Map && jsonResponse['error'] == true)) {
        // The server refused (for example a missing Form, Latitude or
        // Longitude): show its message, not an empty list.
        problem = serverMessage(
            jsonResponse, "Couldn't load the customer list. Please try again.");
      } else {
        filteredCustomers =
            customersData.map<Map<String, dynamic>>((customer) {
          final String name = _text(customer['NAME']);
          return {
            'NAME': name,
            'Balance': customer['Balance'],
            'LedgerID': customer['LedgerID'],
            'Code': customer['Code'],
            'Mobile': customer['Mobile'],
            '_name': name.toLowerCase(),
            '_mobile': _text(customer['Mobile']).toLowerCase(),
            '_code': _text(customer['Code']).toLowerCase(),
          };
        }).toList();
        _customersLoaded = true;
      }
    } on _LocationProblem catch (e) {
      problem = e.message;
      canRetry = false;
    } catch (e) {
      problem = friendlyErrorMessage(e);
    } finally {
      customersError = problem;
      if (problem != null) _customersFailedAt = DateTime.now();
    }
    final String? message = problem;
    if (!announce || message == null) return;
    if (canRetry) {
      errorSnackBar(message, onRetry: fetchCustomersList);
    } else {
      toastMessage(message);
    }
  }

  /// The phone's position, which getCustomersList needs (Latitude and
  /// Longitude) to send the nearest customers. A position the phone got in
  /// the last 30 seconds, good to 100 m, is used as it is. Otherwise it gets
  /// a fresh high-accuracy (GPS) position, for at most 15 seconds, and then
  /// falls back to the last known one, so the list still loads indoors.
  Future<Position> _positionForCustomers() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const _LocationProblem(
          'Turn on location to load the nearest customers.');
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const _LocationProblem(
          'Location access is blocked for Nahla Tawseel. Allow it in the '
          'phone settings to load the customer list.');
    }
    if (permission == LocationPermission.denied) {
      throw const _LocationProblem(
          'Allow location access to load the customer list.');
    }
    Position? last;
    try {
      last = await Geolocator.getLastKnownPosition();
    } catch (_) {
      last = null;
    }
    final Position? known = last;
    if (known != null &&
        known.accuracy <= 100 &&
        DateTime.now().difference(known.timestamp).abs() <
            const Duration(seconds: 30)) {
      return known;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      if (known != null) return known;
      throw const _LocationProblem(
          "Couldn't get your location. Move to an open spot and try again.");
    }
  }

  // True while a receipt is being sent, so it can't be sent twice.
  bool _postingReceipt = false;

  Future<void> postCashReceipt(dynamic ledgerId,
      {required String payMent}) async {
    if (_postingReceipt) return;
    if (customerNameController.text.isEmpty) {
      errorSnackBar('Choose the customer first.');
      return;
    }
    // Against invoices, the amount is their total, and Remarks names each
    // invoice with the amount for it ("759862^1936.50|767376^1165.45|").
    final List<InvoiceAllocation> settled = allocations;
    final String? amount;
    if (settled.isNotEmpty) {
      amount = centsText(allocationTotal(settled));
    } else {
      if (amountController.text.isEmpty) {
        errorSnackBar('Enter the amount received.');
        return;
      }
      // Send the amount as plain digits ("1250.5"), never the raw text.
      amount = normalizeAmountText(amountController.text);
    }
    if (amount == null || parseAmount(amount) == null) {
      errorSnackBar('Enter a valid amount greater than 0');
      return;
    }
    _postingReceipt = true;
    isLoading.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final url = apiUri(apiUrl, 'postCashReceipt');
      final headers = {'Content-Type': 'application/json'};
      final body = {
        'UserToken': token,
        'LedgerID': ledgerId,
        'AmountReceived': amount,
        'PaymentType': payMent,
        'Remarks': settled.isNotEmpty
            ? allocationRemarks(settled)
            : remarksController.text,
      };
      final response = await http
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(kApiTimeout);

      final jsonResponse =
          response.statusCode == 200 ? jsonDecode(response.body) : null;
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return;
      }
      if (response.statusCode != 200) {
        errorSnackBar(serverErrorMessage(response.statusCode));
      } else if (jsonResponse['error'] == false) {
        // The receipt is saved at this point, so read the reply leniently:
        // a parsing error here must not invite the user to send it again.
        transactionID = int.tryParse('${jsonResponse["transactionID"]}');
        responseMsg = jsonResponse["message"]?.toString();
        // Balances changed: the next search loads the list again
        _customersLoaded = false;
        customerNameController.clear();
        balanceController.clear();
        amountController.clear();
        mobNoController.clear();
        remarksController.clear();
        // The field (the parameter used to hide it, so it stayed set)
        ledgerIdSuggestion = null;
        _remarkFromInvoice = null;
        _resetInvoices();
        // The customer confirms it with the code they got by SMS. Not
        // awaited: the Save button is free again while the sheet is open.
        _askForCode();
      } else {
        // Show this reply's own message, not one left over from before.
        errorSnackBar(serverMessage(
            jsonResponse, "Couldn't save the receipt. Please try again."));
      }
    } catch (e) {
      errorSnackBar(friendlySaveErrorMessage(e, checkIn: 'Receipt History'));
    } finally {
      _postingReceipt = false;
      isLoading.value = false;
      update();
    }
  }

  //---------------- The customer's code (OTP)

  /// Asks for the code the customer got for the receipt just saved. Once it
  /// is accepted, Receipt History opens. "Verify later" leaves the receipt
  /// pending there.
  Future<void> _askForCode() async {
    final BuildContext? context = Get.context;
    if (context == null) return;
    final String? verified = await showReceiptCodeSheet(
      context,
      verify: verifyReceiptCode,
      closeLabel: 'Verify later',
    );
    if (verified == null) return;
    snackBars(verified.isEmpty ? 'Receipt verified.' : verified);
    Get.to(() => ReceiptHistoryScreen(),
        transition: Transition.cupertinoDialog);
  }

  /// Checks [code] for the receipt just saved ([transactionID]). The sheet
  /// shows the message of a failed check.
  Future<CodeSheetReply> verifyReceiptCode(String code) async {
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

  /// ------------------- QR Scan

  /// Finds the customer of invoice [invoiceInput] and shows them, with the
  /// invoice number in Remarks. Returns that invoice number when the
  /// customer was found (the screen then loads their pending invoices), or
  /// null.
  Future<String?> getCustomerByInvoice(String invoiceInput) async {
    // Digits only, at least one digit (never "-1")
    final String? invoiceProblem = validateInvoiceNumber(invoiceInput);
    if (invoiceProblem != null) {
      toastMessage(invoiceProblem);
      return null;
    }
    final String invoiceNumber = normalizeInvoiceNumber(invoiceInput);
    return runWithLoadingDialog<String?>(
      () async {
        try {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('UserToken');
          final apiUrl = prefs.getString('apiUrl');

          Map<String, dynamic> requestBody = {
            'UserToken': token,
            'InvoiceNumber': invoiceNumber,
          };

          final response = await http
              .post(
                apiUri(apiUrl, 'getCustomerByInvoice'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode(requestBody),
              )
              .timeout(kApiTimeout);

          final data =
              response.statusCode == 200 ? jsonDecode(response.body) : null;
          if (isSessionExpired(response.statusCode, data)) {
            await handleSessionExpired();
            return null;
          }
          if (response.statusCode != 200) {
            toastMessage(serverErrorMessage(response.statusCode));
            return null;
          }
          if (data['error'] == true) {
            toastMessage(
                serverMessage(data, "No customer found for this invoice."));
            return null;
          }

          // A new customer: the last one's pending invoices go
          _resetInvoices();
          billingName = data['BillingName'];
          ledgerIdSuggestion = data['LedgerID'];

          double balanceValue = 0.0;
          if (data['Balance'] != null) {
            balanceValue = (data['Balance'] is double)
                ? data['Balance']
                : double.tryParse(data['Balance'].toString()) ?? 0.0;
          }

          balance = balanceValue;

          customerNameController.text = billingName?.toString() ?? '';
          balanceController.text = balance!.toStringAsFixed(2);
          remarksController.text = invoiceNumber;
          _remarkFromInvoice = invoiceNumber;
          mobNoController.text = data["Mobile"]?.toString() ?? '';

          update();
          return invoiceNumber;
        } catch (e) {
          toastMessage(friendlyErrorMessage(e));
          return null;
        }
      },
      builder: (_) => const Center(
        child: CircularProgressIndicator(
          color: AppColors.customClr,
        ),
      ),
    );
  }

  /// Scans the invoice barcode and loads that invoice's customer. Going back
  /// from the scanner does nothing. Returns the invoice number when its
  /// customer was found, as [getCustomerByInvoice] does.
  Future<String?> scanQRCashReceipts() async {
    final String? code = await scanInvoiceCode();
    if (code == null) return null;
    return getCustomerByInvoice(code);
  }

  //-----------------------------
}

/// A location problem that stops the customer list from loading.
class _LocationProblem implements Exception {
  final String message;
  const _LocationProblem(this.message);

  @override
  String toString() => message;
}
