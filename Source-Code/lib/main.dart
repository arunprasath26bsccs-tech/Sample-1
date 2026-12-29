import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:curiocam/services/recognition/object_detector_service.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(prefs);
  await state.load();
  runApp(CurioCamApp(state: state));
}

enum LanguageMode { en, ta }

class Discovery {
  final String id;
  final String labelId;
  final String confirmedAt;
  final String localDate;

  const Discovery({
    required this.id,
    required this.labelId,
    required this.confirmedAt,
    required this.localDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'labelId': labelId,
        'confirmedAt': confirmedAt,
        'localDate': localDate,
      };

  factory Discovery.fromJson(Map<String, dynamic> json) => Discovery(
        id: json['id'] as String,
        labelId: json['labelId'] as String,
        confirmedAt: json['confirmedAt'] as String,
        localDate: json['localDate'] as String,
      );
}

class StoryPage {
  final String en;
  final String ta;
  final String illustrationId;

  const StoryPage({
    required this.en,
    required this.ta,
    required this.illustrationId,
  });
}

class Fact {
  final String id;
  final String en;
  final String ta;
  final String source;

  const Fact({
    required this.id,
    required this.en,
    required this.ta,
    required this.source,
  });
}

class LabelItem {
  final String id;
  final String en;
  final String ta;
  final String categoryEn;
  final String categoryTa;
  final String supervision;
  final bool manualOnly;
  final List<StoryPage> pages;
  final Fact fact;

  const LabelItem({
    required this.id,
    required this.en,
    required this.ta,
    required this.categoryEn,
    required this.categoryTa,
    required this.supervision,
    this.manualOnly = false,
    required this.pages,
    required this.fact,
  });

