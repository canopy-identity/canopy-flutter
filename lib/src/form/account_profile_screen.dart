part of 'account_screens.dart';

/// What the profile shows and edits, from the Environment's fields and the
/// profile read: the Environment's own fields the person may see, and of
/// those and the names, the ones they may change.
class ProfileForm {
  /// The profile [profile] asks, by [config]'s fields in [words].
  ProfileForm(CanopyDirectAuthConfig config, Words words, this.profile)
    : managed = profile.nameManaged,
      shown = [
        for (final field in config.signupFields)
          if (LocalizedField.of(field, words) case final asked
              when !asked.isBuiltIn && asked.personCanSee)
            asked,
      ],
      names = [
        for (final key in nameKeys)
          LocalizedField.name(key, config.signupFields),
      ],
      saved = formValues(profile.profile);

  /// The most characters a name takes.
  static const int nameMaxLength = 100;

  /// The keys of the names.
  static const List<String> nameKeys = ['first_name', 'last_name'];

  static final RegExp _number = RegExp(r'^-?\d+(\.\d+)?$');

  /// The profile read.
  final CanopyAccountProfile profile;

  /// The names are managed elsewhere and shown read-only.
  final bool managed;

  /// The Environment's own fields the person sees, in the form's language.
  final List<LocalizedField> shown;

  /// The names as the profile asks them.
  final List<LocalizedField> names;

  /// The answers as saved, as the controls hold them.
  final Map<String, String> saved;

  /// The keys of the fields the person may change.
  Set<String> get editable => {
    if (!managed) ...nameKeys,
    for (final asked in shown)
      if (asked.personCanEdit) asked.key,
  };

  /// The fields as the profile opens: the names and the answers as saved.
  FormFields get fields => FormFields(
    firstName: profile.firstName,
    lastName: profile.lastName,
    profile: saved,
  );

  Iterable<LocalizedField> get _changeable =>
      shown.where((asked) => asked.personCanEdit);

  /// How many of the fields the person may change hold something other than
  /// what is saved, as the save bar counts them.
  int changed(FormFields typed) {
    var count = 0;

    if (!managed) {
      count += typed.firstName == profile.firstName ? 0 : 1;
      count += typed.lastName == profile.lastName ? 0 : 1;
    }

    for (final asked in _changeable) {
      final now = typed.profile[asked.key] ?? '';
      final was = saved[asked.key] ?? '';

      if (asked.type == CanopySignupFieldType.checkbox) {
        count += (now == FormFields.ticked) == (was == FormFields.ticked)
            ? 0
            : 1;
      } else {
        count += now == was ? 0 : 1;
      }
    }

    return count;
  }

  /// The inputs the save sends, checked first: each name and each answer the
  /// person may change, required where the field is.
  List<InputRule> rules(FormFields typed) => [
    if (!managed) ...[
      InputRule(
        FieldName.firstName,
        typed.firstName,
        required: names[0].required,
      ),
      InputRule(
        FieldName.lastName,
        typed.lastName,
        required: names[1].required,
      ),
    ],
    for (final asked in _changeable)
      InputRule(
        ProfileField(asked.key),
        _ruleValue(asked, typed.profile[asked.key] ?? ''),
        required: asked.required,
      ),
  ];

  static String _ruleValue(LocalizedField asked, String value) {
    if (asked.type != CanopySignupFieldType.checkbox) {
      return value;
    }

    return value == FormFields.ticked ? value : '';
  }

  /// The form read as a change to the answers: every field the person may
  /// change, by its type. A box left unticked is sent as unticked unless it
  /// is optional and was never answered; text left empty takes away the
  /// answer given; a number is sent as one where the text reads as one, and
  /// otherwise as the text, for the API to refuse with the field named.
  Map<String, CanopySignupAnswer?> change(FormFields typed) {
    final change = <String, CanopySignupAnswer?>{};
    final answered = profile.profile;

    for (final asked in _changeable) {
      final raw = typed.profile[asked.key] ?? '';

      if (asked.type == CanopySignupFieldType.checkbox) {
        final ticked = raw == FormFields.ticked;

        if (ticked || asked.required || answered[asked.key] != null) {
          change[asked.key] = CanopySignupFlag(ticked);
        }

        continue;
      }

      final text = raw.trim();

      // Empty takes an answer away; with none given, there is nothing to
      // send.
      if (text.isEmpty) {
        if (answered[asked.key] != null) {
          change[asked.key] = null;
        }

        continue;
      }

      final number = _number.hasMatch(text) ? double.tryParse(text) : null;

      change[asked.key] =
          asked.type == CanopySignupFieldType.number && number != null
          ? CanopySignupNumber(number)
          : CanopySignupText(text.replaceAll('\r\n', '\n'));
    }

    return change;
  }

  /// Saved answers as the controls hold them: text, a number as written, and
  /// a ticked box as [FormFields.ticked]; an unticked box holds nothing.
  static Map<String, String> formValues(
    Map<String, CanopySignupAnswer> answers,
  ) => {
    for (final MapEntry(:key, value: answer) in answers.entries)
      ...switch (answer) {
        CanopySignupFlag(:final value) => {if (value) key: FormFields.ticked},
        CanopySignupText(:final value) => {key: value},
        CanopySignupNumber(:final value) => {key: WordValue.written(value)},
      },
  };
}

