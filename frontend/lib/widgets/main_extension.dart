import 'dart:math';

import 'package:common/generic/managers/global_ticker_manager.dart';
import 'package:common/generic/models/game_status.dart';
import 'package:common/generic/models/mini_games.dart';
import 'package:common/generic/widgets/background.dart';
import 'package:common/generic/widgets/snowfall_overlay.dart';
import 'package:material_ui/material_ui.dart';
import 'package:frontend/managers/game_manager.dart';
import 'package:frontend/managers/twitch_manager.dart';
import 'package:frontend/screens/blueberry_war_play_screen.dart';
import 'package:frontend/screens/connect_no_integration_screen.dart';
import 'package:frontend/screens/fix_tracks_play_screen.dart';
import 'package:frontend/screens/minimal_screen.dart';
import 'package:frontend/screens/non_authorized_twitch_screen.dart';
import 'package:frontend/screens/play_screen.dart';
import 'package:frontend/screens/treasure_hunt_play_screen.dart';
import 'package:frontend/screens/waiting_screen.dart';
import 'package:frontend/screens/warehouse_cleaning_play_screen.dart';
import 'package:frontend/widgets/opaque_on_hover.dart';
import 'package:frontend/widgets/pause_overlay.dart';
import 'package:frontend/widgets/resized_box.dart';

class MainExtension extends StatefulWidget {
  const MainExtension({
    super.key,
    required this.isFullScreen,
    required this.isMobile,
    required this.showTextInput,
    required this.alwaysOpaque,
    required this.canBeHidden,
  });

  final bool isFullScreen;
  final bool isMobile;
  final bool showTextInput;
  final bool alwaysOpaque;
  final bool canBeHidden;

  @override
  State<MainExtension> createState() => _MainExtensionState();
}

class _MainExtensionState extends State<MainExtension>
    with SingleTickerProviderStateMixin {
  late bool _shouldHide = widget.canBeHidden;

  void _reloadOnConnection() {
    if (IntegrationManager.instance is TwitchIntegrationManager) {
      (IntegrationManager.instance as TwitchIntegrationManager)
          .onHasConnected
          .cancel(_reloadOnConnection);
    } else if (IntegrationManager.instance is NoIntegrationManager) {
      (IntegrationManager.instance as NoIntegrationManager)
          .onHasConnected
          .cancel(_reloadOnConnection);
    }
    setState(() {});
  }

  @override
  void initState() {
    super.initState();

    final gm = GameManager.instance;
    gm.initialize(tickerManager: GlobalTickerManager(vsync: this));
    gm.onGameStatusUpdated.listen(_updateStatus);
    gm.onRoundUpdated.listen(_refresh);
  }

  @override
  void dispose() {
    final gm = GameManager.instance;
    gm.onGameStatusUpdated.cancel(_updateStatus);
    gm.onRoundUpdated.cancel(_refresh);

    super.dispose();
  }

  void _refresh() => setState(() {});

  void _updateStatus() {
    // Check if we should hide the extension
    final gm = GameManager.instance;

    // If the status hasn't changed, do nothing
    final shouldHide = gm.status == WordsTrainGameStatus.uninitialized ||
        !gm.shouldShowExtension;
    if (shouldHide == _shouldHide) return;

    setState(() {
      _shouldHide = shouldHide;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mainWidget = _MainWindow(
      initialSize: (widget.isFullScreen)
          ? null
          : Size(MediaQuery.of(context).size.width * 0.20,
              MediaQuery.of(context).size.width * 0.30),
      child: FutureBuilder(
          future: IntegrationManager.instance.onHasInitialized,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final im = IntegrationManager.instance;

            if (!im.userHasGrantedIdAccess) {
              if (im is TwitchIntegrationManager) {
                im.onHasConnected.listen(_reloadOnConnection);
              }
              return const NonAuthorizedTwitchScreen();
            }

            if (im is NoIntegrationManager && im.isNotConnected) {
              im.onHasConnected.listen(_reloadOnConnection);
              return const ConnectNoIntegrationScreen();
            }

            return _MainScreen(
                isMobile: widget.isMobile, showTextInput: widget.showTextInput);
          }),
    );

    return MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: widget.canBeHidden && _shouldHide
            ? null
            : widget.alwaysOpaque
                ? mainWidget
                : OpaqueOnHover(
                    opacityMin: GameManager.instance.isRoundRunning ? 0.1 : 0.5,
                    opacityMax: 1.0,
                    child: mainWidget,
                  ),
      ),
    );
  }
}

