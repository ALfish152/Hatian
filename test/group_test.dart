import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hatian/models/group.dart';

void main() {
  group('invite codes', () {
    test('generated codes are 6 uppercase letters or digits', () {
      final random = Random(42);
      for (var i = 0; i < 200; i++) {
        final code = generateInviteCode(random);
        expect(code.length, inviteCodeLength);
        expect(isValidInviteCode(code), isTrue, reason: code);
      }
    });

    test('normalize trims, removes spaces and uppercases', () {
      expect(normalizeInviteCode('  ab c1 2x '), 'ABC12X');
    });

    test('validation rejects wrong length and symbols', () {
      expect(isValidInviteCode('ABC12'), isFalse);
      expect(isValidInviteCode('ABC1234'), isFalse);
      expect(isValidInviteCode('abc123'), isFalse);
      expect(isValidInviteCode('ABC-12'), isFalse);
      expect(isValidInviteCode('ABC123'), isTrue);
    });
  });

  group('Group.fromMap', () {
    test('reads the shared groups document contract', () {
      final created = DateTime(2026, 12, 1);
      final parsed = Group.fromMap('g1', {
        'id': 'g1',
        'name': 'Boarding house',
        'inviteCode': 'K7M2QX',
        'memberIds': ['u1', 'u2'],
        'createdBy': 'u1',
      }, createdAt: created);

      expect(parsed.id, 'g1');
      expect(parsed.name, 'Boarding house');
      expect(parsed.inviteCode, 'K7M2QX');
      expect(parsed.memberIds, ['u1', 'u2']);
      expect(parsed.createdBy, 'u1');
      expect(parsed.createdAt, created);
      expect(parsed.hasMember('u2'), isTrue);
      expect(parsed.hasMember('u3'), isFalse);
    });

    test('rejects documents with missing or wrong-typed fields', () {
      expect(
        () => Group.fromMap('g1', {'name': 'x'}),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => Group.fromMap('g1', {
          'name': 'Trip',
          'inviteCode': 'K7M2QX',
          'memberIds': [1, 2],
          'createdBy': 'u1',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('withMember adds a member without changing the original', () {
      final base = Group.fromMap('g1', {
        'name': 'Trip',
        'inviteCode': 'K7M2QX',
        'memberIds': ['u1'],
        'createdBy': 'u1',
      });
      final joined = base.withMember('u2');
      expect(joined.memberIds, ['u1', 'u2']);
      expect(base.memberIds, ['u1']);
    });
  });
}
