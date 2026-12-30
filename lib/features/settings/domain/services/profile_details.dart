/// Converts UI values to the account-profile API contract, without time zones.
abstract final class ProfileDetails {
  static String? birthdayForApi(String text, {DateTime? now}) {
    final value = text.trim();
    if (value.isEmpty) return null;
    final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(value);
    if (match == null) {
      throw const FormatException('Ngày sinh phải có dạng DD/MM/YYYY');
    }
    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final year = int.parse(match[3]!);
    final date = DateTime.utc(year, month, day);
    final today = now ?? DateTime.now();
    if (year < 1 ||
        date.year != year ||
        date.month != month ||
        date.day != day) {
      throw const FormatException('Ngày sinh không hợp lệ');
    }
    if (date.isAfter(DateTime.utc(today.year, today.month, today.day))) {
      throw const FormatException('Ngày sinh không được ở tương lai');
    }
    return '${match[3]}-${match[2]}-${match[1]}';
  }

  static String birthdayFromApi(Object? value) {
    if (value == null) return '';
    if (value is! String) {
      throw const FormatException('Ngày sinh từ máy chủ không hợp lệ');
    }
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) {
      throw const FormatException('Ngày sinh từ máy chủ không hợp lệ');
    }
    final result = '${match[3]}/${match[2]}/${match[1]}';
    birthdayForApi(result);
    return result;
  }

  static String? genderForApi(String value) => switch (value.trim()) {
    '' => null,
    'Nữ' => 'FEMALE',
    'Nam' => 'MALE',
    'Khác' => 'OTHER',
    _ => throw const FormatException('Giới tính không hợp lệ'),
  };

  static String genderFromApi(Object? value) => switch (value) {
    null => '',
    'FEMALE' => 'Nữ',
    'MALE' => 'Nam',
    'OTHER' => 'Khác',
    _ => throw const FormatException('Giới tính từ máy chủ không hợp lệ'),
  };
}