  bool get needsAdult => supervision == 'adultSupervise';
}

const List<LabelItem> catalogue = <LabelItem>[
  LabelItem(
    id: 'label.object.cup.v1',
    en: 'Cup',
    ta: 'கோப்பை',
    categoryEn: 'object',
    categoryTa: 'பொருள்',
    supervision: 'everyday',
    pages: <StoryPage>[
      StoryPage(
        en: 'Little Cup sat on a shelf. “I can hold a drink,” it whispered, “but I need a friendly hand to go walking.”',
        ta: 'சிறு கோப்பை ஒரு அலமாரியில் அமர்ந்திருந்தது. “நான் ஒரு பானத்தை வைத்துக் கொள்ள முடியும்,” என்றது அது மெல்ல, “ஆனால் நடக்க நண்பனான ஒரு கை வேண்டும்.”',
        illustrationId: 'illus.cup.story-01.v1',
      ),
      StoryPage(
        en: 'A hand lifted Cup gently. They rested together, and Cup felt happy to help.',
        ta: 'ஒரு கை கோப்பையை மென்மையாக உயர்த்தியது. அவர்கள் ஒன்றாக ஓய்வெடுத்தனர்; உதவ முடிந்ததில் கோப்பை மகிழ்ச்சி அடைந்தது.',
        illustrationId: 'illus.cup.story-02.v1',
      ),
    ],
    fact: Fact(
      id: 'fact.cup.01.v1',
      en: 'Cups can be made from clay, glass, or metal.',
      ta: 'கோப்பைகள் களிமண், கண்ணாடி அல்லது உலோகம் போன்றவற்றால் செய்யப்படலாம்.',
      source: 'Britannica: Pottery; Glassware: Roman Empire; Metalwork',
    ),
  ),
  LabelItem(
    id: 'label.object.ball.v1',
    en: 'Ball',
    ta: 'பந்து',
    categoryEn: 'object',
    categoryTa: 'பொருள்',
    supervision: 'everyday',
    pages: <StoryPage>[
      StoryPage(
        en: 'Ball rolled across the floor and bumped into a sleepy shoe. “Sorry,” said Ball. “I was just practising my roll.”',
        ta: 'பந்து தரையில் உருண்டு, தூங்கிக்கொண்டிருந்த ஒரு ஷூவைத் தட்டியது. “மன்னிக்கவும்,” என்றது பந்து. “நான் உருண்டு பழகுவதுதான்.”',
        illustrationId: 'illus.ball.story-01.v1',
      ),
      StoryPage(
        en: 'The shoe laughed. They made a soft path together, and Ball rolled slower so everyone could join.',
        ta: 'ஷூ சிரித்தது. அவர்கள் ஒன்றாக மென்மையான பாதையை உருவாக்கினர்; அனைவரும் சேரலாம் என பந்து மெதுவாக உருண்டது.',
        illustrationId: 'illus.ball.story-02.v1',
      ),
    ],
    fact: Fact(
      id: 'fact.ball.01.v1',
      en: 'A ball rolls easily because its shape has no corners.',
      ta: 'பந்து எளிதாக உருண்டுகிறது, ஏனெனில் அதன் வடிவத்தில் மூலைகள் இல்லை.',
      source: 'Lenny: Sphere Speedsters teacher guide; Britannica: Ball',
    ),
  ),
  LabelItem(
    id: 'label.object.key.v1',
    en: 'Key',
    ta: 'சாவி',
    categoryEn: 'object',
    categoryTa: 'பொருள்',
    supervision: 'everyday',
    manualOnly: true,
    pages: <StoryPage>[
      StoryPage(
        en: 'Key jingled in a drawer. “I open one special door,” it said. “I like knowing which one is mine.”',
        ta: 'சாவி ஒரு டிராயரில் கிலுகிலுப்பது. “நான் ஒரு சிறப்பான கதவைத் திறக்கிறேன்,” என்றது அது. “எனக்குச் சொந்தமானது எது என்பது எனக்குத் தெரியும்.”',
        illustrationId: 'illus.key.story-01.v1',
      ),
      StoryPage(
        en: 'A grown-up held Key carefully. Click went the lock, and the door opened with a soft little sound.',
        ta: 'ஒரு பெரியவர் சாவியை கவனமாகப் பிடித்தார். பூட்டு “க்ளிக்” எனச் சத்தமிட்டது; கதவு மெதுவான ஓசையுடன் திறந்தது.',
        illustrationId: 'illus.key.story-02.v1',
      ),
    ],
    fact: Fact(
      id: 'fact.key.01.v1',
      en: 'Keys open locks by matching the shape inside the lock.',
      ta: 'சாவிகள் பூட்டினுள் உள்ள வடிவத்துடன் பொருந்தி பூட்டைத் திறக்கின்றன.',
      source: 'Britannica: Ward; Britannica: Key',
    ),
  ),
  LabelItem(
    id: 'label.animal.cat.v1',
    en: 'Cat',
    ta: 'பூனை',
    categoryEn: 'animal',
    categoryTa: 'விலங்கு',
    supervision: 'adultSupervise',
    pages: <StoryPage>[
      StoryPage(
        en: 'Cat tiptoed to a sunbeam. “This warm square is my little stage,” it purred.',
        ta: 'பூனை சூரிய ஒளிக்கோடு நோக்கி மெதுவாக நடந்தது. “இந்த சூடான சதுரம் என் சிறு மேடை,” என்றது அது முறுமுறுத்து.',
        illustrationId: 'illus.cat.story-01.v1',
      ),
      StoryPage(
        en: 'It stretched, blinked, and decided the best show of the day was a quiet nap.',
        ta: 'அது நீட்டி, கண்ணை மூடி, தினத்தின் சிறந்த நிகழ்ச்சி அமைதியான உறக்கம் என முடிவு செய்தது.',
        illustrationId: 'illus.cat.story-02.v1',
      ),
    ],
    fact: Fact(
      id: 'fact.cat.01.v1',
      en: 'Cats use their whiskers to feel narrow spaces.',
      ta: 'பூனைகள் குறுகிய இடங்களை உணர தமது மீசை மயிர்களைப் பயன்படுத்துகின்றன.',
      source: 'PetMD: Facts About Cat Whiskers',
    ),
  ),
  LabelItem(
    id: 'label.animal.dog.v1',
    en: 'Dog',
    ta: 'நாய்',
    categoryEn: 'animal',
    categoryTa: 'விலங்கு',
    supervision: 'adultSupervise',
    pages: <StoryPage>[
      StoryPage(
        en: 'Dog trotted to the door with a wagging tail. “A walk means new smells,” it thought happily.',
        ta: 'நாய் வாலை ஆட்டியபடி கதவருகே ஓடியது. “நடை என்றால் புதிய மணங்கள்,” என அது சந்தோஷமாக நினைத்தது.',
        illustrationId: 'illus.dog.story-01.v1',
      ),
      StoryPage(
        en: 'A grown-up clipped on the lead. Dog walked slowly, noticing every leaf and every kind hello.',
        ta: 'ஒரு பெரியவர் கயிற்றை இணைத்தார். நாய் மெதுவாக நடந்து, ஒவ்வொரு இலையையும் ஒவ்வொரு அன்பான வாழ்த்தையும் கவனித்தது.',
        illustrationId: 'illus.dog.story-02.v1',
      ),
    ],
    fact: Fact(
      id: 'fact.dog.01.v1',
      en: 'Dogs can learn many words and hand signals from people.',
      ta: 'நாய்கள் மக்களிடமிருந்து பல வார்த்தைகளையும் கை சமிக்ஞைகளையும் கற்றுக்கொள்ள முடியும்.',
      source: 'AKC: Chaser; AKC: Dog Training Hand Signals',
    ),
  ),
  LabelItem(
    id: 'label.animal.bird.v1',
    en: 'Bird',
    ta: 'பறவை',
    categoryEn: 'animal',
    categoryTa: 'விலங்கு',
    supervision: 'adultSupervise',
    pages: <StoryPage>[
      StoryPage(
        en: 'Bird hopped from branch to branch. “My feathers are light,” it chirped, “so the sky feels close.”',
        ta: 'பறவை கிளையிலிருந்து கிளைக்குத் தாவியது. “என் இறகுகள் இலகுவானவை,” என்றது அது கீச்சிட்டு, “என வானம் அருகில் இருப்பதுபோலும்.”',
        illustrationId: 'illus.bird.story-01.v1',
      ),
      StoryPage(
        en: 'It listened to the morning, found a soft twig, and built a tiny nest with patient beak-taps.',
        ta: 'அது காலையைக் கேட்டது, மென்மையான கிள்ளைக் கண்டது, பொறுமையான கொக்கி தட்டல்களுடன் ஒரு சிறு கூடு கட்டியது.',
        illustrationId: 'illus.bird.story-02.v1',
      ),
    ],
    fact: Fact(
      id: 'fact.bird.01.v1',
      en: 'Birds have feathers that help them fly and stay warm.',
      ta: 'பறவைகளுக்கு இறகுகள் உள்ளன; அவை பறக்க உதவுகின்றன, சூடாகவும் இருக்க உதவுகின்றன.',
      source: 'Cornell Lab: How Feathers Are Built',
    ),
  ),
];

LabelItem? catalogueById(String id) {
  for (final item in catalogue) {
    if (item.id == id) return item;
  }
  return null;
}

String localDateString(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

class AppState extends ChangeNotifier {
  static const _languageKey = 'language';
  static const _discoveriesKey = 'discoveries';
  static const _storyOpensKey = 'story_opens';

  final SharedPreferences _prefs;

  LanguageMode _language = LanguageMode.en;
  List<Discovery> _discoveries = <Discovery>[];
  List<String> _storyOpens = <String>[];

  AppState(this._prefs);

  LanguageMode get language => _language;
  List<Discovery> get discoveries => List.unmodifiable(_discoveries);
  List<String> get storyOpens => List.unmodifiable(_storyOpens);

  String t(String en, String ta) => _language == LanguageMode.en ? en : ta;

  Future<void> load() async {
    _language = _prefs.getString(_languageKey) == 'ta'
        ? LanguageMode.ta
        : LanguageMode.en;
    final saved = _prefs.getStringList(_discoveriesKey) ?? <String>[];
    _discoveries = saved
        .map((raw) =>
            Discovery.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
    _storyOpens = _prefs.getStringList(_storyOpensKey) ?? <String>[];
    notifyListeners();
  }

  Future<void> setLanguage(LanguageMode mode) async {
    if (_language == mode) return;
    _language = mode;
    await _prefs.setString(_languageKey, mode == LanguageMode.en ? 'en' : 'ta');
    notifyListeners();
  }

  Future<void> saveDiscovery(String labelId) async {
    final now = DateTime.now();
    final record = Discovery(
      id: 'd.${now.microsecondsSinceEpoch}',
      labelId: labelId,
      confirmedAt: now.toUtc().toIso8601String(),
      localDate: localDateString(now.toLocal()),
    );
    _discoveries = <Discovery>[record, ..._discoveries];
    await _persistDiscoveries();
    notifyListeners();
  }

  Future<void> openStory(String labelId) async {
    _storyOpens = <String>[..._storyOpens, labelId];
    await _prefs.setStringList(_storyOpensKey, _storyOpens);
    notifyListeners();
  }

  Future<void> deleteAllLocalData() async {
    await _prefs.remove(_discoveriesKey);
    await _prefs.remove(_storyOpensKey);
    _discoveries = <Discovery>[];
    _storyOpens = <String>[];
    notifyListeners();
  }

  int get uniqueDiscoveryCount =>
      _discoveries.map((d) => d.labelId).toSet().length;

  int get categoryCount => _discoveries
      .map((d) => catalogueById(d.labelId)?.categoryEn ?? '')
      .toSet()
      .where((value) => value.isNotEmpty)
      .length;

  int get revisitedStoryCount {
    final seen = <String>{};
    var revisited = 0;
    for (final id in _storyOpens) {
      if (seen.contains(id)) {
        revisited++;
      } else {
        seen.add(id);
      }
    }
    return revisited;
  }

  Future<void> _persistDiscoveries() async {
    await _prefs.setStringList(
      _discoveriesKey,
      _discoveries.map((d) => jsonEncode(d.toJson())).toList(),
    );
  }
}

class CurioCamApp extends StatelessWidget {
  final AppState state;

  const CurioCamApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return MaterialApp(
          title: 'CurioCam',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF3F7D58),
              brightness: Brightness.light,
            ),
            visualDensity: VisualDensity.adaptivePlatformDensity,
          ),
          home: HomeShell(state: state),
        );
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  final AppState state;

  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final body = switch (_index) {
      0 => ExploreHome(
          state: state,
          onOpenCatalogue: () => setState(() => _index = 0),
          onOpenCatalogueList: () {
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => CatalogueScreen(
                  state: state,
                  onOpenParent: () => setState(() => _index = 2),
                ),
              ),
            );
          },
          onOpenParent: () => setState(() => _index = 2),
        ),
      1 => AlbumScreen(state: state),
      _ => ParentScreen(state: state),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('CurioCam'),
        actions: <Widget>[
          LanguageToggle(state: state),
        ],
      ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: state.t('Explore', 'ஆராய்'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.photo_album_outlined),
            selectedIcon: const Icon(Icons.photo_album),
            label: state.t('Album', 'ஆல்பம்'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.family_restroom_outlined),
            selectedIcon: const Icon(Icons.family_restroom),
            label: state.t('Parent', 'பெற்றோர்'),
          ),
        ],
      ),
    );
  }
}

