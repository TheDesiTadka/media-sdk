class SemVer implements Comparable<SemVer> {
  final int major;
  final int minor;
  final int patch;

  const SemVer(this.major, this.minor, this.patch);

  static SemVer? tryParse(String raw) {
    final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:-[0-9A-Za-z.-]+)?$')
        .firstMatch(raw.trim());
    if (m == null) return null;
    return SemVer(
        int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
  }

  static bool satisfies(String versionStr, String rangeStr) {
    final v = tryParse(versionStr);
    if (v == null) return false;
    final r = rangeStr.trim();
    if (r.startsWith('^')) {
      final base = tryParse(r.substring(1));
      if (base == null) return false;
      return v >= base && v.major == base.major;
    }
    if (r.startsWith('~')) {
      final base = tryParse(r.substring(1));
      if (base == null) return false;
      return v >= base && v.major == base.major && v.minor == base.minor;
    }
    if (r.startsWith('>=')) {
      final base = tryParse(r.substring(2));
      if (base == null) return false;
      return v >= base;
    }
    final exact = tryParse(r);
    return exact != null && v == exact;
  }

  @override
  int compareTo(SemVer other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >=(SemVer other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) => other is SemVer && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}
