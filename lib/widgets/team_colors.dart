import 'package:flutter/material.dart';

import '../models/match.dart';

/// Takım renkleri. Takımlar, maç kaydı ve istatistik ekranları ortak kullanır.
const redTeamColor = Color(0xFFD32F2F); // Colors.red.shade700
const blueTeamColor = Color(0xFF1976D2); // Colors.blue.shade700

/// [PlayerMatchStat.red] ya da [PlayerMatchStat.blue] için takım rengi.
Color teamColor(String team) =>
    team == PlayerMatchStat.red ? redTeamColor : blueTeamColor;

/// [PlayerMatchStat.red] ya da [PlayerMatchStat.blue] için takım adı.
String teamName(String team) =>
    team == PlayerMatchStat.red ? 'Kırmızı Takım' : 'Mavi Takım';
