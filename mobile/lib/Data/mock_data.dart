class MarketRate {
  const MarketRate(this.market, this.crop, this.price, this.change, this.isUp);
  final String market;
  final String crop;
  final String price;
  final String change;
  final bool isUp;
}

class ProductItem {
  const ProductItem(this.name, this.category, this.price, this.imageAsset);
  final String name;
  final String category;
  final String price;
  final String imageAsset;
}

class ForumPost {
  const ForumPost(
    this.author,
    this.time,
    this.title,
    this.body,
    this.category,
    this.likes,
    this.replies,
  );
  final String author;
  final String time;
  final String title;
  final String body;
  final String category;
  final int likes;
  final int replies;
}

class MockData {
  static const rates = [
    MarketRate('Lahore', 'Wheat (Gandum)', 'PKR 4,200', '+1.2%', true),
    MarketRate('Multan', 'Cotton', 'PKR 8,450', '+0.8%', true),
    MarketRate('Faisalabad', 'Corn (Maize)', 'PKR 2,850', '-0.4%', false),
  ];

  static const products = [
    ProductItem(
      'DAP Fertilizer',
      'Fertilizer • 50 kg',
      'PKR 12,450',
      'assets/images/product-dap.jpg',
    ),
    ProductItem(
      'Certified Wheat Seed',
      'Seed • 40 kg',
      'PKR 5,800',
      'assets/images/product-wheat-seed.jpg',
    ),
    ProductItem(
      'Modern Tiller Tool',
      'Equipment',
      'PKR 18,900',
      'assets/images/product-tiller.jpg',
    ),
    ProductItem(
      'Urea Fertilizer',
      'Fertilizer • 50 kg',
      'PKR 4,650',
      'assets/images/product-urea.jpg',
    ),
    ProductItem(
      'Hybrid Corn Seeds',
      'Seed • 10 kg',
      'PKR 7,200',
      'assets/images/product-corn-seed.jpg',
    ),
    ProductItem(
      'Potash',
      'Fertilizer • 25 kg',
      'PKR 9,300',
      'assets/images/product-potash.jpg',
    ),
  ];

  static const posts = [
    ForumPost(
      'Muhammad Ali',
      '2h ago',
      'Yellow spots appearing on wheat leaves',
      'Has anyone seen this after recent rain? The spots are spreading in my north field.',
      'Crop Health',
      24,
      12,
    ),
    ForumPost(
      'Ayesha Malik',
      '5h ago',
      'Best irrigation schedule for early wheat',
      'Sharing the schedule that improved our yield while reducing water usage this season.',
      'Best Practices',
      41,
      18,
    ),
  ];
}
