/// An invoice the customer hasn't fully paid, from getCashReceiptPendings.
/// A cash receipt can settle several of them; Remarks then names each one
/// with the amount received for it (see [allocationRemarks]).
///
/// Amounts are kept in halalas (whole numbers), so totals and the amounts
/// sent to the server add up exactly.
class PendingInvoice {
  /// BillwiseTransactionMasterID: the invoice as Remarks names it.
  final String id;

  /// InvoiceNo, without the space the server puts in front of it.
  final String invoiceNo;

  /// ReferenceNumber.
  final String reference;

  /// The kind of invoice ("SI Tax").
  final String type;

  /// The invoice date; null when it can't be read.
  final DateTime? date;

  /// The invoice amount, what was already paid against it (AdjustedAmount)
  /// and what is still to pay (Balance), in halalas.
  final int amountCents;
  final int adjustedCents;
  final int balanceCents;

  const PendingInvoice({
    required this.id,
    required this.invoiceNo,
    required this.reference,
    required this.type,
    required this.date,
    required this.amountCents,
    required this.adjustedCents,
    required this.balanceCents,
  });

  /// A row of the reply's Pendings, or null when it has no usable ID or
  /// nothing left to pay.
  static PendingInvoice? fromJson(dynamic json) {
    if (json is! Map) return null;
    final String id = _idOf(json['BillwiseTransactionMasterID']);
    final int balance = _cents(json['Balance']);
    if (id.isEmpty || balance <= 0) return null;
    return PendingInvoice(
      id: id,
      invoiceNo: _text(json['InvoiceNo']),
      reference: _text(json['ReferenceNumber']),
      type: _text(json['Invoice']),
      date: DateTime.tryParse(_text(json['Date'])),
      amountCents: _cents(json['Amount']),
      adjustedCents: _cents(json['AdjustedAmount']),
      balanceCents: balance,
    );
  }

  /// The number shown for the invoice: InvoiceNo, else ReferenceNumber.
  String get number => invoiceNo.isNotEmpty ? invoiceNo : reference;

  /// True when [invoiceNumber] (typed or scanned in Find by invoice) is this
  /// invoice's number or reference. Leading zeros don't count.
  bool matches(String invoiceNumber) {
    final String wanted = _withoutLeadingZeros(invoiceNumber);
    if (wanted.isEmpty) return false;
    return _withoutLeadingZeros(invoiceNo) == wanted ||
        _withoutLeadingZeros(reference) == wanted;
  }
}

/// An invoice a receipt settles, and the amount received for it (in
/// halalas, more than 0 and at most the invoice's balance).
class InvoiceAllocation {
  final PendingInvoice invoice;
  final int cents;

  const InvoiceAllocation(this.invoice, this.cents);
}

/// What Remarks carries for a receipt against invoices: for each invoice its
/// BillwiseTransactionMasterID, "^", the amount received for it, then "|".
/// For example "759862^1936.50|767376^1165.45|".
String allocationRemarks(Iterable<InvoiceAllocation> allocations) =>
    allocations.map((a) => '${a.invoice.id}^${centsText(a.cents)}|').join();

/// The total of [allocations], in halalas.
int allocationTotal(Iterable<InvoiceAllocation> allocations) =>
    allocations.fold<int>(0, (sum, a) => sum + a.cents);

/// [cents] as the server gets amounts: two decimals and no thousands
/// separators ("1936.50").
String centsText(int cents) {
  final String sign = cents < 0 ? '-' : '';
  final int whole = cents.abs();
  return '$sign${whole ~/ 100}.${(whole % 100).toString().padLeft(2, '0')}';
}

/// A value from the server as text ('' for null).
String _text(dynamic value) => value == null ? '' : value.toString().trim();

/// An ID as digits only ('' when it isn't one); 759862.0 reads as 759862.
String _idOf(dynamic value) {
  if (value is num) {
    return value.isFinite && value == value.truncateToDouble()
        ? value.toInt().toString()
        : '';
  }
  final String text = _text(value);
  return RegExp(r'^\d+$').hasMatch(text) ? text : '';
}

/// An amount from the server (1936.5 or "1936.5000") in halalas; 0 when it
/// isn't a number.
int _cents(dynamic value) {
  final double? amount = value is num
      ? value.toDouble()
      : double.tryParse(_text(value).replaceAll(',', ''));
  if (amount == null || !amount.isFinite) return 0;
  return (amount * 100).round();
}

String _withoutLeadingZeros(String value) =>
    value.trim().replaceFirst(RegExp(r'^0+(?=\d)'), '');
