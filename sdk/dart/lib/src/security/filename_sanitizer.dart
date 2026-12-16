class FileNameSanitizer {
  static const int maxLength = 60;
  static const _reservedNames = {
    'CON',
    'PRN',
    'AUX',
    'NUL',
    'COM1',
    'COM2',
    'COM3',
    'COM4',
    'COM5',
    'COM6',
    'COM7',
    'COM8',
    'COM9',
    'LPT1',
    'LPT2',
    'LPT3',
    'LPT4',
    'LPT5',
    'LPT6',
    'LPT7',
    'LPT8',
    'LPT9',
  };

  static String sanitize(String? input) {
    if (input == null || input.trim().isEmpty) return 'media_download';
    var cleaned =
        input.trim().replaceAll(RegExp(r'[\\/:*?"<>|\r\n\t\x00]'), '_');
    cleaned = cleaned.replaceAll(RegExp(r'[^\w\s.-]'), '_');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), '_');
    cleaned = cleaned.replaceAll(RegExp(r'\.{2,}'), '_');
    cleaned = cleaned.replaceAll(RegExp(r'_{2,}'), '_');
    cleaned = cleaned.replaceAll(RegExp(r'^[._ ]+|[._ ]+$'), '');
    if (cleaned.isEmpty) return 'media_download';

    final base = cleaned.split('.').first.toUpperCase();
    if (_reservedNames.contains(base)) {
      cleaned = '${cleaned}_file';
    }
    if (cleaned.length > maxLength) {
      cleaned =
          cleaned.substring(0, maxLength).replaceAll(RegExp(r'[._]+$'), '');
    }
    return cleaned.isEmpty ? 'media_download' : cleaned;
  }
}
