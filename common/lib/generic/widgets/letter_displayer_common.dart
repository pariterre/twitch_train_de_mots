import 'package:common/generic/managers/theme_manager.dart';
import 'package:common/generic/models/serializable_game_state.dart';
import 'package:common/generic/models/valuable_letter.dart';
import 'package:material_ui/material_ui.dart';

const double _baseLetterWidth = 80 * 0.9;
const double _baseLetterHeight = 90 * 0.9;
const double _baseLetterPadding = 4 * 0.9;
const double _baseLetterSize = 46 * 0.9;
const double _baseNumberSize = 26 * 0.9;

class LetterDisplayerCommon extends StatefulWidget {
  const LetterDisplayerCommon({
    super.key,
    required this.letterProblem,
    this.letterBuilder,
  });

  final SerializableLetterProblem letterProblem;
  final Widget Function(int)? letterBuilder;

  static double baseWidth(int letterCount) =>
      _baseLetterWidth * letterCount +
      2 * _baseLetterPadding * (letterCount + 1);

  @override
  State<LetterDisplayerCommon> createState() => _LetterDisplayerCommonState();
}

class _LetterDisplayerCommonState extends State<LetterDisplayerCommon> {
  double _sizeFactor = 1.0;

  double get _letterWidth => _baseLetterWidth * _sizeFactor;
  double get _letterHeight => _baseLetterHeight * _sizeFactor;
  double get _letterPadding => _baseLetterPadding * _sizeFactor;

  double get _letterSize => _baseLetterSize * _sizeFactor;
  double get _numberSize => _baseNumberSize * _sizeFactor;

  @override
  Widget build(BuildContext context) {
    final lp = widget.letterProblem;

    return LayoutBuilder(builder: (context, constraints) {
      _sizeFactor = constraints.maxWidth /
          LetterDisplayerCommon.baseWidth(lp.letters.length);

      return SizedBox(
        height: _letterHeight * 1.2,
        child: Stack(alignment: Alignment.center, children: [
          for (var index in lp.letters.asMap().keys)
            AnimatedPositioned(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                left: (_letterWidth + 2 * _letterPadding) *
                    lp.scrambleIndices[index],
                child: LetterWidget(
                  letter: lp.letters[index],
                  width: _letterWidth,
                  height: _letterHeight,
                  letterSize: _letterSize,
                  numberSize: _numberSize,
                  uselessStatus: lp.uselessLetterStatuses[index],
                  hiddenStatus: lp.hiddenLetterStatuses[index],
                )),
          for (var index in lp.letters.asMap().keys)
            AnimatedPositioned(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                left: (_letterWidth + 2 * _letterPadding) *
                    lp.scrambleIndices[index],
                child: SizedBox(
                  width: _letterWidth,
                  height: _letterHeight,
                  child: widget.letterBuilder != null
                      ? widget.letterBuilder!(index)
                      : null,
                )),
        ]),
      );
    });
  }
}

class LetterWidget extends StatefulWidget {
  const LetterWidget({
    super.key,
    required this.letter,
    required this.width,
    required this.height,
    required this.letterSize,
    required this.numberSize,
    required this.uselessStatus,
    required this.hiddenStatus,
  });

  final String letter;

  final double width;
  final double height;
  final double letterSize;
  final double numberSize;

  final LetterStatus uselessStatus;
  final LetterStatus hiddenStatus;

  @override
  State<LetterWidget> createState() => _LetterWidgetState();
}

class _LetterWidgetState extends State<LetterWidget> {
  @override
  void initState() {
    super.initState();

    final tm = ThemeManager.instance;
    tm.onChanged.listen(_refresh);
  }

  @override
  void dispose() {
    final tm = ThemeManager.instance;
    tm.onChanged.cancel(_refresh);

    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final tm = ThemeManager.instance;
    final valuableLetter = ValuableLetter(widget.letter);

    // Create a letter that ressemble those on a Scrabble board
    return Card(
      elevation: 5,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.uselessStatus == LetterStatus.revealed
                ? [tm.uselessLetterColorLight, tm.uselessLetterColorDark]
                : widget.hiddenStatus == LetterStatus.normal
                    ? [tm.letterColorLight, tm.letterColorDark]
                    : [tm.hiddenLetterColorLight, tm.hiddenLetterColorDark],
            stops: const [0, 0.4],
          ),
          border: Border.all(color: Colors.black),
          borderRadius: const BorderRadius.all(Radius.circular(5)),
        ),
        child: widget.hiddenStatus == LetterStatus.hidden
            ? null
            : Stack(
                children: [
                  Center(
                    child: Text(
                      valuableLetter.data,
                      style: TextStyle(
                        color: tm.textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: widget.letterSize,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 2.0, right: 4.0),
                      child: Text(
                        valuableLetter.value.toString(),
                        style: TextStyle(
                            color: tm.textColor, fontSize: widget.numberSize),
                      ),
                    ),
                  )
                ],
              ),
      ),
    );
  }
}
