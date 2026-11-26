import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SunClockWidget extends StatefulWidget {
  final double size;
  final Color circleColor;
  final Color sunColor;
  final double? latitude; // null = автоопределение
  final double? longitude; // null = автоопределение
  final DateTime? date;

  const SunClockWidget({
    super.key,
    this.size = 100,
    this.circleColor = const Color(0xFFE3F2FD),
    this.sunColor = const Color(0xFFFFC107),
    this.latitude,
    this.longitude,
    this.date,
  });

  @override
  State<SunClockWidget> createState() => _SunClockWidgetState();
}

class _SunClockWidgetState extends State<SunClockWidget> {
  late DateTime _now;
  late int _currentMonth;
  Timer? _timer;

  // Координаты по умолчанию — Уфа
  double _lat = 54.74;
  double _lon = 55.96;

  @override
  void initState() {
    super.initState();
    _now = widget.date ?? DateTime.now();
    _currentMonth = _now.month;

    // Если координаты переданы явно — используем их
    if (widget.latitude != null && widget.longitude != null) {
      _lat = widget.latitude!;
      _lon = widget.longitude!;
    } else {
      _loadPosition();
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || widget.date != null) return;
      setState(() {
        _now = DateTime.now();
        _currentMonth = _now.month;
      });
    });
  }

  Future<void> _loadPosition() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Свежий кэш — берём его, без запросов и диалогов
    final lat = prefs.getDouble('cached_lat');
    final lon = prefs.getDouble('cached_lon');
    final ms = prefs.getInt('cached_time');

    if (lat != null && lon != null && ms != null) {
      final age = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(ms),
      );
      if (age <= const Duration(days: 1)) {
        if (mounted) {
          setState(() {
            _lat = lat;
            _lon = lon;
          });
        }
        return;
      }
    }

    // 2. Кэша нет или он устарел — запрашиваем позицию и обновляем кэш
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final newLat = position.latitude;
      final newLon = position.longitude;

      await prefs.setDouble('cached_lat', newLat);
      await prefs.setDouble('cached_lon', newLon);
      await prefs.setInt('cached_time', DateTime.now().millisecondsSinceEpoch);

      if (mounted) {
        setState(() {
          _lat = newLat;
          _lon = newLon;
        });
      }
    } catch (_) {
      // Оставляем координаты Уфы
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(widget.size, widget.size),
      painter: _SunClockPainter(
        hours: _now.hour.toDouble(),
        minutes: _now.minute.toDouble(),
        seconds: _now.second.toDouble(),
        circleColor: widget.circleColor,
        sunColor: widget.sunColor,
        currentMonth: _currentMonth,
        latitude: _lat,
        longitude: _lon,
        date: _now,
      ),
    );
  }
}

class _SunClockPainter extends CustomPainter {
  final double hours;
  final double minutes;
  final double seconds;
  final Color circleColor;
  final Color sunColor;
  final int currentMonth;
  final double latitude;
  final double longitude; // <-- НОВОЕ
  final DateTime date;

  _SunClockPainter({
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.circleColor,
    required this.sunColor,
    required this.currentMonth,
    required this.latitude,
    required this.longitude,
    required this.date,
  });

  // Уравнение времени в минутах (приближение NOAA)
  double _equationOfTime() {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays + 1;
    final b = 2 * math.pi * (dayOfYear - 81) / 365.0;
    return 9.87 * math.sin(2 * b) - 7.53 * math.cos(b) - 1.5 * math.sin(b);
  }

  // Реальный солнечный полдень в часах местного времени
  double _solarNoon() {
    // Смещение часового пояса из DateTime
    final tzOffsetHours = date.timeZoneOffset.inMinutes / 60.0;
    final tzMeridian = tzOffsetHours * 15.0; // меридиан пояса в градусах

    // Поправка: (меридиан пояса - долгота) в часах
    final longitudeCorrection = (tzMeridian - longitude) / 15.0;

    // Уравнение времени в часах
    final eotHours = _equationOfTime() / 60.0;

    return 12.0 + longitudeCorrection + eotHours;
  }

