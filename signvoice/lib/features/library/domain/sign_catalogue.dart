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

/// One step of a sign: a few words, and the moment of the recording that
/// shows it, as a frame of the sign's `SignDemo`.
typedef SignStep = ({String text, int frame});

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
  /// fuller phrase (Sick is shown as "Sick" and spoken as "I feel sick").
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

  /// Short ordered instructions, each with its picture (plan 14.14).
  final List<SignStep> steps;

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
      handshape: 'Flat hand, fingers together, thumb beside them',
      location: 'Side of the forehead',
      movement: 'Moves outward and away, like a small salute',
      steps: [
        (text: 'Flat hand at your forehead', frame: 4),
        (text: 'Move it out, like a salute', frame: 14),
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
        (text: 'Fingertips on your chin', frame: 1),
        (text: 'Move your hand forward', frame: 5),
        (text: 'Finish with your palm up', frame: 10),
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
        (text: 'Flat hand on your chest', frame: 6),
        (text: 'Rub in a small circle', frame: 12),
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
        (text: 'Make a fist', frame: 8),
        (text: 'Nod it down and up', frame: 10),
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
        (text: 'Two fingers out, thumb below', frame: 8),
        (text: 'Snap them onto your thumb, twice', frame: 12),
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
        (text: 'Make a W with three fingers', frame: 4),
        (text: 'Tap your chin twice', frame: 0),
      ],
    ),
    SignEntry(
      id: 'bye',
      displayText: 'Bye',
      spokenText: 'Bye',
      category: SignCategory.greetings,
      hands: 1,
      handshape: 'Open hand, palm facing the other person',
      location: 'Beside the head, at shoulder height',
      movement: 'The fingers fold down and up together, a small wave',
      steps: [
        (text: 'Raise your open hand', frame: 5),
        (text: 'Fold your fingers down and up', frame: 13),
      ],
    ),
    SignEntry(
      id: 'sick',
      displayText: 'Sick',
      spokenText: 'I feel sick',
      category: SignCategory.needs,
      hands: 2,
      handshape: 'Middle finger bent forward on both hands, other fingers open',
      location: 'Forehead and stomach',
      movement:
          'Both middle fingers touch at the same time, with a small twist',
      steps: [
        (text: 'Bend both middle fingers', frame: 8),
        (text: 'Touch your forehead and your stomach', frame: 2),
      ],
    ),
  ];

  /// Number of supported signs, shown on the dashboard and in Settings.
  static int get length => all.length;

  /// The sign with [id] (a model label), or null for "none" or an unknown id.
  static SignEntry? byId(String id) {
    for (final sign in all) {
      if (sign.id == id) return sign;
    }
    return null;
  }

  /// Signs in [category], in catalogue order.
  static List<SignEntry> inCategory(SignCategory category) =>
      all.where((sign) => sign.category == category).toList();

  /// The same sign all day, a different one the next day.
  static SignEntry signOfTheDay(DateTime date) {
    final dayOfYear = date.difference(DateTime(date.year)).inDays;
    return all[dayOfYear % all.length];
  }
}
