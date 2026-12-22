import 'package:material_ui/material_ui.dart';
import 'package:__app___design_system/__app___design_system.dart';

/// L'écran du lancement, le temps de reprendre la session.
class SplashPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: __App__LoadingView());
  }
}
