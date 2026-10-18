import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_nebula/models/certificate.dart';
import 'package:mobile_nebula/models/site.dart';
import 'package:mobile_nebula/screens/siteConfig/blacklist_screen.dart';
import 'package:yaml/yaml.dart';

Certificate _cert(String name, String fingerprint) => Certificate(
  2,
  name,
  ['10.88.88.2/24'],
  [],
  [],
  false,
  DateTime.now().subtract(Duration(days: 1)),
  DateTime.now().add(Duration(days: 1)),
  'issuer',
  'pubkey',
  'CURVE25519',
  fingerprint,
  'signature',
);

final _fingerprint1 = 'A' * 64;
final _fingerprint2 = 'B' * 64;

Future<Site> _site({List<CertificateInfo> cas = const []}) async {
  final site = await Site.fromYaml(loadYaml('{}'));
  site.ca = cas;
  return site;
}

void main() {
  Future<void> pumpBlacklist(
    WidgetTester tester,
    Site site, {
    BlacklistSettings? settings,
    ValueChanged<BlacklistSettings>? onSave,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlacklistScreen(
          site: site,
          settings: settings ?? BlacklistSettings(fingerprints: []),
          onSave: onSave,
        ),
      ),
    );
    await tester.pump();
  }

  group('BlacklistScreen', () {
    testWidgets('shows configured fingerprints and the picker', (tester) async {
      final site = await _site(cas: [CertificateInfo(cert: _cert('CA 1', _fingerprint1))]);
      await pumpBlacklist(
        tester,
        site,
        settings: BlacklistSettings(fingerprints: [_fingerprint2]),
        onSave: (_) {},
      );

      expect(find.textContaining(_fingerprint2), findsOneWidget);
      expect(find.text('CA 1'), findsOneWidget);
      expect(find.text('Add another'), findsOneWidget);

      // no edits yet, so no save button
      expect(find.text('Save'), findsNothing);
    });

    testWidgets('picker adds a certificate fingerprint to the list', (tester) async {
      final site = await _site(cas: [CertificateInfo(cert: _cert('CA 1', _fingerprint1))]);
      BlacklistSettings? saved;
      await pumpBlacklist(tester, site, onSave: (settings) => saved = settings);

      expect(find.text('No blacklisted certificates'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_circle_outline));
      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!.fingerprints, [_fingerprint1]);
    });

    testWidgets('typing a fingerprint is saved uppercase and without separators', (tester) async {
      BlacklistSettings? saved;
      await pumpBlacklist(tester, await _site(), onSave: (settings) => saved = settings);

      await tester.tap(find.text('Add another'));
      await tester.pump();

      await tester.enterText(find.byType(TextField), '${_fingerprint1.toLowerCase().substring(0, 62)}:ef');
      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!.fingerprints, ['${_fingerprint1.substring(0, 62)}EF']);
    });

    testWidgets('incomplete fingerprints are dropped instead of saved', (tester) async {
      BlacklistSettings? saved;
      await pumpBlacklist(tester, await _site(), onSave: (settings) => saved = settings);

      await tester.tap(find.text('Add another'));
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'nothex');
      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!.fingerprints, isEmpty);
    });

    testWidgets('duplicate fingerprints are saved once', (tester) async {
      BlacklistSettings? saved;
      await pumpBlacklist(
        tester,
        await _site(),
        settings: BlacklistSettings(fingerprints: [_fingerprint1]),
        onSave: (settings) => saved = settings,
      );

      await tester.tap(find.text('Add another'));
      await tester.pump();

      final field = find.byType(TextField);
      await tester.enterText(field.first, _fingerprint1);
      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(saved, isNotNull);
      expect(saved!.fingerprints, [_fingerprint1]);
    });

    testWidgets('is read only when onSave is null', (tester) async {
      final site = await _site(cas: [CertificateInfo(cert: _cert('CA 1', _fingerprint1))]);
      await pumpBlacklist(tester, site, settings: BlacklistSettings(fingerprints: [_fingerprint2]));

      // fingerprints render as plain text and editing affordances are hidden
      expect(find.textContaining(_fingerprint2), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Add another'), findsNothing);
      expect(find.byIcon(Icons.add_circle_outline), findsNothing);
      expect(find.byIcon(Icons.remove_circle), findsNothing);

      expect(find.text('Save'), findsNothing);
    });
  });
}
