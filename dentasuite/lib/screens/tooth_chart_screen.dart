import 'package:dentasuite/service/patients_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../model/dental_record.dart';
import '../widgets/tooth_chart_widgets.dart';

import '../widgets/shared_widgets.dart';

class ToothChartScreen extends StatefulWidget {
  final String? patientId;

  // MERGED: from your groupmate's version. Only userLevel 1 can edit.
  final int userLevel;

  const ToothChartScreen({super.key, this.patientId, required this.userLevel});

  @override
  State<ToothChartScreen> createState() => _ToothChartScreenState();
}

class _ToothChartScreenState extends State<ToothChartScreen> {
  final PatientsService patientsService = PatientsService();
  bool get canEdit => widget.userLevel == 1;

  final List<int> upperRight = [1, 2, 3, 4, 5, 6, 7, 8];
  final List<int> upperLeft = [9, 10, 11, 12, 13, 14, 15, 16];

  final List<int> lowerRight = [32, 31, 30, 29, 28, 27, 26, 25];
  final List<int> lowerLeft = [24, 23, 22, 21, 20, 19, 18, 17];

  Map<int, DentalRecord> dentalRecords = {};
  Map<int, DentalRecord> originalRecords = {};

  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchDentalRecords();
  }

  void _clearChanges() {
    setState(() {
      dentalRecords = Map<int, DentalRecord>.from(originalRecords);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unsaved changes have been cleared.')),
    );
  }

  Future<void> _saveChanges() async {
    if (widget.patientId == null || widget.patientId!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Patient ID is missing.')));
      return;
    }

    if (isSaving) return;

    setState(() {
      isSaving = true;
    });

    try {
      final sortedRecords = dentalRecords.values.toList()
        ..sort((a, b) => a.toothNo.compareTo(b.toothNo));

      final teethData = sortedRecords
          .map((record) => record.toJson(widget.patientId!))
          .toList();

      if (teethData.length != 32) {
        throw Exception('Expected 32 tooth records before saving.');
      }

      await patientsService.updateDentalRecords(widget.patientId!, teethData);

      if (!mounted) return;

      setState(() {
        originalRecords = Map<int, DentalRecord>.from(dentalRecords);
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dental records saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save dental records: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> fetchDentalRecords() async {
    if (widget.patientId == null || widget.patientId!.isEmpty) {
      setState(() {
        isLoading = false;
        errorMessage = 'Patient ID is missing.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final records = await patientsService.fetchDentalRecords(
        widget.patientId!,
      );

      final Map<int, DentalRecord> loadedRecords = {};

      for (final item in records) {
        final record = DentalRecord.fromJson(item);

        if (record.toothNo < 1 || record.toothNo > 32) {
          throw Exception('Invalid tooth number: ${record.toothNo}');
        }

        loadedRecords[record.toothNo] = record;
      }

      final expectedTeeth = List.generate(32, (index) => index + 1).toSet();

      if (loadedRecords.length != 32 ||
          !loadedRecords.keys.toSet().containsAll(expectedTeeth)) {
        throw Exception(
          'Incomplete dental records. Expected teeth 1–32, '
          'but received ${loadedRecords.length} valid records.',
        );
      }

      if (!mounted) return;

      setState(() {
        dentalRecords = loadedRecords;
        originalRecords = Map<int, DentalRecord>.from(loadedRecords);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    if (isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              'Loading dental records...',
              style: ts(context, 12, sub: true),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 38),
              const SizedBox(height: 12),
              Text(
                'Unable to load dental records.',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textMain,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: ts(context, 10, sub: true),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: fetchDentalRecords,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Dental Chart'),

          const SizedBox(height: 5),

          Text(
            'Viewing recorded dental conditions.',
            style: ts(context, 11, sub: true),
          ),

          const SizedBox(height: 20),

          _sectionHeader(
            context,
            title: 'Upper Teeth',
            subtitle: 'Maxillary arch',
            icon: Icons.keyboard_arrow_up_rounded,
          ),

          const SizedBox(height: 14),

          _quadrant(
            context,
            title: 'Upper Right',
            subtitle: 'Teeth 1–8',
            teeth: upperRight,
          ),

          const SizedBox(height: 16),

          _quadrant(
            context,
            title: 'Upper Left',
            subtitle: 'Teeth 9–16',
            teeth: upperLeft,
          ),

          const SizedBox(height: 24),

          _sectionHeader(
            context,
            title: 'Lower Teeth',
            subtitle: 'Mandibular arch',
            icon: Icons.keyboard_arrow_down_rounded,
          ),

          const SizedBox(height: 14),

          _quadrant(
            context,
            title: 'Lower Right',
            subtitle: 'Teeth 32–25',
            teeth: lowerRight,
          ),

          const SizedBox(height: 16),

          _quadrant(
            context,
            title: 'Lower Left',
            subtitle: 'Teeth 24–17',
            teeth: lowerLeft,
          ),

          const SizedBox(height: 24),

          _legend(context),

          const SizedBox(height: 16),

          Center(
            child: Text(
              '${dentalRecords.length} tooth/teeth with records',
              style: ts(context, 10, sub: true),
            ),
          ),

          const SizedBox(height: 12),

          if (canEdit)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _clearChanges,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('Clear'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isSaving ? null : _saveChanges,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Changes'),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: fetchDentalRecords,
                icon: const Icon(Icons.refresh, size: 17),
                label: const Text('Refresh Records'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final p = context.pal;
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 26, color: primary),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.textMain,
                ),
              ),
              Text(subtitle, style: ts(context, 10, sub: true)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quadrant(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<int> teeth,
  }) {
    final p = context.pal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: p.textMain,
                ),
              ),
              Text(subtitle, style: ts(context, 9, sub: true)),
            ],
          ),
        ),
        SizedBox(
          height: 245,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: teeth.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final toothNumber = teeth[index];

              return _toothCard(context, toothNumber: toothNumber);
            },
          ),
        ),
      ],
    );
  }

  Widget _toothCard(BuildContext context, {required int toothNumber}) {
    final record = dentalRecords[toothNumber];

    if (record == null) {
      return const SizedBox(width: 108);
    }

    return ToothCard(
      record: record,
      isEditable: canEdit,
      onChanged: (updatedRecord) {
        if (!canEdit) return;

        setState(() {
          dentalRecords[toothNumber] = updatedRecord;
        });
      },
    );
  }

  Widget _legend(BuildContext context) {
    final p = context.pal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tooth Surfaces',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.textMain,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            children: const [
              _LegendItem(label: 'Top', letter: 'T'),
              _LegendItem(label: 'Left', letter: 'L'),
              _LegendItem(label: 'Center', letter: 'C'),
              _LegendItem(label: 'Right', letter: 'R'),
              _LegendItem(label: 'Bottom', letter: 'B'),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final String letter;

  const _LegendItem({required this.label, required this.letter});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final primary = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            letter,
            style: GoogleFonts.poppins(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: primary,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: ts(context, 10, sub: true)),
      ],
    );
  }
}
