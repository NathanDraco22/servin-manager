class ReceiptFilterParams {
  final String? servinId;
  final String? order;

  ReceiptFilterParams({this.servinId, this.order});

  Map<String, String> toMap() {
    final map = <String, String>{};
    if (servinId != null && servinId!.trim().isNotEmpty) {
      map['servinId'] = servinId!.trim();
    }
    if (order != null && order!.trim().isNotEmpty) {
      map['order'] = order!.trim();
    }
    return map;
  }
}
