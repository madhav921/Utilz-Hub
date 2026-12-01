import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:utilz_hub/core/logic/expression.dart';
import 'package:utilz_hub/core/logic/student_math.dart';

double ev(String s, {AngleMode mode = AngleMode.degrees, Map<String, double>? vars}) =>
    ExpressionEvaluator(angleMode: mode, variables: vars).evaluate(s);

void main() {
  group('Expression evaluator', () {
    test('basic arithmetic and precedence', () {
      expect(ev('1+2*3'), 7);
      expect(ev('(1+2)*3'), 9);
      expect(ev('10/4'), 2.5);
      expect(ev('2^3^2'), 512); // right associative
      expect(ev('-2^2'), -4);
      expect(ev('2^-1'), 0.5);
      expect(ev('7−2×3÷2'), 4);
      expect(ev('0.1+0.2'), 0.3);
      expect(ev('.5*4'), 2);
      expect(ev('1.5E3'), 1500);
      expect(ev('2e-3'), 0.002);
    });

    test('implicit multiplication', () {
      expect(ev('2(3+4)'), 14);
      expect(ev('(1+1)(2+2)'), 8);
      expect(ev('2π', mode: AngleMode.radians), closeTo(2 * math.pi, 1e-12));
      expect(ev('3√16'), 12);
      expect(ev('2x', vars: {'x': 5}), 10);
      expect(ev('e2'), closeTo(2 * math.e, 1e-12));
      expect(ev('Ans3', vars: {'Ans': 2}), 6);
      expect(ev('2e^(1)'), closeTo(2 * math.e, 1e-12));
      expect(ev('10^(2)'), 100);
      expect(ev('5E−3'), 0.005);
      expect(ev('4^(-1)'), 0.25);
      expect(ev('2³'), 8);
    });

    test('postfix operators', () {
      expect(ev('5!'), 120);
      expect(ev('0!'), 1);
      expect(ev('50%'), 0.5);
      expect(ev('200*15%'), 30);
      expect(ev('3!^2'), 36);
    });

    test('trig in degrees is exact at quarter turns', () {
      expect(ev('sin(30)'), closeTo(0.5, 1e-12));
      expect(ev('sin(180)'), 0);
      expect(ev('cos(90)'), 0);
      expect(ev('cos(360)'), 1);
      expect(ev('tan(45)'), closeTo(1, 1e-12));
      expect(ev('sin 90'), 1);
      expect(() => ev('tan(90)'), throwsA(isA<ExpressionException>()));
      expect(ev('asin(1)'), 90);
      expect(ev('atan(1)'), closeTo(45, 1e-9));
    });

    test('trig in radians', () {
      expect(ev('sin(π/2)', mode: AngleMode.radians), 1);
      expect(ev('cos(pi)', mode: AngleMode.radians), -1);
    });

    test('logs, roots and functions', () {
      expect(ev('log(1000)'), 3);
      expect(ev('ln(e)'), 1);
      expect(ev('log2(8)'), 3);
      expect(ev('log(8,2)'), 3);
      expect(ev('sqrt(2)^2'), closeTo(2, 1e-12));
      expect(ev('√(9)+√16'), 7);
      expect(ev('cbrt(-27)'), -3);
      expect(ev('root(32,5)'), 2);
      expect(ev('(-8)^(1/3)'), closeTo(-2, 1e-12));
      expect(ev('abs(-4.5)'), 4.5);
      expect(ev('nCr(5,2)'), 10);
      expect(ev('nPr(5,2)'), 20);
      expect(ev('max(1,7,3)'), 7);
      expect(ev('mod(-7,3)'), 2);
      expect(ev('hypot(3,4)'), 5);
    });

    test('Ans and variables', () {
      expect(ev('Ans*2', vars: {'Ans': 21}), 42);
      expect(ev('0.5*m*v^2', vars: {'m': 2, 'v': 3}), 9);
      expect(ExpressionEvaluator.variablesIn('0.5*m*v^2 + sin(theta) + pi'),
          ['m', 'v', 'theta']);
      expect(ExpressionEvaluator.variablesIn('u*t + 0.5*a*t^2'), ['u', 't', 'a']);
    });

    test('errors are reported, never crash', () {
      for (final bad in ['', '1/0', '2+', '(', '*3', 'sqrt(-1)', 'ln(0)', '3!!!!!!', 'foo', '1..2', '2#3', '(-1)^0.5', '171!']) {
        expect(() => ev(bad), throwsA(isA<ExpressionException>()), reason: bad);
      }
      expect(ExpressionEvaluator().tryEvaluate('1/0'), isNull);
      // A missing final bracket is forgiven, like on most calculators.
      expect(ev('2*(3+4'), 14);
    });

    test('formatNumber', () {
      expect(formatNumber(3), '3');
      expect(formatNumber(0.30000000000000004), '0.3');
      expect(formatNumber(1 / 3), '0.3333333333');
      expect(formatNumber(1234567.5), '1234567.5');
      expect(formatNumber(6.02214076e23), '6.02214076E23');
      expect(formatNumber(1.6e-19), '1.6E-19');
      expect(formatNumber(-42.5), '-42.5');
      expect(formatNumber(0), '0');
    });
  });

  group('Statistics', () {
    test('descriptive stats', () {
      final s = computeStats([2, 4, 4, 4, 5, 5, 7, 9])!;
      expect(s.count, 8);
      expect(s.mean, 5);
      expect(s.median, 4.5);
      expect(s.modes, [4]);
      expect(s.populationSd, 2);
      expect(s.sampleSd, closeTo(2.138, 1e-3));
      expect(s.range, 7);
      expect(s.q1, 4);
      expect(s.q3, 6);
    });
    test('odd count quartiles and no mode', () {
      final s = computeStats([1, 2, 3, 4, 5, 6, 7])!;
      expect(s.median, 4);
      expect(s.q1, 2);
      expect(s.q3, 6);
      expect(s.modes, isEmpty);
    });
    test('single value and parsing', () {
      final s = computeStats([5])!;
      expect(s.mean, 5);
      expect(s.sampleSd.isNaN, isTrue);
      expect(parseNumberList('1, 2;3\n4  5'), [1, 2, 3, 4, 5]);
      expect(parseNumberList('1, x'), isNull);
      expect(computeStats([]), isNull);
    });
  });

  group('Equation solvers', () {
    test('quadratic with real roots', () {
      final r = solveQuadratic(1, -3, 2)!;
      expect(r.realRoots, isTrue);
      expect(r.root1Re, 1);
      expect(r.root2Re, 2);
      expect(r.discriminant, 1);
      expect(r.vertexX, 1.5);
    });
    test('quadratic with complex roots', () {
      final r = solveQuadratic(1, 2, 5)!;
      expect(r.realRoots, isFalse);
      expect(r.root1Re, -1);
      expect(r.root1Im.abs(), 2);
    });
    test('quadratic a=0', () => expect(solveQuadratic(0, 1, 1), isNull));
    test('2x2 and 3x3 systems', () {
      expect(solveLinearSystem([[2, 1], [1, -1]], [5, 1]), [2, 1]);
      expect(solveLinearSystem([[1, 1, 1], [0, 2, 5], [2, 5, -1]], [6, -4, 27]), [5, 3, -2]);
      expect(solveLinearSystem([[1, 2], [2, 4]], [3, 6]), isNull); // singular
    });
  });

  group('Matrices', () {
    test('determinant, inverse, multiply', () {
      expect(matDeterminant([[1, 2], [3, 4]]), -2);
      expect(matDeterminant([[6, 1, 1], [4, -2, 5], [2, 8, 7]]), -306);
      expect(matInverse([[4, 7], [2, 6]]), [[0.6, -0.7], [-0.2, 0.4]]);
      expect(matInverse([[1, 2], [2, 4]]), isNull);
      expect(matMul([[1, 2], [3, 4]], [[5, 6], [7, 8]]), [[19, 22], [43, 50]]);
      expect(matTranspose([[1, 2, 3], [4, 5, 6]]), [[1, 4], [2, 5], [3, 6]]);
      expect(matAdd([[1, 2]], [[3, 4]]), [[4, 6]]);
      expect(matAdd([[1, 2]], [[3, 4]], subtract: true), [[-2, -2]]);
      expect(matMul([[1, 2]], [[1, 2]]), isNull);
    });
  });

  group('Number theory', () {
    test('hcf / lcm / primes', () {
      final r = hcfLcm([BigInt.from(12), BigInt.from(18), BigInt.from(30)])!;
      expect(r.hcf, BigInt.from(6));
      expect(r.lcm, BigInt.from(180));
      expect(isPrime(97), isTrue);
      expect(isPrime(1), isFalse);
      expect(isPrime(91), isFalse);
      expect(primeFactors(360), {2: 3, 3: 2, 5: 1});
      expect(formatFactors(primeFactors(360)), '2³ × 3² × 5');
      expect(divisors(28), [1, 2, 4, 7, 14, 28]);
      expect(factorialBig(20), BigInt.parse('2432902008176640000'));
      expect(nCrBig(52, 5), BigInt.from(2598960));
      expect(nPrBig(10, 3), BigInt.from(720));
    });
  });

  group('Attendance & grades', () {
    test('below target → must attend', () {
      final s = attendanceStatus(30, 50, 75); // 60%
      expect(s.percent, 60);
      expect(s.mustAttend, 30); // (30+30)/(50+30) = 75%
      expect(s.canSkip, 0);
    });
    test('above target → can skip', () {
      final s = attendanceStatus(45, 50, 75); // 90%
      expect(s.canSkip, 10); // 45/60 = 75%
      expect(s.onTrack, isTrue);
    });
    test('exactly at target', () {
      final s = attendanceStatus(3, 4, 75);
      expect(s.canSkip, 0);
      expect(s.mustAttend, 0);
    });
    test('no classes yet', () => expect(attendanceStatus(0, 0, 75).percent, 0));
    test('required final score', () {
      expect(requiredScore(currentPercent: 70, remainingWeight: 40, targetOverall: 80), closeTo(95, 1e-9));
      expect(gradeFor10Point(85).letter, 'A+');
      expect(gradeFor10Point(39.9).letter, 'F');
    });
  });
}
