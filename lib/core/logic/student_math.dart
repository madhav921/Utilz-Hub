import 'dart:math' as math;

// ════════════════════════════════════════════════════════════
//  Parsing helpers
// ════════════════════════════════════════════════════════════

/// Parses a free-form list of numbers: "1, 2 3\n4;5".
/// Returns null if any token is not a number.
List<double>? parseNumberList(String input) {
  final parts = input
      .split(RegExp(r'[\s,;]+'))
      .where((p) => p.trim().isNotEmpty)
      .toList();
  final out = <double>[];
  for (final p in parts) {
    final v = double.tryParse(p);
    if (v == null || !v.isFinite) return null;
    out.add(v);
  }
  return out;
}

/// Lenient number parse used by input fields ("1,234.5" → 1234.5).
double? parseNum(String? s) {
  if (s == null) return null;
  final t = s.trim().replaceAll(',', '');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  return (v != null && v.isFinite) ? v : null;
}

// ════════════════════════════════════════════════════════════
//  Statistics
// ════════════════════════════════════════════════════════════

class StatsResult {
  final int count;
  final double sum, mean, median, min, max, range;
  final List<double> modes; // empty when every value occurs once
  final double populationVariance, sampleVariance;
  final double populationSd, sampleSd;
  final double q1, q3, iqr;
  final List<double> sorted;

  const StatsResult({
    required this.count,
    required this.sum,
    required this.mean,
    required this.median,
    required this.min,
    required this.max,
    required this.range,
    required this.modes,
    required this.populationVariance,
    required this.sampleVariance,
    required this.populationSd,
    required this.sampleSd,
    required this.q1,
    required this.q3,
    required this.iqr,
    required this.sorted,
  });
}

double _medianOf(List<double> sorted) {
  final n = sorted.length;
  if (n == 0) return double.nan;
  return n.isOdd ? sorted[n ~/ 2] : (sorted[n ~/ 2 - 1] + sorted[n ~/ 2]) / 2;
}

/// Descriptive statistics. Quartiles use the "median of halves" method
/// (excluding the median for odd n), which is what most school syllabi teach.
StatsResult? computeStats(List<double> values) {
  if (values.isEmpty) return null;
  final s = [...values]..sort();
  final n = s.length;
  final sum = s.fold<double>(0, (a, b) => a + b);
  final mean = sum / n;
  final sq = s.fold<double>(0, (a, b) => a + (b - mean) * (b - mean));
  final popVar = sq / n;
  final sampVar = n > 1 ? sq / (n - 1) : double.nan;

  final freq = <double, int>{};
  for (final v in s) {
    freq[v] = (freq[v] ?? 0) + 1;
  }
  final maxF = freq.values.reduce(math.max);
  final modes = maxF > 1
      ? (freq.entries.where((e) => e.value == maxF).map((e) => e.key).toList()..sort())
      : <double>[];

  final lower = s.sublist(0, n ~/ 2);
  final upper = s.sublist(n.isOdd ? n ~/ 2 + 1 : n ~/ 2);
  final q1 = n == 1 ? s[0] : _medianOf(lower);
  final q3 = n == 1 ? s[0] : _medianOf(upper);

  return StatsResult(
    count: n,
    sum: sum,
    mean: mean,
    median: _medianOf(s),
    min: s.first,
    max: s.last,
    range: s.last - s.first,
    modes: modes,
    populationVariance: popVar,
    sampleVariance: sampVar,
    populationSd: math.sqrt(popVar),
    sampleSd: n > 1 ? math.sqrt(sampVar) : double.nan,
    q1: q1,
    q3: q3,
    iqr: q3 - q1,
    sorted: s,
  );
}

// ════════════════════════════════════════════════════════════
//  Equation solvers
// ════════════════════════════════════════════════════════════

