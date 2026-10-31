import 'package:flutter/material.dart';

import '../models/match.dart';
import '../theme/app_colors.dart';

/// [PlayerMatchStat.red] ya da [PlayerMatchStat.blue] için takım rengi
/// (temadan).
Color teamColor(BuildContext context, String team) =>
    context.appColors.team(team);

/// [PlayerMatchStat.red] ya da [PlayerMatchStat.blue] için takım adı.
String teamName(String team) =>
    team == PlayerMatchStat.red ? 'Kırmızı Takım' : 'Mavi Takım';
