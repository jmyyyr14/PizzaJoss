import 'package:flutter/material.dart';
import 'game_level_screen.dart';
import 'level_config.dart';

class Level3Screen extends StatelessWidget {
  const Level3Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return const GameLevelScreen(config: LevelConfig.level3);
  }
}