class LanguageToggle extends StatelessWidget {
  final AppState state;

  const LanguageToggle({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final isTamil = state.language == LanguageMode.ta;
    return Semantics(
      button: true,
      label: state.t('Switch to Tamil', 'ஆங்கிலத்திற்கு மாறு'),
      child: TextButton(
        onPressed: () => state.setLanguage(
          isTamil ? LanguageMode.en : LanguageMode.ta,
        ),
        child: Text(isTamil ? 'தமிழ்' : 'EN'),
      ),
    );
  }
}

class GrownUpNote extends StatelessWidget {
  final AppState state;
  final bool showGuide;

  const GrownUpNote({super.key, required this.state, this.showGuide = true});

  void _openGuide(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  state.t('Explore together', 'ஒன்றாக ஆராயுங்கள்'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  state.t(
                    'CurioCam is made for a child and a grown-up to use together.',
                    'CurioCam குழந்தையும் பெரியவரும் சேர்ந்து பயன்படுத்த உருவாக்கப்பட்டது.',
                  ),
                ),
                const SizedBox(height: 16),
                _GuideRow(
                    icon: Icons.visibility_outlined,
                    text: state.t(
                        'Stay nearby and let your child lead the exploring.',
                        'அருகில் இருங்கள், உங்கள் குழந்தை ஆராய்வதை வழிநடத்தட்டும்.')),
                _GuideRow(
                    icon: Icons.photo_camera_outlined,
                    text: state.t(
                        'Use the camera together and talk about what you see.',
                        'கேமராவை சேர்ந்து பயன்படுத்தி, நீங்கள் பார்ப்பதைப் பற்றி பேசுங்கள்.')),
                _GuideRow(
                    icon: Icons.pets_outlined,
                    text: state.t(
                        'For animals, look gently and keep a safe distance.',
                        'விலங்குகளை மெதுவாகப் பார்த்து பாதுகாப்பான தூரத்தில் இருங்கள்.')),
                _GuideRow(
                    icon: Icons.touch_app_outlined,
                    text: state.t(
                        'If something needs checking, tap "Ask a grown-up" together.',
                        'ஏதாவது சரிபார்க்க வேண்டியிருந்தால், "பெரியவரிடம் கேள்" என்பதை சேர்ந்து தட்டுங்கள்.')),
                _GuideRow(
                    icon: Icons.menu_book_outlined,
                    text: state.t(
                        'Read the story and fact together, then save the discovery.',
                        'கதையும் தகவலும் சேர்ந்து படித்து, பின்னர் கண்டுபிடிப்பை சேமியுங்கள்.')),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(state.t('Ready to explore', 'ஆராயத் தயார்')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.family_restroom,
            color: Theme.of(context).colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              state.t('Explore with a grown-up', 'ஒரு பெரியவருடன் ஆராயுங்கள்'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
            ),
          ),
          if (showGuide)
            Icon(
              Icons.info_outline,
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
        ],
      ),
    );

