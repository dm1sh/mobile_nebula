import 'package:flutter/material.dart';
import 'package:mobile_nebula/components/config/config_checkbox_item.dart';
import 'package:mobile_nebula/components/config/config_section.dart';
import 'package:mobile_nebula/components/form_page.dart';
import 'package:mobile_nebula/models/site.dart';

class DefaultGatewayScreen extends StatefulWidget {
  const DefaultGatewayScreen({super.key, required this.site, required this.onSave});

  final Site site;
  final ValueChanged<String?> onSave;

  @override
  DefaultGatewayScreenState createState() => DefaultGatewayScreenState();
}

class DefaultGatewayScreenState extends State<DefaultGatewayScreen> {
  String? _selected;
  bool changed = false;

  @override
  void initState() {
    _selected = widget.site.defaultGateway;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final gatewayNodes = widget.site.gatewayNodes;

    return FormPage(
      title: 'Default gateway',
      changed: changed,
      onSave: () {
        Navigator.pop(context);
        widget.onSave(_selected);
      },
      child: Column(
        children: <Widget>[
          ConfigSection(
            label:
                'Select the gateway node used as the via for the 0.0.0.0/0 route.\nSelecting none removes the 0.0.0.0/0 route.',
            children: <Widget>[
              ConfigCheckboxItem(
                label: Text('None'),
                labelWidth: 150,
                checked: _selected == null,
                onChanged: () {
                  setState(() {
                    changed = true;
                    _selected = null;
                  });
                },
              ),
              for (final gateway in gatewayNodes)
                ConfigCheckboxItem(
                  label: Text(gateway),
                  labelWidth: 150,
                  checked: _selected == gateway,
                  onChanged: () {
                    setState(() {
                      changed = true;
                      _selected = gateway;
                    });
                  },
                ),
              if (gatewayNodes.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                  child: Text(
                    'No gateway nodes configured. Add IPs in Advanced settings first.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