class _MainWindow extends StatelessWidget {
  const _MainWindow({
    required this.initialSize,
    required this.child,
  });

  final Size? initialSize;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mainWidget = _MainContainer(child: child);
    const draggingWidget = _MainContainer(child: MinimalScreen());

    return initialSize == null
        ? mainWidget
        : ResizedBox(
            initialTop: MediaQuery.of(context).size.height * 0.1,
            minTop: 0,
            maxTop: MediaQuery.of(context).size.height - 50,
            initialLeft: 20,
            minLeft: 0,
            maxLeft: MediaQuery.of(context).size.width - 50,
            initialWidth: initialSize!.width,
            initialHeight: initialSize!.height,
            borderWidth: 2,
            minimizedChild: draggingWidget,
            preserveAspectRatio: true,
            decoration: const BoxDecoration(color: Colors.black),
            canMinimize: true,
            child: mainWidget,
          );
  }
}

class _MainContainer extends StatelessWidget {
  const _MainContainer({
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Background(
      backgroundLayer: Opacity(
        opacity: 0.05,
        child: Image.asset(
          'packages/common/assets/images/train.png',
          height: MediaQuery.of(context).size.height,
          fit: BoxFit.cover,
        ),
      ),
      snowFlakeCount: 0,
      child: child,
    );
  }
}

class _MainScreen extends StatefulWidget {
  const _MainScreen({
    required this.isMobile,
    required this.showTextInput,
  });

  final bool isMobile;
  final bool showTextInput;

  @override
  State<_MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<_MainScreen> {
  @override
  void initState() {
    super.initState();

    final gm = GameManager.instance;
    gm.onGameStatusUpdated.listen(_refresh);
  }

  @override
  void dispose() {
    final gm = GameManager.instance;
    gm.onGameStatusUpdated.cancel(_refresh);

    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final gm = GameManager.instance;

    final playScreen = switch (GameManager.instance.status) {
      WordsTrainGameStatus.uninitialized ||
      WordsTrainGameStatus.initializing ||
      WordsTrainGameStatus.roundPreparing ||
      WordsTrainGameStatus.roundReady ||
      WordsTrainGameStatus.roundEnding =>
        const WaitingScreen(),
      WordsTrainGameStatus.roundStarted => gm.isRoundAMiniGame
          ? switch (GameManager.instance.currentMiniGameType!) {
              MiniGames.none => throw Exception('Invalid mini game: none'),
              MiniGames.treasureHunt =>
                TreasureHuntPlayScreen(showTextInput: widget.showTextInput),
              MiniGames.blueberryWar => BlueberryWarPlayScreen(
                  showTextInput: widget.showTextInput,
                ),
              MiniGames.warehouseCleaning => WarehouseCleaningPlayScreen(
                  showTextInput: widget.showTextInput),
              MiniGames.fixTracks => FixTracksPlayScreen(
                  showTextInput: widget.showTextInput,
                ),
            }
          : PlayScreen(
              isMobile: widget.isMobile, showTextInput: widget.showTextInput),
    };

    return Stack(children: [
      playScreen,
      gm.isPaused ? const PauseOverlay() : Container(),
      IgnorePointer(
        child: SnowfallOverlay(
          snowFlakeCount: min(10 * gm.currentRound * 4, 5000),
        ),
      )
    ]);
  }
}
