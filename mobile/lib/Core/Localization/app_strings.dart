/// Shared domain, enum, location, weather, disease, and validator translations.
class AppStrings {
  static String formatMoney(dynamic amount, {required bool isUrdu}) {
    final value = amount?.toString() ?? '';
    return isUrdu ? '$value روپے' : 'PKR $value';
  }

  static String unit(String raw, {required bool isUrdu}) {
    if (!isUrdu) return raw;
    switch (raw.trim().toLowerCase()) {
      case 'kg':
      case 'kgs':
        return 'کلوگرام';
      case 'bag':
      case 'bags':
        return 'بوری';
      case 'ton':
      case 'tons':
        return 'ٹن';
      case 'maund':
      case 'maunds':
      case 'mann':
        return 'من';
      case 'acre':
        return 'ایکڑ';
      case 'hectare':
        return 'ہیکٹر';
      case 'kanal':
        return 'کنال';
      default:
        return raw;
    }
  }

  static String orderStatus(String status, {required bool isUrdu}) {
    if (!isUrdu) return status;
    switch (status.trim().toUpperCase()) {
      case 'PLACED':
        return 'آرڈر ہو گیا';
      case 'CONFIRMED':
        return 'تصدیق شدہ';
      case 'DISPATCHED':
        return 'روانہ کر دیا گیا';
      case 'DELIVERED':
        return 'پہنچا دیا گیا';
      case 'CANCELLED':
        return 'منسوخ';
      default:
        return status;
    }
  }

  static String listingStatus(String status, {required bool isUrdu}) {
    switch (status.trim().toUpperCase()) {
      case 'PENDING_APPROVAL':
        return isUrdu ? 'زیرِ غور' : 'Pending';
      case 'ACTIVE':
        return isUrdu ? 'فعال' : 'Active';
      case 'REJECTED':
        return isUrdu ? 'مسترد' : 'Rejected';
      case 'SOLD':
        return isUrdu ? 'فروخت شدہ' : 'Sold';
      case 'INACTIVE':
        return isUrdu ? 'غیر فعال' : 'Inactive';
      default:
        return status;
    }
  }

  static String category(String code, {required bool isUrdu}) {
    switch (code.trim().toUpperCase()) {
      case 'CROP':
        return isUrdu ? 'فصلیں' : 'Crops';
      case 'SEED':
        return isUrdu ? 'بیج' : 'Seeds';
      case 'FERTILIZER':
        return isUrdu ? 'کھادیں' : 'Fertilizers';
      case 'HARVESTED_WHEAT':
        return isUrdu ? 'کٹائی شدہ گندم' : 'Harvested Wheat';
      case 'OTHER':
        return isUrdu ? 'دیگر سامان' : 'Other Supplies';
      default:
        return code;
    }
  }

  static String areaUnit(String code, {required bool isUrdu}) {
    switch (code.trim().toUpperCase()) {
      case 'ACRE':
        return isUrdu ? 'ایکڑ' : 'Acre';
      case 'HECTARE':
        return isUrdu ? 'ہیکٹر' : 'Hectare';
      case 'KANAL':
        return isUrdu ? 'کنال' : 'Kanal';
      default:
        return code;
    }
  }

  static String role(String role, {required bool isUrdu}) {
    switch (role.trim().toLowerCase()) {
      case 'farmer':
        return isUrdu ? 'کسان' : 'Farmer';
      case 'buyer':
        return isUrdu ? 'خریدار' : 'Buyer';
      default:
        return role;
    }
  }

  static String province(String name, {required bool isUrdu}) {
    if (!isUrdu) return name;
    switch (name.trim()) {
      case 'Punjab':
        return 'پنجاب';
      case 'Sindh':
        return 'سندھ';
      case 'Khyber Pakhtunkhwa':
        return 'خیبر پختونخوا';
      case 'Balochistan':
        return 'بلوچستان';
      case 'Islamabad Capital Territory':
        return 'اسلام آباد وفاقی دارالحکومت';
      case 'Azad Jammu and Kashmir':
        return 'آزاد جموں و کشمیر';
      case 'Gilgit-Baltistan':
        return 'گلگت بلتستان';
      default:
        return name;
    }
  }

  static String commodity(String name, {required bool isUrdu}) {
    if (!isUrdu) return name;
    switch (name.trim().toLowerCase()) {
      case 'wheat':
        return 'گندم';
      case 'rice':
        return 'چاول';
      case 'maize':
      case 'corn':
        return 'مکئی';
      case 'cotton':
        return 'کپاس';
      case 'sugarcane':
        return 'گنا';
      default:
        return name;
    }
  }

