import 'package:flutter/material.dart';
import '../../../data/dummy_data.dart';
import '../../../theme/app_theme.dart';

class FaqScreen extends StatelessWidget {
  FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Frequently Asked Questions')),
      body: ListView.separated(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20),
        itemCount: faqItems.length,
        separatorBuilder: (_, __) => SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = faqItems[index];
          return Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ExpansionTile(
                iconColor: AppColors.gold,
                collapsedIconColor: AppColors.slate,
                title: Text(
                  item['q'] ?? '',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['a'] ?? '',
                    style: TextStyle(color: AppColors.slate, height: 1.5),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