  (double sunriseHour, double sunsetHour) _calculateSunTimes() {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays + 1;
    const eclipticObliquity = 23.44;
    final solarNoon = _solarNoon(); // <-- РЕАЛЬНЫЙ ПОЛДЕНЬ

    final declination =
        eclipticObliquity * math.sin(2 * math.pi * (dayOfYear - 81) / 365);

    final latRad = latitude * math.pi / 180.0;
    final decRad = declination * math.pi / 180.0;

    final cosHourAngle = -math.tan(latRad) * math.tan(decRad);

    if (cosHourAngle <= -1.0) return (0.0, 24.0);
    if (cosHourAngle >= 1.0) return (24.0, 24.0);

    final hourAngleRad = math.acos(cosHourAngle.clamp(-1.0, 1.0));
    final hourAngleHours = hourAngleRad * 180.0 / math.pi / 15.0;

    final sunriseHour = solarNoon - hourAngleHours;
    final sunsetHour = solarNoon + hourAngleHours;

    return (sunriseHour, sunsetHour);
  }

  (double dawnHour, double duskHour) _calculateTwilightTimes() {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays + 1;
    const eclipticObliquity = 23.44;
    final solarNoon = _solarNoon(); // <-- РЕАЛЬНЫЙ ПОЛДЕНЬ

    final declination =
        eclipticObliquity * math.sin(2 * math.pi * (dayOfYear - 81) / 365);

    final latRad = latitude * math.pi / 180.0;
    final decRad = declination * math.pi / 180.0;

    final altRad = -18.0 * math.pi / 180.0;

    final cosHourAngle =
        (math.sin(altRad) - math.sin(latRad) * math.sin(decRad)) /
        (math.cos(latRad) * math.cos(decRad));

    if (cosHourAngle <= -1.0) return (0.0, 24.0);
    if (cosHourAngle >= 1.0) return (24.0, 24.0);

    final hourAngleRad = math.acos(cosHourAngle.clamp(-1.0, 1.0));
    final hourAngleHours = hourAngleRad * 180.0 / math.pi / 15.0;

    final dawnHour = solarNoon - hourAngleHours;
    final duskHour = solarNoon + hourAngleHours;

    return (dawnHour, duskHour);
  }

  String _formatTime(double h) {
    final hr = h.floor();
    final mn = ((h - hr) * 60).round().clamp(0, 59);
    return '${hr.toString().padLeft(2, '0')}:${mn.toString().padLeft(2, '0')}';
  }

  double toCanvasRadians(double h) {
    h = h % 24;
    if (h < 0) h += 24;
    return (h / 24.0) * 2 * math.pi + (math.pi / 2.0);
  }

  double _opacityAt(double t, double sunriseT, double sunsetT) {
    if (t <= 0.0 || t >= 1.0) return 0.0;
    if (t >= sunriseT && t <= sunsetT) return 0.7;
    if (t < sunriseT) {
      final p = (t / sunriseT).clamp(0.0, 1.0);
      return 0.7 * p;
    }
    final p = ((1.0 - t) / (1.0 - sunsetT)).clamp(0.0, 1.0);
    return 0.7 * p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.4;

    // 1. Фон
    final bgPaint = Paint()
      ..color = const Color(0xFFE0E0E0).withValues(alpha: 0.0)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    // 2. Сетка и галочка месяца
    final gridPaint = Paint()
      ..color = circleColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.008;

    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );

