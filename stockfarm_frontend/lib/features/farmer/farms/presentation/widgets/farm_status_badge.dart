import 'package:flutter/material.dart';

class FarmStatusBadge extends StatelessWidget {

  final String status;

  final bool isActive;

  const FarmStatusBadge({

    super.key,
    required this.status,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context){

    late Color color;

    late String label;

    late IconData icon;

    if(!isActive){

      color = Colors.grey;

      label = 'Inactive';

      icon = Icons.block;
      
    } else {

      switch(status) {

        case 'approved':

          color = const Color(0xFF214D35);
          label = 'Approved';
          icon = Icons.verified_outlined;
          break;


        case 'pending':

          color = const Color(0xFFB7791F);
          label = 'Pending Verification';
          icon = Icons.schedule;
          break;


        case 'rejected':

          color = Colors.red.shade700;
          label = 'Rejected';
          icon = Icons.error_outline;
          break;


        default:

          color = Colors.blueGrey;
          label = 'Draft';
          icon = Icons.edit_document;
      }
    }

    return Container(

      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),

      decoration: BoxDecoration(

        color: color.withValues(alpha: 0.10),

        borderRadius:  BorderRadius.circular(20),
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
              color: color,

              fontSize: 11,

              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}