import 'package:flutter/material.dart';

class PlayerTabs extends StatelessWidget {
  const PlayerTabs({super.key, required this.list, required this.stickers});

  final Widget list;
  final Widget stickers;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'زیرنویس‌ها'),
              Tab(text: 'استیکرها'),
            ],
          ),
          Expanded(child: TabBarView(children: [list, stickers])),
        ],
      ),
    );
  }
}
