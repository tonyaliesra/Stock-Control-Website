import 'package:flutter/material.dart';

class TonasLandingPage extends StatelessWidget {
  const TonasLandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF4F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: const Row(
          children: [
            _BrandLogo(),
            SizedBox(width: 10),
            Text(
              "TONAS",
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        actions: [
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth >= 880;
              if (!wide) {
                return Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, "/login"),
                      child: const Text("Giriş Yap"),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: () => Navigator.pushNamed(context, "/signup"),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: const Text("Kayıt Ol"),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: "Menü",
                      onSelected: (v) {
                        if (v == "login")
                          Navigator.pushNamed(context, "/login");
                        if (v == "signup")
                          Navigator.pushNamed(context, "/signup");
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: "home", child: Text("Ana Sayfa")),
                        PopupMenuItem(
                          value: "features",
                          child: Text("Özellikler"),
                        ),
                        PopupMenuItem(value: "prices", child: Text("Fiyatlar")),
                        PopupMenuItem(
                          value: "contact",
                          child: Text("İletişim"),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                  ],
                );
              }

              return Row(
                children: [
                  _TopLink(text: "Ana Sayfa", onTap: () {}),
                  _TopLink(text: "Özellikler", onTap: () {}),
                  _TopLink(text: "Fiyatlar", onTap: () {}),
                  _TopLink(text: "İletişim", onTap: () {}),
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, "/login"),
                    child: const Text("Giriş Yap"),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.pushNamed(context, "/signup"),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: const Text("Kayıt Ol"),
                  ),
                  const SizedBox(width: 14),
                ],
              );
            },
          ),
        ],
      ),

      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF4F5), Color(0xFFD5E1E3)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth >= 980;

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _LeftHero(context),
                              const SizedBox(height: 18),

                              // ✅ KATEGORİ KARTI SOL TARAF
                              const _GlassCard(child: _LeftCategoriesCard()),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        const Expanded(
                          child: _RightShowcase(showCategoriesAtBottom: false),
                        ),
                      ],
                    );
                  }

                  // Mobile: kategoriler sağ tarafta (alt kısımda) kalsın
                  return const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LeftHeroMobile(),
                      SizedBox(height: 18),
                      _RightShowcase(showCategoriesAtBottom: true),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _LeftHero(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        const Text(
          "Stok, Satış, Ödeme,\nRaporlama.\nTONAS’ta Bir Arada.",
          style: TextStyle(
            fontSize: 42,
            height: 1.12,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          "Mağaza ve e-ticaret satışlarını tek ekrandan yönet.\n"
          "Stokları takip et, raporları incele, ödemeleri kontrol et.",
          style: TextStyle(fontSize: 15, height: 1.6, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            FilledButton(
              onPressed: () => Navigator.pushNamed(context, "/signup"),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: const Text("Ücretsiz Başlayın"),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () => Navigator.pushNamed(context, "/login"),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF0F172A)),
                foregroundColor: const Color(0xFF0F172A),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: const Text("Giriş Yap"),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: const [
            _Pill("Stok Takibi"),
            _Pill("Satış Raporları"),
            _Pill("Ödeme Durumu"),
            _Pill("CSV Dışa Aktar"),
            _Pill("Hızlı Sipariş"),
            _Pill("Kâr Analizi"),
          ],
        ),
      ],
    );
  }
}

/* ---------------- Mobile left hero ---------------- */

class _LeftHeroMobile extends StatelessWidget {
  const _LeftHeroMobile();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        SizedBox(height: 10),
        Text(
          "Stok, Satış, Ödeme,\nRaporlama.\nTONAS’ta Bir Arada.",
          style: TextStyle(
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F172A),
          ),
        ),
        SizedBox(height: 12),
        Text(
          "Tek ekrandan satış ve stok yönetimi.\nRaporlarını hızlıca gör.",
          style: TextStyle(fontSize: 14, height: 1.6, color: Color(0xFF334155)),
        ),
        SizedBox(height: 12),
      ],
    );
  }
}

/* ---------------- Right side showcase ---------------- */