class QuadraticResult {
  final double discriminant;
  final bool realRoots;
  final double root1Re, root1Im, root2Re, root2Im;
  final double vertexX, vertexY;
  const QuadraticResult({
    required this.discriminant,
    required this.realRoots,
    required this.root1Re,
    required this.root1Im,
    required this.root2Re,
    required this.root2Im,
    required this.vertexX,
    required this.vertexY,
  });
}

/// Solves ax² + bx + c = 0 (a ≠ 0). Returns null if a == 0.
QuadraticResult? solveQuadratic(double a, double b, double c) {
  if (a == 0) return null;
  final d = b * b - 4 * a * c;
  final vx = -b / (2 * a);
  final vy = a * vx * vx + b * vx + c;
  if (d >= 0) {
    final sq = math.sqrt(d);
    // Numerically stable form
    final q = -0.5 * (b + (b >= 0 ? sq : -sq));
    double r1, r2;
    if (q == 0) {
      r1 = 0;
      r2 = 0;
    } else {
      r1 = q / a;
      r2 = c / q;
    }
    if (r1 > r2) {
      final t = r1;
      r1 = r2;
      r2 = t;
    }
    return QuadraticResult(
      discriminant: d,
      realRoots: true,
      root1Re: r1,
      root1Im: 0,
      root2Re: r2,
      root2Im: 0,
      vertexX: vx,
      vertexY: vy,
    );
  }
  final re = -b / (2 * a);
  final im = math.sqrt(-d) / (2 * a).abs();
  return QuadraticResult(
    discriminant: d,
    realRoots: false,
    root1Re: re,
    root1Im: im,
    root2Re: re,
    root2Im: -im,
    vertexX: vx,
    vertexY: vy,
  );
}

/// Solves a linear system A·x = b using Gaussian elimination with partial
/// pivoting. Returns null when the system has no unique solution.
List<double>? solveLinearSystem(List<List<double>> a, List<double> b) {
  final n = b.length;
  if (a.length != n || a.any((r) => r.length != n)) return null;
  final m = [
    for (var i = 0; i < n; i++) [...a[i], b[i]]
  ];
  for (var col = 0; col < n; col++) {
    var pivot = col;
    for (var r = col + 1; r < n; r++) {
      if (m[r][col].abs() > m[pivot][col].abs()) pivot = r;
    }
    if (m[pivot][col].abs() < 1e-12) return null;
    final tmp = m[col];
    m[col] = m[pivot];
    m[pivot] = tmp;
    for (var r = 0; r < n; r++) {
      if (r == col) continue;
      final f = m[r][col] / m[col][col];
      for (var k = col; k <= n; k++) {
        m[r][k] -= f * m[col][k];
      }
    }
  }
  return [for (var i = 0; i < n; i++) _tidy(m[i][n] / m[i][i])];
}

double _tidy(double v) {
  if (v.abs() < 1e-12) return 0;
  final r = (v * 1e10).roundToDouble() / 1e10;
  return r;
}

// ════════════════════════════════════════════════════════════
//  Matrices (square or rectangular, as List<List<double>>)
// ════════════════════════════════════════════════════════════

typedef Matrix = List<List<double>>;

int rows(Matrix m) => m.length;
int cols(Matrix m) => m.isEmpty ? 0 : m[0].length;

Matrix? matAdd(Matrix a, Matrix b, {bool subtract = false}) {
  if (rows(a) != rows(b) || cols(a) != cols(b)) return null;
  return [
    for (var i = 0; i < rows(a); i++)
      [for (var j = 0; j < cols(a); j++) _tidy(subtract ? a[i][j] - b[i][j] : a[i][j] + b[i][j])]
  ];
}

Matrix? matMul(Matrix a, Matrix b) {
  if (cols(a) != rows(b)) return null;
  return [
    for (var i = 0; i < rows(a); i++)
      [
        for (var j = 0; j < cols(b); j++)
          _tidy([for (var k = 0; k < cols(a); k++) a[i][k] * b[k][j]].fold<double>(0, (x, y) => x + y))
      ]
  ];
}

