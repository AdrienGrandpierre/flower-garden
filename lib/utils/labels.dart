import 'package:flutter/material.dart';

String frequencyLabel(int days) =>
    days == 1 ? 'Tous les jours' : 'Tous les $days jours';

String plural(int count, String word) => '$count $word${count > 1 ? 's' : ''}';

String capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// « 30 nov. 2026 »
String shortDateWithYear(MaterialLocalizations l, DateTime day) =>
    '${l.formatShortMonthDay(day)} ${day.year}';