/// The profile.
extension AccountProfileScreen on AccountScreens {
  /// The profile: the names, then the Environment's own fields the person
  /// sees, each they may not change read-only with who may; and, while there
  /// is anything to change, the save bar.
  ScreenContent profile(ProfilePage page, FormMessage? alert) {
    final form = ProfileForm(config, words, page.profile);
    final app = {'app': WordValue.of(config.productDisplayName)};
    final editable = form.editable;
    // A refusal for a field this page does not ask (one that changed since
    // the page was drawn) has no field to sit on.
    final problems = [
      for (final problem in page.problems)
        if (editable.contains(problem.key)) problem,
    ];
    final stray = page.problems.any((it) => !editable.contains(it.key));
    final first = m(AccountWordingKey.profileFirstLabel);
    final last = m(AccountWordingKey.profileLastLabel);
    final List<Block> nameBlocks;
    final refused = <ErrorSummaryItem>[];

    if (form.managed) {
      nameBlocks = [
        PairBlock(
          readOnlyName(FieldName.firstName, first, page.profile.firstName),
          readOnlyName(FieldName.lastName, last, page.profile.lastName),
        ),
        DetailBlock(m(AccountWordingKey.profileManaged)),
      ];
    } else {
      final names = askLocalized(
        form.names,
        problems,
        first,
        last,
        nameMaxLength: ProfileForm.nameMaxLength,
      );

      nameBlocks = names.blocks;
      refused.addAll(names.refusedItems);
    }

    final sections = [
      SectionBlock(
        title: m(AccountWordingKey.profileSectionTitle),
        detail: m(AccountWordingKey.profileSectionDetail),
        icon: FormIcon.user,
        blocks: nameBlocks,
      ),
    ];

    if (form.shown.isNotEmpty) {
      final answers = askLocalized(
        form.shown,
        problems,
        first,
        last,
        locked: m(AccountWordingKey.profileLocked, app),
        values: form.saved,
      );

      refused.addAll(answers.refusedItems);
      sections.add(
        SectionBlock(
          title: m(AccountWordingKey.profileDetailsTitle),
          detail: m(AccountWordingKey.profileDetailsDetail, app),
          icon: FormIcon.codes,
          blocks: answers.blocks,
        ),
      );
    }

    final content = ScreenContent(
      heading: m(AccountWordingKey.title),
      subtitle: m(AccountWordingKey.subtitle),
      alert:
          alert ??
          (stray
              ? FormMessage(
                  MessageTone.error,
                  m(AccountWordingKey.profileFieldsChanged),
                )
              : null),
      tabs: tabs(CanopyAccountStart.profile),
      wide: true,
    );

    // With nothing the person may change there is nothing to save.
    if (editable.isEmpty) {
      return content.copyWith(sections: [sections]);
    }

    final summary = refused.length > 1
        ? ErrorSummaryBlock(t(WordingKey.fieldsSummary), refused)
        : null;

    return content.copyWith(
      sections: [
        [?summary, ...sections, _saveBar(page, form, problems.length)],
      ],
      focus: summary != null
          ? const ErrorSummaryFocus()
          : switch (refused.firstOrNull) {
              final item? => FieldFocus(item.field),
              null => null,
            },
    );
  }

  /// The save bar: where the changes stand, kept as the person types, and
  /// Discard and Save while there is something to save.
  SaveBarBlock _saveBar(ProfilePage page, ProfileForm form, int refusedCount) {
    final count = form.changed(fields);
    final drawn = refusedCount > 0
        ? SaveBarState.refused
        : page.saved
        ? SaveBarState.saved
        : SaveBarState.clean;
    final SaveBarState state;
    final String note;

    // As drawn, the bar says what was last done; a form drawn again with
    // changes still in it (kept from a save refused for a field it does not
    // draw) says so from the start. Once the person edits, it says where the
    // changes stand.
    if ((page.edited || drawn == SaveBarState.clean) && count > 0) {
      state = SaveBarState.unsaved;
      note = m(AccountWordingKey.profileFooterUnsaved, {
        'count': WordValue.ofInt(count),
      });
    } else if (page.edited) {
      state = SaveBarState.clean;
      note = m(AccountWordingKey.profileFooterClean);
    } else {
      state = drawn;
      note = switch (drawn) {
        SaveBarState.refused => m(AccountWordingKey.profileFooterRefused, {
          'count': WordValue.ofInt(refusedCount),
        }),
        SaveBarState.saved => m(AccountWordingKey.profileFooterSaved),
        _ => m(AccountWordingKey.profileFooterPlain),
      };
    }

    final offers =
        state == SaveBarState.unsaved || state == SaveBarState.refused;

    return SaveBarBlock(
      state: state,
      saving: activity?.action == FormCommand.saveProfile,
      note: note,
      discard: offers
          ? button(
              m(AccountWordingKey.profileDiscard),
              FormCommand.discardProfile,
              style: FormButtonStyle.secondary,
              isMain: false,
            )
          : null,
      save: offers
          ? button(m(AccountWordingKey.profileSave), FormCommand.saveProfile)
          : null,
    );
  }
}