Matrix matTranspose(Matrix a) => [
      for (var j = 0; j < cols(a); j++) [for (var i = 0; i < rows(a); i++) a[i][j]]
    ];

Matrix matScale(Matrix a, double k) => [
      for (final r in a) [for (final v in r) _tidy(v * k)]
    ];

/// Determinant via LU decomposition. Null when not square.
double? matDeterminant(Matrix a) {
  final n = rows(a);
  if (n == 0 || cols(a) != n) return null;
  final m = [for (final r in a) [...r]];
  var det = 1.0;
  for (var col = 0; col < n; col++) {
    var pivot = col;
    for (var r = col + 1; r < n; r++) {
      if (m[r][col].abs() > m[pivot][col].abs()) pivot = r;
    }
    if (m[pivot][col].abs() < 1e-12) return 0;
    if (pivot != col) {
      final t = m[col];
      m[col] = m[pivot];
      m[pivot] = t;
      det = -det;
    }
    det *= m[col][col];
    for (var r = col + 1; r < n; r++) {
      final f = m[r][col] / m[col][col];
      for (var k = col; k < n; k++) {
        m[r][k] -= f * m[col][k];
      }
    }
  }
  return _tidy(det);
}

/// Inverse via Gauss-Jordan. Null when singular or not square.
Matrix? matInverse(Matrix a) {
  final n = rows(a);
  if (n == 0 || cols(a) != n) return null;
  final m = [
    for (var i = 0; i < n; i++) [...a[i], for (var j = 0; j < n; j++) i == j ? 1.0 : 0.0]
  ];
  for (var col = 0; col < n; col++) {
    var pivot = col;
    for (var r = col + 1; r < n; r++) {
      if (m[r][col].abs() > m[pivot][col].abs()) pivot = r;
    }
    if (m[pivot][col].abs() < 1e-12) return null;
    final t = m[col];
    m[col] = m[pivot];
    m[pivot] = t;
    final p = m[col][col];
    for (var k = 0; k < 2 * n; k++) {
      m[col][k] /= p;
    }
    for (var r = 0; r < n; r++) {
      if (r == col) continue;
      final f = m[r][col];
      for (var k = 0; k < 2 * n; k++) {
        m[r][k] -= f * m[col][k];
      }
    }
  }
  return [
    for (var i = 0; i < n; i++) [for (var j = n; j < 2 * n; j++) _tidy(m[i][j])]
  ];
}

// ════════════════════════════════════════════════════════════
//  Number theory
// ════════════════════════════════════════════════════════════

BigInt gcdBig(BigInt a, BigInt b) => a.gcd(b);

BigInt lcmBig(BigInt a, BigInt b) {
  if (a == BigInt.zero || b == BigInt.zero) return BigInt.zero;
  return (a * b).abs() ~/ a.gcd(b);
}

/// HCF and LCM of a list of integers.
({BigInt hcf, BigInt lcm})? hcfLcm(List<BigInt> nums) {
  if (nums.isEmpty) return null;
  var h = nums.first.abs();
  var l = nums.first.abs();
  for (final n in nums.skip(1)) {
    h = h.gcd(n.abs());
    l = lcmBig(l, n.abs());
  }
  return (hcf: h, lcm: l);
}

bool isPrime(int n) {
  if (n < 2) return false;
  if (n < 4) return true;
  if (n % 2 == 0 || n % 3 == 0) return false;
  for (var i = 5; i * i <= n; i += 6) {
    if (n % i == 0 || n % (i + 2) == 0) return false;
  }
  return true;
}

/// Prime factorisation as {prime: exponent}, ordered by prime.
Map<int, int> primeFactors(int n) {
  final out = <int, int>{};
  var x = n.abs();
  if (x < 2) return out;
  for (var p = 2; p * p <= x; p += (p == 2 ? 1 : 2)) {
    while (x % p == 0) {
      out[p] = (out[p] ?? 0) + 1;
      x ~/= p;
    }
  }
  if (x > 1) out[x] = (out[x] ?? 0) + 1;
  return out;
}

