import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/app/router.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/data/visit/visit_repository.dart';
import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/domain/format/dates.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';
import 'package:logfitness_membership_flutter/features/welcome/visit_day_label.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_clock.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key bookVisitNameKey = Key('book-visit-name');
const Key bookVisitPhoneKey = Key('book-visit-phone');
const Key bookVisitInterestKey = Key('book-visit-interest');
const Key bookVisitNoteKey = Key('book-visit-note');
const Key bookVisitSubmitKey = Key('book-visit-submit');
const Key bookVisitMoreDaysKey = Key('book-visit-more-days');
const Key bookVisitDaysRetryKey = Key('book-visit-days-retry');

/// The tile for [day] on the form.
Key visitDayKey(DateTime day) => Key('visit-day-${formatVisitDay(day)}');

/// The tile for [day] in the "More days" sheet.
Key visitMoreDayKey(DateTime day) =>
    Key('visit-more-day-${formatVisitDay(day)}');

/// How many days show in the grid (three rows of three); the rest are
/// behind "More days".
const int _gridDays = 9;

/// Caps a field at [max] Unicode code points (the server's unit), never
/// splitting a grapheme. `maxLength` would count graphemes, which lets a
/// Devanagari note grow past what the server keeps.
class CodePointCapFormatter extends TextInputFormatter {
  const CodePointCapFormatter(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String capped = capToCodePoints(newValue.text, max);
    if (capped == newValue.text) {
      return newValue;
    }
    return TextEditingValue(
      text: capped,
      selection: TextSelection.collapsed(offset: capped.length),
    );
  }
}

/// Turns a typed, pasted or autofilled phone into the bare ten digits
/// ([normaliseNepaliMobileInput]): `+977 981-234-5678` -> `9812345678`.
class NepaliMobileFormatter extends TextInputFormatter {
  const NepaliMobileFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String digits = normaliseNepaliMobileInput(newValue.text);
    if (digits == newValue.text) {
      return newValue;
    }
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}

/// `/welcome/booked?day=YYYY-MM-DD`.
String visitBookedLocation(DateTime day) => Uri(
  path: AppRoutes.visitBooked,
  queryParameters: <String, String>{'day': formatVisitDay(day)},
).toString();

/// `/welcome/book`: name, mobile, day, optional plan interest and note, sent
/// to the `visit-request` function. Only the days the server returned can be
/// picked; submit stays off until the form is shape-valid, and a booking is
/// sent once however often it is tapped.
class BookVisitScreen extends ConsumerStatefulWidget {
  const BookVisitScreen({super.key});

  @override
  ConsumerState<BookVisitScreen> createState() => _BookVisitScreenState();
}

