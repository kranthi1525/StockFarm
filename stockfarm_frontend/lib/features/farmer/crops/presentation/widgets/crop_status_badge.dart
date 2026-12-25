import 'package:flutter/material.dart';

class CropStatusBadge extends StatelessWidget{

  final String status;

  final bool isActive;

  const CropStatusBadge({
    super.key,
    required this.status,
    this.isActive = true,
  });

  @override
  Widget build(BuildContext context){

    Color color;
    IconData icon;

    final currentStatus = isActive ? status : 'inactive';

    switch(currentStatus){

      case 'approved':
      case 'published':
      case 'cultivating':
      case 'complete':

        color = const Color(0xFF214D35);
        icon = Icons.check_circle_outline;
        break;

      case 'pending':
      case 'paused':
      case 'harvest_ready':

        color = Colors.orange.shade800;
        icon = Icons.schedule;
        break;

      case 'rejected':
      case 'failed':
      case 'cancelled':

        color = Colors.red.shade700;
        icon = Icons.error_outline;
        break;

      case 'planned':

        color = Colors.blue.shade700;
        icon = Icons.calendar_today_outlined;
        break;

      case 'harvested':

        color = Colors.brown;
        icon = Icons.agriculture_outlined;
        break;

      case 'inactive':
      case 'closed':

        color = Colors.grey.shade700;
        icon = Icons.block;
        break;

      default:

        color = Colors.blueGrey;
        icon = Icons.edit_document;
    } 

    final label = currentStatus
        .split('_')
        .where((word) => word.isNotEmpty)
        .map(
          (word) =>
              '${word[0].toUpperCase()}'
              '${word.substring(1)}',
        )
        .join(' ');

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),

      decoration: BoxDecoration(
        color: color.withValues(alpha:0.10),
        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),

          const SizedBox(width: 5,),

          Text(
            label,

            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}