    final gridRect = Rect.fromCircle(center: center, radius: radius);
    final cellW = gridRect.width / 3;
    final cellH = gridRect.height / 4;

    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: 2 * radius / 3,
        height: 2 * radius,
      ),
      gridPaint,
    );

    final line1Y = gridRect.top + cellH * 1;
    final line2Y = gridRect.top + cellH * 2;
    final line3Y = gridRect.top + cellH * 3;

    canvas.drawLine(
      Offset(gridRect.left, line1Y),
      Offset(gridRect.right, line1Y),
      gridPaint,
    );
    canvas.drawLine(
      Offset(gridRect.left, line2Y),
      Offset(gridRect.right, line2Y),
      gridPaint,
    );
    canvas.drawLine(
      Offset(gridRect.left, line3Y),
      Offset(gridRect.right, line3Y),
      gridPaint,
    );

    final monthIndex = currentMonth - 1;
    final row = monthIndex ~/ 3;
    final col = monthIndex % 3;
    final cellCenter = Offset(
      gridRect.left + cellW * (col + 0.5),
      gridRect.top + cellH * (row + 0.5),
    );

    final checkSize = size.width * 0.03;
    final checkPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012
      ..strokeCap = StrokeCap.round;

    final checkPath = Path();
    checkPath.moveTo(cellCenter.dx - checkSize, cellCenter.dy);
    checkPath.lineTo(
      cellCenter.dx - checkSize * 0.3,
      cellCenter.dy + checkSize * 0.7,
    );
    checkPath.lineTo(
      cellCenter.dx + checkSize,
      cellCenter.dy - checkSize * 0.7,
    );
    canvas.drawPath(checkPath, checkPaint);

    canvas.restore();

    // 3. Полоса дня
    final (sunriseHour, sunsetHour) = _calculateSunTimes();
    final (dawnHour, duskHour) = _calculateTwilightTimes();

    final rect = Rect.fromCircle(center: center, radius: radius);
    final fullCircle = 2 * math.pi;

    final dawnAngle = toCanvasRadians(dawnHour);
    final sunriseAngle = toCanvasRadians(sunriseHour);
    final sunsetAngle = toCanvasRadians(sunsetHour);
    final duskAngle = toCanvasRadians(duskHour);

    double daySweep = duskAngle - dawnAngle;
    if (daySweep < 0) daySweep += fullCircle;

    // Полярная ночь
    if (sunriseHour >= 24.0 && sunsetHour >= 24.0) {
      // Ничего не рисуем
    }
    // Полярный день
    else if (sunriseHour <= 0.0 && sunsetHour >= 24.0 ||
        daySweep >= fullCircle * 0.99) {
      final dayArcPaint = Paint()
        ..color = sunColor
            .withValues(alpha: 0.7) // цвет как у солнца
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.02
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, 0, fullCircle * 0.999, false, dayArcPaint);
    }
    // Обычный день
    else {
      double normAngleInSector(double currentAngle) {
        double diff = (currentAngle - dawnAngle) % fullCircle;
        if (diff < 0) diff += fullCircle;
        if (daySweep <= 0.0001) return 0.0;
        return diff / daySweep;
      }

      final sunriseT = normAngleInSector(sunriseAngle).clamp(0.001, 0.999);
      final sunsetT = normAngleInSector(sunsetAngle).clamp(0.001, 0.999);

      const segments = 80;
      final segmentSweep = daySweep / segments;

      for (int i = 0; i < segments; i++) {
        final t = (i + 0.5) / segments;
        final opacity = _opacityAt(t, sunriseT, sunsetT);

        if (opacity < 0.01) continue;

        final segStart = dawnAngle + i * segmentSweep;
        final paint = Paint()
          ..color = sunColor
              .withValues(alpha: opacity) // цвет дуги = цвет солнца
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.02
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(rect, segStart, segmentSweep + 0.002, false, paint);
      }
    }

    // Метки только с временем (без префиксов) на дуге дня
    final smallTextSize = size.width * 0.08;
    final labelStyle = TextStyle(
      fontSize: smallTextSize,
      fontWeight: FontWeight.w500,
      color: circleColor.withValues(alpha: 0.8),
      letterSpacing: 0.2,
    );

    void drawTimeLabel(double timeHour) {
      final angle = toCanvasRadians(timeHour);
      final labelRadius = radius * 0.7;
      final lx = center.dx + labelRadius * math.cos(angle);
      final ly = center.dy + labelRadius * math.sin(angle);

      final text = _formatTime(timeHour);
      final span = TextSpan(text: text, style: labelStyle);
      final painter = TextPainter(
        text: span,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout();

      painter.paint(
        canvas,
        Offset(lx - painter.width / 2, ly - painter.height / 2),
      );
    }

    // Не рисуем метки при полярном дне/ночи
    if (!(sunriseHour >= 24.0 && sunsetHour >= 24.0) &&
        !(sunriseHour <= 0.0 && sunsetHour >= 24.0)) {
      drawTimeLabel(sunriseHour);
      drawTimeLabel(sunsetHour);
    }

    // 4. Солнце
    final totalHours = hours + (minutes + seconds / 60.0) / 60.0;
    final sunAngle = toCanvasRadians(totalHours);

    final sunX = center.dx + radius * math.cos(sunAngle);
    final sunY = center.dy + radius * math.sin(sunAngle);

    /// Находится ли момент h в пределах светового дня,
    /// корректно обрабатывает переход через полночь и полярные случаи.
    bool isSunUp(double h) {
      // Полярный день — солнце всегда над горизонтом
      if (sunriseHour <= 0.0 && sunsetHour >= 24.0) return true;
      // Полярная ночь — солнца нет вообще
      if (sunriseHour >= 24.0 && sunsetHour >= 24.0) return false;

      double norm(double v) {
        final r = v % 24.0;
        return r < 0 ? r + 24.0 : r;
      }

      final t = norm(h);
      final sr = norm(sunriseHour);
      final ss = norm(sunsetHour);

      if (sr <= ss) {
        return t >= sr && t <= ss;
      }
      // Дуга через полночь: закат «на следующий день»
      return t >= sr || t <= ss;
    }

    // Свечение — только в секторе дня (учитывая переход через полночь)
    if (isSunUp(totalHours)) {
      final glowRadius = size.width * 0.08;

      final shader = ui.Gradient.radial(
        Offset(sunX, sunY),
        glowRadius,
        [sunColor.withValues(alpha: 1.0), sunColor.withValues(alpha: 0.1)],
        [0.0, 1.0],
      );

      final glowPaint = Paint()
        ..shader = shader
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(sunX, sunY), glowRadius, glowPaint);
    }

    final sunPaint = Paint()
      ..color = sunColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(sunX, sunY), size.width * 0.03, sunPaint);

    // 5. Текст

    final hoursStr = hours.toInt().toString().padLeft(2, '0');
    final minsStr = minutes.toInt().toString().padLeft(2, '0');

    final baseHourStyle = TextStyle(
      color: circleColor,
      fontSize: size.width * 0.25,
      fontWeight: FontWeight.bold,
      letterSpacing: 1.0,
    );
    final oneDigitStyle = baseHourStyle.copyWith(color: Colors.red);

    final List<TextSpan> hourSpans = [];
    for (final char in hoursStr.split('')) {
      if (char == '1') {
        hourSpans.add(TextSpan(text: char, style: oneDigitStyle));
      } else {
        hourSpans.add(TextSpan(text: char, style: baseHourStyle));
      }
    }

    final timeSpan = TextSpan(
      children: [
        ...hourSpans,
        TextSpan(text: ':', style: baseHourStyle),
        TextSpan(text: minsStr, style: baseHourStyle),
      ],
    );

    final timePainter = TextPainter(
      text: timeSpan,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();

    final timeY = (line1Y + line3Y) / 2 - timePainter.height / 2;
    final timeX = center.dx - timePainter.width / 2;

    timePainter.paint(canvas, Offset(timeX, timeY));
  }

  @override
  bool shouldRepaint(covariant _SunClockPainter oldDelegate) {
    return oldDelegate.hours != hours ||
        oldDelegate.minutes != minutes ||
        oldDelegate.seconds != seconds ||
        oldDelegate.circleColor != circleColor ||
        oldDelegate.sunColor != sunColor ||
        oldDelegate.currentMonth != currentMonth ||
        oldDelegate.latitude != latitude ||
        oldDelegate.longitude != longitude ||
        oldDelegate.date != date;
  }
}