class _BookVisitScreenState extends ConsumerState<BookVisitScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _note = TextEditingController();

  DateTime? _day;
  String? _interest;
  bool _submitting = false;
  bool _phoneTouched = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name.addListener(_changed);
    _phone.addListener(_changed);
    _note.addListener(_changed);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  bool get _phoneOk => isValidNepaliMobile(_phone.text);

  bool get _ready => _name.text.trim().isNotEmpty && _phoneOk && _day != null;

  Future<void> _submit() async {
    final DateTime? day = _day;
    if (_submitting || !_ready || day == null) {
      return;
    }
    // Set before the first await, so a second tap in the same frame is a
    // no-op: one tap, one booking slot.
    setState(() {
      _submitting = true;
      _error = null;
    });
    final VisitRequestResult result = await ref
        .read(visitRepositoryProvider)
        .requestVisit(
          fullName: _name.text,
          phone: _phone.text,
          visitOn: day,
          interest: _interest,
          note: _note.text,
        );
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    switch (result) {
      case VisitRequested(:final DateTime visitOn):
        await ref.read(bookedVisitProvider.notifier).record(visitOn);
        if (mounted) {
          context.go(visitBookedLocation(visitOn));
        }
        return;
      case VisitInvalid():
        // Most often the day stopped being bookable (closing time passed, a
        // holiday was added). Fetch the days again and, if it is gone, say
        // that instead of "check your details".
        ref.invalidate(visitDaysProvider);
        final VisitDaysResult fresh = await ref.read(visitDaysProvider.future);
        if (!mounted) {
          return;
        }
        if (fresh is VisitDaysOk && !fresh.days.contains(day)) {
          setState(() {
            _day = null;
            _submitting = false;
            _error = l10n.welcomeBookDayGone;
          });
        } else {
          _fail(l10n.welcomeBookInvalid);
        }
      case VisitRateLimited():
        _fail(l10n.welcomeBookRateLimited);
      case VisitFailed(:final AppFailure failure):
        _fail(
          failure.kind == FailureKind.offline
              ? l10n.welcomeBookOffline
              : l10n.welcomeBookFailed,
        );
    }
  }

  void _fail(String message) => setState(() {
    _submitting = false;
    _error = message;
  });

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String lang = Localizations.localeOf(context).languageCode;
    final AsyncValue<VisitDaysResult> days = ref.watch(visitDaysProvider);
    final List<MarketingTier> tiers =
        ref.watch(marketingContentProvider).value?.pricing.allTiers ??
        const <MarketingTier>[];
    final DateTime today = todayInOrgTimezone(
      now: ref.watch(welcomeClockProvider)(),
    );
    final DateTime? booked = ref.watch(bookedVisitProvider).value;
    final bool alreadyBooked =
        booked != null &&
        isBookedVisitUpcoming(booked, ref.watch(welcomeClockProvider)());
    final bool showPhoneError =
        !_phoneOk && (_phoneTouched || _phone.text.length >= 10);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.welcomeBookVisit)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Brand.gutter,
            Brand.spaceSm,
            Brand.gutter,
            Brand.spaceXl,
          ),
          children: <Widget>[
            Text(
              l10n.welcomeBookIntro,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (alreadyBooked) ...<Widget>[
              const SizedBox(height: Brand.spaceMd),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.event_available_outlined,
                    size: 20,
                    color: theme.colorScheme.onSurface,
                  ),
                  const SizedBox(width: Brand.spaceSm),
                  Expanded(
                    child: Text(
                      l10n.welcomeBookAlready(
                        formatVisitDate(l10n, lang, booked),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: Brand.spaceLg),
            TextField(
              key: bookVisitNameKey,
              controller: _name,
              enabled: !_submitting,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.name],
              inputFormatters: <TextInputFormatter>[
                CodePointCapFormatter(visitNameMaxLength),
              ],
              decoration: InputDecoration(labelText: l10n.welcomeBookName),
            ),
            const SizedBox(height: Brand.spaceMd),
            Focus(
              onFocusChange: (bool has) {
                if (!has && _phone.text.isNotEmpty) {
                  setState(() => _phoneTouched = true);
                }
              },
              child: TextField(
                key: bookVisitPhoneKey,
                controller: _phone,
                enabled: !_submitting,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.telephoneNumber],
                inputFormatters: <TextInputFormatter>[NepaliMobileFormatter()],
                decoration: InputDecoration(
                  labelText: l10n.welcomeBookPhone,
                  hintText: l10n.welcomeBookPhoneHint,
                  helperText: l10n.welcomeBookPhoneHelp,
                  errorText: showPhoneError
                      ? l10n.welcomeBookPhoneInvalid
                      : null,
                ),
              ),
            ),
            const SizedBox(height: Brand.spaceLg),
            Text(l10n.welcomeBookDay, style: theme.textTheme.titleMedium),
            const SizedBox(height: Brand.spaceSm),
            _DayPicker(
              days: days,
              today: today,
              selected: _day,
              enabled: !_submitting,
              onSelected: (DateTime day) => setState(() {
                _day = day;
                // Picking a day answers "that day is no longer available".
                _error = null;
              }),
            ),
            const SizedBox(height: Brand.spaceLg),
            if (tiers.isNotEmpty) ...<Widget>[
              DropdownButtonFormField<String?>(
                key: bookVisitInterestKey,
                initialValue: _interest,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.welcomeBookInterest,
                ),
                items: <DropdownMenuItem<String?>>[
                  DropdownMenuItem<String?>(
                    child: Text(l10n.welcomeBookInterestNone),
                  ),
                  for (final MarketingTier tier in tiers)
                    // Shown in the guest's language, stored in English so the
                    // desk reads one name whatever the guest picked.
                    DropdownMenuItem<String?>(
                      value: tier.name.en,
                      child: Text(tier.name.of(lang)),
                    ),
                ],
                onChanged: _submitting
                    ? null
                    : (String? v) => setState(() => _interest = v),
              ),
              const SizedBox(height: Brand.spaceMd),
            ],
            TextField(
              key: bookVisitNoteKey,
              controller: _note,
              enabled: !_submitting,
              inputFormatters: const <TextInputFormatter>[
                CodePointCapFormatter(visitNoteMaxLength),
              ],
              maxLines: 3,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.welcomeBookNote,
                hintText: l10n.welcomeBookNoteHint,
                // Counted in code points, like the cap and the server.
                counterText: l10n.welcomeBookNoteCount(
                  localDigits('${_note.text.runes.length}', lang),
                  localDigits('$visitNoteMaxLength', lang),
                ),
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            if (_error case final String error) ...<Widget>[
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              const SizedBox(height: Brand.spaceMd),
            ],
            SizedBox(
              height: Brand.buttonHeight,
              child: FilledButton(
                key: bookVisitSubmitKey,
                onPressed: _ready && !_submitting ? _submit : null,
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(l10n.welcomeBookVisit),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A 3-column grid of day tiles for the first [_gridDays] bookable days, a
/// "More days" sheet (same tiles) for the rest. A day picked from the sheet
/// joins the grid, selected.
class _DayPicker extends ConsumerWidget {
  const _DayPicker({
    required this.days,
    required this.today,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final AsyncValue<VisitDaysResult> days;
  final DateTime today;
  final DateTime? selected;
  final bool enabled;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);

    // Loading first: a retry keeps the old (failed) value while it runs.
    final VisitDaysResult? result = days.isLoading ? null : days.value;
    if (result == null && !days.hasError) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: Brand.spaceMd),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (result is! VisitDaysOk) {
      return Row(
        children: <Widget>[
          Expanded(
            child: Text(
              l10n.welcomeBookDaysFailed,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
          TextButton(
            key: bookVisitDaysRetryKey,
            onPressed: () => ref.invalidate(visitDaysProvider),
            child: Text(l10n.welcomeBookRetry),
          ),
        ],
      );
    }
    if (result.days.isEmpty) {
      return Text(l10n.welcomeBookNoDays, style: theme.textTheme.bodyMedium);
    }

    final List<DateTime> grid = result.days.take(_gridDays).toList();
    final List<DateTime> more = result.days.skip(_gridDays).toList();
    final DateTime? picked = selected;
    if (picked != null && more.contains(picked)) {
      grid.add(picked);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _DayGrid(
          days: grid,
          today: today,
          selected: selected,
          keyFor: visitDayKey,
          onTap: enabled ? onSelected : null,
        ),
        if (more.isNotEmpty) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              key: bookVisitMoreDaysKey,
              icon: const Icon(Icons.calendar_month_outlined, size: 20),
              label: Text(l10n.welcomeBookMoreDays),
              onPressed: enabled ? () => _pickMore(context, l10n, more) : null,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickMore(
    BuildContext context,
    AppLocalizations l10n,
    List<DateTime> more,
  ) async {
    final DateTime? day = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Brand.gutter,
              0,
              Brand.gutter,
              Brand.spaceLg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l10n.welcomeBookMoreDays,
                  style: Theme.of(sheet).textTheme.titleMedium,
                ),
                const SizedBox(height: Brand.spaceMd),
                _DayGrid(
                  days: more,
                  today: today,
                  selected: selected,
                  keyFor: visitMoreDayKey,
                  onTap: (DateTime d) => Navigator.of(sheet).pop(d),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (day != null) {
      onSelected(day);
    }
  }
}

/// Day tiles in a 3-column grid that fills the width.
class _DayGrid extends StatelessWidget {
  const _DayGrid({
    required this.days,
    required this.today,
    required this.selected,
    required this.keyFor,
    required this.onTap,
  });

  final List<DateTime> days;
  final DateTime today;
  final DateTime? selected;
  final Key Function(DateTime day) keyFor;

  /// Null disables every tile.
  final ValueChanged<DateTime>? onTap;

  static const int _columns = 3;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String lang = Localizations.localeOf(context).languageCode;
    final ValueChanged<DateTime>? tap = onTap;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double gap = Brand.spaceSm;
        final double width =
            ((constraints.maxWidth - gap * (_columns - 1)) / _columns)
                .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final DateTime day in days)
              SizedBox(
                width: width,
                child: _DayTile(
                  key: keyFor(day),
                  weekday: visitDayTileWeekday(l10n, day, today),
                  number: visitDayTileNumber(lang, day),
                  month: visitDayTileMonth(l10n, day),
                  semanticLabel: _semanticLabel(l10n, lang, day),
                  selected: day == selected,
                  onTap: tap == null ? null : () => tap(day),
                ),
              ),
          ],
        );
      },
    );
  }

  /// The full date for screen readers, led by "Today" / "Tomorrow".
  String _semanticLabel(AppLocalizations l10n, String lang, DateTime day) {
    final String date = formatVisitDate(l10n, lang, day);
    return switch (day.difference(today).inDays) {
      0 => '${l10n.welcomeToday}, $date',
      1 => '${l10n.welcomeTomorrow}, $date',
      _ => date,
    };
  }
}

/// One day: short weekday (or Today / Tomorrow), big day number, short
/// month. Selected is a solid primary fill with onPrimary ink and a check, so
/// it reads in both themes.
class _DayTile extends StatelessWidget {
  const _DayTile({
    super.key,
    required this.weekday,
    required this.number,
    required this.month,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final String weekday;
  final String number;
  final String month;
  final String semanticLabel;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme text = theme.textTheme;
    final bool enabled = onTap != null;
    final Color ink = selected ? scheme.onPrimary : scheme.onSurface;
    final Color muted = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    final BorderRadius radius = BorderRadius.circular(Brand.radiusMedium);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: Brand.motionFast,
        opacity: enabled ? 1 : 0.38,
        child: AnimatedContainer(
          duration: Brand.motionFast,
          curve: Brand.motionCurve,
          decoration: BoxDecoration(
            color: selected ? scheme.primary : scheme.surfaceContainerLow,
            borderRadius: radius,
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Stack(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Brand.spaceXs,
                      vertical: Brand.spaceSm + 2,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          weekday,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelMedium?.copyWith(
                            color: muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          number,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: text.headlineSmall?.copyWith(
                            color: ink,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          month,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Positioned(
                      top: Brand.spaceXs + 2,
                      right: Brand.spaceXs + 2,
                      child: Icon(
                        Icons.check_circle,
                        size: 16,
                        color: scheme.onPrimary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
