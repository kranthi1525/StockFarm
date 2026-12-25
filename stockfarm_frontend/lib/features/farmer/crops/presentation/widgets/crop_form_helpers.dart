import 'package:flutter/material.dart';

const cropPrimaryColor = Color(0xFF214D35);

const cropBackgroundColor = Color(0xFFF7F7EE);

String formatCropDate(DateTime date) {
  final year = date.year.toString();
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '$year-$month-$day';
}

String formatCropDateTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');

  return '${formatCropDate(date)} $hour:$minute:00';
}

DateTime cropNowIST() {
  final now = DateTime.now()
      .toUtc()
      .add(const Duration(hours: 5, minutes: 30));

  return DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
    now.second,
  );
}

InputDecoration cropInputDecoration(
  String label, {
  String? hint,
  IconData? icon,
  String? suffix,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    suffixText: suffix,

    prefixIcon: icon == null
        ? null
        : Icon(icon),

    filled: true,
    fillColor: Colors.white,

    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
    ),

    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: Colors.grey.shade300,
      ),
    ),

    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: cropPrimaryColor,
        width: 1.5,
      ),
    ),
  );
}

void showCropMessage(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),

      backgroundColor: isError
          ? Colors.red.shade700
          : cropPrimaryColor,
    ),
  );
}

String cropDisplayLabel(String value) {
  return value
      .split('_')
      .where((word) => word.isNotEmpty)
      .map(
        (word) =>
            '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');
}