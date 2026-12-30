import 'package:material_ui/material_ui.dart';

import 'relay_settings.dart';

class RelayConfigurationScreen extends StatefulWidget {
  const RelayConfigurationScreen({
    super.key,
    required this.settings,
    required this.onSave,
  });

  final RelaySettings settings;
  final Future<void> Function(RelaySettings settings) onSave;

  @override
  State<RelayConfigurationScreen> createState() =>
      _RelayConfigurationScreenState();
}

class _RelayConfigurationScreenState extends State<RelayConfigurationScreen> {
  final _form = GlobalKey<FormState>();
  late final _listenAddress = TextEditingController(
    text: widget.settings.listenAddress,
  );
  late final _listenPort = TextEditingController(
    text: '${widget.settings.listenPort}',
  );
  late final _gameAddress = TextEditingController(
    text: widget.settings.gameAddress,
  );
  late final _gamePort = TextEditingController(
    text: '${widget.settings.gamePort}',
  );
  final _scrollController = ScrollController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _listenAddress.dispose();
    _listenPort.dispose();
    _gameAddress.dispose();
    _gamePort.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        RelaySettings(
          listenAddress: _listenAddress.text.trim(),
          listenPort: int.parse(_listenPort.text.trim()),
          gameAddress: _gameAddress.text.trim(),
          gamePort: int.parse(_gamePort.text.trim()),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not save settings: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(title: const Text('Relay configuration')),
      body: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'IPv4 addresses only. 0.0.0.0 listens on all IPv4 '
                      'interfaces; use a specific address to limit access.',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('listen-ip'),
                      controller: _listenAddress,
                      enabled: !_saving,
                      decoration: const InputDecoration(labelText: 'Listen IP'),
                      validator: (value) =>
                          RelaySettings.validateAddress(value?.trim() ?? ''),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('listen-port'),
                      controller: _listenPort,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Listen port',
                      ),
                      validator: (value) =>
                          RelaySettings.validatePort(value?.trim() ?? ''),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('game-ip'),
                      controller: _gameAddress,
                      enabled: !_saving,
                      decoration: const InputDecoration(labelText: 'Game IP'),
                      validator: (value) => RelaySettings.validateAddress(
                        value?.trim() ?? '',
                        game: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('game-port'),
                      controller: _gamePort,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Game port'),
                      validator: (value) =>
                          RelaySettings.validatePort(value?.trim() ?? ''),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: const Text('Save configuration'),
                        ),
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