    return Semantics(
      label: state.t('Explore with a grown-up. Tap for tips.',
          'ஒரு பெரியவருடன் ஆராயுங்கள். குறிப்புகளுக்கு தட்டுங்கள்.'),
      button: showGuide,
      child: showGuide
          ? InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _openGuide(context),
              child: content,
            )
          : content,
    );
  }
}

class _GuideRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _GuideRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

Future<void> _openCameraWithPermission(
  BuildContext context,
  AppState state, {
  VoidCallback? onOpenParent,
}) async {
  var status = await Permission.camera.status;
  if (status.isDenied || status.isRestricted || status.isLimited) {
    status = await Permission.camera.request();
  }
  if (!context.mounted) return;
  if (status.isGranted) {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CameraScanScreen(
          state: state,
          onOpenParent: onOpenParent,
        ),
      ),
    );
    return;
  }

  final permanentlyDenied = status.isPermanentlyDenied;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        state.t('Camera permission needed', 'கேமரா அனுமதி தேவை'),
      ),
      content: Text(
        permanentlyDenied
            ? state.t(
                'CurioCam needs the camera to explore. Please open Settings and turn Camera permission on, then come back and try again.',
                'ஆராய CurioCam-க்கு கேமரா தேவை. அமைப்புகளைத் திறந்து கேமரா அனுமதியை இயக்கி, பிறகு மீண்டும் முயற்சிக்கவும்.',
              )
            : state.t(
                'CurioCam needs the camera to explore. Please tap "Try again" and allow camera access.',
                'ஆராய CurioCam-க்கு கேமரா தேவை. "மீண்டும் முயற்சி" என்பதைத் தட்டி கேமரா அனுமதியை அனுமதிக்கவும்.',
              ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(state.t('Not now', 'இப்போது இல்லை')),
        ),
        if (permanentlyDenied)
          TextButton(
            onPressed: () async {
              await openAppSettings();
            },
            child: Text(state.t('Open Settings', 'அமைப்புகளைத் திற')),
          ),
        TextButton(
          onPressed: () async {
            Navigator.of(dialogContext).pop();
            if (context.mounted) {
              await _openCameraWithPermission(
                context,
                state,
                onOpenParent: onOpenParent,
              );
            }
          },
          child: Text(state.t('Try again', 'மீண்டும் முயற்சி')),
        ),
      ],
    ),
  );
}