class _RightShowcase extends StatelessWidget {
  final bool showCategoriesAtBottom;
  const _RightShowcase({required this.showCategoriesAtBottom});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: const [
            Expanded(
              child: _GlassCard(
                child: _MetricCard(
                  title: "Günlük Satış",
                  value: "2.608₺",
                  subtitle: "Düne göre +12%",
                  showBar: true,
                ),
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: _GlassCard(
                child: _MetricCard(
                  title: "Bugün Kâr",
                  value: "1.954₺",
                  subtitle: "Özet rapor kartı",
                  showBar: false,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ✅ Büyük kart: mock dashboard + ek mini stat chip'ler
        const _GlassCard(height: 320, child: _ShowcaseHeroCard()),

        if (showCategoriesAtBottom) ...[
          const SizedBox(height: 14),
          _GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  "En Çok Satan Kategoriler",
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 12),
                _TopCategoriesWrap(
                  items: [
                    CategoryStat(
                      icon: Icons.smartphone,
                      name: "Telefon",
                      percent: 38,
                    ),
                    CategoryStat(
                      icon: Icons.laptop_mac,
                      name: "Laptop",
                      percent: 27,
                    ),
                    CategoryStat(
                      icon: Icons.headphones,
                      name: "Aksesuar",
                      percent: 20,
                    ),
                    CategoryStat(icon: Icons.tv, name: "TV & Ses", percent: 15),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/* ---------------- Left categories card ---------------- */

class _LeftCategoriesCard extends StatelessWidget {
  const _LeftCategoriesCard();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          "En Çok Satan Kategoriler",
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        SizedBox(height: 12),
        _TopCategoriesWrap(
          items: [
            CategoryStat(icon: Icons.smartphone, name: "Telefon", percent: 38),
            CategoryStat(icon: Icons.laptop_mac, name: "Laptop", percent: 27),
            CategoryStat(icon: Icons.headphones, name: "Aksesuar", percent: 20),
            CategoryStat(icon: Icons.tv, name: "TV & Ses", percent: 15),
          ],
        ),
        SizedBox(height: 10),
        Text(
          "Son 7 günün satış dağılımı",
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
      ],
    );
  }
}

/* ---------------- UI parçaları ---------------- */

class _BrandLogo extends StatelessWidget {
  const _BrandLogo();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 34,
        height: 34,
        color: const Color(0xFF0F172A),
        child: Image.asset(
          "assets/tonas_logo.png",
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.grid_view_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
      ),
    );
  }
}

class _TopLink extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _TopLink({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final double? height;
  const _GlassCard({required this.child, this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.62),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.80)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.70),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.80)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }
}

/* ---------------- Metric cards ---------------- */

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final bool showBar;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.showBar,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text(
          value,
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(subtitle, style: const TextStyle(color: Color(0xFF64748B))),
        if (showBar) ...[const SizedBox(height: 12), const _TinyBar()],
      ],
    );
  }
}

class _TinyBar extends StatelessWidget {
  const _TinyBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 10,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(999),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: 0.68,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF2DD4BF),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}

/* ---------------- Big showcase card ---------------- */

class _ShowcaseHeroCard extends StatelessWidget {
  const _ShowcaseHeroCard();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),

        Align(
          alignment: Alignment.center,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.55),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white.withOpacity(0.8)),
            ),
            child: const Icon(
              Icons.code_rounded,
              size: 64,
              color: Color(0xFF0F172A),
            ),
          ),
        ),

        Positioned(
          left: 14,
          top: 14,
          child: _Badge(
            text: "Günlük Satış",
            value: "2.608₺",
            icon: Icons.trending_up,
          ),
        ),

        Positioned(
          right: 14,
          top: 14,
          child: _MiniCard(title: "Bugün", big: "14", sub: "Şub"),
        ),

        // ✅ TARİH KARTININ ALTINA KÜÇÜK STATISTIC CHIP'LER
        Positioned(
          right: 14,
          top: 118,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              _MiniStatChip(
                icon: Icons.inventory_2_outlined,
                label: "Aktif Ürün",
                value: "128",
              ),
              SizedBox(height: 8),
              _MiniStatChip(
                icon: Icons.local_shipping_outlined,
                label: "Sipariş",
                value: "24",
              ),
              SizedBox(height: 8),
              _MiniStatChip(
                icon: Icons.sync_alt,
                label: "İade Oranı",
                value: "%2.1",
              ),
            ],
          ),
        ),

        Positioned(left: 14, bottom: 14, child: _MiniChartCard()),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0F172A).withOpacity(0.06)
      ..strokeWidth = 1;

    const step = 26.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Badge extends StatelessWidget {
  final String text;
  final String value;
  final IconData icon;

  const _Badge({required this.text, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.70),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.85)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF0F172A)),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  final String title;
  final String big;
  final String sub;

  const _MiniCard({required this.title, required this.big, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.60)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(
            big,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          Text(sub, style: const TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MiniStatChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.70),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.85)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF0F172A)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniChartCard extends StatelessWidget {
  const _MiniChartCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.70),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Haftalık Trend",
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 54,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final h = [18.0, 26.0, 16.0, 34.0, 22.0, 46.0, 40.0][i];
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      height: h,
                      decoration: BoxDecoration(
                        color: const Color(
                          0xFF2DD4BF,
                        ).withOpacity(i == 6 ? 0.95 : 0.55),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Son 7 gün satış/kâr özeti",
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

/* ----------- Categories ----------- */

class CategoryStat {
  final IconData icon;
  final String name;
  final int percent;

  const CategoryStat({
    required this.icon,
    required this.name,
    required this.percent,
  });
}

class _TopCategoriesWrap extends StatelessWidget {
  final List<CategoryStat> items;
  const _TopCategoriesWrap({required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 10.0;
        final maxW = c.maxWidth;

        const minTileW = 170.0;
        int perRow = (maxW / (minTileW + gap)).floor();
        perRow = perRow.clamp(1, 4);

        final tileW = (maxW - gap * (perRow - 1)) / perRow;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items
              .map(
                (e) => SizedBox(
                  width: tileW,
                  child: _CategoryTile(item: e),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final CategoryStat item;
  const _CategoryTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(item.icon, size: 18, color: const Color(0xFF0F172A)),
          const SizedBox(height: 8),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "%${item.percent}",
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: (item.percent.clamp(0, 100)) / 100.0,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF2DD4BF)),
            ),
          ),
        ],
      ),
    );
  }
}
