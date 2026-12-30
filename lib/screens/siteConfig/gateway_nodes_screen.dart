import 'package:flutter/material.dart';
import 'package:mobile_nebula/components/config/config_button_item.dart';
import 'package:mobile_nebula/components/config/config_item.dart';
import 'package:mobile_nebula/components/config/config_section.dart';
import 'package:mobile_nebula/components/form_page.dart';
import 'package:mobile_nebula/components/ip_form_field.dart';

class _GatewayNode {
  final FocusNode focusNode;
  String address;

  _GatewayNode({required this.focusNode, required this.address});
}

class GatewayNodesScreen extends StatefulWidget {
  const GatewayNodesScreen({super.key, required this.gatewayNodes, required this.onSave});

  final List<String> gatewayNodes;
  final ValueChanged<List<String>>? onSave;

  @override
  GatewayNodesScreenState createState() => GatewayNodesScreenState();
}

class GatewayNodesScreenState extends State<GatewayNodesScreen> {
  late Map<Key, _GatewayNode> _gatewayNodes;
  bool changed = false;

  @override
  void initState() {
    _gatewayNodes = {};
    for (var address in widget.gatewayNodes) {
      _gatewayNodes[UniqueKey()] = _GatewayNode(focusNode: FocusNode(), address: address);
    }

    if (_gatewayNodes.isEmpty) {
      _addGatewayNode();
    }

    // _addGatewayNode() above sets us to changed, set it back to false since we are at the default state
    changed = false;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: 'Gateway nodes',
      changed: changed,
      onSave: _onSave,
      child: ConfigSection(
        label:
            'List of gateway node IPs that can be selected as the default gateway.\nThe default gateway is used as the via for the 0.0.0.0/0 route.',
        children: _buildGatewayNodes(),
      ),
    );
  }

  void _onSave() {
    Navigator.pop(context);
    if (widget.onSave != null) {
      List<String> gatewayNodes = [];
      _gatewayNodes.forEach((_, gatewayNode) {
        final address = gatewayNode.address.trim();
        if (address.isNotEmpty) {
          gatewayNodes.add(address);
        }
      });

      widget.onSave!(gatewayNodes);
    }
  }

  List<Widget> _buildGatewayNodes() {
    List<Widget> items = [];

    _gatewayNodes.forEach((key, gatewayNode) {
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
                      _removeGatewayNode(key);
                      _dismissKeyboard();
                    }),
                  ),
          ),
          labelWidth: 70,
          content: Row(
            children: <Widget>[
              Expanded(
                child: widget.onSave == null
                    ? Text(gatewayNode.address, textAlign: TextAlign.end)
                    : IPFormField(
                        help: 'ip address',
                        textAlign: TextAlign.end,
                        ipOnly: true,
                        initialValue: gatewayNode.address,
                        autoSize: false,
                        onSaved: (v) {
                          if (v != null) {
                            gatewayNode.address = v;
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
            _addGatewayNode();
            _dismissKeyboard();
          }),
        ),
      );
    }

    return items;
  }

  void _addGatewayNode() {
    changed = true;
    _gatewayNodes[UniqueKey()] = _GatewayNode(focusNode: FocusNode(), address: "");
    // We can't onChanged here because it causes rendering issues on first build due to ensuring there is a single destination
  }

  void _removeGatewayNode(Key key) {
    changed = true;
    _gatewayNodes.remove(key);
  }

  void _dismissKeyboard() {
    FocusScopeNode currentFocus = FocusScope.of(context);

    if (!currentFocus.hasPrimaryFocus) {
      currentFocus.unfocus();
    }
  }

  @override
  void dispose() {
    _gatewayNodes.forEach((_, gatewayNode) {
      gatewayNode.focusNode.dispose();
    });

    super.dispose();
  }
}
