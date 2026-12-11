import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants.dart';
import '../../../core/models/models.dart';
import '../../../core/providers.dart';
import '../../../core/services/photo_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/helpers.dart';
import '../../../core/widgets/option_picker.dart';
import '../../../core/widgets/section_chrome.dart';
import '../../species/presentation/species_providers.dart';
import 'birds_providers.dart';

/// Add or edit a bird.
/// - [bird] == null            -> new empty bird
/// - [bird] with id == null    -> new bird with pre-filled values (e.g. a chick)
/// - [bird] with an id         -> edit
/// Pops with the saved bird id.
class BirdFormScreen extends ConsumerStatefulWidget {
  final Bird? bird;

  /// Overrides for the hatch + add chick flow.
  final String? title;
  final String? saveLabel;
  final String? cancelLabel;
  final String? notice;

  const BirdFormScreen({
    super.key,
    this.bird,
    this.title,
    this.saveLabel,
    this.cancelLabel,
    this.notice,
  });

  @override
  ConsumerState<BirdFormScreen> createState() => _BirdFormScreenState();
}

class _BirdFormScreenState extends ConsumerState<BirdFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late Bird _b;

  late final TextEditingController _ring;
  late final TextEditingController _cage;
  late final TextEditingController _notes;
  late final TextEditingController _fatherRing;
  late final TextEditingController _motherRing;

  List<Species> _species = [];
  List<Mutation> _mutations = [];
  Bird? _father;
  Bird? _mother;
  bool _loading = true;
  bool _saving = false;
  int? _ringYear;
  bool _manualParents = false;
  int _errorCount = 0;
  String _initialSig = '';

  bool get _isEdit => _b.id != null;

  @override
  void initState() {
    super.initState();
    _b = widget.bird?.copy() ?? Bird(ringNo: '');
    _ring = TextEditingController(text: _b.ringNo);
    _ringYear =
        _b.id == null ? (_b.ringYear ?? DateTime.now().year) : _b.ringYear;
    _manualParents = (_b.fatherRingNo ?? '').isNotEmpty ||
        (_b.motherRingNo ?? '').isNotEmpty;
    _cage = TextEditingController(text: _b.cage ?? '');
    _notes = TextEditingController(text: _b.notes ?? '');
    _fatherRing = TextEditingController(text: _b.fatherRingNo ?? '');
    _motherRing = TextEditingController(text: _b.motherRingNo ?? '');
    _load();
  }

  @override
  void dispose() {
    _ring.dispose();
    _cage.dispose();
    _notes.dispose();
    _fatherRing.dispose();
    _motherRing.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = ref.read(repoProvider);
    final species = await repo.species();
    final mutations = _b.speciesId == null
        ? <Mutation>[]
        : await repo.mutations(speciesId: _b.speciesId);
    final father =
        _b.fatherId == null ? null : await repo.getBird(_b.fatherId!);
    final mother =
        _b.motherId == null ? null : await repo.getBird(_b.motherId!);
    if (!mounted) return;
    setState(() {
      _species = species;
      _mutations = mutations;
      _father = father;
      _mother = mother;
      _loading = false;
    });
    _initialSig = _signature();
  }

  /// Everything the user can change, to tell "unsaved changes" from none.
  String _signature() => [
        _ring.text,
        _ringYear,
        _cage.text,
        _notes.text,
        _fatherRing.text,
        _motherRing.text,
        _b.speciesId,
        _b.mutationId,
        _b.gender,
        _b.hatchDate,
        _b.status,
        _b.fatherId,
        _b.motherId,
        _b.photoFile,
      ].join('|');

  Future<void> _leave() async {
    if (_saving) return;
    if (_signature() != _initialSig) {
      final leave = await confirm(
        context,
        title: 'Discard unsaved changes?',
        message:
            'This bird has not been saved. Leaving will discard your entry and any draft photo.',
        okText: 'Discard Changes',
        cancelText: 'Keep Editing',
        destructive: true,
      );
      if (!leave || !mounted) return;
    }
    Navigator.pop(context);
  }

  Future<void> _reloadMutations() async {
    final m = _b.speciesId == null
        ? <Mutation>[]
        : await ref.read(repoProvider).mutations(speciesId: _b.speciesId);
    if (!mounted) return;
    setState(() => _mutations = m);
  }

  Future<void> _addSpecies() async {
    final id = await addSpeciesSheet(context, ref.read(repoProvider));
    if (id == null) return;
    invalidateSpeciesCaches(ref);
    final species = await ref.read(repoProvider).species();
    if (!mounted) return;
    setState(() {
      _species = species;
      _b.speciesId = id;
      _b.mutationId = null;
    });
    await _reloadMutations();
  }

  Future<void> _addMutation() async {
    if (_b.speciesId == null) {
      snack(context, 'Select a species first');
      return;
    }
    final name = await promptText(context,
        title: 'New mutation', label: 'Mutation name');
    if (name == null) return;
    final id = await ref.read(repoProvider).addMutation(_b.speciesId!, name);
    invalidateSpeciesCaches(ref);
    await _reloadMutations();
    if (!mounted) return;
    setState(() => _b.mutationId = id);
  }

  String? get _speciesLabel {
    for (final s in _species) {
      if (s.id == _b.speciesId) return s.name;
    }
    return null;
  }

  String get _mutationLabel {
    if (_b.mutationId == null) return 'None / not sure';
    for (final m in _mutations) {
      if (m.id == _b.mutationId) return m.name;
    }
    return 'None / not sure';
  }

  Future<void> _pickSpecies() async {
    final picked = await pickOption<int>(
      context,
      title: 'Select species',
      selected: _b.speciesId,
      options: [
        for (final s in _species)
          if (s.id != null) SelectOption(value: s.id!, label: s.name),
      ],
    );
    if (picked == null || !mounted) return;
    setState(() {
      _b.speciesId = picked.value;
      _b.mutationId = null;
    });
    await _reloadMutations();
  }

  Future<void> _pickMutation() async {
    if (_b.speciesId == null) {
      snack(context, 'Select a species first');
      return;
    }
    final picked = await pickOption<int?>(
      context,
      title: 'Select mutation',
      selected: _b.mutationId,
      options: [
        const SelectOption(value: null, label: 'None / not sure'),
        for (final m in _mutations)
          if (m.id != null) SelectOption(value: m.id, label: m.name),
      ],
    );
    if (picked == null || !mounted) return;
    setState(() => _b.mutationId = picked.value);
  }

  Future<void> _pickParent({required bool isFather}) async {
    final picked = await pickBird(
      context,
      repo: ref.read(repoProvider),
      title: isFather ? 'Select father' : 'Select mother',
      genders: isFather ? ['male', 'unknown'] : ['female', 'unknown'],
      excludeId: _b.id,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFather) {
        _father = picked;
        _b.fatherId = picked.id;
      } else {
        _mother = picked;
        _b.motherId = picked.id;
      }
    });
  }

  void _clearParent({required bool isFather}) {
    setState(() {
      if (isFather) {
        _father = null;
        _b.fatherId = null;
      } else {
        _mother = null;
        _b.motherId = null;
      }
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final name = await PhotoStore.pick(source);
      if (name == null || !mounted) return;
      setState(() => _b.photoFile = name);
    } catch (e) {
      if (mounted) snack(context, 'Could not get the photo: $e');
    }
  }

  String? _clean(String s) {
    final t = s.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _save() async {
    if (_saving) return;
    final valid = _formKey.currentState!.validate();
    final missing = [
      if (_ring.text.trim().isEmpty) 1,
      if (_b.speciesId == null) 1,
    ].length;
    if (!valid || missing > 0) {
      setState(() => _errorCount = missing == 0 ? 1 : missing);
      return;
    }
    if (_errorCount != 0) setState(() => _errorCount = 0);

    final ring = _ring.text.trim();
    final year = _ringYear;
    final repo = ref.read(repoProvider);

    final duplicate = await repo.ringExists(ring, year, excludeId: _b.id);
    if (duplicate) {
      if (!mounted) return;
      final ok = await confirm(
        context,
        title: 'Ring number already exists',
        message:
            'A bird with ring $ring${year == null ? '' : ' ($year)'} is already saved. Save anyway?',
        okText: 'Save anyway',
      );
      if (!ok) return;
    }

    setState(() => _saving = true);
    _b.ringNo = ring;
    _b.ringYear = year;
    _b.cage = _clean(_cage.text);
    _b.notes = _clean(_notes.text);
    _b.fatherRingNo = _b.fatherId == null ? _clean(_fatherRing.text) : null;
    _b.motherRingNo = _b.motherId == null ? _clean(_motherRing.text) : null;

    try {
      final id = await repo.saveBird(_b);
      invalidateBirdCaches(ref, birdId: id);
      if (!mounted) return;
      Navigator.pop(context, id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      snack(context, 'Could not save: $e');
    }
  }

  List<SheetOption<int?>> get _yearOptions {
    final now = DateTime.now().year;
    return [
      const SheetOption<int?>(value: null, label: 'Not set'),
      for (var y = now; y >= 1990; y--)
        SheetOption<int?>(value: y, label: '$y'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title ?? (_isEdit ? 'Edit Bird' : 'Add Bird');
    final cards = <Widget>[
      if (widget.notice != null) AppNotice(message: widget.notice!),
      _photoCard(),
      _identificationCard(),
      _infoCard(),
      _parentsCard(),
      _detailsCard(),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppPageHeader(title: title, onBack: _leave),
              // Outside the list so the fields keep their state (and errors).
              if (_errorCount > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: AppNotice(
                    error: true,
                    icon: LucideIcons.circleAlert,
                    message:
                        'Check $_errorCount required ${_errorCount == 1 ? 'field' : 'fields'}. Nothing has been saved.',
                  ),
                ),
              Expanded(
                child: _loading
                    ? const AppLoadingBody()
                    : Form(
                        key: _formKey,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: cards.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 16),
                          itemBuilder: (_, i) => cards[i],
                        ),
                      ),
              ),
              AppStickyActions(
                children: [
                  FilledButton(
                    onPressed: (_saving || _loading) ? null : _save,
                    child: Text(widget.saveLabel ?? 'Save Bird'),
                  ),
                  TextButton(
                    onPressed: _leave,
                    child: Text(widget.cancelLabel ?? 'Cancel'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoCard() {
    final scheme = Theme.of(context).colorScheme;
    final hasPhoto = PhotoStore.exists(_b.photoFile);
    return FormSection(
      title: 'Photo',
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.md),
              child: SizedBox(
                width: 88,
                height: 88,
                child: hasPhoto
                    ? Image.file(
                        File(PhotoStore.pathOf(_b.photoFile!)),
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: scheme.primaryContainer,
                        child: Icon(LucideIcons.camera,
                            size: 28, color: scheme.primary),
                      ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer,
                    ),
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    child: const Text('Take Photo'),
                  ),
                  TextButton(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    child: const Text('Choose Gallery'),
                  ),
                ],
              ),
            ),
          ],
        ),
        TextButton(
          onPressed:
              hasPhoto ? () => setState(() => _b.photoFile = null) : null,
          child: const Text('Use default image'),
        ),
      ],
    );
  }

  Widget _identificationCard() {
    return FormSection(
      title: 'Identification',
      children: [
        AppTextField(
          controller: _ring,
          label: 'Ring number *',
          hint: 'Enter ring number',
          textCapitalization: TextCapitalization.characters,
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Ring number is required.'
              : null,
        ),
        const FieldHint('Ring and year identify your bird.'),
        AppSelectField<int?>(
          label: 'Ring year',
          value: _ringYear,
          options: _yearOptions,
          onChanged: (v) => setState(() => _ringYear = v),
        ),
      ],
    );
  }

  Widget _infoCard() {
    return FormSection(
      title: 'Bird information',
      children: [
        PickerFormField(
          label: 'Species *',
          valueText: _speciesLabel,
          hint: 'Select species',
          onTap: _pickSpecies,
          validator: (_) =>
              _b.speciesId == null ? 'Choose or add a species.' : null,
        ),
        TextButton(
          onPressed: _addSpecies,
          child: const Text('+ Add new species'),
        ),
        PickerFormField(
          label: 'Mutation',
          valueText: _b.mutationId == null ? null : _mutationLabel,
          hint: 'None / not sure',
          onTap: _pickMutation,
        ),
        TextButton(
          onPressed: _addMutation,
          child: const Text('+ Add new mutation'),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FieldLabel('Gender'),
            AppChoiceChips<String>(
              selected: _b.gender,
              options: const [
                SheetOption(value: 'male', label: 'Male'),
                SheetOption(value: 'female', label: 'Female'),
                SheetOption(value: 'unknown', label: 'Unknown'),
              ],
              onChanged: (v) => setState(() => _b.gender = v),
            ),
          ],
        ),
        PickerFormField(
          label: 'Hatch date',
          valueText: _b.hatchDate == null ? null : showDate(_b.hatchDate),
          hint: 'Select date',
          onClear: _b.hatchDate == null
              ? null
              : () => setState(() => _b.hatchDate = null),
          onTap: () async {
            final d = await pickDateIso(context, initial: _b.hatchDate);
            if (d != null && mounted) setState(() => _b.hatchDate = d);
          },
        ),
      ],
    );
  }

  Widget _parentsCard() {
    return FormSection(
      title: 'Parents',
      children: [
        PickerFormField(
          label: 'Father',
          valueText: _father?.label,
          hint: 'Search registered male birds',
          onTap: () => _pickParent(isFather: true),
          onClear: _father == null ? null : () => _clearParent(isFather: true),
        ),
        PickerFormField(
          label: 'Mother',
          valueText: _mother?.label,
          hint: 'Search registered female birds',
          onTap: () => _pickParent(isFather: false),
          onClear: _mother == null ? null : () => _clearParent(isFather: false),
        ),
        TextButton(
          onPressed: () => setState(() => _manualParents = !_manualParents),
          child: Text(_manualParents
              ? 'Hide parent ring entry'
              : 'Enter parent ring manually'),
        ),
        if (_manualParents) ...[
          if (_b.fatherId == null)
            AppTextField(
              controller: _fatherRing,
              label: "Father's ring",
              hint: 'Ring number if not in your list',
              textCapitalization: TextCapitalization.characters,
            ),
          if (_b.motherId == null)
            AppTextField(
              controller: _motherRing,
              label: "Mother's ring",
              hint: 'Ring number if not in your list',
              textCapitalization: TextCapitalization.characters,
            ),
        ],
        const FieldHint(
          'Manual parent rings display as “Not in list”. Leave blank for unknown “?”.',
        ),
      ],
    );
  }

  Widget _detailsCard() {
    return FormSection(
      title: 'Record details',
      children: [
        AppSelectField<String>(
          value: _b.status,
          label: 'Status',
          options: [
            for (final s in kBirdStatuses)
              SheetOption<String>(value: s, label: cap(s)),
          ],
          onChanged: (v) => setState(() => _b.status = v),
        ),
        AppTextField(
          controller: _cage,
          label: 'Cage',
          hint: 'Optional cage identifier',
        ),
        AppTextField(
          controller: _notes,
          label: 'Notes',
          hint: 'Add observations (optional)',
          maxLines: 3,
        ),
      ],
    );
  }
}
