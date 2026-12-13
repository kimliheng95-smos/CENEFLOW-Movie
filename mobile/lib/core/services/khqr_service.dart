class KhqrService {
  static const String merchantName = 'LIHENG KIM';
  static const String merchantCity = 'Phnom Penh';

  static String _tlv(String tag, String value) {
    final len = value.length.toString().padLeft(2, '0');
    return '$tag$len$value';
  }

  static String generateDynamicKhqr({
    required double amountUsd,
    String? billNumber,
    String name = merchantName,
    String city = merchantCity,
  }) {
    final String safeName = name.length > 25 ? name.substring(0, 25) : name;
    final String safeCity = city.length > 15 ? city.substring(0, 15) : city;
    final String formattedAmount = amountUsd.toStringAsFixed(2);

    final String tag29 = _tlv(
      '29',
      '${_tlv('00', 'abaakhppxxx@abaa')}'
          '${_tlv('01', '012319648')}'
          '${_tlv('02', 'ABA Bank')}',
    );

    final String tag40 = _tlv(
      '40',
      '${_tlv('00', 'abaP2P')}'
          '${_tlv('01', '3431AECC5DA8')}'
          '${_tlv('02', '012319648')}'
          '${_tlv('03', '012319646')}'
          '${_tlv('04', 'Dual')}',
    );

    final String additionalData =
        billNumber != null && billNumber.isNotEmpty ? _tlv('62', _tlv('01', billNumber)) : '';

    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int expMs = nowMs + 15 * 60 * 1000;
    final String timestampTag = _tlv(
      '99',
      '${_tlv('00', '$nowMs')}${_tlv('01', '$expMs')}',
    );

    final String payloadWithoutCrc =
        '${_tlv('00', '01')}'
        '${_tlv('01', '12')}'
        '$tag29'
        '$tag40'
        '${_tlv('52', '5999')}'
        '${_tlv('53', '840')}'
        '${_tlv('54', formattedAmount)}'
        '${_tlv('58', 'KH')}'
        '${_tlv('59', safeName)}'
        '${_tlv('60', safeCity)}'
        '$additionalData'
        '$timestampTag'
        '6304';

    final String crc = _crc16Ccitt(payloadWithoutCrc);
    return '$payloadWithoutCrc$crc';
  }

  static String _crc16Ccitt(String input) {
    int crc = 0xFFFF;
    final bytes = input.codeUnits;
    for (final b in bytes) {
      crc ^= (b << 8);
      for (int i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }
}
