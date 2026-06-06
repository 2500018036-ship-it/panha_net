import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum NotifPriority { pengumuman, info, penting }

class AppNotification {
  final int id;
  final String title;
  final String body;
  final String date;
  final NotifPriority priority;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.date,
    required this.priority,
  });
}

final List<AppNotification> appNotifications = [
  AppNotification(
    id: 1,
    title: 'Libur Hari Raya Idul Fitri',
    body:
        'Perusahaan akan libur pada 29 Maret – 5 April 2026. Harap selesaikan pekerjaan sebelum tanggal tersebut.',
    date: '15 Mar 2026',
    priority: NotifPriority.info,
  ),
  AppNotification(
    id: 2,
    title: 'Pembaruan Sistem Absensi',
    body:
        'Sistem absensi akan mengalami maintenance pada Sabtu, 22 Maret 2026 pukul 00:00 – 04:00 WIB.',
    date: '12 Mar 2026',
    priority: NotifPriority.pengumuman,
  ),
  AppNotification(
    id: 3,
    title: 'Wajib Update Aplikasi',
    body:
        'Harap segera update aplikasi ke versi terbaru untuk mendapatkan fitur absensi GPS yang lebih akurat.',
    date: '10 Mar 2026',
    priority: NotifPriority.penting,
  ),
];

class _C {
  static const bg = Color(0xFFF4F6FA);
  static const surface = Colors.white;
  static const ink = Color(0xFF0F172A);
  static const inkMid = Color(0xFF64748B);
  static const inkLight = Color(0xFFADB5C7);
  static const divider = Color(0xFFEAECF2);
  static const accent = Color(0xFF1D4ED8);
  static const accentSoft = Color(0xFFEFF3FF);
  static const green = Color(0xFF059669);
  static const greenSoft = Color(0xFFECFDF5);
  static const orange = Color(0xFFD97706);
  static const orangeSoft = Color(0xFFFFFBEB);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEF2F2);
  static const gradStart = Color(0xFF0B1F5E);
  static const gradEnd = Color(0xFF1E56B0);

  static List<BoxShadow> get card => [
    BoxShadow(
      color: const Color(0xFF0F172A).withOpacity(0.06),
      blurRadius: 12,
      offset: const Offset(0, 3),
    ),
  ];
}

Future<void> showPentingPopupIfNeeded(BuildContext context) async {
  final urgent = appNotifications
      .where((n) => n.priority == NotifPriority.penting)
      .toList();
  if (urgent.isEmpty) return;

  await showDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withOpacity(0.65),
    builder: (_) => _UrgentPopup(notification: urgent.first),
  );
}

class _UrgentPopup extends StatefulWidget {
  final AppNotification notification;
  const _UrgentPopup({required this.notification});

  @override
  State<_UrgentPopup> createState() => _UrgentPopupState();
}

