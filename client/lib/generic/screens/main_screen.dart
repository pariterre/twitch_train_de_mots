import 'dart:math';

import 'package:common/generic/managers/theme_manager.dart';
import 'package:common/generic/models/game_status.dart';
import 'package:common/generic/widgets/background.dart';
import 'package:common/generic/widgets/snowfall_overlay.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:train_de_mots/generic/managers/managers.dart';
import 'package:train_de_mots/generic/managers/twitch_manager.dart';
import 'package:train_de_mots/generic/screens/between_round_screen.dart';
import 'package:train_de_mots/generic/screens/congratulation_layer.dart';
import 'package:train_de_mots/generic/screens/game_screen.dart';
import 'package:train_de_mots/generic/screens/splash_screen.dart';
import 'package:train_de_mots/generic/widgets/configuration_drawer.dart';
import 'package:train_de_mots/generic/widgets/connexion_code_sticker.dart';
import 'package:train_de_mots/generic/widgets/parchment_dialog.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  static const route = '/game-screen';

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  void initState() {
    super.initState();

    final gm = Managers.instance.train;
    gm.onRoundIsPreparing.listen(_refresh);
    gm.onNextProblemReady.listen(_refresh);
    gm.onRoundStarted.listen(_refresh);
    gm.onShowTelegram = _showMessageDialog;
    gm.onShowcaseSolutionsRequest.listen(_refresh);

    final tm = ThemeManager.instance;
    tm.onChanged.listen(_refresh);

    final dm = Managers.instance.database;
    dm.onFullyLoggedIn.listen(_refresh);
    dm.onLoggedOut.listen(_refresh);

    final em = Managers.instance.ebs;
    em.onConfirmationExtensionIsActive.listen(_isExtensionActive);
  }

  @override
  void dispose() {
    final gm = Managers.instance.train;
    gm.onRoundIsPreparing.cancel(_refresh);
    gm.onNextProblemReady.cancel(_refresh);
    gm.onRoundStarted.cancel(_refresh);
    gm.onShowcaseSolutionsRequest.cancel(_refresh);

    final tm = ThemeManager.instance;
    tm.onChanged.cancel(_refresh);

    final dm = Managers.instance.database;
    dm.onFullyLoggedIn.cancel(_refresh);
    dm.onLoggedOut.cancel(_refresh);

    final em = Managers.instance.ebs;
    em.onConfirmationExtensionIsActive.cancel(_isExtensionActive);

    super.dispose();
  }

  Future<void> _isExtensionActive(bool isActive) async {
    // Show a telegram if the extension is not active
    if (isActive) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    final messageWasAlreadyShown =
        prefs.getBool('is_extension_active_warning_message_shown') ?? false;
    if (messageWasAlreadyShown) return;

    _showMessageDialog(
        'Vous n\'avez pas activé l\'extension Twitch, par conséquent, les mini-jeux bonus seront désactivés.\n\n'
        'Vous pouvez activer l\'extension en suivant les explications disponibles dans '
        'l\'onglet "Extension Twitch" du menu de configuration.',
        allowAutoplay: false);
    await prefs.setBool('is_extension_active_warning_message_shown', true);
  }

  Future<void> _showMessageDialog(String message,
      {bool allowAutoplay = true}) async {
    final gm = Managers.instance.train;
    final cm = Managers.instance.configuration;
    final tm = ThemeManager.instance;
    final timeManager = Managers.instance.tickerManager;

    bool dialogIsClosed = false;

    void checkShouldCloseTelegram(Duration duration) {
      if (!gm.isShowingTelegram && !dialogIsClosed) {
        dialogIsClosed = true;
        Navigator.of(context).pop();
      }
    }

    timeManager.onClockTicked.listen(checkShouldCloseTelegram);

    try {
      await showDialog(
        context: context,
        builder: (context) {
          Managers.instance.sound.playTelegramReceived();

          return ParchmentDialog(
            title: 'Un télégramme pour vous!',
            content: Text(message, style: TextStyle(fontSize: tm.textSize)),
            width: 500,
            height: 600,
            acceptButtonTitle: 'Merci!',
            autoAcceptDuration: allowAutoplay && cm.autoplay
                ? const Duration(seconds: 10)
                : null,
            onAccept: gm.requestCloseTelegram,
          );
        },
      );
    } finally {
      dialogIsClosed = true;
      timeManager.onClockTicked.cancel(checkShouldCloseTelegram);
    }
  }

  void _refresh() => setState(() {});

  void _onClickedBegin() => Managers.instance.train.requestStartNewRound();

  @override
  Widget build(BuildContext context) {
    final gm = Managers.instance.train;
    final dm = Managers.instance.database;
    final im = Managers.instance.integrationManager;

    return Scaffold(
      body: Background(
        backgroundLayer: Image.asset(
          'packages/common/assets/images/train.png',
          height: MediaQuery.of(context).size.height,
          opacity: const AlwaysStoppedAnimation(0.05),
          fit: BoxFit.cover,
        ),
        snowFlakeCount: 0,
        child: Stack(
          children: [
            dm.isLoggedOut ||
                    gm.gameStatus == WordsTrainGameStatus.initializing ||
                    im.isNotConnected
                ? SplashScreen(onClickStart: _onClickedBegin)
                : Stack(
                    children: [
                      GameScreen(),
                      if (gm.gameStatus ==
                              WordsTrainGameStatus.roundPreparing ||
                          gm.gameStatus == WordsTrainGameStatus.roundReady)
                        const BetweenRoundsOverlay(),
                      const CongratulationLayer(),
                    ],
                  ),
            Builder(builder: (context) {
              return Padding(
                padding: const EdgeInsets.all(12.0),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                      onPressed: () => Scaffold.of(context).openDrawer(),
                      icon: const Icon(
                        Icons.menu,
                        color: Colors.black,
                        size: 32,
                      )),
                ),
              );
            }),
            if ((gm.gameStatus == WordsTrainGameStatus.initializing ||
                    gm.gameStatus == WordsTrainGameStatus.roundPreparing ||
                    gm.gameStatus == WordsTrainGameStatus.roundReady) &&
                im.isConnected &&
                im is NoIntegrationManager)
              ConnexionCodeSticker(code: im.connexionCode),
            IgnorePointer(
              child: SnowfallOverlay(
                snowFlakeCount: min(10 * gm.roundCount * 4, 5000),
              ),
            )
          ],
        ),
      ),
      drawer: const ConfigurationDrawer(),
    );
  }
}