String formatFactors(Map<int, int> f) {
  const sup = {'0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶', '7': '⁷', '8': '⁸', '9': '⁹'};
  return f.entries
      .map((e) => e.value == 1 ? '${e.key}' : '${e.key}${e.value.toString().split('').map((d) => sup[d]).join()}')
      .join(' × ');
}

List<int> divisors(int n) {
  final x = n.abs();
  if (x == 0) return [];
  final small = <int>[], large = <int>[];
  for (var i = 1; i * i <= x; i++) {
    if (x % i == 0) {
      small.add(i);
      if (i != x ~/ i) large.add(x ~/ i);
    }
  }
  return [...small, ...large.reversed];
}

BigInt factorialBig(int n) {
  var r = BigInt.one;
  for (var i = 2; i <= n; i++) {
    r *= BigInt.from(i);
  }
  return r;
}

BigInt nCrBig(int n, int r) {
  if (r < 0 || r > n) return BigInt.zero;
  var k = math.min(r, n - r);
  var res = BigInt.one;
  for (var i = 1; i <= k; i++) {
    res = res * BigInt.from(n - k + i) ~/ BigInt.from(i);
  }
  return res;
}

BigInt nPrBig(int n, int r) {
  if (r < 0 || r > n) return BigInt.zero;
  var res = BigInt.one;
  for (var i = 0; i < r; i++) {
    res *= BigInt.from(n - i);
  }
  return res;
}

// ════════════════════════════════════════════════════════════
//  Attendance
// ════════════════════════════════════════════════════════════

class AttendanceStatus {
  final double percent;

  /// Classes that can be missed in a row while staying ≥ target.
  final int canSkip;

  /// Classes that must be attended in a row to reach the target.
  final int mustAttend;

  const AttendanceStatus(this.percent, this.canSkip, this.mustAttend);

  bool get onTrack => mustAttend == 0;
}

/// [attended] of [held] classes, [target] in percent (0 < target < 100).
AttendanceStatus attendanceStatus(int attended, int held, double target) {
  if (held <= 0) return const AttendanceStatus(0, 0, 0);
  final a = attended.clamp(0, held);
  final pct = a / held * 100;
  final t = target.clamp(1, 99.999).toDouble();
  if (pct >= t) {
    // skip x: a / (held + x) ≥ t/100  →  x ≤ 100a/t − held
    final x = ((100 * a / t) - held + 1e-9).floor();
    return AttendanceStatus(pct, math.max(0, x), 0);
  }
  // attend y: (a + y)/(held + y) ≥ t/100 → y ≥ (t·held − 100a)/(100 − t)
  final y = ((t * held - 100 * a) / (100 - t) - 1e-9).ceil();
  return AttendanceStatus(pct, 0, math.max(0, y));
}

// ════════════════════════════════════════════════════════════
//  Grades
// ════════════════════════════════════════════════════════════

/// Score needed in the remaining assessment to reach [targetOverall]%.
/// [currentPercent] is the average so far on the completed portion,
/// [remainingWeight] is the weight (%) of what's left (e.g. final exam 40).
double requiredScore({
  required double currentPercent,
  required double remainingWeight,
  required double targetOverall,
}) {
  final w = remainingWeight / 100;
  if (w <= 0) return double.nan;
  return (targetOverall - currentPercent * (1 - w)) / w;
}

/// 10-point letter grade commonly used by Indian universities (UGC CBCS).
({String letter, int point}) gradeFor10Point(double percent) {
  if (percent >= 90) return (letter: 'O', point: 10);
  if (percent >= 80) return (letter: 'A+', point: 9);
  if (percent >= 70) return (letter: 'A', point: 8);
  if (percent >= 60) return (letter: 'B+', point: 7);
  if (percent >= 50) return (letter: 'B', point: 6);
  if (percent >= 45) return (letter: 'C', point: 5);
  if (percent >= 40) return (letter: 'P', point: 4);
  return (letter: 'F', point: 0);
}
