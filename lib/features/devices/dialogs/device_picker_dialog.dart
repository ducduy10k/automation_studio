import 'package:fluent_ui/fluent_ui.dart';

import '../models/device_info.dart';
import '../services/device_discovery_service.dart';

/// Shows a dialog to pick a connected mobile device.
/// Returns the selected [DeviceInfo], or null if the user cancels.
Future<DeviceInfo?> showDevicePicker(
  BuildContext context, {
  required String platform,
}) async {
  return showDialog<DeviceInfo?>(
    context: context,
    builder: (context) => DevicePickerDialog(platform: platform),
  );
}

class DevicePickerDialog extends StatefulWidget {
  const DevicePickerDialog({super.key, required this.platform});

  final String platform;

  @override
  State<DevicePickerDialog> createState() => _DevicePickerDialogState();
}

class _DevicePickerDialogState extends State<DevicePickerDialog> {
  List<DeviceInfo> _devices = [];
  DeviceInfo? _selected;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    try {
      final devices = await DeviceDiscoveryService.discoverDevices(widget.platform);
      if (mounted) {
        setState(() {
          _devices = devices;
          _loading = false;
          if (devices.isNotEmpty) {
            _selected = devices.first;
          }
        });
      }
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return ContentDialog(
      title: Text('Chọn thiết bị ${widget.platform}'),
      content: SizedBox(
        width: 400,
        height: 280,
        child: _loading
            ? const Center(child: ProgressRing())
            : _error != null
                ? Text(_error!, style: TextStyle(color: Colors.errorPrimaryColor))
                : _devices.isEmpty
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Không tìm thấy thiết bị nào.',
                            style: theme.typography.body,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Vui lòng kết nối thiết bị hoặc khởi động emulator/simulator.',
                            style: theme.typography.caption,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      )
                    : ListView.builder(
                        itemCount: _devices.length,
                        itemBuilder: (context, index) {
                          final device = _devices[index];
                          final isSelected = _selected?.id == device.id;
                          return ListTile(
                            leading: isSelected
                                ? Icon(FluentIcons.check_mark,
                                    color: theme.accentColor)
                                : const SizedBox(width: 20),
                            title: Text(device.name),
                            subtitle: Text(
                              '${device.id}${device.version != null ? ' · ${device.version}' : ''} · ${device.isEmulator ? 'Emulator' : 'Device'}',
                            ),
                            onPressed: () => setState(() => _selected = device),
                          );
                        },
                      ),
      ),
      actions: [
        Button(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _devices.isEmpty || _selected == null
              ? null
              : () => Navigator.of(context).pop(_selected),
          child: const Text('Chạy test'),
        ),
      ],
    );
  }
}
