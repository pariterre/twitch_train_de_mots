import 'dart:math';

import 'package:common/fix_tracks/models/serializable_fix_tracks_game_state.dart';
import 'package:common/fix_tracks/widgets/fix_tracks_game_grid.dart';
import 'package:common/generic/managers/theme_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:frontend/managers/game_manager.dart';
import 'package:frontend/managers/twitch_manager.dart';
import 'package:frontend/widgets/frontend_text_input.dart';

class FixTracksPlayScreen extends StatelessWidget {
  const FixTracksPlayScreen({super.key, required this.showTextInput});

  final bool showTextInput;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 20.0),
            child: Container(
              constraints: BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20.0),
                child: Column(
                  children: [
                    _Header(),
                    if (showTextInput)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        child: FrontendTextInput(
                          onWordSubmitted:
                              GameManager.instance.miniGameState.isGameOver
                                  ? null
                                  : (text) =>
                                      IntegrationManager.instance.tryWord(text),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
              child: Padding(
            padding: EdgeInsets.only(bottom: 12.0),
            child: _TrackGrid(),
          )),
        ],
      ),
    );
  }
}

class _TrackGrid extends StatefulWidget {
  const _TrackGrid();

  @override
  State<_TrackGrid> createState() => _TrackGridState();
}

class _TrackGridState extends State<_TrackGrid> {
  @override
  void initState() {
    super.initState();

    final gm = GameManager.instance;
    gm.onMiniGameStateUpdated.listen(refresh);
  }

  @override
  void dispose() {
    super.dispose();

    final gm = GameManager.instance;
    gm.onMiniGameStateUpdated.cancel(refresh);
  }

  void refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final mgm =
        GameManager.instance.miniGameState as SerializableFixTracksGameState;

    return Center(
      child: FixTracksGameGrid(
        rowCount: mgm.grid.rowCount,
        columnCount: mgm.grid.columnCount,
        getTileAt: (row, col) => mgm.grid.tileAt(row: row, col: col),
      ),
    );
  }
}

class _Header extends StatefulWidget {
  const _Header();

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  Duration _previousTimeRemaining = Duration.zero;

  @override
  void initState() {
    super.initState();

    final gm = GameManager.instance;
    gm.onMiniGameStateUpdated.listen(_refresh);
    gm.tickerManager.onClockTicked.listen(_onClockTicked);
  }

  @override
  void dispose() {
    final gm = GameManager.instance;
    gm.onMiniGameStateUpdated.cancel(_refresh);
    gm.tickerManager.onClockTicked.cancel(_onClockTicked);

    super.dispose();
  }

  void _refresh() => setState(() {});

  void _onClockTicked(Duration deltaTime) {
    if (!mounted) return;

    final mgm = GameManager.instance.miniGameState;
    final timeRemaining = mgm.roundTimer.timeRemaining ?? Duration.zero;

    if (_previousTimeRemaining.inSeconds != timeRemaining.inSeconds) {
      _previousTimeRemaining = timeRemaining;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final mgm =
        GameManager.instance.miniGameState as SerializableFixTracksGameState;
    final tm = ThemeManager.instance;
    final nextSegment = mgm.grid.nextEmptySegment;

    return LayoutBuilder(builder: (context, constraints) {
      final time = max((mgm.roundTimer.timeRemaining?.inSeconds ?? -1) + 1, 0);

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Temps restant $time',
              style: tm.textFrontendSc
                  .copyWith(fontSize: constraints.maxWidth * 0.05)),
          Text(
            nextSegment == null
                ? 'Au bout du rail!'
                : 'Prochain mot: ${nextSegment.length} lettres',
            style: tm.textFrontendSc
                .copyWith(fontSize: constraints.maxWidth * 0.05),
          ),
        ],
      );
    });
  }
}
