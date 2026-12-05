/// The signs SignVoice knows, as plain data.
///
/// This file has no Flutter import on purpose (domain layer, CLAUDE.md
/// section 6): it is shared by the library, the dashboard and, later, the
/// recogniser, and it is tested on the laptop without a device.
///
/// The ids must match `labels.txt` minus `none` once the model exists
/// (plan 4.5 and 14.5). The list is the candidate set from plan section 3
/// and is fixed at Gate 2.
library;

/// The library filter groups (plan section 3). Each keeps at least 3 signs.
enum SignCategory {
  greetings('Greetings'),
  needs('Needs and answers');

  const SignCategory(this.label);

  /// Text shown on chips and list rows.
  final String label;
}

/// One sign: what it means, what is spoken, and how to perform it.
class SignEntry {
  const SignEntry({
    required this.id,
    required this.displayText,
    required this.spokenText,
    required this.category,
    required this.hands,
    required this.handshape,
    required this.location,
    required this.movement,
    required this.steps,
  }) : assert(hands == 1 || hands == 2, 'A sign uses one or two hands.');

  /// Stable id shared with the model labels, for example `thank_you`.
  final String id;

  /// Text shown on screen when the sign is recognised.
  final String displayText;

  /// Text spoken aloud. Usually the same as [displayText], but can be a
  /// fuller phrase (Help is shown as "Help" and spoken as "I need help").
  final String spokenText;

  final SignCategory category;

  /// Number of hands the sign uses: 1 or 2.
  final int hands;

  /// Shape of the hand or hands.
  final String handshape;

  /// Where the sign is made relative to the body.
  final String location;

  /// How the hand moves.
  final String movement;

  /// Short ordered instructions for performing the sign.
  final List<String> steps;

  /// One or two letters for the list tile badge, for example "TY".
  String get monogram {
    final words = displayText.split(' ');
    if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }

  /// "One hand" or "Two hands".
  String get handsLabel => hands == 1 ? 'One hand' : 'Two hands';
}

/// The fixed list of supported signs.
abstract final class SignCatalogue {
  static const List<SignEntry> all = [
    SignEntry(
      id: 'hello',
      displayText: 'Hello',
      spokenText: 'Hello',
      category: SignCategory.greetings,
      hands: 1,
      handshape: 'Flat hand, fingers together, thumb tucked in',
      location: 'Side of the forehead',
      movement: 'Moves outward and away, like a small salute',
      steps: [
        'Hold your dominant hand flat with the fingers together.',
        'Touch the fingertips lightly to the side of your forehead.',
        'Move the hand outward and away from your head.',
      ],
    ),
    SignEntry(
      id: 'thank_you',
      displayText: 'Thank you',
      spokenText: 'Thank you',
      category: SignCategory.greetings,
      hands: 1,
      handshape: 'Flat hand, palm facing you',
      location: 'Chin',
      movement: 'Moves forward and slightly down, toward the other person',
      steps: [
        'Place the fingertips of your flat hand on your chin.',
        'Move the hand forward and down toward the person you are thanking.',
        'Finish with the palm facing up.',
      ],
    ),
    SignEntry(
      id: 'please',
      displayText: 'Please',
      spokenText: 'Please',
      category: SignCategory.greetings,
      hands: 1,
      handshape: 'Flat hand, palm on the body',
      location: 'Centre of the chest',
      movement: 'Small circles',
      steps: [
        'Place your flat hand on the centre of your chest.',
        'Rub it in a small circle once or twice.',
      ],
    ),
    SignEntry(
      id: 'sorry',
      displayText: 'Sorry',
      spokenText: 'Sorry',
      category: SignCategory.greetings,
      hands: 1,
      handshape: 'Closed fist, thumb resting along the side',
      location: 'Centre of the chest',
      movement: 'Small circles',
      steps: [
        'Make a fist with your thumb resting along its side.',
        'Place it on the centre of your chest.',
        'Rub it in a small circle once or twice.',
      ],
    ),
    SignEntry(
      id: 'yes',
      displayText: 'Yes',
      spokenText: 'Yes',
      category: SignCategory.needs,
      hands: 1,
      handshape: 'Closed fist',
      location: 'In front of the body, at shoulder height',
      movement: 'The wrist bends up and down, like a nodding head',
      steps: [
        'Make a fist in front of you at shoulder height.',
        'Bend the wrist down and up two or three times.',
      ],
    ),
    SignEntry(
      id: 'no',
      displayText: 'No',
      spokenText: 'No',
      category: SignCategory.needs,
      hands: 1,
      handshape: 'Index and middle fingers held out together above the thumb',
      location: 'In front of the body, at shoulder height',
      movement: 'The two fingers snap down onto the thumb',
      steps: [
        'Hold your index and middle fingers out together above your thumb.',
        'Snap the two fingers down onto the thumb.',
        'Repeat the snap once more.',
      ],
    ),
    SignEntry(
      id: 'help',
      displayText: 'Help',
      spokenText: 'I need help',
      category: SignCategory.needs,
      hands: 2,
      handshape: 'Thumbs-up fist resting on the open palm of the other hand',
      location: 'In front of the chest',
      movement: 'Both hands lift upward together',
      steps: [
        'Make a thumbs-up fist with your dominant hand.',
        'Rest it on the flat, upturned palm of your other hand.',
        'Lift both hands upward together.',
      ],
    ),
    SignEntry(
      id: 'water',
      displayText: 'Water',
      spokenText: 'Water',
      category: SignCategory.needs,
      hands: 1,
      handshape:
          'W shape: index, middle and ring fingers spread, thumb holds '
          'the little finger',
      location: 'Chin',
      movement: 'The index finger taps the chin twice',
      steps: [
        'Hold up three fingers in a W shape.',
        'Tap the side of the index finger against your chin twice.',
      ],
    ),
  ];

  /// Number of supported signs, shown on the dashboard and in Settings.
  static int get length => all.length;

  /// Signs in [category], in catalogue order.
  static List<SignEntry> inCategory(SignCategory category) =>
      all.where((sign) => sign.category == category).toList();

  /// The same sign all day, a different one the next day.
  static SignEntry signOfTheDay(DateTime date) {
    final dayOfYear = date.difference(DateTime(date.year)).inDays;
    return all[dayOfYear % all.length];
  }
}
