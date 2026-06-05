import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';

class CadenceSettingsPage extends StatefulWidget {
  final CadenceProfileSettings initialSettings;

  const CadenceSettingsPage({
    super.key,
    required this.initialSettings,
  });

  @override
  State<CadenceSettingsPage> createState() => _CadenceSettingsPageState();
}

class _CadenceSettingsPageState extends State<CadenceSettingsPage> {
  late final TextEditingController _ageController;
  late final TextEditingController _maxHeartRateController;
  late final TextEditingController _manualTempoController;
  late AthleteGender _selectedGender;

  @override
  void initState() {
    super.initState();
    _selectedGender = widget.initialSettings.gender;
    _ageController =
        TextEditingController(text: widget.initialSettings.age.toString());
    _maxHeartRateController = TextEditingController(
      text: widget.initialSettings.maxHeartRate.toString(),
    );
    _manualTempoController = TextEditingController(
      text: widget.initialSettings.manualTempoStepBpm.toString(),
    );
  }

  @override
  void dispose() {
    _ageController.dispose();
    _maxHeartRateController.dispose();
    _manualTempoController.dispose();
    super.dispose();
  }

  void _saveAndClose() {
    final parsedAge = int.tryParse(_ageController.text.trim());
    final parsedMaxHeartRate =
        int.tryParse(_maxHeartRateController.text.trim());
    var parsedManual = int.tryParse(_manualTempoController.text.trim()) ??
        widget.initialSettings.manualTempoStepBpm;
    if (parsedManual < 1) parsedManual = 1;
    if (parsedManual > 10) parsedManual = 10;

    final nextSettings = widget.initialSettings.copyWith(
      age: parsedAge,
      gender: _selectedGender,
      maxHeartRate: parsedMaxHeartRate,
      manualTempoStepBpm: parsedManual,
    );

    Navigator.of(context).pop(nextSettings);
  }

  @override
  Widget build(BuildContext context) {
    return PlatformScaffold(
      appBar: PlatformAppBar(
        title: const Text('Cadence Settings'),
        trailingActions: [
          PlatformTextButton(
            onPressed: _saveAndClose,
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Runner Profile',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'These values define your baseline for target heart-rate zones.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Age',
                      suffixText: 'years',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<AthleteGender>(
                    initialValue: _selectedGender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: const [
                      DropdownMenuItem(
                        value: AthleteGender.female,
                        child: Text('Female'),
                      ),
                      DropdownMenuItem(
                        value: AthleteGender.male,
                        child: Text('Male'),
                      ),
                      DropdownMenuItem(
                        value: AthleteGender.other,
                        child: Text('Other'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _selectedGender = value;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _maxHeartRateController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Max Heart Rate',
                      suffixText: 'BPM',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _manualTempoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Manual tempo step',
                      suffixText: 'BPM (1-10)',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