  static String weatherCondition(String? condition, {required bool isUrdu}) {
    final text = condition?.trim() ?? '';
    if (text.isEmpty) {
      return isUrdu ? 'موسم کی صورتحال دستیاب نہیں' : 'Condition unavailable';
    }
    if (!isUrdu) return text;
    switch (text.toLowerCase()) {
      case 'clear sky':
        return 'صاف آسمان';
      case 'mainly clear':
        return 'زیادہ تر صاف';
      case 'partly cloudy':
        return 'جزوی ابر آلود';
      case 'overcast':
        return 'مکمل ابر آلود';
      case 'fog':
      case 'depositing rime fog':
        return 'دھند';
      case 'light drizzle':
        return 'ہلکی بوندا باندی';
      case 'moderate drizzle':
        return 'درمیانی بوندا باندی';
      case 'dense drizzle':
        return 'تیز بوندا باندی';
      case 'slight rain':
      case 'light rain':
        return 'ہلکی بارش';
      case 'moderate rain':
        return 'درمیانی بارش';
      case 'heavy rain':
        return 'تیز بارش';
      case 'rain showers':
      case 'slight rain showers':
      case 'moderate rain showers':
      case 'violent rain showers':
        return 'بارش کے جھماکے';
      case 'thunderstorm':
      case 'thunderstorm with slight hail':
      case 'thunderstorm with heavy hail':
        return 'گرج چمک کے ساتھ طوفان';
      default:
        return text;
    }
  }

  static String weatherLocationLabel(String? label, {required bool isUrdu}) {
    final text = label?.trim() ?? '';
    if (text.isEmpty) return isUrdu ? 'موسم' : 'Weather';
    if (!isUrdu) return text;
    if (text == 'Current location') return 'موجودہ مقام';
    if (text == 'Saved profile location') return 'محفوظ پروفائل مقام';
    if (text.startsWith('Farm: ')) {
      return 'فارم: ${text.substring(6)}';
    }
    return text;
  }

  static String weatherError(String? error, {required bool isUrdu}) {
    final text = error ?? '';
    if (!isUrdu) return text;
    if (text.startsWith('Location required.')) {
      return 'مقام درکار ہے۔ ڈیوائس لوکیشن آن کریں، نقاط والا فارم منتخب کریں، یا پروفائل میں مقام محفوظ کریں۔';
    }
    if (text.startsWith('Weather unavailable.')) {
      return 'موسم دستیاب نہیں۔ اپنا انٹرنیٹ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';
    }
    return text;
  }

  static String diseaseName(String? name, {required bool isUrdu}) {
    final text = name?.trim() ?? '';
    if (text.isEmpty) return isUrdu ? 'نتیجہ زیرِ التوا' : 'Result pending';
    if (!isUrdu) return text;
    final normalized = text.toLowerCase().replaceAll('_', ' ');
    switch (normalized) {
      case 'healthy':
      case 'wheat healthy':
        return 'صحت مند گندم';
      case 'leaf rust':
      case 'wheat leaf rust':
      case 'brown rust':
        return 'پتے کا زنگ (Leaf Rust)';
      case 'yellow rust':
      case 'stripe rust':
      case 'wheat stripe rust':
      case 'wheat yellow rust':
        return 'پیلا / دھاری دار زنگ (Stripe Rust)';
      case 'stem rust':
      case 'black rust':
      case 'wheat stem rust':
        return 'تنے کا زنگ (Stem Rust)';
      case 'powdery mildew':
        return 'سفید پھپھوندی (Powdery Mildew)';
      case 'septoria':
      case 'septoria leaf blotch':
        return 'سیپٹوریا دھبے (Septoria)';
      case 'loose smut':
      case 'smut':
        return 'کانگیاری (Loose Smut)';
      case 'karnal bunt':
        return 'کرنال بنٹ (Karnal Bunt)';
      case 'aphid':
      case 'aphids':
        return 'تیلہ (Aphid)';
      case 'fusarium head blight':
        return 'سِٹّے کا جھلساؤ (Fusarium Blight)';
      case 'tan spot':
        return 'بھورا دھبہ (Tan Spot)';
      case 'mite':
        return 'جوئیں / مائٹ (Mite)';
      default:
        return text;
    }
  }

  static String inferenceStatus(String status, {required bool isUrdu}) {
    if (!isUrdu) return status;
    switch (status.trim().toUpperCase()) {
      case 'CLASSIFIED':
        return 'شناخت مکمل';
      case 'UNCERTAIN':
        return 'غیر یقینی';
      case 'UNCLASSIFIED':
        return 'ناقابلِ شناخت';
      case 'INVALID_IMAGE':
        return 'نا موزوں تصویر';
      default:
        return status;
    }
  }
}
