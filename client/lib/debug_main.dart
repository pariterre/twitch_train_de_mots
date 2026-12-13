import 'package:common/generic/widgets/background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:train_de_mots/generic/managers/managers.dart';
import 'package:twitch_manager/twitch_app.dart';

void main() {
  runApp(const GlobalTicker());
}

class GlobalTicker extends StatefulWidget {
  const GlobalTicker({super.key});

  @override
  State<GlobalTicker> createState() => _GlobalTickerState();
}

class _GlobalTickerState extends State<GlobalTicker>
    with SingleTickerProviderStateMixin {
  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
        future: Managers.initialize(
          vsync: this,
          twitchAppInfo: TwitchAppInfo(
            appName: 'Train de mots',
            twitchClientId: '75yy5xbnj3qn2yt27klxrqm6zbbr4l',
            scope: const [
              TwitchAppScope.chatRead,
              TwitchAppScope.readFollowers,
            ],
            twitchRedirectUri: Uri.https(
                'twitchauthentication.pariterre.net', 'twitch_redirect.html'),
            authenticationServerUri:
                Uri.https('twitchserver.pariterre.net:3000', 'token'),
            authenticationFlow: TwitchAuthenticationFlow.implicit,
            ebsUri: Uri.parse('ws://localhost:3011'),
          ),
        ),
        builder: (context, state) {
          return const MaterialApp(home: DebugScreen());
        });
  }
}

class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  static const route = '/debug-screen';

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  Future<void> _setTwitchManager() async {
    await Managers.instance.twitch.connect(context: context);
    setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Managers.instance.integrationManager.isNotConnected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _setTwitchManager());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: Background(
      backgroundLayer: Image.asset(
        'packages/common/assets/images/train.png',
        height: MediaQuery.of(context).size.height,
        opacity: const AlwaysStoppedAnimation(0.05),
        fit: BoxFit.cover,
      ),
      child: Managers.instance.integrationManager.debugOverlay(
        child: const Center(child: Text('Coucou')),
      ),
    ));
  }
}
