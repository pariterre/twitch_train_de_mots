import 'package:common/blueberry_war/models/blueberry_war_game_manager_helpers.dart';
import 'package:common/blueberry_war/widgets/blueberry_war_playing_field.dart';
import 'package:common/generic/managers/serializable_controllable_timer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:train_de_mots/blueberry_war/widgets/blueberry_war_animated_text_overlay.dart';
import 'package:train_de_mots/blueberry_war/widgets/blueberry_war_header.dart';
import 'package:train_de_mots/generic/managers/managers.dart';

class BlueberryWarGameScreen extends StatefulWidget {
  const BlueberryWarGameScreen({super.key});

  static const route = '/game-screen';

  @override
  State<BlueberryWarGameScreen> createState() => _BlueberryWarGameScreenState();
}

class _BlueberryWarGameScreenState extends State<BlueberryWarGameScreen> {
  @override
  void initState() {
    super.initState();

    final gm = Managers.instance.train;
    gm.onPaused.listen(_refresh);
    gm.onResumed.listen(_refresh);
  }

  // Dispose
  @override
  void dispose() {
    final gm = Managers.instance.train;
    gm.onPaused.cancel(_refresh);
    gm.onResumed.cancel(_refresh);

    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bwm = Managers.instance.miniGames.blueberryWar;

    return Stack(
      children: [
        Column(
          children: [
            const BlueberryWarHeader(),
            Expanded(
              child: Stack(
                children: [
                  ColorFiltered(
                    colorFilter: ColorFilter.mode(
                        Colors.black.withAlpha(50), BlendMode.srcIn),
                    child: Container(
                      color: Colors.black,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  backgroundBlendMode: BlendMode.dstOut),
                              width: BlueberryWarConfig.fieldSize.x,
                              height: BlueberryWarConfig.fieldSize.y,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1.0),
                        child: BlueberryWarPlayingField(
                          blueberries: bwm.blueberries,
                          letters: bwm.letters,
                          isRoundInProgress: bwm.roundStatus ==
                              ControllableTimerStatus.inProgress,
                          clockTicker:
                              Managers.instance.tickerManager.onClockTicked,
                          onBlueberrySlingShot: (blueberry, newVelocity) {
                            bwm.slingShot(
                                blueberry: blueberry, newVelocity: newVelocity);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const BlueberryWarAnimatedTextOverlay(),
      ],
    );
  }
}