class ExploreHome extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenCatalogue;
  final VoidCallback onOpenCatalogueList;
  final VoidCallback onOpenParent;

  const ExploreHome({
    super.key,
    required this.state,
    required this.onOpenCatalogue,
    required this.onOpenCatalogueList,
    required this.onOpenParent,
  });

  Future<void> _handleExplore(BuildContext context) async {
    var status = await Permission.camera.status;
    if (status.isDenied || status.isRestricted || status.isLimited) {
      status = await Permission.camera.request();
    }
    if (!context.mounted) return;
    if (status.isGranted) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              CameraScanScreen(state: state, onOpenParent: onOpenParent),
        ),
      );
      return;
    }

    final permanentlyDenied = status.isPermanentlyDenied;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          state.t('Camera permission needed', 'கேமரா அனுமதி தேவை'),
        ),
        content: Text(
          permanentlyDenied
              ? state.t(
                  'CurioCam needs the camera to explore. Please open Settings and turn Camera permission on, then come back and try again.',
                  'ஆராய CurioCam-க்கு கேமரா தேவை. அமைப்புகளைத் திறந்து கேமரா அனுமதியை இயக்கி, பிறகு மீண்டும் முயற்சிக்கவும்.',
                )
              : state.t(
                  'CurioCam needs the camera to explore. Please tap "Try again" and allow camera access.',
                  'ஆராய CurioCam-க்கு கேமரா தேவை. "மீண்டும் முயற்சி" என்பதைத் தட்டி கேமரா அனுமதியை அனுமதிக்கவும்.',
                ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(state.t('Not now', 'இப்போது இல்லை')),
          ),
          if (permanentlyDenied)
            TextButton(
              onPressed: () async {
                await openAppSettings();
              },
              child: Text(state.t('Open Settings', 'அமைப்புகளைத் திற')),
            ),
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              if (context.mounted) {
                await _handleExplore(context);
              }
            },
            child: Text(state.t('Try again', 'மீண்டும் முயற்சி')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = state.discoveries.take(3).toList();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            GrownUpNote(state: state),
            const SizedBox(height: 24),
            Text(
              state.t('What shall we discover?', 'நாம் என்ன கண்டுபிடிக்கலாம்?'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              state.t(
                'Look closely, listen to the story, and save what you find.',
                'நன்றாகப் பாருங்கள், கதையைக் கேளுங்கள், கண்டுபிடித்ததைச் சேமியுங்கள்.',
              ),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Semantics(
              button: true,
              label: state.t('Explore', 'ஆராய்'),
              child: SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => _handleExplore(context),
                  icon: const Icon(Icons.explore),
                  label: Text(
                    state.t('Explore', 'ஆராய்'),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              button: true,
              label: state.t('Browse the discovery list',
                  'கண்டுபிடிப்புகளின் பட்டியலைப் பார்'),
              child: SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: onOpenCatalogueList,
                  icon: const Icon(Icons.view_list_outlined),
                  label: Text(state.t('Browse the discovery list',
                      'கண்டுபிடிப்புகளின் பட்டியலைப் பார்')),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              state.t('Recent discoveries', 'அண்மைய கண்டுபிடிப்புகள்'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (recent.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    state.t(
                      'Nothing here yet. Explore with a grown-up!',
                      'இங்கே இன்னும் எதுவும் இல்லை. ஒரு பெரியவருடன் ஆராயுங்கள்!',
                    ),
                  ),
                ),
              )
            else
              ...recent.map(
                (record) => ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: Text(_labelName(record.labelId, state)),
                  subtitle: Text(record.localDate),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class CameraScanScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback? onOpenParent;

  const CameraScanScreen({super.key, required this.state, this.onOpenParent});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> {
  CameraController? _controller;
  Future<void>? _initFuture;
  String? _error;
  bool _isAnalysing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _error = widget.state.t(
            'No camera was found on this device.',
            'இந்த சாதனத்தில் கேமரா கிடைக்கவில்லை.',
          );
        });
        return;
      }
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      setState(() {
        _controller = controller;
        _initFuture = controller.initialize();
        _error = null;
      });
    } catch (_) {
      setState(() {
        _error = widget.state.t(
          'The camera could not be opened. Please try again.',
          'கேமராவைத் திறக்க முடியவில்லை. தயவுசெய்து மீண்டும் முயற்சிக்கவும்.',
        );
      });
    }
  }

  Future<void> _analyse() async {
    final controller = _controller;
    if (_isAnalysing || controller == null || !controller.value.isInitialized) {
      return;
    }
    setState(() => _isAnalysing = true);
    XFile? photo;
    try {
      photo = await controller.takePicture();
      final bytes = await photo.readAsBytes();
      final result = await ObjectDetectorService.instance.detect(bytes);
      if (!mounted) return;
      final items = result.suggestions
          .map((suggestion) => catalogueById(suggestion.labelId))
          .whereType<LabelItem>()
          .toList();
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => DetectedObjectsScreen(
            state: widget.state,
            items: items,
            onOpenParent: widget.onOpenParent,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => DetectedObjectsScreen(
            state: widget.state,
            items: const <LabelItem>[],
            onOpenParent: widget.onOpenParent,
          ),
        ),
      );
    } finally {
      // Only in-memory bytes are used for detection; no photo is saved.
      if (mounted) setState(() => _isAnalysing = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: Text(state.t('Explore with camera', 'கேமராவுடன் ஆராய்')),
        actions: <Widget>[LanguageToggle(state: state)],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GrownUpNote(state: state),
              const SizedBox(height: 16),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: ColoredBox(
                    color: Colors.black,
                    child: _buildPreview(state),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                state.t(
                  'Point the camera at things you want to explore, then look together.',
                  'நீங்கள் ஆராய விரும்பும் பொருள்களை கேமராவால் காட்டி, சேர்ந்து பாருங்கள்.',
                ),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              if (_isAnalysing)
                Row(
                  children: <Widget>[
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                    Text(state.t(
                        'Looking closely...', 'நன்றாகப் பார்க்கிறோம்...')),
                  ],
                ),
              const SizedBox(height: 12),
              Semantics(
                button: true,
                label: state.t('Look with AI', 'AI-யுடன் பார்'),
                child: SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _isAnalysing ? null : _analyse,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: Text(state.t('Look with AI', 'AI-யுடன் பார்')),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => CatalogueScreen(
                            state: state, onOpenParent: widget.onOpenParent),
                      ),
                    );
                  },
                  icon: const Icon(Icons.view_list_outlined),
                  label: Text(state.t(
                      'Choose from list', 'பட்டியலில் இருந்து தேர்ந்தெடு')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(AppState state) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline, color: Colors.white, size: 48),
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _initCamera,
                child: Text(state.t('Try again', 'மீண்டும் முயற்சி')),
              ),
            ],
          ),
        ),
      );
    }
    final controller = _controller;
    final initFuture = _initFuture;
    if (controller == null || initFuture == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return FutureBuilder<void>(
      future: initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                state.t(
                  'The camera could not be opened. Please try again.',
                  'கேமராவைத் திறக்க முடியவில்லை. தயவுசெய்து மீண்டும் முயற்சிக்கவும்.',
                ),
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return CameraPreview(controller);
      },
    );
  }
}