class _UrgentPopupState extends State<_UrgentPopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    await _ctrl.reverse();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: ScaleTransition(
          scale: _scale,
          child: Container(
            decoration: BoxDecoration(
              color: _C.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: _C.red.withOpacity(0.18),
                  blurRadius: 40,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFB91C1C), Color(0xFFEF4444)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.campaign_rounded,
                          size: 28,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                          ),
                        ),
                        child: const Text(
                          '⚠  NOTIFIKASI PENTING',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.notification.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Text(
                    widget.notification.body,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: _C.inkMid,
                      height: 1.6,
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 11,
                        color: _C.inkLight,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.notification.date,
                        style: const TextStyle(
                          fontSize: 11,
                          color: _C.inkLight,
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, color: _C.divider),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _dismiss().then((_) {
                              if (context.mounted) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const NotificationsPage(),
                                  ),
                                );
                              }
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _C.accent,
                            side: const BorderSide(color: _C.accent),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Lihat Detail',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      Expanded(
                        child: ElevatedButton(
                          onPressed: _dismiss,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _C.red,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'OK, Mengerti',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  static const _tabs = ['Semua', 'Penting', 'Info', 'Pengumuman'];

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _tab = TabController(length: _tabs.length, vsync: this);
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  List<AppNotification> get _filtered {
    switch (_tab.index) {
      case 1:
        return appNotifications
            .where((n) => n.priority == NotifPriority.penting)
            .toList();
      case 2:
        return appNotifications
            .where((n) => n.priority == NotifPriority.info)
            .toList();
      case 3:
        return appNotifications
            .where((n) => n.priority == NotifPriority.pengumuman)
            .toList();
      default:
        return List.from(appNotifications);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildTabBar(),
                const SizedBox(height: 16),
                ..._buildList(),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 120,
      backgroundColor: _C.gradStart,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Notifikasi',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_C.gradStart, _C.gradEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.04),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Pusat Notifikasi',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${appNotifications.length} notifikasi tersimpan',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),

                      Builder(
                        builder: (_) {
                          final count = appNotifications
                              .where((n) => n.priority == NotifPriority.penting)
                              .length;
                          if (count == 0) return const SizedBox.shrink();
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _C.red.withOpacity(0.85),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$count Penting',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _C.card,
      ),
      child: TabBar(
        controller: _tab,
        indicator: BoxDecoration(
          color: _C.accent,
          borderRadius: BorderRadius.circular(8),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: _C.inkMid,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
        tabs: _tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }

  List<Widget> _buildList() {
    final list = _filtered;
    if (list.isEmpty) {
      return [
        const SizedBox(height: 60),
        Center(
          child: Column(
            children: [
              Icon(
                Icons.notifications_off_outlined,
                size: 48,
                color: _C.inkLight,
              ),
              const SizedBox(height: 12),
              const Text(
                'Tidak ada notifikasi',
                style: TextStyle(
                  fontSize: 14,
                  color: _C.inkLight,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    return list.map((n) => _NotifCard(notification: n)).toList();
  }
}

class _NotifCard extends StatelessWidget {
  final AppNotification notification;
  const _NotifCard({required this.notification});

  @override
  Widget build(BuildContext context) {
    final p = notification.priority;

    final Color borderColor;
    final Color bgColor;
    final Color iconColor;
    final Color titleColor;
    final IconData typeIcon;
    final String typeLabel;

    switch (p) {
      case NotifPriority.penting:
        borderColor = _C.red.withOpacity(0.3);
        bgColor = _C.redSoft;
        iconColor = _C.red;
        titleColor = _C.red;
        typeIcon = Icons.campaign_rounded;
        typeLabel = 'PENTING';
        break;
      case NotifPriority.info:
        borderColor = _C.orange.withOpacity(0.3);
        bgColor = _C.orangeSoft;
        iconColor = _C.orange;
        titleColor = _C.orange;
        typeIcon = Icons.info_outline_rounded;
        typeLabel = 'INFO';
        break;
      case NotifPriority.pengumuman:
      default:
        borderColor = _C.accent.withOpacity(0.2);
        bgColor = _C.accentSoft;
        iconColor = _C.accent;
        titleColor = _C.accent;
        typeIcon = Icons.announcement_outlined;
        typeLabel = 'PENGUMUMAN';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: iconColor.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(typeIcon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: iconColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        typeLabel,
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: iconColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 10,
                          color: _C.inkLight,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          notification.date,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: _C.inkLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  notification.title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  notification.body,
                  style: const TextStyle(
                    fontSize: 12,
                    color: _C.inkMid,
                    height: 1.55,
                  ),
                ),

                if (p == NotifPriority.penting) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _C.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _C.red.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.info_outline, size: 11, color: _C.red),
                        SizedBox(width: 4),
                        Text(
                          'Notifikasi ini muncul sebagai popup wajib baca',
                          style: TextStyle(
                            fontSize: 10,
                            color: _C.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
