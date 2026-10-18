import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_nebula/components/app_text_form_field.dart';
import 'package:mobile_nebula/components/config/config_button_item.dart';
import 'package:mobile_nebula/components/config/config_item.dart';
import 'package:mobile_nebula/components/config/config_section.dart';
import 'package:mobile_nebula/components/form_page.dart';
import 'package:mobile_nebula/models/certificate.dart';
import 'package:mobile_nebula/models/site.dart';

class _BlacklistEntry {
  String fingerprint;

  _BlacklistEntry(this.fingerprint);
}

/// Nebula's pki.blacklist settings edited by [BlacklistScreen]
class BlacklistSettings {
  List<String> fingerprints;

  BlacklistSettings({required this.fingerprints});
}

/// Normalizes a fingerprint for matching against nebula's SHA-256 cert fingerprints:
/// strips colons and whitespace and uppercases the hex.
String normalizeFingerprint(String value) {
  return value.replaceAll(':', '').replaceAll(' ', '').toUpperCase();
}

/// Nebula blacklists SHA-256 cert fingerprints, 64 hex characters
bool isValidFingerprint(String value) {
  return RegExp(r'^[0-9A-F]{64}$').hasMatch(value);
}

class BlacklistScreen extends StatefulWidget {
  const BlacklistScreen({super.key, required this.site, required this.settings, required this.onSave});

  final Site site;
  final BlacklistSettings settings;

  // Null renders the screen read-only for managed configurations
  final ValueChanged<BlacklistSettings>? onSave;

  @override
  BlacklistScreenState createState() => BlacklistScreenState();
}

class BlacklistScreenState extends State<BlacklistScreen> {
  final Map<Key, _BlacklistEntry> _entries = {};
  bool changed = false;

  @override
  void initState() {
    for (final fingerprint in widget.settings.fingerprints) {
      _entries[UniqueKey()] = _BlacklistEntry(fingerprint);
    }

    super.initState();
  }

  List<CertificateInfo> _blockableCertificates() {
    final certificates = <CertificateInfo>[...widget.site.ca];
    if (widget.site.certInfo != null) {
      certificates.add(widget.site.certInfo!);
    }

    return certificates.where((info) {
      return isValidFingerprint(normalizeFingerprint(info.cert.fingerprint));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: 'Certificate blacklist',
      changed: changed,
      onSave: _onSave,
      child: Column(
        children: [
          ConfigSection(
            label: 'SHA-256 fingerprints of certificates this site refuses to trust.',
            children: _buildBlacklist(),
          ),
          ConfigSection(label: 'Certificates configured on this site.', children: _buildPicker()),
        ],
      ),
    );
  }

  void _onSave() {
    Navigator.pop(context);
    if (widget.onSave != null) {
      List<String> fingerprints = [];
      _entries.forEach((_, entry) {
        final fingerprint = normalizeFingerprint(entry.fingerprint);
        if (isValidFingerprint(fingerprint) && !fingerprints.contains(fingerprint)) {
          fingerprints.add(fingerprint);
        }
      });

      widget.onSave!(BlacklistSettings(fingerprints: fingerprints));
    }
  }

  List<Widget> _buildBlacklist() {
    List<Widget> items = [];

    _entries.forEach((key, entry) {
      items.add(
        ConfigItem(
          key: key,
          label: Align(
            alignment: Alignment.centerLeft,
            child: widget.onSave == null
                ? Container()
                : IconButton(
                    padding: EdgeInsets.zero,
                    icon: Icon(Icons.remove_circle, color: Theme.of(context).colorScheme.error),
                    onPressed: () => setState(() {
                      _removeEntry(key);
                      _dismissKeyboard();
                    }),
                  ),
          ),
          labelWidth: 70,
          content: Row(
            children: <Widget>[
              Expanded(
                child: widget.onSave == null
                    ? Text(entry.fingerprint, textAlign: TextAlign.end)
                    : AppTextFormField(
                        initialValue: entry.fingerprint,
                        style: TextStyle(fontFamily: 'RobotoMono', fontSize: 14),
                        textAlign: TextAlign.end,
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9a-fA-F:\s]'))],
                        onSaved: (v) {
                          if (v != null) {
                            entry.fingerprint = v;
                          }
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    });

    if (widget.onSave != null) {
      items.add(
        ConfigButtonItem(
          content: Text('Add another'),
          onPressed: () => setState(() {
            _addEntry('');
            _dismissKeyboard();
          }),
        ),
      );
    }

    if (_entries.isEmpty) {
      items = [ConfigItem(labelWidth: 0, content: Text('No blacklisted certificates')), ...items];
    }

    return items;
  }

  List<Widget> _buildPicker() {
    final certs = _blockableCertificates();
    if (certs.isEmpty) {
      return [ConfigItem(labelWidth: 0, content: Text('No certificates'))];
    }

    List<Widget> items = [];
    final editable = widget.onSave != null;

    for (final info in certs) {
      final fingerprint = normalizeFingerprint(info.cert.fingerprint);
      items.add(
        ConfigItem(
          label: Align(alignment: Alignment.centerLeft, child: Text(info.cert.name)),
          labelWidth: 150,
          content: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  fingerprint,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontFamily: 'RobotoMono', fontSize: 10),
                ),
              ),
              if (editable)
                IconButton(
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.add_circle_outline),
                  onPressed: () => setState(() {
                    _addEntry(fingerprint);
                    _dismissKeyboard();
                  }),
                ),
            ],
          ),
        ),
      );
    }

    return items;
  }

  void _addEntry(String fingerprint) {
    changed = true;
    _entries[UniqueKey()] = _BlacklistEntry(fingerprint);
  }

  void _removeEntry(Key key) {
    changed = true;
    _entries.remove(key);
  }

  void _dismissKeyboard() {
    FocusScopeNode currentFocus = FocusScope.of(context);

    if (!currentFocus.hasPrimaryFocus) {
      currentFocus.unfocus();
    }
  }
}