Future<void> askGrownUpForParent(
  BuildContext context,
  AppState state,
  VoidCallback? onOpenParent,
) async {
  if (!context.mounted) return;
  final goToParent = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(state.t('Ask a grown-up', 'பெரியவரிடம் கேள்')),
      content: Text(
        state.t(
          "Let's check this with a grown-up. A grown-up can open the Parent area to review settings and local data.",
          'இதை ஒரு பெரியவருடன் சரிபார்ப்போம். அமைப்புகளையும் இந்த சாதனத்தில் உள்ள தகவல்களையும் பார்க்க பெரியவர் "பெரியவர் பகுதி"யைத் திறக்கலாம்.',
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(state.t('Not now', 'இப்போது இல்லை')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(state.t('Open Parent area', 'பெரியவர் பகுதியைத் திற')),
        ),
      ],
    ),
  );
  if (goToParent != true || !context.mounted) return;
  if (onOpenParent != null) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    onOpenParent();
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          state.t(
            'Open the Parent tab to check this with a grown-up.',
            'இதை ஒரு பெரியவருடன் சரிபார்க்க "பெரியவர்" தாவலைத் திறக்கவும்.',
          ),
        ),
      ),
    );
  }
}

class DetectedObjectsScreen extends StatelessWidget {
  final AppState state;
  final List<LabelItem> items;
  final VoidCallback? onOpenParent;

  const DetectedObjectsScreen({
    super.key,
    required this.state,
    required this.items,
    this.onOpenParent,
  });

  void _openDetails(BuildContext context, LabelItem item) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StoryScreen(
          item: item,
          state: state,
          relatedItems: items,
          detectedByAi: true,
          onOpenParent: onOpenParent,
        ),
      ),
    );
  }

  void _openCatalogue(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CatalogueScreen(
          state: state,
          onOpenParent: onOpenParent,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(state.t('Things we spotted', 'நாம் கண்டவை')),
        actions: <Widget>[LanguageToggle(state: state)],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GrownUpNote(state: state),
              const SizedBox(height: 20),
              Text(
                state.t('Things we spotted', 'நாம் கண்டவை'),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              if (items.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          state.t('I’m not sure yet.',
                              'எனக்கு இன்னும் உறுதியாகத் தெரியவில்லை.'),
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          state.t(
                            'Try again, choose from the catalogue, or ask a grown-up.',
                            'மீண்டும் முயற்சிக்கவும், பட்டியலில் இருந்து தேர்ந்தெடுக்கவும், அல்லது பெரியவரிடம் கேளுங்கள்.',
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: () => askGrownUpForParent(
                              context,
                              state,
                              onOpenParent,
                            ),
                            icon: const Icon(Icons.family_restroom_outlined),
                            label: Text(
                                state.t('Ask a grown-up', 'பெரியவரிடம் கேள்')),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Text(
                  state.t(
                    'These are gentle guesses. Tap one to hear its story together.',
                    'இவை சிறு யூகங்கள். ஒன்றைத் தட்டி சேர்ந்து அதன் கதையைக் கேளுங்கள்.',
                  ),
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Semantics(
                      button: true,
                      label: state.t(item.en, item.ta),
                      child: SizedBox(
                        height: 84,
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          tileColor: theme.colorScheme.surfaceContainerHighest,
                          leading: CircleAvatar(
                            child: Icon(_iconFor(item.id)),
                          ),
                          title: Text(state.t(item.en, item.ta)),
                          subtitle: Text(
                            item.needsAdult
                                ? state.t(
                                    '${item.categoryEn} • let’s check with a grown-up',
                                    '${item.categoryTa} • பெரியவருடன் சரிபார்ப்போம்',
                                  )
                                : state.t(item.categoryEn, item.categoryTa),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _openDetails(context, item),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.refresh_outlined),
                        label: Text(state.t('Try again', 'மீண்டும் முயற்சி')),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () => _openCatalogue(context),
                        icon: const Icon(Icons.view_list_outlined),
                        label: Text(state.t('Choose from list',
                            'பட்டியலில் இருந்து தேர்ந்தெடு')),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CatalogueScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback? onOpenParent;

  const CatalogueScreen({super.key, required this.state, this.onOpenParent});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          state.t('Choose something', 'ஒன்றைத் தேர்ந்தெடுக்க'),
        ),
        actions: <Widget>[LanguageToggle(state: state)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            GrownUpNote(state: state),
            const SizedBox(height: 16),
            Semantics(
              button: true,
              label: state.t('Scan with camera', 'கேமராவுடன் ஸ்கேன் செய்'),
              child: SizedBox(
                height: 56,
                child: OutlinedButton.icon(
                  onPressed: () => _openCameraWithPermission(
                    context,
                    state,
                    onOpenParent: onOpenParent,
                  ),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(
                      state.t('Scan with camera', 'கேமராவுடன் ஸ்கேன் செய்')),
                ),
              ),
            ),
            const SizedBox(height: 20),
            ...catalogue.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  button: true,
                  label: state.t(item.en, item.ta),
                  child: SizedBox(
                    height: 72,
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      tileColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      leading: CircleAvatar(
                        child: Icon(_iconFor(item.id)),
                      ),
                      title: Text(state.t(item.en, item.ta)),
                      subtitle: Text(state.t(item.categoryEn, item.categoryTa)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => StoryScreen(
                                item: item,
                                state: state,
                                onOpenParent: onOpenParent),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StoryScreen extends StatefulWidget {
  final LabelItem item;
  final AppState state;
  final List<LabelItem> relatedItems;
  final bool detectedByAi;
  final VoidCallback? onOpenParent;

  const StoryScreen({
    super.key,
    required this.item,
    required this.state,
    this.relatedItems = const <LabelItem>[],
    this.detectedByAi = false,
    this.onOpenParent,
  });

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  int _page = 0;
  bool _sourceExpanded = false;

  @override
  void initState() {
    super.initState();
    widget.state.openStory(widget.item.id);
  }

  void _changePage(int delta) {
    setState(() {
      _page = (_page + delta).clamp(0, widget.item.pages.length - 1);
    });
  }

  Future<void> _save() async {
    await widget.state.saveDiscovery(widget.item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.state.t('Saved to your album.', 'ஆல்பத்தில் சேமிக்கப்பட்டது.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final item = widget.item;
    final page = item.pages[_page];
    return Scaffold(
      appBar: AppBar(
        title: Text(state.t(item.en, item.ta)),
        actions: <Widget>[LanguageToggle(state: state)],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GrownUpNote(state: state),
              const SizedBox(height: 20),
              if (widget.detectedByAi)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Card(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        state.t(
                          'A gentle guess from the on-device helper. Check it together with a grown-up.',
                          'இந்தச் சாதனத்தில் உள்ள உதவியாளரின் சிறு யூகம். பெரியவருடன் சேர்ந்து சரிபாருங்கள்.',
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.relatedItems.length > 1) ...[
                Text(
                  state.t('Other things we spotted', 'நாம் கண்ட மற்றவை'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final other in widget.relatedItems)
                      ActionChip(
                        avatar: Icon(_iconFor(other.id), size: 18),
                        label: Text(state.t(other.en, other.ta)),
                        onPressed: other.id == item.id
                            ? null
                            : () {
                                Navigator.of(context)
                                    .pushReplacement<void, void>(
                                  MaterialPageRoute<void>(
                                    builder: (_) => StoryScreen(
                                      item: other,
                                      state: state,
                                      relatedItems: widget.relatedItems,
                                      detectedByAi: true,
                                      onOpenParent: widget.onOpenParent,
                                    ),
                                  ),
                                );
                              },
                      ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Center(
                    child: Icon(
                      _iconFor(item.id),
                      size: 96,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      semanticLabel: state.t(item.en, item.ta),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                state.t(page.en, page.ta),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      height: 1.35,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                '${_page + 1} / ${item.pages.length}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        state.t('A little fact', 'ஒரு சிறு உண்மை'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(state.t(item.fact.en, item.fact.ta)),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () =>
                            setState(() => _sourceExpanded = !_sourceExpanded),
                        child: Text(
                          state.t(
                              'Source for grown-ups', 'பெரியவர்களுக்கு மூலம்'),
                        ),
                      ),
                      if (_sourceExpanded)
                        SelectableText(
                          item.fact.source,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (item.needsAdult)
                SizedBox(
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () => askGrownUpForParent(
                      context,
                      state,
                      widget.onOpenParent,
                    ),
                    icon: const Icon(Icons.family_restroom_outlined),
                    label: Text(
                      state.t('Ask a grown-up', 'ஒரு பெரியவரைக் கேள்'),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: Text(
                      state.t('Save discovery', 'கண்டுபிடிப்பைச் சேமி'),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: _page == 0 ? null : () => _changePage(-1),
                        child: Text(state.t('Back', 'பின்')),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: _page == item.pages.length - 1
                            ? null
                            : () => _changePage(1),
                        child: Text(state.t('Next', 'அடுத்து')),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AlbumScreen extends StatelessWidget {
  final AppState state;

  const AlbumScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final records = state.discoveries;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          GrownUpNote(state: state),
          const SizedBox(height: 20),
          Text(
            state.t('My discoveries', 'என் கண்டுபிடிப்புகள்'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          if (records.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  state.t(
                    'No discoveries saved yet. Explore with a grown-up!',
                    'இன்னும் கண்டுபிடிப்புகள் சேமிக்கப்படவில்லை. ஒரு பெரியவருடன் ஆராயுங்கள்!',
                  ),
                ),
              ),
            )
          else
            ...List<Widget>.generate(records.length, (index) {
              final record = records[index];
              final earlier = records
                  .skip(index + 1)
                  .any((other) => other.labelId == record.labelId);
              return Card(
                child: ListTile(
                  leading: Icon(_iconFor(record.labelId)),
                  title: Text(_labelName(record.labelId, state)),
                  subtitle: Text(
                    earlier
                        ? '${record.localDate} · ${state.t('Found before', 'முன்பு கண்டுபிடிக்கப்பட்டது')}'
                        : record.localDate,
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class ParentScreen extends StatefulWidget {
  final AppState state;

  const ParentScreen({super.key, required this.state});

  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  bool _gateOpen = false;
  final TextEditingController _answer = TextEditingController();
  String? _gateError;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _checkGate() {
    if (_answer.text.trim() == '9') {
      setState(() {
        _gateOpen = true;
        _gateError = null;
      });
    } else {
      setState(() => _gateError = widget.state.t(
            'That is not right. Try again.',
            'அது சரி அல்ல. மீண்டும் முயற்சிக்கவும்.',
          ));
    }
  }

  Future<void> _deleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
            widget.state.t('Delete local data?', 'உள்ளூர் தரவை அழிக்கவும்?')),
        content: Text(
          widget.state.t(
            'This removes saved discoveries, story history, reminders and local preferences on this device. It cannot be undone. Nothing is uploaded.',
            'இது இந்த சாதனத்தில் உள்ள சேமித்த கண்டுபிடிப்புகள், கதை வரலாறு, நினைவூட்டல்கள் மற்றும் உள்ளூர் விருப்பங்களை அகற்றும். மீண்டும் கொண்டு வர இயலாது. எதுவும் பதிவேற்றப்படவில்லை.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(widget.state.t('Cancel', 'ரத்து செய்')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(widget.state.t('Delete', 'அழி')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.state.deleteAllLocalData();
    if (!mounted) return;
    setState(() => _gateOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (!_gateOpen) {
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Text(
              state.t('Parent area', 'பெற்றோர் பகுதி'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      state.t(
                        'This is a small check, not a lock.',
                        'இது ஒரு சிறு சோதனை, பூட்டு அல்ல.',
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(state.t('What is 6 + 3?', '6 + 3 என்ன?')),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _answer,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: state.t('Answer', 'பதில்'),
                        border: const OutlineInputBorder(),
                        errorText: _gateError,
                      ),
                      onSubmitted: (_) => _checkGate(),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _checkGate,
                        child: Text(state.t('Continue', 'தொடர்க')),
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

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            state.t('Weekly summary', 'வார சுருக்கம்'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            state.t(
              'From saved records on this device only.',
              'இந்த சாதனத்தில் சேமித்த பதிவுகளிலிருந்து மட்டும்.',
            ),
          ),
          const SizedBox(height: 20),
          _SummaryTile(
            icon: Icons.auto_awesome_outlined,
            label: state.t('Unique discoveries', 'தனித்த கண்டுபிடிப்புகள்'),
            value: '${state.uniqueDiscoveryCount}',
          ),
          _SummaryTile(
            icon: Icons.category_outlined,
            label: state.t('Categories explored', 'ஆராய்ந்த வகைகள்'),
            value: '${state.categoryCount}',
          ),
          _SummaryTile(
            icon: Icons.menu_book_outlined,
            label: state.t('Stories revisited', 'மீண்டும் படித்த கதைகள்'),
            value: '${state.revisitedStoryCount}',
          ),
          const SizedBox(height: 24),
          Text(
            state.t('Language', 'மொழி'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => state.setLanguage(LanguageMode.en),
                    child: const Text('English'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => state.setLanguage(LanguageMode.ta),
                    child: const Text('தமிழ்'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 56,
            child: OutlinedButton.icon(
              onPressed: _deleteAll,
              icon: const Icon(Icons.delete_outline),
              label: Text(state.t('Delete local data', 'உள்ளூர் தரவை அழி')),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}

String _labelName(String id, AppState state) {
  final item = catalogueById(id);
  if (item == null) return id;
  return state.t(item.en, item.ta);
}

IconData _iconFor(String id) {
  if (id.contains('.cup.')) return Icons.emoji_food_beverage_outlined;
  if (id.contains('.ball.')) return Icons.sports_soccer_outlined;
  if (id.contains('.key.')) return Icons.key_outlined;
  if (id.contains('.cat.')) return Icons.pets;
  if (id.contains('.dog.')) return Icons.pets;
  if (id.contains('.bird.')) return Icons.flutter_dash;
  return Icons.question_mark;
}
